package auth

import (
	"context"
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

	platformauth "github.com/raffsalvetti/odontobit/services/api/internal/platform/auth"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/db"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/db/sqlc"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/idp"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
)

// ServiceDeps agrupa as dependências de infraestrutura do módulo de autenticação, sessões e aceites legais.
type ServiceDeps struct {
	AppPool              *pgxpool.Pool
	ProvisionerPool      *pgxpool.Pool
	IDPClient            idp.AuthClient
	LocalizationRegistry *localization.Registry
	LegalDocuments       platformauth.LegalDocumentsConfig
	SessionTTL           time.Duration
	Logger               *slog.Logger
	NowFn                func() time.Time
}

// Service implementa os casos de uso de autenticação, sessões, aceites legais e auditoria interna de falhas de login.
type Service struct {
	deps ServiceDeps
}

var (
	_ platformauth.AuthService              = (*Service)(nil)
	_ platformauth.UserPreferencesService   = (*Service)(nil)
	_ platformauth.LegalService             = (*Service)(nil)
	_ platformauth.InternalAuthAuditService = (*Service)(nil)
)

// NewService constrói o serviço de domínio de autenticação e conformidade do MOD-CORE.
func NewService(deps ServiceDeps) *Service {
	if deps.Logger == nil {
		deps.Logger = slog.Default()
	}
	if deps.NowFn == nil {
		deps.NowFn = time.Now
	}
	if deps.SessionTTL <= 0 {
		deps.SessionTTL = 24 * time.Hour
	}
	if deps.LocalizationRegistry == nil {
		deps.LocalizationRegistry = localization.NewRegistry()
	}
	return &Service{deps: deps}
}

