package entitlements

import (
	"context"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"log/slog"
	"slices"
	"strings"
	"time"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgtype"
	"github.com/jackc/pgx/v5/pgxpool"

	"github.com/raffsalvetti/odontobit/services/api/internal/platform/db"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/db/sqlc"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
)

const (
	routeKeyUpdateTenantEntitlements = "PUT:/internal/v1/tenants/{tenantId}/entitlements"
	entitlementsLeaseDuration        = 2 * time.Minute
	entitlementsIdempotencyRetention = 7 * 24 * time.Hour
)

// ServiceDeps agrupa as dependências explícitas do serviço de entitlements (leitura Manager + gestão SaaS).
type ServiceDeps struct {
	AppPool              *pgxpool.Pool
	ProvisionerPool      *pgxpool.Pool
	LocalizationRegistry *localization.Registry
	Logger               *slog.Logger
	Now                  func() time.Time
}

// Service implementa leitura de módulos do tenant (odontobit_app + RLS) e administração SaaS (odontobit_provisioner).
type Service struct {
	deps    ServiceDeps
	catalog *Catalog
	limits  *PostgresLimitChecker
}

var (
	_ ModulesReader = (*Service)(nil)
	_ AdminService  = (*Service)(nil)
	_ LimitChecker  = (*Service)(nil)
)

// NewService constrói o serviço de entitlements.
func NewService(deps ServiceDeps) *Service {
	if deps.Logger == nil {
		deps.Logger = slog.Default()
	}
	if deps.Now == nil {
		deps.Now = time.Now
	}
	return &Service{
		deps:    deps,
		catalog: NewCatalog(deps.LocalizationRegistry),
		limits:  NewPostgresLimitChecker(deps.AppPool),
	}
}

// Catalog retorna o catálogo de módulos configurado no serviço.
func (s *Service) Catalog() *Catalog {
	return s.catalog
}

// GetTenantModules retorna os módulos, limites e contadores de uso do tenant sob WithTenantTx.
func (s *Service) GetTenantModules(ctx context.Context, tenantID uuid.UUID) (TenantModulesView, error) {
	if s == nil || s.deps.AppPool == nil {
		return TenantModulesView{}, db.ErrNilPool
	}
	if tenantID == uuid.Nil {
		return TenantModulesView{}, ErrTenantNotFound
	}

	now := s.deps.Now().UTC()
	var view TenantModulesView

	err := db.WithTenantTx(ctx, s.deps.AppPool, tenantID, func(txCtx context.Context, tx pgx.Tx) error {
		q := sqlc.New(tx)
		pgTenantID := pgtype.UUID{Bytes: tenantID, Valid: true}

		tenantRow, qErr := q.GetTenantQuotaAndStatus(txCtx, pgTenantID)
		if qErr != nil {
			if errors.Is(qErr, pgx.ErrNoRows) {
				return ErrTenantNotFound
			}
			return fmt.Errorf("entitlements: falha ao consultar tenant: %w", qErr)
		}

		var planLimits PlanLimits
		if len(tenantRow.PlanLimitsJson) > 0 {
			if uErr := json.Unmarshal(tenantRow.PlanLimitsJson, &planLimits); uErr != nil {
				return fmt.Errorf("entitlements: falha ao decodificar plan_limits_json: %w", uErr)
			}
		}

		usage, uErr := loadUsageCountsInTx(txCtx, q, pgTenantID, tenantRow.StorageUsedBytes)
		if uErr != nil {
			return uErr
		}

		rows, lErr := q.ListTenantEntitlements(txCtx, pgTenantID)
		if lErr != nil {
			return fmt.Errorf("entitlements: falha ao consultar tenant_entitlements: %w", lErr)
		}

		modules, bErr := buildModuleViews(s.catalog, rows, now)
		if bErr != nil {
			return bErr
		}

		view = TenantModulesView{
			PlanCode:     tenantRow.PlanCode,
			TenantStatus: tenantRow.Status,
			PlanLimits:   planLimits,
			Usage:        usage,
			Modules:      modules,
		}
		return nil
	})
	if err != nil {
		return TenantModulesView{}, err
	}

	return view, nil
}

