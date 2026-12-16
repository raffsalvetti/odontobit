package auth

import (
	"context"
	"errors"
	"fmt"
	"time"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"

	platformauth "github.com/raffsalvetti/odontobit/services/api/internal/platform/auth"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/db"
)

// PostgresAccessContextStore implementa platformauth.AccessContextStore consultando diretamente
// o PostgreSQL sob WithTenantTx com efeito imediato e write-throttling de last_seen_at (ADR-0003).
type PostgresAccessContextStore struct {
	appPool *pgxpool.Pool
	nowFn   func() time.Time
}

var _ platformauth.AccessContextStore = (*PostgresAccessContextStore)(nil)

// NewPostgresAccessContextStore cria o repositório PostgreSQL de contexto de acesso.
func NewPostgresAccessContextStore(appPool *pgxpool.Pool, nowFn func() time.Time) *PostgresAccessContextStore {
	if nowFn == nil {
		nowFn = time.Now
	}
	return &PostgresAccessContextStore{
		appPool: appPool,
		nowFn:   nowFn,
	}
}

// LoadAccessContext carrega usuário, tenant, unidade, sessão ativa, entitlements e permissões RBAC sob RLS.
func (s *PostgresAccessContextStore) LoadAccessContext(ctx context.Context, input platformauth.LoadAccessContextInput) (platformauth.AccessContext, error) {
	if s == nil || s.appPool == nil {
		return platformauth.AccessContext{}, db.ErrNilPool
	}
	if input.Claims.TenantID == uuid.Nil || input.Claims.UserID == uuid.Nil || input.Claims.FirebaseUID == "" {
		return platformauth.AccessContext{}, platformauth.ErrAuthTokenInvalid
	}

	now := s.nowFn().UTC()
	throttleWindow := input.ThrottleWindow
	if throttleWindow <= 0 {
		throttleWindow = platformauth.DefaultSessionThrottleWindow
	}

	var access platformauth.AccessContext
	err := db.WithTenantTx(ctx, s.appPool, input.Claims.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
		row, err := loadTenantUserRow(txCtx, tx, input.Claims.TenantID, input.Claims.UserID, input.Claims.FirebaseUID, false)
		if err != nil {
			return err
		}

		access = platformauth.AccessContext{
			TenantID:            input.Claims.TenantID,
			TenantStatus:        row.TenantStatus,
			UserID:              row.UserID,
			FirebaseUID:         row.FirebaseUID,
			UserStatus:          row.UserStatus,
			UserFullName:        row.FullName,
			UserDisplayName:     row.DisplayName,
			UserEmail:           row.Email,
			UserPreferredLocale: row.PreferredLocale,
			IsDentist:           row.IsDentist,
			RoleID:              row.RoleID,
			RoleCode:            row.RoleCode,
			RoleName:            row.RoleName,
			DataScope:           row.DataScope,
			CanViewClinicalData: row.CanViewClinicalData,
			CountryCode:         row.CountryCode,
			Locale:              row.DefaultLocale,
			CurrencyCode:        row.CurrencyCode,
			PlanLimits:          row.PlanLimits,
			PasswordPolicy:      row.PasswordPolicy,
			PasswordExpired:     isPasswordExpired(now, row.PasswordChangedAt, row.PasswordExpirationDays),
			AuthTime:            input.Claims.AuthTime,
			RequestMeta:         input.RequestMeta,
		}

		// Gate 1 precede validação de sessão (ADR-0003).
		if row.TenantStatus == platformauth.TenantStatusPendingPayment ||
			row.TenantStatus == platformauth.TenantStatusSuspended ||
			row.UserStatus != platformauth.UserStatusActive {
			return nil
		}

		sessionUnitID, sessionValid, lastSeenAt, inactivityTimeoutMin, err := validateUserSession(txCtx, tx, input.Claims.TenantID, row.UserID, input.SessionID, now)
		if err != nil {
			return err
		}
		access.SessionValid = sessionValid
		if !sessionValid {
			return nil
		}
		access.SessionID = *input.SessionID

		// Write-throttling dinâmico de user_sessions.last_seen_at (min(base, inactivityTimeout/4) — ADR-0003).
		effectiveThrottle := platformauth.EffectiveSessionThrottleWindow(inactivityTimeoutMin, throttleWindow)
		if now.Sub(lastSeenAt) >= effectiveThrottle {
			if _, updErr := tx.Exec(txCtx, `
				UPDATE user_sessions
				SET last_seen_at = $1
				WHERE tenant_id = $2 AND id = $3 AND user_id = $4 AND revoked_at IS NULL
			`, now, input.Claims.TenantID, access.SessionID, row.UserID); updErr != nil {
				return fmt.Errorf("auth: falha ao atualizar last_seen_at da sessão: %w", updErr)
			}
		}

		targetUnitID := sessionUnitID
		if input.RequestedUnitID != nil && *input.RequestedUnitID != uuid.Nil {
			targetUnitID = *input.RequestedUnitID
		}

		unitRow, err := resolveUnitContext(
			txCtx, tx,
			input.Claims.TenantID, row.UserID, targetUnitID,
			row.CountryCode, row.DefaultLocale, row.CurrencyCode,
		)
		if err != nil {
			return err
		}

		access.UnitID = unitRow.UnitID
		access.UnitName = unitRow.UnitName
		access.ClinicName = unitRow.ClinicName
		access.InactivityTimeoutMin = unitRow.InactivityTimeoutMin
		access.CountryCode = unitRow.CountryCode
		access.Locale = unitRow.Locale
		access.CurrencyCode = unitRow.CurrencyCode
		access.Timezone = unitRow.Timezone

		history, err := loadLegalAcceptances(txCtx, tx, input.Claims.TenantID)
		if err != nil {
			return err
		}
		access.PendingLegalAcceptances = computePendingLegalDocuments(input.LegalConfig.CurrentDocuments(), history)

		modules, err := loadEnabledModules(txCtx, tx, input.Claims.TenantID, now)
		if err != nil {
			return err
		}
		access.EnabledModules = modules

		perms, err := loadRolePermissions(txCtx, tx, input.Claims.TenantID, row.RoleID, modules)
		if err != nil {
			return err
		}
		access.Permissions = perms

		return nil
	})
	if err != nil {
		return platformauth.AccessContext{}, err
	}

	return access, nil
}

