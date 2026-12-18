package provisioning

import (
	"context"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"log/slog"
	"net/http"
	"net/url"
	"slices"
	"strings"
	"time"
	"unicode"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgconn"
	"github.com/jackc/pgx/v5/pgtype"
	"github.com/jackc/pgx/v5/pgxpool"

	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/entitlements"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/db/sqlc"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/idp"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/mailer"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/tasks"
)

const (
	routeKeySendEmail             = "POST:/internal/v1/tasks/send-email"
	sendEmailLeaseDuration        = 2 * time.Minute
	sendEmailIdempotencyRetention = 7 * 24 * time.Hour

	defaultDataRegion = "southamerica-east1"
	defaultEntityType = "ORGANIZATION"
	defaultPlanCode   = "ESSENCIAL"
	defaultTimezone   = "UTC"
	defaultUnitName   = "Unidade Principal"
	defaultPageLimit  = 20
	maxPageLimit      = 100
)

var (
	errMissingProvisionerPool = errors.New("provisioning: pool odontobit_provisioner não inicializado")
	errMissingIDPClient       = errors.New("provisioning: cliente IdP não inicializado")
	errMissingTaskEnqueuer    = errors.New("provisioning: TaskEnqueuer não inicializado")
	errMissingMailer          = errors.New("provisioning: Mailer não inicializado")
)

// ServiceDeps agrupa as dependências explícitas do serviço de provisionamento e operação interna.
type ServiceDeps struct {
	ProvisionerPool      *pgxpool.Pool
	LocalizationRegistry *localization.Registry
	IDPClient            idp.AdminClient
	TaskEnqueuer         tasks.Enqueuer
	Mailer               mailer.Mailer
	ManagerBaseURL       string
	Logger               *slog.Logger
	Now                  func() time.Time
}

// Service implementa o provisionamento idempotente de tenants, consultas administrativas e worker send-email.
type Service struct {
	deps ServiceDeps
}

var _ UseCase = (*Service)(nil)

// NewService constrói o serviço de gestão sobre o pool isolado odontobit_provisioner.
func NewService(deps ServiceDeps) *Service {
	if deps.Now == nil {
		deps.Now = time.Now
	}
	if deps.Logger == nil {
		deps.Logger = slog.Default()
	}
	return &Service{deps: deps}
}

type provisioningStatePayload struct {
	RequestHash    string    `json:"request_hash"`
	TenantID       uuid.UUID `json:"tenant_id,omitempty"`
	UnitID         uuid.UUID `json:"unit_id,omitempty"`
	MasterUserID   uuid.UUID `json:"master_user_id,omitempty"`
	FirebaseUID    string    `json:"firebase_uid,omitempty"`
	EnabledModules []string  `json:"enabled_modules,omitempty"`
	SendInvite     bool      `json:"send_invite"`
	MasterEmail    string    `json:"master_email,omitempty"`
	DefaultLocale  string    `json:"default_locale,omitempty"`
}

// ProvisionTenant executa o provisionamento idempotente PENDING -> DB_PROVISIONED -> COMPLETED (ADR-0001).
func (s *Service) ProvisionTenant(ctx context.Context, op OperatorContext, idempotencyKey string, req ProvisionTenantRequest) (ProvisionTenantResult, error) {
	key, normalized, err := normalizeAndValidateProvisionRequest(idempotencyKey, req)
	if err != nil {
		return ProvisionTenantResult{}, err
	}
	if s.deps.ProvisionerPool == nil {
		return ProvisionTenantResult{}, errMissingProvisionerPool
	}
	if s.deps.IDPClient == nil {
		return ProvisionTenantResult{}, errMissingIDPClient
	}
	if normalized.SendInvite && s.deps.TaskEnqueuer == nil {
		return ProvisionTenantResult{}, errMissingTaskEnqueuer
	}

	enabledModules := s.resolveEnabledModules(normalized.CountryCode, normalized.AddonModules)
	moduleSet := make(map[string]bool, len(enabledModules))
	for _, code := range enabledModules {
		moduleSet[code] = true
	}
	if depErr := entitlements.NewCatalog(s.deps.LocalizationRegistry).ValidateModuleSet(moduleSet); depErr != nil {
		return ProvisionTenantResult{}, depErr
	}

	reqHash, err := hashProvisionRequest(normalized)
	if err != nil {
		return ProvisionTenantResult{}, fmt.Errorf("provisioning: falha ao gerar hash de idempotência: %w", err)
	}

	// 1. Verifica idempotência ou recuperação de estado intermediário (COMPLETED / DB_PROVISIONED).
	existingRes, handled, err := s.handleExistingProvisioning(ctx, key, reqHash)
	if err != nil {
		return ProvisionTenantResult{}, err
	}
	if handled {
		return existingRes, nil
	}

	// 2. Reconcilia/cria usuário no IdP quando necessário para obter firebase_uid antes da transação SQL.
	// Primeiro protege contra colisão cross-tenant por e-mail/firebase_uid (ADR-0003 — impede sobrescrita de Custom Claims).
	if collisionErr := s.ensureNoCrossTenantIdentityCollision(ctx, normalized.MasterUser.FirebaseUID, normalized.MasterUser.Email, uuid.Nil); collisionErr != nil {
		return ProvisionTenantResult{}, collisionErr
	}

	firebaseUID := normalized.MasterUser.FirebaseUID
	if normalized.SendInvite || firebaseUID == "" {
		rec, idpErr := s.deps.IDPClient.EnsureUser(ctx, idp.EnsureUserInput{
			FirebaseUID: firebaseUID,
			Email:       normalized.MasterUser.Email,
			DisplayName: normalized.MasterUser.FullName,
		})
		if idpErr != nil {
			return ProvisionTenantResult{}, fmt.Errorf("provisioning: falha ao reconciliar usuário no IdP: %w", idpErr)
		}
		firebaseUID = strings.TrimSpace(rec.UID)
		if firebaseUID == "" {
			return ProvisionTenantResult{}, errors.New("provisioning: IdP retornou firebase_uid vazio")
		}
		if collisionErr := s.ensureNoCrossTenantIdentityCollision(ctx, firebaseUID, normalized.MasterUser.Email, uuid.Nil); collisionErr != nil {
			return ProvisionTenantResult{}, collisionErr
		}
	}

	planLimits := defaultPlanLimits(normalized.PlanCode)
	planLimitsBytes, err := json.Marshal(planLimits)
	if err != nil {
		return ProvisionTenantResult{}, fmt.Errorf("provisioning: falha ao serializar plan_limits_json: %w", err)
	}

	tenantID, err := uuid.NewV7()
	if err != nil {
		return ProvisionTenantResult{}, fmt.Errorf("provisioning: falha ao gerar tenant_id: %w", err)
	}
	unitID, err := uuid.NewV7()
	if err != nil {
		return ProvisionTenantResult{}, fmt.Errorf("provisioning: falha ao gerar unit_id: %w", err)
	}
	masterUserID, err := uuid.NewV7()
	if err != nil {
		return ProvisionTenantResult{}, fmt.Errorf("provisioning: falha ao gerar master_user_id: %w", err)
	}

	state := provisioningStatePayload{
		RequestHash:    reqHash,
		TenantID:       tenantID,
		UnitID:         unitID,
		MasterUserID:   masterUserID,
		FirebaseUID:    firebaseUID,
		EnabledModules: enabledModules,
		SendInvite:     normalized.SendInvite,
		MasterEmail:    normalized.MasterUser.Email,
		DefaultLocale:  normalized.DefaultLocale,
	}

	// 3. Transação SQL atômica: PENDING -> cria todas as entidades core -> DB_PROVISIONED + auditoria.
	inserted, err := s.provisionInTx(ctx, op, key, normalized, state, planLimitsBytes)
	if err != nil {
		return ProvisionTenantResult{}, err
	}
	if !inserted {
		// Corrida concorrente pela mesma Idempotency-Key: reavalia o registro vencedor.
		existingRes, handled, checkErr := s.handleExistingProvisioning(ctx, key, reqHash)
		if checkErr != nil {
			return ProvisionTenantResult{}, checkErr
		}
		if handled {
			return existingRes, nil
		}
		return ProvisionTenantResult{}, ErrIdempotencyKeyConflict
	}

	// 4. Etapa pós-commit: grava Custom Claims enxutos {"tid","usr"} no IdP, dispara convite (se aplicável) e promove DB_PROVISIONED -> COMPLETED.
	if err := s.finalizeProvisioning(ctx, key, state); err != nil {
		return ProvisionTenantResult{}, err
	}

	return ProvisionTenantResult{
		TenantID:       tenantID,
		UnitID:         unitID,
		MasterUserID:   masterUserID,
		EnabledModules: enabledModules,
		Created:        true,
	}, nil
}