// UpdateTenantEntitlements atualiza plano, limites, status e módulos via odontobit_provisioner com idempotência e trilha dupla.
func (s *Service) UpdateTenantEntitlements(
	ctx context.Context,
	op OperatorContext,
	tenantID uuid.UUID,
	idempotencyKey string,
	req UpdateTenantEntitlementsRequest,
) (res UpdateTenantEntitlementsResult, retErr error) {
	if s == nil || s.deps.ProvisionerPool == nil {
		return UpdateTenantEntitlementsResult{}, db.ErrNilPool
	}

	normKey, normReq, patchByCode, err := s.normalizeAndValidateUpdateRequest(tenantID, idempotencyKey, req)
	if err != nil {
		return UpdateTenantEntitlementsResult{}, err
	}

	reqHash, err := hashUpdateEntitlementsRequest(tenantID, normReq)
	if err != nil {
		return UpdateTenantEntitlementsResult{}, fmt.Errorf("entitlements: falha ao gerar hash de idempotência: %w", err)
	}

	now := s.deps.Now().UTC()
	nowTS := pgtype.Timestamptz{Time: now, Valid: true}

	tx, err := s.deps.ProvisionerPool.Begin(ctx)
	if err != nil {
		return UpdateTenantEntitlementsResult{}, fmt.Errorf("entitlements: falha ao iniciar transação administrativa: %w", err)
	}
	defer func() {
		if rbErr := tx.Rollback(ctx); rbErr != nil && !errors.Is(rbErr, pgx.ErrTxClosed) {
			retErr = errors.Join(retErr, fmt.Errorf("entitlements: falha no rollback: %w", rbErr))
		}
	}()

	q := sqlc.New(tx)

	// 1. Controle transacional de idempotência via internal_idempotency_keys.
	dedupRes, deduplicated, err := claimOrReplayEntitlementsIdempotency(ctx, q, normKey, reqHash, now)
	if err != nil {
		return UpdateTenantEntitlementsResult{}, err
	}
	if deduplicated {
		if cErr := tx.Commit(ctx); cErr != nil {
			return UpdateTenantEntitlementsResult{}, fmt.Errorf("entitlements: falha ao confirmar leitura idempotente: %w", cErr)
		}
		dedupRes.Deduplicated = true
		return dedupRes, nil
	}

	// 2. Carrega tenant com bloqueio pessimista (FOR UPDATE) para mutação atômica.
	pgTenantID := pgtype.UUID{Bytes: tenantID, Valid: true}
	tenantRow, err := q.GetTenantForEntitlementsUpdate(ctx, pgTenantID)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return UpdateTenantEntitlementsResult{}, ErrTenantNotFound
		}
		return UpdateTenantEntitlementsResult{}, fmt.Errorf("entitlements: falha ao carregar tenant: %w", err)
	}

	var currentLimits PlanLimits
	if len(tenantRow.PlanLimitsJson) > 0 {
		if uErr := json.Unmarshal(tenantRow.PlanLimitsJson, &currentLimits); uErr != nil {
			return UpdateTenantEntitlementsResult{}, fmt.Errorf("entitlements: falha ao decodificar plan_limits_json atual: %w", uErr)
		}
	}

	currentRows, err := q.ListTenantEntitlementsForUpdate(ctx, pgTenantID)
	if err != nil {
		return UpdateTenantEntitlementsResult{}, fmt.Errorf("entitlements: falha ao carregar tenant_entitlements: %w", err)
	}

	currentContracted := make(map[string]bool, len(currentRows))
	existingByCode := make(map[string]sqlc.ListTenantEntitlementsForUpdateRow, len(currentRows))
	for _, r := range currentRows {
		code := strings.ToUpper(strings.TrimSpace(r.ModuleCode))
		existingByCode[code] = r
		if r.ContractedEnabled {
			currentContracted[code] = true
		}
	}

	// 3. Resolve grafo de dependências RF-MOD-002 antes de qualquer mutação.
	desiredChanges := make(map[string]bool, len(normReq.Modules))
	for _, m := range normReq.Modules {
		desiredChanges[m.Code] = m.ContractedEnabled
	}

	var resolution ResolutionResult
	if len(desiredChanges) > 0 {
		resolution, err = s.catalog.ResolveChanges(currentContracted, desiredChanges, ResolveOptions{
			AutoEnableDependencies: normReq.AutoEnableDependencies,
			CascadeDisable:         normReq.CascadeDisable,
		})
		if err != nil {
			return UpdateTenantEntitlementsResult{}, err
		}
	}

	// 4. Aplica mutações em tenants (plano, limites, status).
	newPlanCode := tenantRow.PlanCode
	if normReq.PlanCode != nil {
		newPlanCode = *normReq.PlanCode
	}
	newStatus := tenantRow.Status
	if normReq.Status != nil {
		newStatus = *normReq.Status
	}
	newLimits := currentLimits
	if normReq.PlanLimits != nil {
		if len(normReq.PlanLimitsFields) == 0 {
			newLimits = *normReq.PlanLimits
		} else {
			newLimits = mergePlanLimits(currentLimits, *normReq.PlanLimits, normReq.PlanLimitsFields)
		}
	}

	if normReq.PlanCode != nil || normReq.PlanLimits != nil || normReq.Status != nil {
		limitsBytes, mErr := json.Marshal(newLimits)
		if mErr != nil {
			return UpdateTenantEntitlementsResult{}, fmt.Errorf("entitlements: falha ao serializar plan_limits_json: %w", mErr)
		}
		if uErr := q.UpdateTenantPlanAndStatus(ctx, sqlc.UpdateTenantPlanAndStatusParams{
			ID:             pgTenantID,
			PlanCode:       newPlanCode,
			PlanLimitsJson: limitsBytes,
			Status:         newStatus,
			UpdatedAt:      nowTS,
		}); uErr != nil {
			return UpdateTenantEntitlementsResult{}, fmt.Errorf("entitlements: falha ao atualizar tenants: %w", uErr)
		}
	}

	// 5. Aplica mutações em tenant_entitlements preservando operational_enabled existente (CA-08).
	modulesToPersist := collectModulesToPersist(normReq.Modules, resolution)
	for _, modCode := range modulesToPersist {
		patch, hasPatch := patchByCode[modCode]
		contracted := slices.Contains(resolution.ResultingEnabled, modCode)

		var (
			limitsBytes      = []byte(`{}`)
			updateLimits     bool
			validUntilTS     pgtype.Timestamptz
			updateValidUntil bool
		)
		if hasPatch && patch.LimitsJSON != nil {
			encoded, mErr := json.Marshal(patch.LimitsJSON)
			if mErr != nil {
				return UpdateTenantEntitlementsResult{}, fmt.Errorf("entitlements: falha ao serializar limits_json de %s: %w", modCode, mErr)
			}
			limitsBytes = encoded
			updateLimits = true
		}
		if hasPatch && patch.ValidUntil != nil {
			validUntilTS = pgtype.Timestamptz{Time: patch.ValidUntil.UTC(), Valid: true}
			updateValidUntil = true
		}

		if uErr := q.UpsertTenantEntitlement(ctx, sqlc.UpsertTenantEntitlementParams{
			TenantID:          pgTenantID,
			ModuleCode:        modCode,
			ContractedEnabled: contracted,
			LimitsJson:        limitsBytes,
			ValidUntil:        validUntilTS,
			UpdatedAt:         nowTS,
			UpdateLimits:      updateLimits,
			UpdateValidUntil:  updateValidUntil,
		}); uErr != nil {
			return UpdateTenantEntitlementsResult{}, fmt.Errorf("entitlements: falha ao persistir entitlement %s: %w", modCode, uErr)
		}
	}

	// 6. Grava trilha dupla append-only: platform_admin_audit_logs + audit_logs do tenant.
	operatorEmail := normalizeOperatorEmail(op.Email)
	if aErr := recordDualAuditLogs(ctx, q, dualAuditParams{
		TenantID:         tenantID,
		Now:              now,
		OperatorEmail:    operatorEmail,
		IPAddress:        op.IPAddress,
		Reason:           normReq.Reason,
		OldPlanCode:      tenantRow.PlanCode,
		NewPlanCode:      newPlanCode,
		OldStatus:        tenantRow.Status,
		NewStatus:        newStatus,
		OldLimits:        currentLimits,
		NewLimits:        newLimits,
		PlanUpdated:      normReq.PlanCode != nil || normReq.PlanLimits != nil,
		StatusUpdated:    normReq.Status != nil && newStatus != tenantRow.Status,
		ModulesUpdated:   len(modulesToPersist) > 0,
		EnabledModules:   resolution.Enabled,
		DisabledModules:  resolution.Disabled,
		RequestedModules: normReq.Modules,
		ExistingByCode:   existingByCode,
	}); aErr != nil {
		return UpdateTenantEntitlementsResult{}, aErr
	}

	// 7. Recarrega estado consolidado pós-mutação e consolida internal_idempotency_keys.
	updatedRows, err := q.ListTenantEntitlements(ctx, pgTenantID)
	if err != nil {
		return UpdateTenantEntitlementsResult{}, fmt.Errorf("entitlements: falha ao recarregar tenant_entitlements: %w", err)
	}
	moduleViews, err := buildModuleViews(s.catalog, updatedRows, now)
	if err != nil {
		return UpdateTenantEntitlementsResult{}, err
	}

	result := UpdateTenantEntitlementsResult{
		TenantID:     tenantID,
		PlanCode:     newPlanCode,
		TenantStatus: newStatus,
		PlanLimits:   newLimits,
		Modules:      moduleViews,
		Deduplicated: false,
	}

	respBytes, err := json.Marshal(result)
	if err != nil {
		return UpdateTenantEntitlementsResult{}, fmt.Errorf("entitlements: falha ao serializar resposta de entitlements: %w", err)
	}
	statusOK := int32(200)
	if cErr := q.CompleteInternalIdempotencyKey(ctx, sqlc.CompleteInternalIdempotencyKeyParams{
		RouteKey:         routeKeyUpdateTenantEntitlements,
		IdempotencyKey:   normKey,
		StatusCode:       &statusOK,
		ResponseBodyJson: respBytes,
		CompletedAt:      nowTS,
	}); cErr != nil {
		return UpdateTenantEntitlementsResult{}, fmt.Errorf("entitlements: falha ao concluir internal_idempotency_keys: %w", cErr)
	}

	if cErr := tx.Commit(ctx); cErr != nil {
		return UpdateTenantEntitlementsResult{}, fmt.Errorf("entitlements: falha ao confirmar transação de entitlements: %w", cErr)
	}

	return result, nil
}

