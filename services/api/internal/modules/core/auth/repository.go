package auth

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"strings"
	"time"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"

	platformauth "github.com/raffsalvetti/odontobit/services/api/internal/platform/auth"
)

type tenantUserRow struct {
	TenantStatus           string
	PlanLimits             platformauth.BootstrapPlanLimits
	CountryCode            string
	DefaultLocale          string
	CurrencyCode           string
	PasswordPolicy         platformauth.PasswordPolicy
	PasswordExpirationDays *int
	UserID                 uuid.UUID
	FirebaseUID            string
	UserStatus             string
	FullName               string
	DisplayName            string
	Email                  string
	PreferredLocale        *string
	IsDentist              bool
	DefaultUnitID          uuid.UUID
	PasswordChangedAt      *time.Time
	RoleID                 uuid.UUID
	RoleCode               string
	RoleName               string
	DataScope              string
	CanViewClinicalData    bool
}

type unitContextRow struct {
	UnitID               uuid.UUID
	UnitName             string
	ClinicName           string
	InactivityTimeoutMin int
	CountryCode          string
	Locale               string
	CurrencyCode         string
	Timezone             string
}

type auditLogParams struct {
	TenantID        uuid.UUID
	UnitID          *uuid.UUID
	TimestampUTC    time.Time
	ActorUserID     *uuid.UUID
	ActorName       string
	ActorRole       string
	ActionType      string
	EntityType      string
	EntityID        *uuid.UUID
	BeforeStateJSON []byte
	AfterStateJSON  []byte
	IPAddress       string
	UserAgent       string
}

func loadTenantUserRow(ctx context.Context, tx pgx.Tx, tenantID, userID uuid.UUID, firebaseUID string, forUpdate bool) (tenantUserRow, error) {
	query := `
		SELECT
			t.status, t.plan_limits_json, t.country_code, t.default_locale, t.currency_code,
			t.password_policy_json, t.password_expiration_days,
			u.id, u.firebase_uid, u.status, u.full_name, u.display_name, u.email,
			u.preferred_locale, u.is_dentist, u.default_unit_id, u.password_changed_at,
			r.id, r.code, r.name, r.data_scope, r.can_view_clinical_data
		FROM tenants t
		JOIN users u ON u.tenant_id = t.id
		JOIN roles r ON r.tenant_id = u.tenant_id AND r.id = u.role_id
		WHERE t.id = $1 AND u.id = $2 AND u.firebase_uid = $3
	`
	if forUpdate {
		query += ` FOR UPDATE OF u`
	}

	var (
		row           tenantUserRow
		planLimitsRaw []byte
		pwdPolicyRaw  []byte
	)
	err := tx.QueryRow(ctx, query, tenantID, userID, firebaseUID).Scan(
		&row.TenantStatus,
		&planLimitsRaw,
		&row.CountryCode,
		&row.DefaultLocale,
		&row.CurrencyCode,
		&pwdPolicyRaw,
		&row.PasswordExpirationDays,
		&row.UserID,
		&row.FirebaseUID,
		&row.UserStatus,
		&row.FullName,
		&row.DisplayName,
		&row.Email,
		&row.PreferredLocale,
		&row.IsDentist,
		&row.DefaultUnitID,
		&row.PasswordChangedAt,
		&row.RoleID,
		&row.RoleCode,
		&row.RoleName,
		&row.DataScope,
		&row.CanViewClinicalData,
	)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return tenantUserRow{}, platformauth.ErrAuthTokenInvalid
		}
		return tenantUserRow{}, fmt.Errorf("auth: falha ao consultar tenant e usuário: %w", err)
	}

	if len(planLimitsRaw) > 0 {
		if uErr := json.Unmarshal(planLimitsRaw, &row.PlanLimits); uErr != nil {
			return tenantUserRow{}, fmt.Errorf("auth: falha ao decodificar plan_limits_json: %w", uErr)
		}
	}
	if len(pwdPolicyRaw) > 0 {
		if uErr := json.Unmarshal(pwdPolicyRaw, &row.PasswordPolicy); uErr != nil {
			return tenantUserRow{}, fmt.Errorf("auth: falha ao decodificar password_policy_json: %w", uErr)
		}
	}

	return row, nil
}