func (s *Service) handleExistingProvisioning(ctx context.Context, key, reqHash string) (ProvisionTenantResult, bool, error) {
	q := sqlc.New(s.deps.ProvisionerPool)
	existing, err := q.GetProvisioningRequestByKey(ctx, key)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return ProvisionTenantResult{}, false, nil
		}
		return ProvisionTenantResult{}, false, fmt.Errorf("provisioning: falha ao consultar provisioning_requests: %w", err)
	}

	var stored provisioningStatePayload
	if unmarshalErr := json.Unmarshal(existing.PayloadJson, &stored); unmarshalErr != nil {
		return ProvisionTenantResult{}, false, fmt.Errorf("provisioning: payload_json corrompido em provisioning_requests: %w", unmarshalErr)
	}

	if stored.RequestHash != reqHash {
		return ProvisionTenantResult{}, false, ErrIdempotencyKeyConflict
	}

	switch existing.Status {
	case "COMPLETED":
		return ProvisionTenantResult{
			TenantID:       stored.TenantID,
			UnitID:         stored.UnitID,
			MasterUserID:   stored.MasterUserID,
			EnabledModules: nonNilStrings(stored.EnabledModules),
			Created:        false,
		}, true, nil
	case "DB_PROVISIONED":
		if err := s.finalizeProvisioning(ctx, key, stored); err != nil {
			return ProvisionTenantResult{}, false, err
		}
		return ProvisionTenantResult{
			TenantID:       stored.TenantID,
			UnitID:         stored.UnitID,
			MasterUserID:   stored.MasterUserID,
			EnabledModules: nonNilStrings(stored.EnabledModules),
			Created:        false,
		}, true, nil
	default:
		// PENDING: outro worker está executando o provisionamento concorrentemente.
		return ProvisionTenantResult{}, false, ErrIdempotencyKeyConflict
	}
}