// CheckActiveDentists delega a verificação de profissionais ativos ao LimitChecker.
func (s *Service) CheckActiveDentists(ctx context.Context, tenantID uuid.UUID, delta int64) error {
	return s.limits.CheckActiveDentists(ctx, tenantID, delta)
}

// CheckActiveUsers delega a verificação de usuários ativos/convidados ao LimitChecker.
func (s *Service) CheckActiveUsers(ctx context.Context, tenantID uuid.UUID, delta int64) error {
	return s.limits.CheckActiveUsers(ctx, tenantID, delta)
}

// CheckUnits delega a verificação de unidades ativas ao LimitChecker.
func (s *Service) CheckUnits(ctx context.Context, tenantID uuid.UUID, delta int64) error {
	return s.limits.CheckUnits(ctx, tenantID, delta)
}

// CheckStorage delega a verificação de cota de armazenamento ao LimitChecker.
func (s *Service) CheckStorage(ctx context.Context, tenantID uuid.UUID, deltaBytes int64, category StorageCategory) error {
	return s.limits.CheckStorage(ctx, tenantID, deltaBytes, category)
}

// GetUsage delega a consulta de contadores agregados ao LimitChecker.
func (s *Service) GetUsage(ctx context.Context, tenantID uuid.UUID) (TenantUsage, error) {
	return s.limits.GetUsage(ctx, tenantID)
}