func validateUserSession(
	ctx context.Context,
	tx pgx.Tx,
	tenantID, userID uuid.UUID,
	sessionID *uuid.UUID,
	now time.Time,
) (unitID uuid.UUID, valid bool, lastSeenAt time.Time, inactivityTimeoutMin int, err error) {
	if sessionID == nil || *sessionID == uuid.Nil {
		return uuid.Nil, false, time.Time{}, 0, nil
	}

	var (
		expiresAt time.Time
		revokedAt *time.Time
	)
	qErr := tx.QueryRow(ctx, `
		SELECT s.unit_id, s.last_seen_at, s.expires_at, s.revoked_at, u.inactivity_timeout_min
		FROM user_sessions s
		JOIN units u ON u.tenant_id = s.tenant_id AND u.id = s.unit_id
		WHERE s.tenant_id = $1 AND s.id = $2 AND s.user_id = $3
	`, tenantID, *sessionID, userID).Scan(
		&unitID,
		&lastSeenAt,
		&expiresAt,
		&revokedAt,
		&inactivityTimeoutMin,
	)
	if qErr != nil {
		if errors.Is(qErr, pgx.ErrNoRows) {
			return uuid.Nil, false, time.Time{}, 0, nil
		}
		return uuid.Nil, false, time.Time{}, 0, fmt.Errorf("auth: falha ao consultar user_sessions: %w", qErr)
	}

	if revokedAt != nil || !expiresAt.After(now) {
		return uuid.Nil, false, time.Time{}, 0, nil
	}

	inactivityLimit := time.Duration(inactivityTimeoutMin) * time.Minute
	if inactivityLimit > 0 && now.Sub(lastSeenAt) > inactivityLimit {
		return uuid.Nil, false, time.Time{}, 0, nil
	}

	return unitID, true, lastSeenAt, inactivityTimeoutMin, nil
}