func (s *Service) provisionInTx(
	ctx context.Context,
	op OperatorContext,
	key string,
	req ProvisionTenantRequest,
	state provisioningStatePayload,
	planLimitsBytes []byte,
) (inserted bool, retErr error) {
	now := s.deps.Now().UTC()
	nowTS := pgtype.Timestamptz{Time: now, Valid: true}

	tx, err := s.deps.ProvisionerPool.Begin(ctx)
	if err != nil {
		return false, fmt.Errorf("provisioning: falha ao iniciar transação: %w", err)
	}
	defer func() {
		if rbErr := tx.Rollback(ctx); rbErr != nil && !errors.Is(rbErr, pgx.ErrTxClosed) {
			retErr = errors.Join(retErr, fmt.Errorf("provisioning: falha no rollback: %w", rbErr))
		}
	}()

	q := sqlc.New(tx)

	pendingPayloadBytes, err := json.Marshal(provisioningStatePayload{RequestHash: state.RequestHash})
	if err != nil {
		return false, fmt.Errorf("provisioning: falha ao serializar estado PENDING: %w", err)
	}

	rowsAffected, err := q.InsertProvisioningRequestPending(ctx, sqlc.InsertProvisioningRequestPendingParams{
		IdempotencyKey: key,
		OnboardingID:   req.OnboardingID,
		PayloadJson:    pendingPayloadBytes,
		CreatedAt:      nowTS,
	})
	if err != nil {
		var pgErr *pgconn.PgError
		if errors.As(err, &pgErr) && pgErr.Code == "23505" {
			return false, fmt.Errorf("%w: onboarding_id já registrado em outra requisição", ErrIdempotencyKeyConflict)
		}
		return false, fmt.Errorf("provisioning: falha ao registrar provisioning_requests PENDING: %w", err)
	}
	if rowsAffected == 0 {
		return false, nil
	}

	tenantUUID := toPGUUID(state.TenantID)
	unitUUID := toPGUUID(state.UnitID)
	masterUserUUID := toPGUUID(state.MasterUserID)

	slug := buildTenantSlug(req, state.TenantID)
	if err = q.InsertTenant(ctx, sqlc.InsertTenantParams{
		ID:                    tenantUUID,
		Slug:                  slug,
		PlanCode:              req.PlanCode,
		PlanLimitsJson:        planLimitsBytes,
		BillingProvider:       nullableString(req.BillingProvider),
		BillingSubscriptionID: nullableString(req.BillingSubscriptionID),
		Status:                "ACTIVE",
		EntityType:            req.EntityType,
		CountryCode:           req.CountryCode,
		DefaultLocale:         req.DefaultLocale,
		CurrencyCode:          req.CurrencyCode,
		DataRegion:            req.DataRegion,
		PasswordPolicyJson:    []byte(`{}`),
		CreatedAt:             nowTS,
	}); err != nil {
		return false, fmt.Errorf("provisioning: falha ao inserir tenant: %w", err)
	}

	if err = q.InsertUnit(ctx, sqlc.InsertUnitParams{
		TenantID:  tenantUUID,
		ID:        unitUUID,
		Name:      defaultUnitName,
		IsDefault: true,
		Timezone:  req.Timezone,
		CreatedAt: nowTS,
	}); err != nil {
		return false, fmt.Errorf("provisioning: falha ao inserir unidade padrão: %w", err)
	}

	var legalName, tradeName string
	var taxID, taxIDType *string
	if req.Clinic != nil {
		legalName = strings.TrimSpace(req.Clinic.LegalName)
		tradeName = strings.TrimSpace(req.Clinic.TradeName)
		taxID = nullableString(req.Clinic.TaxID)
		taxIDType = nullableString(req.Clinic.TaxIDType)
	}
	if err = q.InsertClinicProfile(ctx, sqlc.InsertClinicProfileParams{
		TenantID:  tenantUUID,
		UnitID:    unitUUID,
		LegalName: legalName,
		TradeName: tradeName,
		TaxID:     taxID,
		TaxIDType: taxIDType,
		CreatedAt: nowTS,
	}); err != nil {
		return false, fmt.Errorf("provisioning: falha ao inserir clinic_profiles: %w", err)
	}

	for _, modCode := range state.EnabledModules {
		if err = q.InsertTenantEntitlement(ctx, sqlc.InsertTenantEntitlementParams{
			TenantID:   tenantUUID,
			ModuleCode: modCode,
			UpdatedAt:  nowTS,
		}); err != nil {
			return false, fmt.Errorf("provisioning: falha ao inserir entitlement %s: %w", modCode, err)
		}
	}

	var adminRoleID uuid.UUID
	for _, roleSeed := range defaultSystemRoles() {
		roleID, idErr := uuid.NewV7()
		if idErr != nil {
			return false, fmt.Errorf("provisioning: falha ao gerar role_id: %w", idErr)
		}
		if roleSeed.Code == "ADMIN" {
			adminRoleID = roleID
		}
		roleUUID := toPGUUID(roleID)
		if err = q.InsertRole(ctx, sqlc.InsertRoleParams{
			TenantID:            tenantUUID,
			ID:                  roleUUID,
			Code:                roleSeed.Code,
			Name:                roleSeed.Name,
			IsSystem:            true,
			DataScope:           roleSeed.DataScope,
			CanViewClinicalData: roleSeed.CanViewClinicalData,
			CreatedAt:           nowTS,
		}); err != nil {
			return false, fmt.Errorf("provisioning: falha ao inserir role %s: %w", roleSeed.Code, err)
		}

		for _, perm := range roleSeed.Permissions {
			if err = q.InsertRolePermission(ctx, sqlc.InsertRolePermissionParams{
				TenantID:   tenantUUID,
				RoleID:     roleUUID,
				ModuleCode: perm.ModuleCode,
				Resource:   perm.Resource,
				Action:     perm.Action,
			}); err != nil {
				return false, fmt.Errorf("provisioning: falha ao inserir permissão %s:%s:%s da role %s: %w", perm.ModuleCode, perm.Resource, perm.Action, roleSeed.Code, err)
			}
		}
	}

	userStatus := "ACTIVE"
	var inviteSentAt, activatedAt, passwordChangedAt pgtype.Timestamptz
	if req.SendInvite {
		userStatus = "INVITED"
		inviteSentAt = nowTS
	} else {
		activatedAt = nowTS
		passwordChangedAt = nowTS
	}

	nationalID := strings.TrimSpace(req.MasterUser.NationalID)
	nationalIDNorm := normalizeDocumentDigits(nationalID)

	if err = q.InsertUser(ctx, sqlc.InsertUserParams{
		TenantID:             tenantUUID,
		ID:                   masterUserUUID,
		FirebaseUid:          state.FirebaseUID,
		RoleID:               toPGUUID(adminRoleID),
		DefaultUnitID:        unitUUID,
		FullName:             req.MasterUser.FullName,
		DisplayName:          req.MasterUser.FullName,
		NationalIDType:       nullableString(req.MasterUser.NationalIDType),
		NationalID:           nullableString(nationalID),
		NationalIDNormalized: nullableString(nationalIDNorm),
		Email:                req.MasterUser.Email,
		IsDentist:            req.MasterUser.IsDentist,
		Status:               userStatus,
		InviteSentAt:         inviteSentAt,
		ActivatedAt:          activatedAt,
		PasswordChangedAt:    passwordChangedAt,
		CreatedAt:            nowTS,
	}); err != nil {
		return false, fmt.Errorf("provisioning: falha ao inserir usuário master: %w", err)
	}

	if err = q.InsertUserUnit(ctx, sqlc.InsertUserUnitParams{
		TenantID:  tenantUUID,
		UserID:    masterUserUUID,
		UnitID:    unitUUID,
		CreatedAt: nowTS,
	}); err != nil {
		return false, fmt.Errorf("provisioning: falha ao vincular user_units: %w", err)
	}

	if req.MasterUser.IsDentist {
		authority := strings.TrimSpace(req.MasterUser.LicenseAuthority)
		region := strings.TrimSpace(req.MasterUser.LicenseRegion)
		number := strings.TrimSpace(req.MasterUser.LicenseNumber)
		formatted := formatProfessionalLicense(authority, region, number)
		if err = q.InsertDentistProfile(ctx, sqlc.InsertDentistProfileParams{
			TenantID:         tenantUUID,
			UserID:           masterUserUUID,
			LicenseAuthority: authority,
			LicenseRegion:    region,
			LicenseNumber:    number,
			LicenseFormatted: formatted,
			CreatedAt:        nowTS,
		}); err != nil {
			return false, fmt.Errorf("provisioning: falha ao inserir dentist_profiles: %w", err)
		}
	}

	if req.LegalAcceptance != nil {
		for _, doc := range req.LegalAcceptance.Documents {
			accID, idErr := uuid.NewV7()
			if idErr != nil {
				return false, fmt.Errorf("provisioning: falha ao gerar id de aceite legal: %w", idErr)
			}
			if err = q.InsertTenantLegalAcceptance(ctx, sqlc.InsertTenantLegalAcceptanceParams{
				TenantID:         tenantUUID,
				ID:               toPGUUID(accID),
				DocumentType:     strings.ToUpper(strings.TrimSpace(doc.DocumentType)),
				DocumentVersion:  strings.TrimSpace(doc.DocumentVersion),
				DocumentSha256:   strings.TrimSpace(doc.DocumentSHA256),
				AcceptedByUserID: masterUserUUID,
				AcceptedAt:       nowTS,
				IpAddress:        nullableString(req.LegalAcceptance.IPAddress),
				UserAgent:        nullableString(req.LegalAcceptance.UserAgent),
			}); err != nil {
				return false, fmt.Errorf("provisioning: falha ao inserir tenant_legal_acceptances: %w", err)
			}
		}
	}

	stateBytes, err := json.Marshal(state)
	if err != nil {
		return false, fmt.Errorf("provisioning: falha ao serializar estado DB_PROVISIONED: %w", err)
	}
	if err = q.MarkProvisioningRequestDBProvisioned(ctx, sqlc.MarkProvisioningRequestDBProvisionedParams{
		IdempotencyKey: key,
		TenantID:       tenantUUID,
		PayloadJson:    stateBytes,
		UpdatedAt:      nowTS,
	}); err != nil {
		return false, fmt.Errorf("provisioning: falha ao promover provisioning_requests para DB_PROVISIONED: %w", err)
	}

	auditID, err := uuid.NewV7()
	if err != nil {
		return false, fmt.Errorf("provisioning: falha ao gerar id de auditoria administrativa: %w", err)
	}
	auditSummaryBytes, err := json.Marshal(map[string]any{
		"plan_code":       req.PlanCode,
		"country_code":    req.CountryCode,
		"default_locale":  req.DefaultLocale,
		"currency_code":   req.CurrencyCode,
		"enabled_modules": state.EnabledModules,
		"send_invite":     req.SendInvite,
	})
	if err != nil {
		return false, fmt.Errorf("provisioning: falha ao serializar resumo de auditoria: %w", err)
	}
	if err := q.InsertPlatformAdminAuditLog(ctx, sqlc.InsertPlatformAdminAuditLogParams{
		ID:                 toPGUUID(auditID),
		TimestampUtc:       nowTS,
		OperatorEmail:      normalizeOperatorEmail(op.Email),
		TargetTenantID:     tenantUUID,
		ActionType:         "TENANT_PROVISION",
		PayloadSummaryJson: auditSummaryBytes,
		Reason:             req.Reason,
		IpAddress:          nullableString(op.IPAddress),
	}); err != nil {
		return false, fmt.Errorf("provisioning: falha ao gravar platform_admin_audit_logs: %w", err)
	}

	if err := tx.Commit(ctx); err != nil {
		return false, fmt.Errorf("provisioning: falha ao confirmar transação de provisionamento: %w", err)
	}
	return true, nil
}

func (s *Service) finalizeProvisioning(ctx context.Context, key string, state provisioningStatePayload) error {
	claims := idp.CustomClaims{
		TenantID: state.TenantID.String(),
		UserID:   state.MasterUserID.String(),
	}
	if err := s.deps.IDPClient.SetCustomClaims(ctx, state.FirebaseUID, claims); err != nil {
		return fmt.Errorf("provisioning: falha ao gravar Custom Claims no IdP (tenant permanece em DB_PROVISIONED): %w", err)
	}

	if state.SendInvite {
		if s.deps.TaskEnqueuer == nil {
			return errMissingTaskEnqueuer
		}
		inviteIdemKey := "provision-invite:" + key
		alreadySent, checkErr := s.isInternalIdempotencyCompleted(ctx, routeKeySendEmail, inviteIdemKey)
		if checkErr != nil {
			return fmt.Errorf("provisioning: falha ao verificar status de envio de convite: %w", checkErr)
		}
		if !alreadySent {
			resetLink, err := s.generateInviteActivationLink(ctx, state.MasterEmail)
			if err != nil {
				return fmt.Errorf("provisioning: falha ao gerar link de convite no IdP: %w", err)
			}

			emailReq := SendEmailRequest{
				To:       state.MasterEmail,
				Subject:  "Ative seu acesso ao OdontoBit",
				Body:     fmt.Sprintf("Olá,\n\nSua clínica no OdontoBit foi provisionada. Use o link seguro abaixo para definir sua credencial de acesso:\n\n%s\n", resetLink),
				Locale:   state.DefaultLocale,
				Template: "master_user_invite",
			}
			payloadBytes, err := json.Marshal(emailReq)
			if err != nil {
				return fmt.Errorf("provisioning: falha ao serializar tarefa de convite: %w", err)
			}
			if err := s.deps.TaskEnqueuer.Enqueue(ctx, tasks.Task{
				Name:           TaskNameSendEmail,
				IdempotencyKey: inviteIdemKey,
				Payload:        payloadBytes,
			}); err != nil {
				return fmt.Errorf("provisioning: falha ao enfileirar e-mail de convite: %w", err)
			}
		}
	}

	nowTS := pgtype.Timestamptz{Time: s.deps.Now().UTC(), Valid: true}
	if err := sqlc.New(s.deps.ProvisionerPool).MarkProvisioningRequestCompleted(ctx, sqlc.MarkProvisioningRequestCompletedParams{
		IdempotencyKey: key,
		UpdatedAt:      nowTS,
	}); err != nil {
		return fmt.Errorf("provisioning: falha ao promover provisioning_requests para COMPLETED: %w", err)
	}
	return nil
}