func (s *Service) normalizeAndValidateUpdateRequest(
	tenantID uuid.UUID,
	idempotencyKey string,
	req UpdateTenantEntitlementsRequest,
) (string, UpdateTenantEntitlementsRequest, map[string]ModuleEntitlementPatch, error) {
	if tenantID == uuid.Nil {
		return "", UpdateTenantEntitlementsRequest{}, nil, &ValidationError{
			Field:   "tenantId",
			Message: "identificador tenantId deve ser um UUID válido",
		}
	}

	key := strings.TrimSpace(idempotencyKey)
	if key == "" {
		return "", UpdateTenantEntitlementsRequest{}, nil, &ValidationError{
			Field:   "Idempotency-Key",
			Message: "cabeçalho Idempotency-Key é obrigatório",
		}
	}

	req.Reason = strings.TrimSpace(req.Reason)
	if req.Reason == "" {
		return "", UpdateTenantEntitlementsRequest{}, nil, &ValidationError{
			Field:   "reason",
			Message: "justificativa reason é obrigatória",
		}
	}

	if req.PlanCode != nil {
		plan := strings.ToUpper(strings.TrimSpace(*req.PlanCode))
		switch plan {
		case "INDIVIDUAL", "ESSENCIAL", "CLINICA", "CORPORATIVO":
			req.PlanCode = &plan
		default:
			return "", UpdateTenantEntitlementsRequest{}, nil, &ValidationError{
				Field:   "plan_code",
				Message: "plan_code inválido; utilize INDIVIDUAL, ESSENCIAL, CLINICA ou CORPORATIVO",
			}
		}
	}

	if req.Status != nil {
		status := strings.ToUpper(strings.TrimSpace(*req.Status))
		switch status {
		case "PENDING_PAYMENT", "ACTIVE", "GRACE_PERIOD", "READ_ONLY", "SUSPENDED":
			req.Status = &status
		default:
			return "", UpdateTenantEntitlementsRequest{}, nil, &ValidationError{
				Field:   "status",
				Message: "status da assinatura inválido; utilize PENDING_PAYMENT, ACTIVE, GRACE_PERIOD, READ_ONLY ou SUSPENDED",
			}
		}
	}

	if req.PlanLimits != nil {
		if err := validatePlanLimits(req.PlanLimits); err != nil {
			return "", UpdateTenantEntitlementsRequest{}, nil, err
		}
	}
	if len(req.PlanLimitsFields) > 0 {
		if req.PlanLimits == nil {
			return "", UpdateTenantEntitlementsRequest{}, nil, &ValidationError{
				Field:   "plan_limits_fields",
				Message: "plan_limits é obrigatório quando plan_limits_fields é informado",
			}
		}
		normFields := make([]string, 0, len(req.PlanLimitsFields))
		for _, rawField := range req.PlanLimitsFields {
			field := strings.ToLower(strings.TrimSpace(rawField))
			if !isKnownPlanLimitField(field) {
				return "", UpdateTenantEntitlementsRequest{}, nil, &ValidationError{
					Field:   "plan_limits_fields",
					Message: fmt.Sprintf("chave de limite desconhecida: %s", rawField),
				}
			}
			normFields = append(normFields, field)
		}
		slices.Sort(normFields)
		req.PlanLimitsFields = slices.Compact(normFields)
	}

	patchByCode := make(map[string]ModuleEntitlementPatch, len(req.Modules))
	normModules := make([]ModuleEntitlementPatch, 0, len(req.Modules))
	for _, m := range req.Modules {
		code := strings.ToUpper(strings.TrimSpace(m.Code))
		if _, ok := s.catalog.Definition(code); !ok {
			return "", UpdateTenantEntitlementsRequest{}, nil, &ValidationError{
				Field:   "modules.code",
				Message: fmt.Sprintf("módulo desconhecido: %s", m.Code),
			}
		}
		if _, dup := patchByCode[code]; dup {
			return "", UpdateTenantEntitlementsRequest{}, nil, &ValidationError{
				Field:   "modules.code",
				Message: fmt.Sprintf("módulo duplicado na requisição: %s", code),
			}
		}
		normPatch := ModuleEntitlementPatch{
			Code:              code,
			ContractedEnabled: m.ContractedEnabled,
			LimitsJSON:        m.LimitsJSON,
			ValidUntil:        m.ValidUntil,
		}
		patchByCode[code] = normPatch
		normModules = append(normModules, normPatch)
	}
	slices.SortFunc(normModules, func(a, b ModuleEntitlementPatch) int {
		return strings.Compare(a.Code, b.Code)
	})
	req.Modules = normModules

	return key, req, patchByCode, nil
}