// CreateSession realiza o bootstrap da sessão autenticada (promovendo INVITED -> ACTIVE no 1º acesso).
func (s *Service) CreateSession(ctx context.Context, claims platformauth.Claims, meta platformauth.RequestMeta, requestedUnitID *uuid.UUID) (platformauth.SessionBootstrap, error) {
	if s == nil || s.deps.AppPool == nil {
		return platformauth.SessionBootstrap{}, db.ErrNilPool
	}
	if claims.TenantID == uuid.Nil || claims.UserID == uuid.Nil || strings.TrimSpace(claims.FirebaseUID) == "" {
		return platformauth.SessionBootstrap{}, platformauth.ErrAuthTokenInvalid
	}

	now := s.deps.NowFn().UTC()
	var access platformauth.AccessContext

	err := db.WithTenantTx(ctx, s.deps.AppPool, claims.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
		row, err := loadTenantUserRow(txCtx, tx, claims.TenantID, claims.UserID, claims.FirebaseUID, true)
		if err != nil {
			return err
		}

		if row.TenantStatus == platformauth.TenantStatusPendingPayment || row.TenantStatus == platformauth.TenantStatusSuspended {
			return platformauth.ErrTenantSuspended
		}
		if row.UserStatus != platformauth.UserStatusActive && row.UserStatus != platformauth.UserStatusInvited {
			return platformauth.ErrPermissionDenied
		}
		if !claims.EmailVerified {
			return platformauth.ErrEmailNotVerified
		}

		targetUnitID := row.DefaultUnitID
		if requestedUnitID != nil && *requestedUnitID != uuid.Nil {
			targetUnitID = *requestedUnitID
		}

		unitRow, err := resolveUnitContext(
			txCtx, tx,
			claims.TenantID, row.UserID, targetUnitID,
			row.CountryCode, row.DefaultLocale, row.CurrencyCode,
		)
		if err != nil {
			return err
		}

		if row.UserStatus == platformauth.UserStatusInvited {
			if _, updErr := tx.Exec(txCtx, `
				UPDATE users
				SET status = 'ACTIVE',
					activated_at = COALESCE(activated_at, $1),
					password_changed_at = COALESCE(password_changed_at, $1)
				WHERE tenant_id = $2 AND id = $3 AND status = 'INVITED'
			`, now, claims.TenantID, row.UserID); updErr != nil {
				return fmt.Errorf("auth: falha ao ativar usuário convidado: %w", updErr)
			}

			row.UserStatus = platformauth.UserStatusActive
			row.PasswordChangedAt = &now

			afterState, marshalErr := json.Marshal(map[string]string{
				"status": platformauth.UserStatusActive,
			})
			if marshalErr != nil {
				return fmt.Errorf("auth: falha ao serializar auditoria de ativação: %w", marshalErr)
			}
			if auditErr := insertAuditLog(txCtx, tx, auditLogParams{
				TenantID:       claims.TenantID,
				UnitID:         &unitRow.UnitID,
				TimestampUTC:   now,
				ActorUserID:    &row.UserID,
				ActorName:      row.FullName,
				ActorRole:      row.RoleCode,
				ActionType:     "USER_ACTIVATED",
				EntityType:     "user",
				EntityID:       &row.UserID,
				AfterStateJSON: afterState,
				IPAddress:      meta.IPAddress,
				UserAgent:      meta.UserAgent,
			}); auditErr != nil {
				return auditErr
			}
		}

		sessionID, err := uuid.NewV7()
		if err != nil {
			return fmt.Errorf("auth: falha ao gerar id de sessão: %w", err)
		}
		expiresAt := now.Add(s.deps.SessionTTL)

		if _, execErr := tx.Exec(txCtx, `
			INSERT INTO user_sessions (
				tenant_id, id, user_id, unit_id, ip_address, user_agent,
				created_at, last_seen_at, expires_at
			) VALUES ($1, $2, $3, $4, $5, $6, $7, $7, $8)
		`, claims.TenantID, sessionID, row.UserID, unitRow.UnitID, nullableString(meta.IPAddress), nullableString(meta.UserAgent), now, expiresAt); execErr != nil {
			return fmt.Errorf("auth: falha ao criar user_sessions: %w", execErr)
		}

		if auditErr := insertAuditLog(txCtx, tx, auditLogParams{
			TenantID:     claims.TenantID,
			UnitID:       &unitRow.UnitID,
			TimestampUTC: now,
			ActorUserID:  &row.UserID,
			ActorName:    row.FullName,
			ActorRole:    row.RoleCode,
			ActionType:   "LOGIN",
			EntityType:   "user_session",
			EntityID:     &sessionID,
			IPAddress:    meta.IPAddress,
			UserAgent:    meta.UserAgent,
		}); auditErr != nil {
			return auditErr
		}

		history, err := loadLegalAcceptances(txCtx, tx, claims.TenantID)
		if err != nil {
			return err
		}
		modules, err := loadEnabledModules(txCtx, tx, claims.TenantID, now)
		if err != nil {
			return err
		}
		perms, err := loadRolePermissions(txCtx, tx, claims.TenantID, row.RoleID, modules)
		if err != nil {
			return err
		}

		access = platformauth.AccessContext{
			TenantID:                claims.TenantID,
			TenantStatus:            row.TenantStatus,
			UserID:                  row.UserID,
			FirebaseUID:             row.FirebaseUID,
			UserStatus:              row.UserStatus,
			UserFullName:            row.FullName,
			UserDisplayName:         row.DisplayName,
			UserEmail:               row.Email,
			UserPreferredLocale:     row.PreferredLocale,
			IsDentist:               row.IsDentist,
			RoleID:                  row.RoleID,
			RoleCode:                row.RoleCode,
			RoleName:                row.RoleName,
			DataScope:               row.DataScope,
			CanViewClinicalData:     row.CanViewClinicalData,
			SessionID:               sessionID,
			SessionValid:            true,
			UnitID:                  unitRow.UnitID,
			UnitName:                unitRow.UnitName,
			ClinicName:              unitRow.ClinicName,
			InactivityTimeoutMin:    unitRow.InactivityTimeoutMin,
			CountryCode:             unitRow.CountryCode,
			Locale:                  unitRow.Locale,
			CurrencyCode:            unitRow.CurrencyCode,
			Timezone:                unitRow.Timezone,
			PlanLimits:              row.PlanLimits,
			PasswordPolicy:          row.PasswordPolicy,
			PasswordExpired:         isPasswordExpired(now, row.PasswordChangedAt, row.PasswordExpirationDays),
			PendingLegalAcceptances: computePendingLegalDocuments(s.deps.LegalDocuments.CurrentDocuments(), history),
			EnabledModules:          modules,
			Permissions:             perms,
			RequestMeta:             meta,
		}
		return nil
	})
	if err != nil {
		return platformauth.SessionBootstrap{}, err
	}

	return s.buildSessionBootstrap(access), nil
}