// ListTenants retorna a listagem paginada de metadados administrativos dos tenants com auditoria append-only.
func (s *Service) ListTenants(ctx context.Context, op OperatorContext, limit, page int) (ListTenantsResult, error) {
	if s.deps.ProvisionerPool == nil {
		return ListTenantsResult{}, errMissingProvisionerPool
	}
	if limit <= 0 {
		limit = defaultPageLimit
	}
	if limit > maxPageLimit {
		limit = maxPageLimit
	}
	if page <= 0 {
		page = 1
	}
	offset := (page - 1) * limit

	q := sqlc.New(s.deps.ProvisionerPool)
	total, err := q.CountTenants(ctx)
	if err != nil {
		return ListTenantsResult{}, fmt.Errorf("provisioning: falha ao contar tenants: %w", err)
	}

	rows, err := q.ListTenantsAdmin(ctx, sqlc.ListTenantsAdminParams{
		PageLimit:  int64(limit),
		PageOffset: int64(offset),
	})
	if err != nil {
		return ListTenantsResult{}, fmt.Errorf("provisioning: falha ao listar tenants operacionais: %w", err)
	}

	items := make([]TenantAdminSummary, 0, len(rows))
	for _, row := range rows {
		summary, buildErr := s.hydrateTenantSummary(ctx, q, tenantAdminRow{
			ID:                    row.ID,
			Slug:                  row.Slug,
			Status:                row.Status,
			EntityType:            row.EntityType,
			PlanCode:              row.PlanCode,
			PlanLimitsJSON:        row.PlanLimitsJson,
			BillingProvider:       row.BillingProvider,
			BillingSubscriptionID: row.BillingSubscriptionID,
			StorageUsedBytes:      row.StorageUsedBytes,
			CountryCode:           row.CountryCode,
			DefaultLocale:         row.DefaultLocale,
			CurrencyCode:          row.CurrencyCode,
			DataRegion:            row.DataRegion,
			CreatedAt:             row.CreatedAt,
			UnitsCount:            row.UnitsCount,
			UsersCount:            row.UsersCount,
		})
		if buildErr != nil {
			return ListTenantsResult{}, buildErr
		}
		items = append(items, summary)
	}

	if err := s.recordAdminAudit(ctx, q, op, pgtype.UUID{}, "TENANT_LIST", "consulta administrativa de listagem de tenants", map[string]any{
		"limit": limit,
		"page":  page,
		"total": total,
	}); err != nil {
		return ListTenantsResult{}, err
	}

	return ListTenantsResult{
		Items: items,
		Meta: ListTenantsMeta{
			Limit: limit,
			Page:  page,
			Total: int(total),
		},
	}, nil
}

// GetTenant retorna metadados administrativos de um tenant específico com auditoria append-only.
func (s *Service) GetTenant(ctx context.Context, op OperatorContext, tenantID uuid.UUID) (TenantAdminSummary, error) {
	if s.deps.ProvisionerPool == nil {
		return TenantAdminSummary{}, errMissingProvisionerPool
	}
	if tenantID == uuid.Nil {
		return TenantAdminSummary{}, ErrTenantNotFound
	}

	q := sqlc.New(s.deps.ProvisionerPool)
	tenantUUID := toPGUUID(tenantID)
	row, err := q.GetTenantAdmin(ctx, tenantUUID)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return TenantAdminSummary{}, ErrTenantNotFound
		}
		return TenantAdminSummary{}, fmt.Errorf("provisioning: falha ao consultar metadados do tenant: %w", err)
	}

	summary, err := s.hydrateTenantSummary(ctx, q, tenantAdminRow{
		ID:                    row.ID,
		Slug:                  row.Slug,
		Status:                row.Status,
		EntityType:            row.EntityType,
		PlanCode:              row.PlanCode,
		PlanLimitsJSON:        row.PlanLimitsJson,
		BillingProvider:       row.BillingProvider,
		BillingSubscriptionID: row.BillingSubscriptionID,
		StorageUsedBytes:      row.StorageUsedBytes,
		CountryCode:           row.CountryCode,
		DefaultLocale:         row.DefaultLocale,
		CurrencyCode:          row.CurrencyCode,
		DataRegion:            row.DataRegion,
		CreatedAt:             row.CreatedAt,
		UnitsCount:            row.UnitsCount,
		UsersCount:            row.UsersCount,
	})
	if err != nil {
		return TenantAdminSummary{}, err
	}

	if err := s.recordAdminAudit(ctx, q, op, tenantUUID, "TENANT_GET", "consulta administrativa de detalhe de tenant", map[string]any{
		"tenant_id": tenantID.String(),
	}); err != nil {
		return TenantAdminSummary{}, err
	}

	return summary, nil
}

type tenantAdminRow struct {
	ID                    pgtype.UUID
	Slug                  string
	Status                string
	EntityType            string
	PlanCode              string
	PlanLimitsJSON        []byte
	BillingProvider       *string
	BillingSubscriptionID *string
	StorageUsedBytes      int64
	CountryCode           string
	DefaultLocale         string
	CurrencyCode          string
	DataRegion            string
	CreatedAt             pgtype.Timestamptz
	UnitsCount            int64
	UsersCount            int64
}

func (s *Service) hydrateTenantSummary(ctx context.Context, q *sqlc.Queries, row tenantAdminRow) (TenantAdminSummary, error) {
	modules, err := q.ListTenantEnabledModules(ctx, row.ID)
	if err != nil {
		return TenantAdminSummary{}, fmt.Errorf("provisioning: falha ao listar módulos do tenant: %w", err)
	}
	legalRows, err := q.ListTenantLegalAcceptances(ctx, row.ID)
	if err != nil {
		return TenantAdminSummary{}, fmt.Errorf("provisioning: falha ao listar aceites legais do tenant: %w", err)
	}

	var planLimits PlanLimits
	if len(row.PlanLimitsJSON) > 0 {
		if unmarshalErr := json.Unmarshal(row.PlanLimitsJSON, &planLimits); unmarshalErr != nil {
			return TenantAdminSummary{}, fmt.Errorf("provisioning: falha ao decodificar plan_limits_json: %w", unmarshalErr)
		}
	}

	acceptances := make([]LegalAcceptanceStatus, 0, len(legalRows))
	for _, acc := range legalRows {
		acceptances = append(acceptances, LegalAcceptanceStatus{
			DocumentType:    acc.DocumentType,
			DocumentVersion: acc.DocumentVersion,
			AcceptedAt:      acc.AcceptedAt.Time.UTC(),
		})
	}

	var billingProvider, billingSubID string
	if row.BillingProvider != nil {
		billingProvider = *row.BillingProvider
	}
	if row.BillingSubscriptionID != nil {
		billingSubID = *row.BillingSubscriptionID
	}

	return TenantAdminSummary{
		TenantID:              uuid.UUID(row.ID.Bytes),
		Slug:                  row.Slug,
		Status:                row.Status,
		EntityType:            row.EntityType,
		PlanCode:              row.PlanCode,
		PlanLimits:            planLimits,
		BillingProvider:       billingProvider,
		BillingSubscriptionID: billingSubID,
		StorageUsedBytes:      row.StorageUsedBytes,
		CountryCode:           row.CountryCode,
		DefaultLocale:         row.DefaultLocale,
		CurrencyCode:          row.CurrencyCode,
		DataRegion:            row.DataRegion,
		EnabledModules:        nonNilStrings(modules),
		UnitsCount:            int(row.UnitsCount),
		UsersCount:            int(row.UsersCount),
		LegalAcceptances:      acceptances,
		CreatedAt:             row.CreatedAt.Time.UTC(),
	}, nil
}