func isKnownPlanLimitField(field string) bool {
	switch field {
	case "max_active_dentists",
		"max_active_users",
		"max_units",
		"max_storage_bytes",
		"max_patients",
		"max_files",
		"allow_quota_expansion":
		return true
	default:
		return false
	}
}

func mergePlanLimits(current, patch PlanLimits, fields []string) PlanLimits {
	for _, field := range fields {
		switch field {
		case "max_active_dentists":
			current.MaxActiveDentists = patch.MaxActiveDentists
		case "max_active_users":
			current.MaxActiveUsers = patch.MaxActiveUsers
		case "max_units":
			current.MaxUnits = patch.MaxUnits
		case "max_storage_bytes":
			current.MaxStorageBytes = patch.MaxStorageBytes
		case "max_patients":
			current.MaxPatients = patch.MaxPatients
		case "max_files":
			current.MaxFiles = patch.MaxFiles
		case "allow_quota_expansion":
			current.AllowQuotaExpansion = patch.AllowQuotaExpansion
		}
	}
	return current
}

func validatePlanLimits(l *PlanLimits) error {
	if l.MaxActiveDentists != nil && *l.MaxActiveDentists < 0 {
		return &ValidationError{Field: "plan_limits.max_active_dentists", Message: "limite não pode ser negativo"}
	}
	if l.MaxActiveUsers != nil && *l.MaxActiveUsers < 0 {
		return &ValidationError{Field: "plan_limits.max_active_users", Message: "limite não pode ser negativo"}
	}
	if l.MaxUnits != nil && *l.MaxUnits < 0 {
		return &ValidationError{Field: "plan_limits.max_units", Message: "limite não pode ser negativo"}
	}
	if l.MaxStorageBytes != nil && *l.MaxStorageBytes < 0 {
		return &ValidationError{Field: "plan_limits.max_storage_bytes", Message: "limite não pode ser negativo"}
	}
	if l.MaxPatients != nil && *l.MaxPatients < 0 {
		return &ValidationError{Field: "plan_limits.max_patients", Message: "limite não pode ser negativo"}
	}
	if l.MaxFiles != nil && *l.MaxFiles < 0 {
		return &ValidationError{Field: "plan_limits.max_files", Message: "limite não pode ser negativo"}
	}
	return nil
}