func resolveUnitContext(
	ctx context.Context,
	tx pgx.Tx,
	tenantID, userID, unitID uuid.UUID,
	requireUserUnitLink bool,
	fallbackCountry, fallbackLocale, fallbackCurrency string,
) (unitContextRow, error) {
	var query string
	var args []any

	if requireUserUnitLink {
		query = `
			SELECT
				u.id,
				u.name,
				coalesce(nullif(cp.trade_name, ''), nullif(cp.legal_name, ''), u.name),
				u.inactivity_timeout_min,
				coalesce(nullif(u.country_code, ''), $4),
				coalesce(nullif(u.locale, ''), $5),
				coalesce(nullif(u.currency_code, ''), $6),
				u.timezone
			FROM user_units uu
			JOIN units u ON u.tenant_id = uu.tenant_id AND u.id = uu.unit_id
			LEFT JOIN clinic_profiles cp ON cp.tenant_id = u.tenant_id AND cp.unit_id = u.id
			WHERE uu.tenant_id = $1 AND uu.user_id = $2 AND uu.unit_id = $3 AND u.status = 'ACTIVE'
		`
		args = []any{tenantID, userID, unitID, fallbackCountry, fallbackLocale, fallbackCurrency}
	} else {
		query = `
			SELECT
				u.id,
				u.name,
				coalesce(nullif(cp.trade_name, ''), nullif(cp.legal_name, ''), u.name),
				u.inactivity_timeout_min,
				coalesce(nullif(u.country_code, ''), $3),
				coalesce(nullif(u.locale, ''), $4),
				coalesce(nullif(u.currency_code, ''), $5),
				u.timezone
			FROM units u
			LEFT JOIN clinic_profiles cp ON cp.tenant_id = u.tenant_id AND cp.unit_id = u.id
			WHERE u.tenant_id = $1 AND u.id = $2 AND u.status = 'ACTIVE'
		`
		args = []any{tenantID, unitID, fallbackCountry, fallbackLocale, fallbackCurrency}
	}

	var row unitContextRow
	if err := tx.QueryRow(ctx, query, args...).Scan(
		&row.UnitID,
		&row.UnitName,
		&row.ClinicName,
		&row.InactivityTimeoutMin,
		&row.CountryCode,
		&row.Locale,
		&row.CurrencyCode,
		&row.Timezone,
	); err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return unitContextRow{}, platformauth.ErrPermissionDenied
		}
		return unitContextRow{}, fmt.Errorf("auth: falha ao consultar unidade de atendimento: %w", err)
	}
	return row, nil
}

func loadEnabledModules(ctx context.Context, tx pgx.Tx, tenantID uuid.UUID, now time.Time) (map[string]bool, error) {
	rows, err := tx.Query(ctx, `
		SELECT module_code
		FROM tenant_entitlements
		WHERE tenant_id = $1
		  AND contracted_enabled = true
		  AND operational_enabled = true
		  AND (valid_until IS NULL OR valid_until > $2)
	`, tenantID, now)
	if err != nil {
		return nil, fmt.Errorf("auth: falha ao consultar módulos do tenant: %w", err)
	}
	defer rows.Close()

	modules := make(map[string]bool)
	for rows.Next() {
		var code string
		if scanErr := rows.Scan(&code); scanErr != nil {
			return nil, fmt.Errorf("auth: falha ao ler módulo do tenant: %w", scanErr)
		}
		modules[strings.TrimSpace(code)] = true
	}
	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("auth: erro ao iterar módulos do tenant: %w", err)
	}
	return modules, nil
}

func loadRolePermissions(ctx context.Context, tx pgx.Tx, tenantID, roleID uuid.UUID) (map[string]bool, error) {
	rows, err := tx.Query(ctx, `
		SELECT module_code, resource, action
		FROM role_permissions
		WHERE tenant_id = $1 AND role_id = $2
	`, tenantID, roleID)
	if err != nil {
		return nil, fmt.Errorf("auth: falha ao consultar permissões RBAC: %w", err)
	}
	defer rows.Close()

	perms := make(map[string]bool)
	for rows.Next() {
		var modCode, resource, action string
		if scanErr := rows.Scan(&modCode, &resource, &action); scanErr != nil {
			return nil, fmt.Errorf("auth: falha ao ler permissão RBAC: %w", scanErr)
		}
		perms[platformauth.FormatPermissionKey(modCode, resource, action)] = true
	}
	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("auth: erro ao iterar permissões RBAC: %w", err)
	}
	return perms, nil
}