func (s *Service) recordAdminAudit(
	ctx context.Context,
	q *sqlc.Queries,
	op OperatorContext,
	targetTenantID pgtype.UUID,
	actionType string,
	reason string,
	summary map[string]any,
) error {
	auditID, err := uuid.NewV7()
	if err != nil {
		return fmt.Errorf("provisioning: falha ao gerar id de auditoria: %w", err)
	}
	summaryBytes, err := json.Marshal(summary)
	if err != nil {
		return fmt.Errorf("provisioning: falha ao serializar resumo de auditoria: %w", err)
	}
	if err := q.InsertPlatformAdminAuditLog(ctx, sqlc.InsertPlatformAdminAuditLogParams{
		ID:                 toPGUUID(auditID),
		TimestampUtc:       pgtype.Timestamptz{Time: s.deps.Now().UTC(), Valid: true},
		OperatorEmail:      normalizeOperatorEmail(op.Email),
		TargetTenantID:     targetTenantID,
		ActionType:         actionType,
		PayloadSummaryJson: summaryBytes,
		Reason:             reason,
		IpAddress:          nullableString(op.IPAddress),
	}); err != nil {
		return fmt.Errorf("provisioning: falha ao gravar platform_admin_audit_logs (%s): %w", actionType, err)
	}
	return nil
}

// SendEmail executa envio idempotente de e-mail transacional via internal_idempotency_keys (Claim/Lease) e Mailer (ADR-0009).
func (s *Service) SendEmail(ctx context.Context, _ OperatorContext, idempotencyKey string, req SendEmailRequest) (SendEmailResult, error) {
	key := strings.TrimSpace(idempotencyKey)
	if key == "" {
		return SendEmailResult{}, &ValidationError{Field: "Idempotency-Key", Message: "cabeçalho Idempotency-Key é obrigatório"}
	}
	req.To = strings.TrimSpace(req.To)
	req.Subject = strings.TrimSpace(req.Subject)
	if req.To == "" {
		return SendEmailResult{}, &ValidationError{Field: "to", Message: "destinatário é obrigatório"}
	}
	if req.Subject == "" {
		return SendEmailResult{}, &ValidationError{Field: "subject", Message: "assunto é obrigatório"}
	}
	if strings.TrimSpace(req.Body) == "" {
		return SendEmailResult{}, &ValidationError{Field: "body", Message: "corpo do e-mail é obrigatório"}
	}
	if s.deps.ProvisionerPool == nil {
		return SendEmailResult{}, errMissingProvisionerPool
	}
	if s.deps.Mailer == nil {
		return SendEmailResult{}, errMissingMailer
	}

	reqHash, err := hashSendEmailRequest(req)
	if err != nil {
		return SendEmailResult{}, fmt.Errorf("provisioning: falha ao gerar hash de send-email: %w", err)
	}

	// Fase 1: Claim/Lease curto em transação SQL (sem I/O externo dentro da transação!).
	dedupResult, deduplicated, err := s.claimSendEmailLease(ctx, key, reqHash)
	if err != nil {
		return SendEmailResult{}, err
	}
	if deduplicated {
		return dedupResult, nil
	}

	// Fase 2: I/O externo via Mailer fora da transação SQL.
	sendErr := s.deps.Mailer.Send(ctx, mailer.Message{
		To:      req.To,
		Subject: req.Subject,
		Body:    req.Body,
	})

	// Fase 3: Finaliza o registro em internal_idempotency_keys SEM persistir conteúdo/links sensíveis.
	q := sqlc.New(s.deps.ProvisionerPool)
	if sendErr != nil {
		statusCode := int32(http.StatusBadGateway)
		if failErr := q.FailInternalIdempotencyKey(ctx, sqlc.FailInternalIdempotencyKeyParams{
			RouteKey:       routeKeySendEmail,
			IdempotencyKey: key,
			StatusCode:     &statusCode,
		}); failErr != nil {
			s.deps.Logger.Error("falha ao marcar internal_idempotency_keys como FAILED",
				slog.String("idempotency_key", key),
				slog.String("error", failErr.Error()),
			)
		}
		return SendEmailResult{}, fmt.Errorf("provisioning: falha ao enviar e-mail transacional: %w", sendErr)
	}

	res := SendEmailResult{
		Status:         "SENT",
		IdempotencyKey: key,
		Deduplicated:   false,
	}
	// response_body_json armazena exclusivamente metadados seguros (nunca o corpo nem link temporário de senha).
	safeRespBytes, err := json.Marshal(res)
	if err != nil {
		return SendEmailResult{}, fmt.Errorf("provisioning: falha ao serializar resposta segura de send-email: %w", err)
	}
	statusOK := int32(http.StatusOK)
	if err := q.CompleteInternalIdempotencyKey(ctx, sqlc.CompleteInternalIdempotencyKeyParams{
		RouteKey:         routeKeySendEmail,
		IdempotencyKey:   key,
		StatusCode:       &statusOK,
		ResponseBodyJson: safeRespBytes,
		CompletedAt:      pgtype.Timestamptz{Time: s.deps.Now().UTC(), Valid: true},
	}); err != nil {
		return SendEmailResult{}, fmt.Errorf("provisioning: falha ao finalizar internal_idempotency_keys como COMPLETED: %w", err)
	}

	return res, nil
}