// GetMe monta o payload de bootstrap atualizado a partir do AccessContext validado.
func (s *Service) GetMe(_ context.Context, access platformauth.AccessContext) (platformauth.SessionBootstrap, error) {
	return s.buildSessionBootstrap(access), nil
}

// LogoutCurrentSession revoga exclusivamente a sessão corrente em user_sessions e audita LOGOUT.
func (s *Service) LogoutCurrentSession(ctx context.Context, access platformauth.AccessContext) error {
	if s == nil || s.deps.AppPool == nil {
		return db.ErrNilPool
	}
	if access.TenantID == uuid.Nil || access.UserID == uuid.Nil || access.SessionID == uuid.Nil {
		return platformauth.ErrSessionRevoked
	}

	now := s.deps.NowFn().UTC()
	return db.WithTenantTx(ctx, s.deps.AppPool, access.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
		tag, err := tx.Exec(txCtx, `
			UPDATE user_sessions
			SET revoked_at = $1,
				revoked_by_user_id = $2
			WHERE tenant_id = $3 AND id = $4 AND user_id = $2 AND revoked_at IS NULL
		`, now, access.UserID, access.TenantID, access.SessionID)
		if err != nil {
			return fmt.Errorf("auth: falha ao revogar sessão corrente: %w", err)
		}
		if tag.RowsAffected() == 0 {
			return platformauth.ErrSessionRevoked
		}

		unitID := access.UnitID
		sessionID := access.SessionID
		return insertAuditLog(txCtx, tx, auditLogParams{
			TenantID:     access.TenantID,
			UnitID:       &unitID,
			TimestampUTC: now,
			ActorUserID:  &access.UserID,
			ActorName:    access.UserFullName,
			ActorRole:    access.RoleCode,
			ActionType:   "LOGOUT",
			EntityType:   "user_session",
			EntityID:     &sessionID,
			IPAddress:    access.RequestMeta.IPAddress,
			UserAgent:    access.RequestMeta.UserAgent,
		})
	})
}

const recentReauthMaxAge = 15 * time.Minute

// UpdatePassword valida força da senha (e reautenticação recente quando aplicável), atualiza PostgreSQL + IdP de forma consistente,
// renova password_changed_at, revoga demais sessões e audita.
func (s *Service) UpdatePassword(ctx context.Context, access platformauth.AccessContext, newPassword string) error {
	if s == nil || s.deps.AppPool == nil {
		return db.ErrNilPool
	}
	if err := ValidatePasswordPolicy(newPassword, access.PasswordPolicy); err != nil {
		return err
	}
	if s.deps.IDPClient == nil {
		return errors.New("auth: cliente IdP não inicializado")
	}

	now := s.deps.NowFn().UTC()
	if !access.PasswordExpired && !access.AuthTime.IsZero() && now.Sub(access.AuthTime) > recentReauthMaxAge {
		return &platformauth.ValidationError{
			Field:   "auth_time",
			Message: "reautenticação recente obrigatória para alteração voluntária de senha",
		}
	}

	return db.WithTenantTx(ctx, s.deps.AppPool, access.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
		if _, err := tx.Exec(txCtx, `
			UPDATE users
			SET password_changed_at = $1
			WHERE tenant_id = $2 AND id = $3
		`, now, access.TenantID, access.UserID); err != nil {
			return fmt.Errorf("auth: falha ao atualizar password_changed_at: %w", err)
		}

		tag, err := tx.Exec(txCtx, `
			UPDATE user_sessions
			SET revoked_at = $1,
				revoked_by_user_id = $2
			WHERE tenant_id = $3 AND user_id = $2 AND id <> $4 AND revoked_at IS NULL
		`, now, access.UserID, access.TenantID, access.SessionID)
		if err != nil {
			return fmt.Errorf("auth: falha ao revogar demais sessões do usuário: %w", err)
		}

		afterState, marshalErr := json.Marshal(map[string]any{
			"password_changed":       true,
			"revoked_other_sessions": tag.RowsAffected(),
		})
		if marshalErr != nil {
			return fmt.Errorf("auth: falha ao serializar auditoria PASSWORD_CHANGED: %w", marshalErr)
		}

		unitID := access.UnitID
		userID := access.UserID
		if auditErr := insertAuditLog(txCtx, tx, auditLogParams{
			TenantID:       access.TenantID,
			UnitID:         &unitID,
			TimestampUTC:   now,
			ActorUserID:    &userID,
			ActorName:      access.UserFullName,
			ActorRole:      access.RoleCode,
			ActionType:     "PASSWORD_CHANGED",
			EntityType:     "user",
			EntityID:       &userID,
			AfterStateJSON: afterState,
			IPAddress:      access.RequestMeta.IPAddress,
			UserAgent:      access.RequestMeta.UserAgent,
		}); auditErr != nil {
			return auditErr
		}

		if idpErr := s.deps.IDPClient.UpdatePassword(txCtx, access.FirebaseUID, newPassword); idpErr != nil {
			return fmt.Errorf("auth: falha ao atualizar senha no Identity Platform: %w", idpErr)
		}
		if revErr := s.deps.IDPClient.RevokeRefreshTokens(txCtx, access.FirebaseUID); revErr != nil {
			return fmt.Errorf("auth: falha ao revogar refresh tokens no Identity Platform: %w", revErr)
		}
		return nil
	})
}