func loadLegalAcceptances(ctx context.Context, tx pgx.Tx, tenantID uuid.UUID) ([]platformauth.LegalAcceptanceRecord, error) {
	rows, err := tx.Query(ctx, `
		SELECT
			id,
			document_type,
			document_version,
			document_sha256,
			accepted_by_user_id,
			accepted_at,
			coalesce(ip_address, ''),
			coalesce(user_agent, '')
		FROM tenant_legal_acceptances
		WHERE tenant_id = $1
		ORDER BY accepted_at DESC, id DESC
	`, tenantID)
	if err != nil {
		return nil, fmt.Errorf("auth: falha ao consultar histórico de aceites legais: %w", err)
	}
	defer rows.Close()

	history := make([]platformauth.LegalAcceptanceRecord, 0)
	for rows.Next() {
		var rec platformauth.LegalAcceptanceRecord
		if scanErr := rows.Scan(
			&rec.ID,
			&rec.DocumentType,
			&rec.DocumentVersion,
			&rec.DocumentSHA256,
			&rec.AcceptedByUserID,
			&rec.AcceptedAt,
			&rec.IPAddress,
			&rec.UserAgent,
		); scanErr != nil {
			return nil, fmt.Errorf("auth: falha ao ler registro de aceite legal: %w", scanErr)
		}
		history = append(history, rec)
	}
	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("auth: erro ao iterar aceites legais: %w", err)
	}
	return history, nil
}

func computePendingLegalDocuments(currentDocs []platformauth.LegalDocumentSpec, history []platformauth.LegalAcceptanceRecord) []platformauth.LegalDocumentSpec {
	pending := make([]platformauth.LegalDocumentSpec, 0, len(currentDocs))
	for _, doc := range currentDocs {
		accepted := false
		for _, rec := range history {
			if rec.DocumentType == doc.DocumentType &&
				rec.DocumentVersion == doc.DocumentVersion &&
				strings.EqualFold(rec.DocumentSHA256, doc.DocumentSHA256) {
				accepted = true
				break
			}
		}
		if !accepted {
			pending = append(pending, doc)
		}
	}
	return pending
}

func isPasswordExpired(now time.Time, passwordChangedAt *time.Time, expirationDays *int) bool {
	if expirationDays == nil || *expirationDays <= 0 {
		return false
	}
	if passwordChangedAt == nil {
		return true
	}
	expiresAt := passwordChangedAt.AddDate(0, 0, *expirationDays)
	return now.After(expiresAt)
}

func insertAuditLog(ctx context.Context, tx pgx.Tx, params auditLogParams) error {
	logID, err := uuid.NewV7()
	if err != nil {
		return fmt.Errorf("auth: falha ao gerar id de audit_logs: %w", err)
	}
	ts := params.TimestampUTC
	if ts.IsZero() {
		ts = time.Now().UTC()
	}

	var ipPtr, uaPtr *string
	if trimmedIP := strings.TrimSpace(params.IPAddress); trimmedIP != "" {
		ipPtr = &trimmedIP
	}
	if trimmedUA := strings.TrimSpace(params.UserAgent); trimmedUA != "" {
		uaPtr = &trimmedUA
	}

	_, err = tx.Exec(ctx, `
		INSERT INTO audit_logs (
			tenant_id, id, unit_id, timestamp_utc,
			actor_user_id, actor_name, actor_role, module_code,
			action_type, entity_type, entity_id,
			before_state_json, after_state_json, ip_address, user_agent
		) VALUES (
			$1, $2, $3, $4,
			$5, $6, $7, 'MOD-CORE',
			$8, $9, $10,
			$11, $12, $13, $14
		)
	`,
		params.TenantID,
		logID,
		params.UnitID,
		ts,
		params.ActorUserID,
		params.ActorName,
		params.ActorRole,
		params.ActionType,
		params.EntityType,
		params.EntityID,
		nullableJSON(params.BeforeStateJSON),
		nullableJSON(params.AfterStateJSON),
		ipPtr,
		uaPtr,
	)
	if err != nil {
		return fmt.Errorf("auth: falha ao registrar auditoria %s: %w", params.ActionType, err)
	}
	return nil
}

func nullableJSON(raw []byte) any {
	if len(raw) == 0 {
		return nil
	}
	return raw
}