func (s *Service) claimSendEmailLease(ctx context.Context, key, reqHash string) (res SendEmailResult, deduplicated bool, retErr error) {
	now := s.deps.Now().UTC()
	nowTS := pgtype.Timestamptz{Time: now, Valid: true}
	lockedUntilTS := pgtype.Timestamptz{Time: now.Add(sendEmailLeaseDuration), Valid: true}
	expiresAtTS := pgtype.Timestamptz{Time: now.Add(sendEmailIdempotencyRetention), Valid: true}

	tx, err := s.deps.ProvisionerPool.Begin(ctx)
	if err != nil {
		return SendEmailResult{}, false, fmt.Errorf("provisioning: falha ao iniciar transação de claim send-email: %w", err)
	}
	defer func() {
		if rbErr := tx.Rollback(ctx); rbErr != nil && !errors.Is(rbErr, pgx.ErrTxClosed) {
			retErr = errors.Join(retErr, fmt.Errorf("provisioning: falha no rollback do claim send-email: %w", rbErr))
		}
	}()

	q := sqlc.New(tx)
	inserted, err := q.ClaimInternalIdempotencyKey(ctx, sqlc.ClaimInternalIdempotencyKeyParams{
		RouteKey:       routeKeySendEmail,
		IdempotencyKey: key,
		RequestHash:    reqHash,
		LockedUntil:    lockedUntilTS,
		CreatedAt:      nowTS,
		ExpiresAt:      expiresAtTS,
	})
	if err != nil {
		return SendEmailResult{}, false, fmt.Errorf("provisioning: falha ao reivindicar internal_idempotency_keys: %w", err)
	}
	if inserted == 1 {
		if err = tx.Commit(ctx); err != nil {
			return SendEmailResult{}, false, fmt.Errorf("provisioning: falha ao confirmar claim send-email: %w", err)
		}
		return SendEmailResult{}, false, nil
	}

	existing, err := q.GetInternalIdempotencyKeyForUpdate(ctx, sqlc.GetInternalIdempotencyKeyForUpdateParams{
		RouteKey:       routeKeySendEmail,
		IdempotencyKey: key,
	})
	if err != nil {
		return SendEmailResult{}, false, fmt.Errorf("provisioning: falha ao consultar internal_idempotency_keys: %w", err)
	}

	if existing.RequestHash != reqHash {
		return SendEmailResult{}, false, ErrIdempotencyKeyConflict
	}

	switch existing.Status {
	case "COMPLETED":
		if err := tx.Commit(ctx); err != nil {
			return SendEmailResult{}, false, fmt.Errorf("provisioning: falha ao confirmar leitura idempotente send-email: %w", err)
		}
		return SendEmailResult{
			Status:         "SENT",
			IdempotencyKey: key,
			Deduplicated:   true,
		}, true, nil
	case "IN_PROGRESS":
		if existing.LockedUntil.Valid && existing.LockedUntil.Time.After(now) {
			return SendEmailResult{}, false, ErrIdempotencyKeyConflict
		}
		// Lease expirado: assume novamente a execução.
		if err := q.ReclaimInternalIdempotencyKey(ctx, sqlc.ReclaimInternalIdempotencyKeyParams{
			RouteKey:       routeKeySendEmail,
			IdempotencyKey: key,
			LockedUntil:    lockedUntilTS,
		}); err != nil {
			return SendEmailResult{}, false, fmt.Errorf("provisioning: falha ao renovar lease expirado de send-email: %w", err)
		}
		if err := tx.Commit(ctx); err != nil {
			return SendEmailResult{}, false, fmt.Errorf("provisioning: falha ao confirmar renovação de lease send-email: %w", err)
		}
		return SendEmailResult{}, false, nil
	default:
		// FAILED: permite nova tentativa com novo lease.
		if err := q.ReclaimInternalIdempotencyKey(ctx, sqlc.ReclaimInternalIdempotencyKeyParams{
			RouteKey:       routeKeySendEmail,
			IdempotencyKey: key,
			LockedUntil:    lockedUntilTS,
		}); err != nil {
			return SendEmailResult{}, false, fmt.Errorf("provisioning: falha ao retomar send-email após FAILED: %w", err)
		}
		if err := tx.Commit(ctx); err != nil {
			return SendEmailResult{}, false, fmt.Errorf("provisioning: falha ao confirmar retomada send-email: %w", err)
		}
		return SendEmailResult{}, false, nil
	}
}

// HandleSendEmailTask adapta tasks.Task para o worker idempotente SendEmail (usado com tasks/inline em APP_ENV=local).
func (s *Service) HandleSendEmailTask(ctx context.Context, task tasks.Task) error {
	var req SendEmailRequest
	if err := json.Unmarshal(task.Payload, &req); err != nil {
		return fmt.Errorf("provisioning: payload inválido na tarefa %q: %w", task.Name, err)
	}
	_, err := s.SendEmail(ctx, OperatorContext{Email: "tasks@odontobit.local"}, task.IdempotencyKey, req)
	return err
}

func (s *Service) resolveEnabledModules(countryCode string, addons []string) []string {
	moduleSet := map[string]struct{}{
		"MOD-CORE": {},
		"MOD-PAC":  {},
		"MOD-AGE":  {},
	}

	for _, mod := range addons {
		if normalized := strings.ToUpper(strings.TrimSpace(mod)); normalized != "" {
			moduleSet[normalized] = struct{}{}
		}
	}

	// Ativação automática e agnóstica do pacote MOD-LOC-<ISO> registrado no localization.Registry (RN-LOC-004, ADR-0008).
	if s.deps.LocalizationRegistry != nil {
		for _, pack := range s.deps.LocalizationRegistry.List() {
			if strings.EqualFold(pack.CountryCode(), countryCode) && strings.TrimSpace(pack.ModuleCode()) != "" {
				moduleSet[pack.ModuleCode()] = struct{}{}
			}
		}
	}

	modules := make([]string, 0, len(moduleSet))
	for mod := range moduleSet {
		modules = append(modules, mod)
	}
	slices.Sort(modules)
	return modules
}

func normalizeAndValidateProvisionRequest(idempotencyKey string, req ProvisionTenantRequest) (string, ProvisionTenantRequest, error) {
	key := strings.TrimSpace(idempotencyKey)
	if key == "" {
		return "", ProvisionTenantRequest{}, &ValidationError{
			Field:   "Idempotency-Key",
			Message: "cabeçalho Idempotency-Key é obrigatório",
		}
	}

	req.Reason = strings.TrimSpace(req.Reason)
	if req.Reason == "" {
		return "", ProvisionTenantRequest{}, &ValidationError{
			Field:   "reason",
			Message: "justificativa reason é obrigatória",
		}
	}

	req.CountryCode = strings.ToUpper(strings.TrimSpace(req.CountryCode))
	if req.CountryCode == "" {
		return "", ProvisionTenantRequest{}, &ValidationError{
			Field:   "country_code",
			Message: "country_code é obrigatório",
		}
	}

	req.DefaultLocale = strings.TrimSpace(req.DefaultLocale)
	if req.DefaultLocale == "" {
		return "", ProvisionTenantRequest{}, &ValidationError{
			Field:   "default_locale",
			Message: "default_locale é obrigatório",
		}
	}

	req.CurrencyCode = strings.ToUpper(strings.TrimSpace(req.CurrencyCode))
	if req.CurrencyCode == "" {
		return "", ProvisionTenantRequest{}, &ValidationError{
			Field:   "currency_code",
			Message: "currency_code é obrigatório",
		}
	}

	req.Timezone = strings.TrimSpace(req.Timezone)
	if req.Timezone == "" {
		req.Timezone = defaultTimezone
	}

	req.PlanCode = strings.ToUpper(strings.TrimSpace(req.PlanCode))
	if req.PlanCode == "" {
		req.PlanCode = defaultPlanCode
	}
	switch req.PlanCode {
	case "INDIVIDUAL", "ESSENCIAL", "CLINICA", "CORPORATIVO":
	default:
		return "", ProvisionTenantRequest{}, &ValidationError{
			Field:   "plan_code",
			Message: "plan_code inválido; utilize INDIVIDUAL, ESSENCIAL, CLINICA ou CORPORATIVO",
		}
	}

	req.DataRegion = strings.TrimSpace(req.DataRegion)
	if req.DataRegion == "" {
		req.DataRegion = defaultDataRegion
	}

	req.EntityType = strings.ToUpper(strings.TrimSpace(req.EntityType))
	if req.EntityType == "" {
		req.EntityType = defaultEntityType
	}
	if req.EntityType != "INDIVIDUAL" && req.EntityType != "ORGANIZATION" {
		return "", ProvisionTenantRequest{}, &ValidationError{
			Field:   "entity_type",
			Message: "entity_type deve ser INDIVIDUAL ou ORGANIZATION",
		}
	}

	req.OnboardingID = strings.TrimSpace(req.OnboardingID)
	if req.OnboardingID == "" {
		req.OnboardingID = key
	}

	req.MasterUser.Email = strings.ToLower(strings.TrimSpace(req.MasterUser.Email))
	if req.MasterUser.Email == "" || !strings.Contains(req.MasterUser.Email, "@") {
		return "", ProvisionTenantRequest{}, &ValidationError{
			Field:   "master_user.email",
			Message: "e-mail válido do usuário master é obrigatório",
		}
	}

	req.MasterUser.FirebaseUID = strings.TrimSpace(req.MasterUser.FirebaseUID)
	req.MasterUser.FullName = strings.TrimSpace(req.MasterUser.FullName)
	if req.MasterUser.FullName == "" {
		localPart, _, _ := strings.Cut(req.MasterUser.Email, "@")
		req.MasterUser.FullName = localPart
	}

	if len(req.AddonModules) > 0 {
		cleanAddons := make([]string, 0, len(req.AddonModules))
		for _, m := range req.AddonModules {
			if norm := strings.ToUpper(strings.TrimSpace(m)); norm != "" {
				cleanAddons = append(cleanAddons, norm)
			}
		}
		slices.Sort(cleanAddons)
		req.AddonModules = slices.Compact(cleanAddons)
	}

	return key, req, nil
}