// GetLegalAcceptances lista documentos vigentes, pendências atuais e histórico append-only do tenant.
func (s *Service) GetLegalAcceptances(ctx context.Context, access platformauth.AccessContext) (platformauth.LegalAcceptancesView, error) {
	if s == nil || s.deps.AppPool == nil {
		return platformauth.LegalAcceptancesView{}, db.ErrNilPool
	}

	var history []platformauth.LegalAcceptanceRecord
	err := db.WithTenantTx(ctx, s.deps.AppPool, access.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
		loaded, loadErr := loadLegalAcceptances(txCtx, tx, access.TenantID)
		if loadErr != nil {
			return loadErr
		}
		history = loaded
		return nil
	})
	if err != nil {
		return platformauth.LegalAcceptancesView{}, err
	}

	currentDocs := s.deps.LegalDocuments.CurrentDocuments()
	pendingDocs := computePendingLegalDocuments(currentDocs, history)

	return platformauth.LegalAcceptancesView{
		CurrentDocuments: currentDocs,
		PendingDocuments: pendingDocs,
		History:          history,
	}, nil
}

// RecordLegalAcceptances valida versões/hashes vigentes e grava aceites append-only do Administrador.
func (s *Service) RecordLegalAcceptances(ctx context.Context, access platformauth.AccessContext, docs []platformauth.AcceptLegalDocumentInput) (platformauth.RecordLegalAcceptancesResult, error) {
	if s == nil || s.deps.AppPool == nil {
		return platformauth.RecordLegalAcceptancesResult{}, db.ErrNilPool
	}
	if len(docs) == 0 {
		return platformauth.RecordLegalAcceptancesResult{}, &platformauth.ValidationError{
			Field:   "documents",
			Message: "ao menos um documento legal deve ser informado",
		}
	}

	currentDocs := s.deps.LegalDocuments.CurrentDocuments()
	currentByType := make(map[string]platformauth.LegalDocumentSpec, len(currentDocs))
	for _, spec := range currentDocs {
		currentByType[spec.DocumentType] = spec
	}

	normalizedDocs := make([]platformauth.AcceptLegalDocumentInput, 0, len(docs))
	seen := make(map[string]struct{}, len(docs))
	for _, doc := range docs {
		docType := strings.ToUpper(strings.TrimSpace(doc.DocumentType))
		docVersion := strings.TrimSpace(doc.DocumentVersion)
		docSHA := strings.ToLower(strings.TrimSpace(doc.DocumentSHA256))

		spec, exists := currentByType[docType]
		if !exists {
			return platformauth.RecordLegalAcceptancesResult{}, &platformauth.ValidationError{
				Field:   "documents.document_type",
				Message: "tipo de documento legal não suportado",
			}
		}
		if _, duplicated := seen[docType]; duplicated {
			return platformauth.RecordLegalAcceptancesResult{}, &platformauth.ValidationError{
				Field:   "documents.document_type",
				Message: "documento legal duplicado na solicitação",
			}
		}
		if docVersion != spec.DocumentVersion || docSHA != spec.DocumentSHA256 {
			return platformauth.RecordLegalAcceptancesResult{}, &platformauth.ValidationError{
				Field:   "documents",
				Message: "versão ou hash SHA-256 divergente do documento legal vigente",
			}
		}
		seen[docType] = struct{}{}
		normalizedDocs = append(normalizedDocs, platformauth.AcceptLegalDocumentInput{
			DocumentType:    docType,
			DocumentVersion: docVersion,
			DocumentSHA256:  docSHA,
		})
	}

	now := s.deps.NowFn().UTC()
	accepted := make([]platformauth.LegalAcceptanceRecord, 0, len(normalizedDocs))
	var pending []platformauth.LegalDocumentSpec

	err := db.WithTenantTx(ctx, s.deps.AppPool, access.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
		for _, doc := range normalizedDocs {
			recID, idErr := uuid.NewV7()
			if idErr != nil {
				return fmt.Errorf("auth: falha ao gerar id de aceite legal: %w", idErr)
			}

			if _, execErr := tx.Exec(txCtx, `
				INSERT INTO tenant_legal_acceptances (
					tenant_id, id, document_type, document_version, document_sha256,
					accepted_by_user_id, accepted_at, ip_address, user_agent
				) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
			`,
				access.TenantID,
				recID,
				doc.DocumentType,
				doc.DocumentVersion,
				doc.DocumentSHA256,
				access.UserID,
				now,
				nullableString(access.RequestMeta.IPAddress),
				nullableString(access.RequestMeta.UserAgent),
			); execErr != nil {
				return fmt.Errorf("auth: falha ao gravar aceite legal %s: %w", doc.DocumentType, execErr)
			}

			accepted = append(accepted, platformauth.LegalAcceptanceRecord{
				ID:               recID,
				DocumentType:     doc.DocumentType,
				DocumentVersion:  doc.DocumentVersion,
				DocumentSHA256:   doc.DocumentSHA256,
				AcceptedByUserID: access.UserID,
				AcceptedAt:       now,
				IPAddress:        access.RequestMeta.IPAddress,
				UserAgent:        access.RequestMeta.UserAgent,
			})
		}

		afterState, marshalErr := json.Marshal(map[string]any{
			"documents": normalizedDocs,
		})
		if marshalErr != nil {
			return fmt.Errorf("auth: falha ao serializar auditoria LEGAL_ACCEPTED: %w", marshalErr)
		}

		unitID := access.UnitID
		entityID := accepted[0].ID
		if auditErr := insertAuditLog(txCtx, tx, auditLogParams{
			TenantID:       access.TenantID,
			UnitID:         &unitID,
			TimestampUTC:   now,
			ActorUserID:    &access.UserID,
			ActorName:      access.UserFullName,
			ActorRole:      access.RoleCode,
			ActionType:     "LEGAL_ACCEPTED",
			EntityType:     "tenant_legal_acceptance",
			EntityID:       &entityID,
			AfterStateJSON: afterState,
			IPAddress:      access.RequestMeta.IPAddress,
			UserAgent:      access.RequestMeta.UserAgent,
		}); auditErr != nil {
			return auditErr
		}

		history, loadErr := loadLegalAcceptances(txCtx, tx, access.TenantID)
		if loadErr != nil {
			return loadErr
		}
		pending = computePendingLegalDocuments(currentDocs, history)
		return nil
	})
	if err != nil {
		return platformauth.RecordLegalAcceptancesResult{}, err
	}

	return platformauth.RecordLegalAcceptancesResult{
		Accepted:         accepted,
		PendingDocuments: pending,
	}, nil
}