func hashUpdateEntitlementsRequest(tenantID uuid.UUID, req UpdateTenantEntitlementsRequest) (string, error) {
	envelope := struct {
		TenantID uuid.UUID                       `json:"tenant_id"`
		Request  UpdateTenantEntitlementsRequest `json:"request"`
	}{
		TenantID: tenantID,
		Request:  req,
	}
	raw, err := json.Marshal(envelope)
	if err != nil {
		return "", err
	}
	sum := sha256.Sum256(raw)
	return hex.EncodeToString(sum[:]), nil
}

func claimOrReplayEntitlementsIdempotency(
	ctx context.Context,
	q *sqlc.Queries,
	key string,
	reqHash string,
	now time.Time,
) (UpdateTenantEntitlementsResult, bool, error) {
	nowTS := pgtype.Timestamptz{Time: now, Valid: true}
	lockedUntilTS := pgtype.Timestamptz{Time: now.Add(entitlementsLeaseDuration), Valid: true}
	expiresAtTS := pgtype.Timestamptz{Time: now.Add(entitlementsIdempotencyRetention), Valid: true}

	inserted, err := q.ClaimInternalIdempotencyKey(ctx, sqlc.ClaimInternalIdempotencyKeyParams{
		RouteKey:       routeKeyUpdateTenantEntitlements,
		IdempotencyKey: key,
		RequestHash:    reqHash,
		LockedUntil:    lockedUntilTS,
		CreatedAt:      nowTS,
		ExpiresAt:      expiresAtTS,
	})
	if err != nil {
		return UpdateTenantEntitlementsResult{}, false, fmt.Errorf("entitlements: falha ao reivindicar internal_idempotency_keys: %w", err)
	}
	if inserted == 1 {
		return UpdateTenantEntitlementsResult{}, false, nil
	}

	existing, err := q.GetInternalIdempotencyKeyForUpdate(ctx, sqlc.GetInternalIdempotencyKeyForUpdateParams{
		RouteKey:       routeKeyUpdateTenantEntitlements,
		IdempotencyKey: key,
	})
	if err != nil {
		return UpdateTenantEntitlementsResult{}, false, fmt.Errorf("entitlements: falha ao consultar internal_idempotency_keys: %w", err)
	}
	if existing.RequestHash != reqHash {
		return UpdateTenantEntitlementsResult{}, false, ErrIdempotencyKeyConflict
	}

	switch existing.Status {
	case "COMPLETED":
		var stored UpdateTenantEntitlementsResult
		if uErr := json.Unmarshal(existing.ResponseBodyJson, &stored); uErr != nil {
			return UpdateTenantEntitlementsResult{}, false, fmt.Errorf("entitlements: resposta idempotente corrompida: %w", uErr)
		}
		return stored, true, nil
	case "IN_PROGRESS":
		if existing.LockedUntil.Valid && existing.LockedUntil.Time.After(now) {
			return UpdateTenantEntitlementsResult{}, false, ErrIdempotencyKeyConflict
		}
		if rErr := q.ReclaimInternalIdempotencyKey(ctx, sqlc.ReclaimInternalIdempotencyKeyParams{
			RouteKey:       routeKeyUpdateTenantEntitlements,
			IdempotencyKey: key,
			LockedUntil:    lockedUntilTS,
		}); rErr != nil {
			return UpdateTenantEntitlementsResult{}, false, fmt.Errorf("entitlements: falha ao renovar lease de idempotência: %w", rErr)
		}
		return UpdateTenantEntitlementsResult{}, false, nil
	default:
		if rErr := q.ReclaimInternalIdempotencyKey(ctx, sqlc.ReclaimInternalIdempotencyKeyParams{
			RouteKey:       routeKeyUpdateTenantEntitlements,
			IdempotencyKey: key,
			LockedUntil:    lockedUntilTS,
		}); rErr != nil {
			return UpdateTenantEntitlementsResult{}, false, fmt.Errorf("entitlements: falha ao retomar idempotência: %w", rErr)
		}
		return UpdateTenantEntitlementsResult{}, false, nil
	}
}