func defaultPlanLimits(planCode string) PlanLimits {
	intPtr := func(v int) *int { return &v }
	int64Ptr := func(v int64) *int64 { return &v }

	const giB int64 = 1024 * 1024 * 1024
	switch planCode {
	case "INDIVIDUAL":
		return PlanLimits{
			MaxActiveDentists: intPtr(1),
			MaxActiveUsers:    intPtr(2),
			MaxUnits:          intPtr(1),
			MaxStorageBytes:   int64Ptr(30 * giB),
		}
	case "CLINICA":
		return PlanLimits{
			MaxActiveDentists: intPtr(15),
			MaxActiveUsers:    intPtr(40),
			MaxUnits:          intPtr(1),
			MaxStorageBytes:   int64Ptr(100 * giB),
		}
	case "CORPORATIVO":
		return PlanLimits{
			MaxActiveDentists: nil,
			MaxActiveUsers:    nil,
			MaxUnits:          nil,
			MaxStorageBytes:   int64Ptr(250 * giB),
		}
	default: // ESSENCIAL
		return PlanLimits{
			MaxActiveDentists: intPtr(3),
			MaxActiveUsers:    intPtr(10),
			MaxUnits:          intPtr(1),
			MaxStorageBytes:   int64Ptr(50 * giB),
		}
	}
}

func hashProvisionRequest(req ProvisionTenantRequest) (string, error) {
	raw, err := json.Marshal(req)
	if err != nil {
		return "", err
	}
	sum := sha256.Sum256(raw)
	return hex.EncodeToString(sum[:]), nil
}

func hashSendEmailRequest(req SendEmailRequest) (string, error) {
	raw, err := json.Marshal(req)
	if err != nil {
		return "", err
	}
	sum := sha256.Sum256(raw)
	return hex.EncodeToString(sum[:]), nil
}

func buildTenantSlug(req ProvisionTenantRequest, tenantID uuid.UUID) string {
	base := ""
	if req.Clinic != nil {
		base = strings.TrimSpace(req.Clinic.TradeName)
		if base == "" {
			base = strings.TrimSpace(req.Clinic.LegalName)
		}
	}
	if base == "" {
		base, _, _ = strings.Cut(req.MasterUser.Email, "@")
	}

	var b strings.Builder
	lastDash := false
	for _, r := range strings.ToLower(base) {
		switch {
		case (r >= 'a' && r <= 'z') || (r >= '0' && r <= '9'):
			b.WriteRune(r)
			lastDash = false
		case !lastDash && b.Len() > 0:
			b.WriteByte('-')
			lastDash = true
		}
		if b.Len() >= 32 {
			break
		}
	}
	prefix := strings.Trim(b.String(), "-")
	if prefix == "" {
		prefix = "clinic"
	}
	idStr := tenantID.String()
	suffix := idStr[len(idStr)-8:]
	return fmt.Sprintf("%s-%s", prefix, suffix)
}

// ListProvisioningRequests lista solicitações em provisioning_requests para inspeção/fallback operacional humano.
func (s *Service) ListProvisioningRequests(ctx context.Context, op OperatorContext, status string, limit, page int) (ListProvisioningRequestsResult, error) {
	if s.deps.ProvisionerPool == nil {
		return ListProvisioningRequestsResult{}, errMissingProvisionerPool
	}
	if limit <= 0 {
		limit = defaultPageLimit
	}
	if limit > maxPageLimit {
		limit = maxPageLimit
	}
	if page <= 0 {
		page = 1
	}

	var statusFilter *string
	if trimmed := strings.ToUpper(strings.TrimSpace(status)); trimmed != "" {
		switch trimmed {
		case "PENDING", "DB_PROVISIONED", "COMPLETED":
			statusFilter = &trimmed
		default:
			return ListProvisioningRequestsResult{}, &ValidationError{
				Field:   "status",
				Message: "status deve ser PENDING, DB_PROVISIONED ou COMPLETED",
			}
		}
	}

	q := sqlc.New(s.deps.ProvisionerPool)
	rows, err := q.ListProvisioningRequests(ctx, sqlc.ListProvisioningRequestsParams{
		Status:     statusFilter,
		PageLimit:  int64(limit),
		PageOffset: int64((page - 1) * limit),
	})
	if err != nil {
		return ListProvisioningRequestsResult{}, fmt.Errorf("provisioning: falha ao listar provisioning_requests: %w", err)
	}

	items := make([]ProvisioningRequestSummary, 0, len(rows))
	for _, row := range rows {
		var tidPtr *uuid.UUID
		if row.TenantID.Valid {
			u := uuid.UUID(row.TenantID.Bytes)
			tidPtr = &u
		}
		items = append(items, ProvisioningRequestSummary{
			IdempotencyKey: row.IdempotencyKey,
			OnboardingID:   row.OnboardingID,
			TenantID:       tidPtr,
			Status:         row.Status,
			CreatedAt:      row.CreatedAt.Time.UTC(),
			UpdatedAt:      row.UpdatedAt.Time.UTC(),
		})
	}

	if err := s.recordAdminAudit(ctx, q, op, pgtype.UUID{}, "PROVISIONING_REQUESTS_LIST", "consulta administrativa de provisioning_requests", map[string]any{
		"status": status,
		"limit":  limit,
		"page":   page,
	}); err != nil {
		return ListProvisioningRequestsResult{}, err
	}

	return ListProvisioningRequestsResult{Items: items}, nil
}

// ReconcileProvisioningRequest executa fallback humano auditado para destravar uma solicitação em DB_PROVISIONED.
func (s *Service) ReconcileProvisioningRequest(ctx context.Context, op OperatorContext, idempotencyKey, reason string) (ProvisionTenantResult, error) {
	if s.deps.ProvisionerPool == nil {
		return ProvisionTenantResult{}, errMissingProvisionerPool
	}
	if s.deps.IDPClient == nil {
		return ProvisionTenantResult{}, errMissingIDPClient
	}
	key := strings.TrimSpace(idempotencyKey)
	if key == "" {
		return ProvisionTenantResult{}, &ValidationError{Field: "idempotencyKey", Message: "chave de idempotência obrigatória"}
	}
	trimmedReason := strings.TrimSpace(reason)
	if trimmedReason == "" {
		return ProvisionTenantResult{}, &ValidationError{Field: "reason", Message: "justificativa reason é obrigatória"}
	}

	q := sqlc.New(s.deps.ProvisionerPool)
	existing, err := q.GetProvisioningRequestByKey(ctx, key)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return ProvisionTenantResult{}, ErrProvisioningRequestNotFound
		}
		return ProvisionTenantResult{}, fmt.Errorf("provisioning: falha ao consultar provisioning_requests: %w", err)
	}

	var state provisioningStatePayload
	if len(existing.PayloadJson) > 0 {
		if unmarshalErr := json.Unmarshal(existing.PayloadJson, &state); unmarshalErr != nil {
			return ProvisionTenantResult{}, fmt.Errorf("provisioning: payload corrompido em provisioning_requests: %w", unmarshalErr)
		}
	}

	switch existing.Status {
	case "COMPLETED":
		// Já concluído; retorna estado consolidado de forma idempotente.
	case "DB_PROVISIONED":
		if err := s.finalizeProvisioning(ctx, key, state); err != nil {
			return ProvisionTenantResult{}, err
		}
	default:
		return ProvisionTenantResult{}, &ValidationError{
			Field:   "status",
			Message: "solicitação ainda em PENDING sem commit SQL; reenvie POST /internal/v1/tenants/provision com a mesma chave",
		}
	}

	if err := s.recordAdminAudit(ctx, q, op, toPGUUID(state.TenantID), "PROVISIONING_RECONCILE", trimmedReason, map[string]any{
		"idempotency_key": key,
		"previous_status": existing.Status,
	}); err != nil {
		return ProvisionTenantResult{}, err
	}

	return ProvisionTenantResult{
		TenantID:       state.TenantID,
		UnitID:         state.UnitID,
		MasterUserID:   state.MasterUserID,
		EnabledModules: nonNilStrings(state.EnabledModules),
		Created:        false,
	}, nil
}