// RecordAuthEvent persiste eventos LOGIN_FAILED/BRUTE_FORCE_LOCKOUT para e-mails cadastrados via pool odontobit_provisioner.
func (s *Service) RecordAuthEvent(ctx context.Context, input platformauth.InternalAuthEventInput) error {
	if s == nil || s.deps.ProvisionerPool == nil || s.deps.AppPool == nil {
		return db.ErrNilPool
	}

	email := strings.ToLower(strings.TrimSpace(input.Email))
	if email == "" {
		return nil
	}

	var (
		tenantID      uuid.UUID
		userID        uuid.UUID
		defaultUnitID uuid.UUID
		fullName      string
		roleCode      string
	)
	err := s.deps.ProvisionerPool.QueryRow(ctx, `
		SELECT u.tenant_id, u.id, u.default_unit_id, u.full_name, r.code
		FROM users u
		JOIN roles r ON r.tenant_id = u.tenant_id AND r.id = u.role_id
		WHERE lower(u.email) = $1
		LIMIT 1
	`, email).Scan(&tenantID, &userID, &defaultUnitID, &fullName, &roleCode)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			// Anti-enumeração: nunca grava nem vaza existência de e-mail não cadastrado.
			return nil
		}
		return fmt.Errorf("auth: falha ao localizar conta para auditoria de autenticação: %w", err)
	}

	occurredAt := s.deps.NowFn().UTC()
	if rawTS := strings.TrimSpace(input.OccurredAt); rawTS != "" {
		if parsed, parseErr := time.Parse(time.RFC3339, rawTS); parseErr == nil {
			occurredAt = parsed.UTC()
		}
	}

	actionType := strings.ToUpper(strings.TrimSpace(input.EventType))
	afterState, marshalErr := json.Marshal(map[string]string{
		"event_type": actionType,
		"reason":     strings.TrimSpace(input.Reason),
	})
	if marshalErr != nil {
		return fmt.Errorf("auth: falha ao serializar auditoria %s: %w", actionType, marshalErr)
	}

	return db.WithTenantTx(ctx, s.deps.AppPool, tenantID, func(txCtx context.Context, tx pgx.Tx) error {
		return insertAuditLog(txCtx, tx, auditLogParams{
			TenantID:       tenantID,
			UnitID:         &defaultUnitID,
			TimestampUTC:   occurredAt,
			ActorUserID:    &userID,
			ActorName:      fullName,
			ActorRole:      roleCode,
			ActionType:     actionType,
			EntityType:     "user",
			EntityID:       &userID,
			AfterStateJSON: afterState,
			IPAddress:      input.IPAddress,
			UserAgent:      input.UserAgent,
		})
	})
}