func buildModuleViews(catalog *Catalog, rows []sqlc.ListTenantEntitlementsRow, now time.Time) ([]ModuleEntitlementView, error) {
	rowByCode := make(map[string]sqlc.ListTenantEntitlementsRow, len(rows))
	for _, r := range rows {
		rowByCode[strings.ToUpper(strings.TrimSpace(r.ModuleCode))] = r
	}

	defs := catalog.ListDefinitions()
	views := make([]ModuleEntitlementView, 0, len(defs))
	seen := make(map[string]bool, len(defs))

	for _, def := range defs {
		seen[def.Code] = true
		view, err := toModuleView(def, rowByCode[def.Code], hasRow(rowByCode, def.Code), now)
		if err != nil {
			return nil, err
		}
		views = append(views, view)
	}

	for code, row := range rowByCode {
		if seen[code] {
			continue
		}
		view, err := toModuleView(ModuleDefinition{Code: code}, row, true, now)
		if err != nil {
			return nil, err
		}
		views = append(views, view)
	}

	return views, nil
}

func hasRow(m map[string]sqlc.ListTenantEntitlementsRow, code string) bool {
	_, ok := m[code]
	return ok
}

func toModuleView(def ModuleDefinition, row sqlc.ListTenantEntitlementsRow, exists bool, now time.Time) (ModuleEntitlementView, error) {
	deps := slices.Clone(def.Dependencies)
	if deps == nil {
		deps = []string{}
	}

	if !exists {
		return ModuleEntitlementView{
			Code:               def.Code,
			IsBase:             def.IsBase,
			ContractedEnabled:  false,
			OperationalEnabled: true,
			EffectiveEnabled:   false,
			Dependencies:       deps,
		}, nil
	}

	var validUntil *time.Time
	notExpired := true
	if row.ValidUntil.Valid {
		t := row.ValidUntil.Time.UTC()
		validUntil = &t
		notExpired = t.After(now)
	}

	var limitsMap map[string]any
	if len(row.LimitsJson) > 0 && string(row.LimitsJson) != "{}" {
		if err := json.Unmarshal(row.LimitsJson, &limitsMap); err != nil {
			return ModuleEntitlementView{}, fmt.Errorf("entitlements: falha ao decodificar limits_json de %s: %w", def.Code, err)
		}
		if len(limitsMap) == 0 {
			limitsMap = nil
		}
	}

	return ModuleEntitlementView{
		Code:               def.Code,
		IsBase:             def.IsBase,
		ContractedEnabled:  row.ContractedEnabled,
		OperationalEnabled: row.OperationalEnabled,
		EffectiveEnabled:   row.ContractedEnabled && row.OperationalEnabled && notExpired,
		Dependencies:       deps,
		LimitsJSON:         limitsMap,
		ValidUntil:         validUntil,
	}, nil
}

func collectModulesToPersist(patches []ModuleEntitlementPatch, resolution ResolutionResult) []string {
	set := make(map[string]struct{}, len(patches)+len(resolution.Enabled)+len(resolution.Disabled))
	for _, p := range patches {
		set[p.Code] = struct{}{}
	}
	for _, code := range resolution.Enabled {
		set[code] = struct{}{}
	}
	for _, code := range resolution.Disabled {
		set[code] = struct{}{}
	}
	out := make([]string, 0, len(set))
	for code := range set {
		out = append(out, code)
	}
	slices.Sort(out)
	return out
}

type dualAuditParams struct {
	TenantID         uuid.UUID
	Now              time.Time
	OperatorEmail    string
	IPAddress        string
	Reason           string
	OldPlanCode      string
	NewPlanCode      string
	OldStatus        string
	NewStatus        string
	OldLimits        PlanLimits
	NewLimits        PlanLimits
	PlanUpdated      bool
	StatusUpdated    bool
	ModulesUpdated   bool
	EnabledModules   []string
	DisabledModules  []string
	RequestedModules []ModuleEntitlementPatch
	ExistingByCode   map[string]sqlc.ListTenantEntitlementsForUpdateRow
}