// UpdateTenantStatus executa fallback humano auditado para transicionar o status operacional de um tenant.
func (s *Service) UpdateTenantStatus(ctx context.Context, op OperatorContext, tenantID uuid.UUID, req UpdateTenantStatusRequest) (TenantAdminSummary, error) {
	if s.deps.ProvisionerPool == nil {
		return TenantAdminSummary{}, errMissingProvisionerPool
	}
	if tenantID == uuid.Nil {
		return TenantAdminSummary{}, ErrTenantNotFound
	}
	status := strings.ToUpper(strings.TrimSpace(req.Status))
	switch status {
	case "PENDING_PAYMENT", "ACTIVE", "GRACE_PERIOD", "READ_ONLY", "SUSPENDED":
	default:
		return TenantAdminSummary{}, &ValidationError{
			Field:   "status",
			Message: "status deve ser PENDING_PAYMENT, ACTIVE, GRACE_PERIOD, READ_ONLY ou SUSPENDED",
		}
	}
	reason := strings.TrimSpace(req.Reason)
	if reason == "" {
		return TenantAdminSummary{}, &ValidationError{
			Field:   "reason",
			Message: "justificativa reason é obrigatória",
		}
	}

	tx, err := s.deps.ProvisionerPool.Begin(ctx)
	if err != nil {
		return TenantAdminSummary{}, fmt.Errorf("provisioning: falha ao iniciar transação de status: %w", err)
	}
	defer func() {
		if rbErr := tx.Rollback(ctx); rbErr != nil && !errors.Is(rbErr, pgx.ErrTxClosed) {
			s.deps.Logger.Error("falha no rollback de UpdateTenantStatus", slog.String("error", rbErr.Error()))
		}
	}()

	q := sqlc.New(tx)
	tenantUUID := toPGUUID(tenantID)
	before, err := q.GetTenantAdmin(ctx, tenantUUID)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return TenantAdminSummary{}, ErrTenantNotFound
		}
		return TenantAdminSummary{}, fmt.Errorf("provisioning: falha ao carregar tenant: %w", err)
	}

	nowTS := pgtype.Timestamptz{Time: s.deps.Now().UTC(), Valid: true}
	affected, err := q.UpdateTenantStatusAdmin(ctx, sqlc.UpdateTenantStatusAdminParams{
		ID:        tenantUUID,
		Status:    status,
		UpdatedAt: nowTS,
	})
	if err != nil {
		return TenantAdminSummary{}, fmt.Errorf("provisioning: falha ao atualizar status do tenant: %w", err)
	}
	if affected == 0 {
		return TenantAdminSummary{}, ErrTenantNotFound
	}

	if auditErr := s.recordAdminAudit(ctx, q, op, tenantUUID, "TENANT_STATUS_FALLBACK", reason, map[string]any{
		"tenant_id":       tenantID.String(),
		"previous_status": before.Status,
		"new_status":      status,
	}); auditErr != nil {
		return TenantAdminSummary{}, auditErr
	}

	updatedRow, err := q.GetTenantAdmin(ctx, tenantUUID)
	if err != nil {
		return TenantAdminSummary{}, fmt.Errorf("provisioning: falha ao recarregar tenant atualizado: %w", err)
	}
	summary, err := s.hydrateTenantSummary(ctx, q, tenantAdminRow{
		ID:                    updatedRow.ID,
		Slug:                  updatedRow.Slug,
		Status:                updatedRow.Status,
		EntityType:            updatedRow.EntityType,
		PlanCode:              updatedRow.PlanCode,
		PlanLimitsJSON:        updatedRow.PlanLimitsJson,
		BillingProvider:       updatedRow.BillingProvider,
		BillingSubscriptionID: updatedRow.BillingSubscriptionID,
		StorageUsedBytes:      updatedRow.StorageUsedBytes,
		CountryCode:           updatedRow.CountryCode,
		DefaultLocale:         updatedRow.DefaultLocale,
		CurrencyCode:          updatedRow.CurrencyCode,
		DataRegion:            updatedRow.DataRegion,
		CreatedAt:             updatedRow.CreatedAt,
		UnitsCount:            updatedRow.UnitsCount,
		UsersCount:            updatedRow.UsersCount,
	})
	if err != nil {
		return TenantAdminSummary{}, err
	}

	if err := tx.Commit(ctx); err != nil {
		return TenantAdminSummary{}, fmt.Errorf("provisioning: falha ao confirmar atualização de status: %w", err)
	}
	return summary, nil
}

func (s *Service) ensureNoCrossTenantIdentityCollision(ctx context.Context, firebaseUID, email string, allowedTenantID uuid.UUID) error {
	rows, err := sqlc.New(s.deps.ProvisionerPool).FindUserTenantByFirebaseUIDOrEmail(ctx, sqlc.FindUserTenantByFirebaseUIDOrEmailParams{
		FirebaseUid: strings.TrimSpace(firebaseUID),
		Lower:       strings.ToLower(strings.TrimSpace(email)),
	})
	if err != nil {
		return fmt.Errorf("provisioning: falha ao verificar colisão cross-tenant de identidade: %w", err)
	}
	for _, row := range rows {
		existingTID := uuid.UUID(row.TenantID.Bytes)
		if existingTID != allowedTenantID {
			return ErrEmailAlreadyInUseOtherTenant
		}
	}
	return nil
}

func (s *Service) isInternalIdempotencyCompleted(ctx context.Context, routeKey, idempotencyKey string) (bool, error) {
	var status string
	err := s.deps.ProvisionerPool.QueryRow(ctx, `
		SELECT status
		FROM internal_idempotency_keys
		WHERE route_key = $1 AND idempotency_key = $2
	`, routeKey, idempotencyKey).Scan(&status)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return false, nil
		}
		return false, err
	}
	return status == "COMPLETED", nil
}

func (s *Service) generateInviteActivationLink(ctx context.Context, email string) (string, error) {
	baseURL := strings.TrimRight(strings.TrimSpace(s.deps.ManagerBaseURL), "/")
	if baseURL != "" {
		continueURL := baseURL + "/auth/activate-invite"
		if ext, ok := s.deps.IDPClient.(idp.ActionLinkAdminClient); ok {
			rawLink, err := ext.GeneratePasswordResetLinkWithURL(ctx, email, continueURL)
			if err != nil {
				return "", err
			}
			return rewriteLinkToManagerAction(rawLink, continueURL), nil
		}
	}
	rawLink, err := s.deps.IDPClient.GeneratePasswordResetLink(ctx, email)
	if err != nil {
		return "", err
	}
	if baseURL != "" {
		return rewriteLinkToManagerAction(rawLink, baseURL+"/auth/activate-invite"), nil
	}
	return rawLink, nil
}

func rewriteLinkToManagerAction(rawLink, managerActionURL string) string {
	parsed, err := url.Parse(strings.TrimSpace(rawLink))
	if err != nil {
		return rawLink
	}
	oobCode := strings.TrimSpace(parsed.Query().Get("oobCode"))
	if oobCode == "" {
		return rawLink
	}
	return managerActionURL + "?oobCode=" + url.QueryEscape(oobCode)
}

func formatProfessionalLicense(authority, region, number string) string {
	head := authority
	if region != "" {
		if head != "" {
			head += "-" + region
		} else {
			head = region
		}
	}
	if number == "" {
		return head
	}
	if head == "" {
		return number
	}
	return head + " " + number
}

func normalizeDocumentDigits(raw string) string {
	var b strings.Builder
	for _, r := range raw {
		if unicode.IsLetter(r) || unicode.IsDigit(r) {
			b.WriteRune(unicode.ToUpper(r))
		}
	}
	return b.String()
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

func toPGUUID(id uuid.UUID) pgtype.UUID {
	return pgtype.UUID{Bytes: id, Valid: true}
}

func nonNilStrings(in []string) []string {
	if in == nil {
		return []string{}
	}
	return in
}