func (s *Service) buildSessionBootstrap(access platformauth.AccessContext) platformauth.SessionBootstrap {
	effectiveUILocale := access.Locale
	if access.UserPreferredLocale != nil {
		if trimmed := strings.TrimSpace(*access.UserPreferredLocale); trimmed != "" {
			effectiveUILocale = trimmed
		}
	}

	pack := s.deps.LocalizationRegistry.Resolve(access.CountryCode, access.EnabledModules)
	locMeta := pack.ClientMetadata(effectiveUILocale)

	enabledModules := make([]string, 0, len(access.EnabledModules))
	for modCode, active := range access.EnabledModules {
		if active {
			enabledModules = append(enabledModules, modCode)
		}
	}
	slices.Sort(enabledModules)

	permissions := make([]string, 0, len(access.Permissions))
	for perm, allowed := range access.Permissions {
		if allowed {
			permissions = append(permissions, perm)
		}
	}
	slices.Sort(permissions)

	pendingLegal := access.PendingLegalAcceptances
	if pendingLegal == nil {
		pendingLegal = make([]platformauth.LegalDocumentSpec, 0)
	}

	return platformauth.SessionBootstrap{
		SessionID:               access.SessionID,
		TenantID:                access.TenantID,
		TenantStatus:            access.TenantStatus,
		PasswordExpired:         access.PasswordExpired,
		PendingLegalAcceptances: pendingLegal,
		PlanLimits:              access.PlanLimits,
		CountryCode:             access.CountryCode,
		Locale:                  access.Locale,
		UserPreferredLocale:     access.UserPreferredLocale,
		EffectiveUILocale:       effectiveUILocale,
		CurrencyCode:            access.CurrencyCode,
		Timezone:                access.Timezone,
		Localization:            locMeta,
		EnabledModules:          enabledModules,
		Permissions:             permissions,
		User: platformauth.BootstrapUser{
			ID:                  access.UserID,
			FullName:            access.UserFullName,
			DisplayName:         access.UserDisplayName,
			Email:               access.UserEmail,
			RoleCode:            access.RoleCode,
			RoleName:            access.RoleName,
			DataScope:           access.DataScope,
			CanViewClinicalData: access.CanViewClinicalData,
			IsDentist:           access.IsDentist,
			Status:              access.UserStatus,
		},
		Unit: platformauth.BootstrapUnit{
			ID:                   access.UnitID,
			Name:                 access.UnitName,
			ClinicName:           access.ClinicName,
			InactivityTimeoutMin: access.InactivityTimeoutMin,
		},
	}
}