func recordDualAuditLogs(ctx context.Context, q *sqlc.Queries, p dualAuditParams) error {
	nowTS := pgtype.Timestamptz{Time: p.Now, Valid: true}
	pgTenantID := pgtype.UUID{Bytes: p.TenantID, Valid: true}
	ipPtr := nullableString(p.IPAddress)
	reasonPtr := nullableString(p.Reason)

	adminID, err := uuid.NewV7()
	if err != nil {
		return fmt.Errorf("entitlements: falha ao gerar id de platform_admin_audit_logs: %w", err)
	}
	summaryBytes, err := json.Marshal(map[string]any{
		"old_plan_code":    p.OldPlanCode,
		"new_plan_code":    p.NewPlanCode,
		"old_status":       p.OldStatus,
		"new_status":       p.NewStatus,
		"enabled_modules":  p.EnabledModules,
		"disabled_modules": p.DisabledModules,
	})
	if err != nil {
		return fmt.Errorf("entitlements: falha ao serializar resumo de auditoria administrativa: %w", err)
	}
	if pErr := q.InsertPlatformAdminAuditLog(ctx, sqlc.InsertPlatformAdminAuditLogParams{
		ID:                 pgtype.UUID{Bytes: adminID, Valid: true},
		TimestampUtc:       nowTS,
		OperatorEmail:      p.OperatorEmail,
		TargetTenantID:     pgTenantID,
		ActionType:         "TENANT_ENTITLEMENTS_UPDATE",
		PayloadSummaryJson: summaryBytes,
		Reason:             p.Reason,
		IpAddress:          ipPtr,
	}); pErr != nil {
		return fmt.Errorf("entitlements: falha ao gravar platform_admin_audit_logs: %w", pErr)
	}

	insertTenantAudit := func(actionType, entityType string, beforeState, afterState any) error {
		logID, idErr := uuid.NewV7()
		if idErr != nil {
			return fmt.Errorf("entitlements: falha ao gerar id de audit_logs: %w", idErr)
		}
		var beforeBytes, afterBytes []byte
		if beforeState != nil {
			beforeBytes, err = json.Marshal(beforeState)
			if err != nil {
				return fmt.Errorf("entitlements: falha ao serializar before_state_json: %w", err)
			}
		}
		if afterState != nil {
			afterBytes, err = json.Marshal(afterState)
			if err != nil {
				return fmt.Errorf("entitlements: falha ao serializar after_state_json: %w", err)
			}
		}
		if aErr := q.InsertTenantAuditLog(ctx, sqlc.InsertTenantAuditLogParams{
			TenantID:        pgTenantID,
			ID:              pgtype.UUID{Bytes: logID, Valid: true},
			TimestampUtc:    nowTS,
			ActorName:       p.OperatorEmail,
			ActorRole:       "SAAS_OPERATOR",
			ModuleCode:      ModuleCore,
			ActionType:      actionType,
			EntityType:      entityType,
			EntityID:        pgTenantID,
			BeforeStateJson: beforeBytes,
			AfterStateJson:  afterBytes,
			IpAddress:       ipPtr,
			Justification:   reasonPtr,
		}); aErr != nil {
			return fmt.Errorf("entitlements: falha ao gravar audit_logs (%s): %w", actionType, aErr)
		}
		return nil
	}

	if p.ModulesUpdated {
		beforeMods := make(map[string]bool, len(p.RequestedModules)+len(p.EnabledModules)+len(p.DisabledModules))
		recordBefore := func(code string) {
			if _, exists := beforeMods[code]; exists {
				return
			}
			if prev, ok := p.ExistingByCode[code]; ok {
				beforeMods[code] = prev.ContractedEnabled
			} else {
				beforeMods[code] = false
			}
		}
		for _, m := range p.RequestedModules {
			recordBefore(m.Code)
		}
		for _, code := range p.EnabledModules {
			recordBefore(code)
		}
		for _, code := range p.DisabledModules {
			recordBefore(code)
		}
		if err := insertTenantAudit("MODULE_TOGGLE", "tenant_entitlements",
			map[string]any{"modules": beforeMods},
			map[string]any{
				"enabled":  p.EnabledModules,
				"disabled": p.DisabledModules,
				"patches":  p.RequestedModules,
			},
		); err != nil {
			return err
		}
	}

	if p.StatusUpdated {
		if err := insertTenantAudit("TENANT_STATUS_CHANGE", "tenant",
			map[string]string{"status": p.OldStatus},
			map[string]string{"status": p.NewStatus},
		); err != nil {
			return err
		}
	}

	if p.PlanUpdated {
		if err := insertTenantAudit("PLAN_LIMITS_UPDATED", "tenant",
			map[string]any{"plan_code": p.OldPlanCode, "plan_limits": p.OldLimits},
			map[string]any{"plan_code": p.NewPlanCode, "plan_limits": p.NewLimits},
		); err != nil {
			return err
		}
	}

	return nil
}

func normalizeOperatorEmail(email string) string {
	trimmed := strings.TrimSpace(email)
	if trimmed == "" {
		return "unknown-operator@odontobit.local"
	}
	return trimmed
}

func nullableString(val string) *string {
	trimmed := strings.TrimSpace(val)
	if trimmed == "" {
		return nil
	}
	return &trimmed
}