// UpdatePreferredLocale atualiza users.preferred_locale (ou restaura herança com nil) e retorna SessionBootstrap atualizado.
func (s *Service) UpdatePreferredLocale(ctx context.Context, access platformauth.AccessContext, preferredLocale *string) (platformauth.SessionBootstrap, error) {
	if s == nil || s.deps.AppPool == nil {
		return platformauth.SessionBootstrap{}, db.ErrNilPool
	}
	if access.TenantID == uuid.Nil || access.UserID == uuid.Nil {
		return platformauth.SessionBootstrap{}, platformauth.ErrSessionRevoked
	}

	var normalizedLocale *string
	if preferredLocale != nil {
		validated, err := localization.ValidateBCP47Locale(*preferredLocale)
		if err != nil {
			return platformauth.SessionBootstrap{}, &platformauth.ValidationError{
				Field:   "preferred_locale",
				Message: "tag de idioma BCP 47 inválida",
			}
		}
		normalizedLocale = &validated
	}

	now := s.deps.NowFn().UTC()
	beforeBytes, err := json.Marshal(map[string]*string{
		"preferred_locale": access.UserPreferredLocale,
	})
	if err != nil {
		return platformauth.SessionBootstrap{}, fmt.Errorf("auth: falha ao serializar before_state_json de preferred_locale: %w", err)
	}
	afterBytes, err := json.Marshal(map[string]*string{
		"preferred_locale": normalizedLocale,
	})
	if err != nil {
		return platformauth.SessionBootstrap{}, fmt.Errorf("auth: falha ao serializar after_state_json de preferred_locale: %w", err)
	}

	err = db.WithTenantTx(ctx, s.deps.AppPool, access.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
		q := sqlc.New(tx)
		rows, updErr := q.UpdateUserPreferredLocale(txCtx, sqlc.UpdateUserPreferredLocaleParams{
			TenantID:        pgtype.UUID{Bytes: access.TenantID, Valid: true},
			ID:              pgtype.UUID{Bytes: access.UserID, Valid: true},
			PreferredLocale: normalizedLocale,
		})
		if updErr != nil {
			return fmt.Errorf("auth: falha ao atualizar preferred_locale do usuário: %w", updErr)
		}
		if rows == 0 {
			return platformauth.ErrAuthTokenInvalid
		}

		unitID := access.UnitID
		userID := access.UserID
		return insertAuditLog(txCtx, tx, auditLogParams{
			TenantID:        access.TenantID,
			UnitID:          &unitID,
			TimestampUTC:    now,
			ActorUserID:     &userID,
			ActorName:       access.UserFullName,
			ActorRole:       access.RoleCode,
			ActionType:      "USER_PREFERRED_LOCALE_UPDATED",
			EntityType:      "user",
			EntityID:        &userID,
			BeforeStateJSON: beforeBytes,
			AfterStateJSON:  afterBytes,
			IPAddress:       access.RequestMeta.IPAddress,
			UserAgent:       access.RequestMeta.UserAgent,
		})
	})
	if err != nil {
		return platformauth.SessionBootstrap{}, err
	}

	access.UserPreferredLocale = normalizedLocale
	return s.buildSessionBootstrap(access), nil
}

func nullableString(val string) *string {
	trimmed := strings.TrimSpace(val)
	if trimmed == "" {
		return nil
	}
	return &trimmed
}
