package clinicloc

import (
	"context"
	"encoding/json"
	"fmt"
	"log/slog"
	"strconv"
	"strings"
	"time"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgtype"
	"github.com/jackc/pgx/v5/pgxpool"

	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/entitlements"
	platformauth "github.com/raffsalvetti/odontobit/services/api/internal/platform/auth"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/currency"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/db"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/db/sqlc"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
)

// ServiceDeps agrupa as dependências de infraestrutura do serviço de localização regional da clínica.
type ServiceDeps struct {
	AppPool              *pgxpool.Pool
	LocalizationRegistry *localization.Registry
	Logger               *slog.Logger
	NowFn                func() time.Time
}

// Service implementa os casos de uso autenticados de localização regional da clínica/unidade (MOD-CORE).
type Service struct {
	deps ServiceDeps
}

var _ ClinicLocalizationService = (*Service)(nil)

// NewService constrói o serviço de localização regional da clínica.
func NewService(deps ServiceDeps) *Service {
	if deps.Logger == nil {
		deps.Logger = slog.Default()
	}
	if deps.NowFn == nil {
		deps.NowFn = time.Now
	}
	if deps.LocalizationRegistry == nil {
		deps.LocalizationRegistry = localization.NewRegistry()
	}
	return &Service{deps: deps}
}

type resolvedUnitState struct {
	UnitID       uuid.UUID
	IsDefault    bool
	Version      int
	CountryCode  string
	Locale       string
	CurrencyCode string
	Timezone     string
	DataRegion   string
}

type auditStateSnapshot struct {
	UnitID       uuid.UUID      `json:"unit_id"`
	IsDefault    bool           `json:"is_default"`
	Version      int            `json:"version"`
	CountryCode  string         `json:"country_code"`
	Locale       string         `json:"locale"`
	CurrencyCode string         `json:"currency_code"`
	Timezone     string         `json:"timezone"`
	DataRegion   string         `json:"data_region"`
	ActivePack   ActivePackView `json:"active_pack"`
}

// GetClinicLocalization retorna a configuração regional efetiva da unidade/clínica, pacotes disponíveis e metadados.
func (s *Service) GetClinicLocalization(ctx context.Context, access platformauth.AccessContext) (ClinicLocalizationView, error) {
	if s == nil || s.deps.AppPool == nil {
		return ClinicLocalizationView{}, db.ErrNilPool
	}
	if access.TenantID == uuid.Nil || access.UnitID == uuid.Nil {
		return ClinicLocalizationView{}, &ValidationError{
			Field:   "unit_id",
			Message: "unidade ativa inválida para consulta regional",
		}
	}

	now := s.deps.NowFn().UTC()
	var view ClinicLocalizationView

	err := db.WithTenantTx(ctx, s.deps.AppPool, access.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
		q := sqlc.New(tx)
		pgTenantID := pgtype.UUID{Bytes: access.TenantID, Valid: true}
		pgUnitID := pgtype.UUID{Bytes: access.UnitID, Valid: true}

		row, qErr := q.GetUnitAndTenantLocalization(txCtx, sqlc.GetUnitAndTenantLocalizationParams{
			TenantID: pgTenantID,
			ID:       pgUnitID,
		})
		if qErr != nil {
			return fmt.Errorf("clinicloc: falha ao consultar localização da unidade: %w", qErr)
		}

		enabledModules, mErr := loadEnabledModules(txCtx, q, pgTenantID, now)
		if mErr != nil {
			return mErr
		}

		view = s.buildView(resolvedUnitState{
			UnitID:       row.UnitID.Bytes,
			IsDefault:    row.IsDefault,
			Version:      int(row.UnitVersion),
			CountryCode:  row.EffectiveCountryCode,
			Locale:       row.EffectiveLocale,
			CurrencyCode: row.EffectiveCurrencyCode,
			Timezone:     row.EffectiveTimezone,
			DataRegion:   row.DataRegion,
		}, access.UserPreferredLocale, enabledModules)
		return nil
	})
	if err != nil {
		return ClinicLocalizationView{}, err
	}

	return view, nil
}

// UpdateClinicLocalization alterna de forma atômica e auditável a configuração regional da unidade/clínica.
func (s *Service) UpdateClinicLocalization(
	ctx context.Context,
	access platformauth.AccessContext,
	ifMatch string,
	req UpdateClinicLocalizationRequest,
) (ClinicLocalizationView, error) {
	if s == nil || s.deps.AppPool == nil {
		return ClinicLocalizationView{}, db.ErrNilPool
	}
	if access.TenantID == uuid.Nil || access.UnitID == uuid.Nil {
		return ClinicLocalizationView{}, &ValidationError{
			Field:   "unit_id",
			Message: "unidade ativa inválida para alteração regional",
		}
	}

	expectedVersion, ok := parseIfMatchVersion(ifMatch)
	if !ok {
		return ClinicLocalizationView{}, ErrConcurrentModification
	}

	validated, err := validateUpdateRequest(req)
	if err != nil {
		return ClinicLocalizationView{}, err
	}

	now := s.deps.NowFn().UTC()
	nowTS := pgtype.Timestamptz{Time: now, Valid: true}
	var view ClinicLocalizationView

	err = db.WithTenantTx(ctx, s.deps.AppPool, access.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
		q := sqlc.New(tx)
		pgTenantID := pgtype.UUID{Bytes: access.TenantID, Valid: true}
		pgUnitID := pgtype.UUID{Bytes: access.UnitID, Valid: true}

		beforeRow, qErr := q.GetUnitAndTenantLocalizationForUpdate(txCtx, sqlc.GetUnitAndTenantLocalizationForUpdateParams{
			TenantID: pgTenantID,
			ID:       pgUnitID,
		})
		if qErr != nil {
			return fmt.Errorf("clinicloc: falha ao bloquear unidade para alteração regional: %w", qErr)
		}

		if int(beforeRow.UnitVersion) != expectedVersion {
			return ErrConcurrentModification
		}

		beforeModules, mErr := loadEnabledModules(txCtx, q, pgTenantID, now)
		if mErr != nil {
			return mErr
		}
		beforeView := s.buildView(resolvedUnitState{
			UnitID:       beforeRow.UnitID.Bytes,
			IsDefault:    beforeRow.IsDefault,
			Version:      int(beforeRow.UnitVersion),
			CountryCode:  beforeRow.EffectiveCountryCode,
			Locale:       beforeRow.EffectiveLocale,
			CurrencyCode: beforeRow.EffectiveCurrencyCode,
			Timezone:     beforeRow.EffectiveTimezone,
			DataRegion:   beforeRow.DataRegion,
		}, access.UserPreferredLocale, beforeModules)

		newVersion, uErr := q.UpdateUnitLocalization(txCtx, sqlc.UpdateUnitLocalizationParams{
			TenantID:     pgTenantID,
			ID:           pgUnitID,
			CountryCode:  &validated.CountryCode,
			Locale:       &validated.Locale,
			CurrencyCode: &validated.CurrencyCode,
			Timezone:     validated.Timezone,
			UpdatedAt:    nowTS,
		})
		if uErr != nil {
			return fmt.Errorf("clinicloc: falha ao atualizar localização da unidade: %w", uErr)
		}

		if beforeRow.IsDefault {
			if tErr := q.UpdateTenantDefaultLocalization(txCtx, sqlc.UpdateTenantDefaultLocalizationParams{
				ID:            pgTenantID,
				CountryCode:   validated.CountryCode,
				DefaultLocale: validated.Locale,
				CurrencyCode:  validated.CurrencyCode,
				UpdatedAt:     nowTS,
			}); tErr != nil {
				return fmt.Errorf("clinicloc: falha ao sincronizar defaults regionais do tenant: %w", tErr)
			}
		}

		targetModCode := s.registeredModuleForCountry(validated.CountryCode)
		if targetModCode != "" {
			if eErr := q.UpsertTenantLocalizationModuleEntitlement(txCtx, sqlc.UpsertTenantLocalizationModuleEntitlementParams{
				TenantID:   pgTenantID,
				ModuleCode: targetModCode,
				UpdatedAt:  nowTS,
			}); eErr != nil {
				return fmt.Errorf("clinicloc: falha ao ativar pacote %s: %w", targetModCode, eErr)
			}
		}

		prevModCode := s.registeredModuleForCountry(beforeRow.EffectiveCountryCode)
		if prevModCode != "" && prevModCode != targetModCode {
			remaining, cErr := q.CountActiveUnitsResolvingToCountry(txCtx, sqlc.CountActiveUnitsResolvingToCountryParams{
				TenantID:    pgTenantID,
				CountryCode: beforeRow.EffectiveCountryCode,
			})
			if cErr != nil {
				return fmt.Errorf("clinicloc: falha ao verificar outras unidades no país %s: %w", beforeRow.EffectiveCountryCode, cErr)
			}
			if remaining == 0 {
				if dErr := q.DeactivateTenantLocalizationModuleEntitlement(txCtx, sqlc.DeactivateTenantLocalizationModuleEntitlementParams{
					TenantID:   pgTenantID,
					ModuleCode: prevModCode,
					UpdatedAt:  nowTS,
				}); dErr != nil {
					return fmt.Errorf("clinicloc: falha ao desativar pacote anterior %s: %w", prevModCode, dErr)
				}
			}
		}

		afterModules, mErr := loadEnabledModules(txCtx, q, pgTenantID, now)
		if mErr != nil {
			return mErr
		}
		view = s.buildView(resolvedUnitState{
			UnitID:       beforeRow.UnitID.Bytes,
			IsDefault:    beforeRow.IsDefault,
			Version:      int(newVersion),
			CountryCode:  validated.CountryCode,
			Locale:       validated.Locale,
			CurrencyCode: validated.CurrencyCode,
			Timezone:     validated.Timezone,
			DataRegion:   beforeRow.DataRegion,
		}, access.UserPreferredLocale, afterModules)

		return insertLocalizationAuditLog(txCtx, q, access, now, beforeView, view, beforeRow.IsDefault)
	})
	if err != nil {
		return ClinicLocalizationView{}, err
	}

	return view, nil
}

func validateUpdateRequest(req UpdateClinicLocalizationRequest) (UpdateClinicLocalizationRequest, error) {
	country := strings.ToUpper(strings.TrimSpace(req.CountryCode))
	if !localization.IsValidISO3166Alpha2(country) {
		return UpdateClinicLocalizationRequest{}, &ValidationError{
			Field:   "country_code",
			Message: "código de país ISO 3166-1 alpha-2 inválido",
		}
	}

	locale, err := localization.ValidateBCP47Locale(req.Locale)
	if err != nil {
		return UpdateClinicLocalizationRequest{}, &ValidationError{
			Field:   "locale",
			Message: "tag de idioma BCP 47 inválida",
		}
	}

	currencyCode := strings.ToUpper(strings.TrimSpace(req.CurrencyCode))
	if _, ok := currency.MinorUnits(currencyCode); !ok {
		return UpdateClinicLocalizationRequest{}, &ValidationError{
			Field:   "currency_code",
			Message: "código de moeda ISO 4217 inválido",
		}
	}

	timezone, err := localization.ValidateIANATimezone(req.Timezone)
	if err != nil {
		return UpdateClinicLocalizationRequest{}, &ValidationError{
			Field:   "timezone",
			Message: "fuso horário IANA inválido",
		}
	}

	if !req.ConfirmImpact {
		return UpdateClinicLocalizationRequest{}, &ValidationError{
			Field:   "confirm_impact",
			Message: "confirmação explícita de impacto (confirm_impact=true) é obrigatória",
		}
	}

	return UpdateClinicLocalizationRequest{
		CountryCode:   country,
		Locale:        locale,
		CurrencyCode:  currencyCode,
		Timezone:      timezone,
		ConfirmImpact: true,
	}, nil
}

func parseIfMatchVersion(raw string) (int, bool) {
	trimmed := strings.TrimSpace(raw)
	if trimmed == "" {
		return 0, false
	}
	trimmed = strings.TrimPrefix(trimmed, "W/")
	trimmed = strings.Trim(trimmed, `"`)
	if len(trimmed) < 2 || (trimmed[0] != 'v' && trimmed[0] != 'V') {
		return 0, false
	}
	ver, err := strconv.Atoi(trimmed[1:])
	if err != nil || ver <= 0 {
		return 0, false
	}
	return ver, true
}

func loadEnabledModules(ctx context.Context, q *sqlc.Queries, tenantID pgtype.UUID, now time.Time) (map[string]bool, error) {
	rows, err := q.ListTenantEntitlements(ctx, tenantID)
	if err != nil {
		return nil, fmt.Errorf("clinicloc: falha ao consultar tenant_entitlements: %w", err)
	}
	modules := make(map[string]bool, len(rows))
	for _, r := range rows {
		if !r.ContractedEnabled || !r.OperationalEnabled {
			continue
		}
		if r.ValidUntil.Valid && !r.ValidUntil.Time.After(now) {
			continue
		}
		code := strings.ToUpper(strings.TrimSpace(r.ModuleCode))
		if code != "" {
			modules[code] = true
		}
	}
	return modules, nil
}

func (s *Service) registeredModuleForCountry(countryCode string) string {
	target := strings.ToUpper(strings.TrimSpace(countryCode))
	if target == "" || target == localization.CountryCodeGeneric {
		return ""
	}
	for _, pack := range s.deps.LocalizationRegistry.List() {
		if strings.EqualFold(pack.CountryCode(), target) {
			return strings.ToUpper(strings.TrimSpace(pack.ModuleCode()))
		}
	}
	return ""
}

func (s *Service) buildView(
	state resolvedUnitState,
	userPreferredLocale *string,
	enabledModules map[string]bool,
) ClinicLocalizationView {
	effectiveUILocale := state.Locale
	if userPreferredLocale != nil {
		if trimmed := strings.TrimSpace(*userPreferredLocale); trimmed != "" {
			effectiveUILocale = trimmed
		}
	}

	activePack := s.deps.LocalizationRegistry.Resolve(state.CountryCode, enabledModules)
	isGeneric := activePack.CountryCode() == localization.CountryCodeGeneric || activePack.ModuleCode() == ""
	metadata := activePack.ClientMetadata(effectiveUILocale)

	packs := s.deps.LocalizationRegistry.List()
	available := make([]AvailablePackageView, 0, len(packs))
	for _, p := range packs {
		pkgGeneric := p.CountryCode() == localization.CountryCodeGeneric || p.ModuleCode() == ""
		available = append(available, AvailablePackageView{
			CountryCode:       p.CountryCode(),
			ModuleCode:        p.ModuleCode(),
			IsGenericFallback: pkgGeneric,
			IncludedInPlan:    true,
			DefaultLocale:     p.DefaultLocale(),
			DefaultCurrency:   p.DefaultCurrency(),
			DefaultTimezone:   p.DefaultTimezone(),
			SupportedLocales:  p.SupportedLocales(),
		})
	}

	return ClinicLocalizationView{
		UnitID:              state.UnitID,
		Version:             state.Version,
		CountryCode:         state.CountryCode,
		Locale:              state.Locale,
		CurrencyCode:        state.CurrencyCode,
		Timezone:            state.Timezone,
		DataRegion:          state.DataRegion,
		UserPreferredLocale: userPreferredLocale,
		EffectiveUILocale:   effectiveUILocale,
		ActivePack: ActivePackView{
			CountryCode:       activePack.CountryCode(),
			ModuleCode:        activePack.ModuleCode(),
			IsGenericFallback: isGeneric,
		},
		AvailablePackages: available,
		Localization:      metadata,
	}
}

func insertLocalizationAuditLog(
	ctx context.Context,
	q *sqlc.Queries,
	access platformauth.AccessContext,
	now time.Time,
	beforeView ClinicLocalizationView,
	afterView ClinicLocalizationView,
	isDefault bool,
) error {
	logID, err := uuid.NewV7()
	if err != nil {
		return fmt.Errorf("clinicloc: falha ao gerar id de audit_logs: %w", err)
	}

	beforeBytes, err := json.Marshal(auditStateSnapshot{
		UnitID:       beforeView.UnitID,
		IsDefault:    isDefault,
		Version:      beforeView.Version,
		CountryCode:  beforeView.CountryCode,
		Locale:       beforeView.Locale,
		CurrencyCode: beforeView.CurrencyCode,
		Timezone:     beforeView.Timezone,
		DataRegion:   beforeView.DataRegion,
		ActivePack:   beforeView.ActivePack,
	})
	if err != nil {
		return fmt.Errorf("clinicloc: falha ao serializar before_state_json: %w", err)
	}

	afterBytes, err := json.Marshal(auditStateSnapshot{
		UnitID:       afterView.UnitID,
		IsDefault:    isDefault,
		Version:      afterView.Version,
		CountryCode:  afterView.CountryCode,
		Locale:       afterView.Locale,
		CurrencyCode: afterView.CurrencyCode,
		Timezone:     afterView.Timezone,
		DataRegion:   afterView.DataRegion,
		ActivePack:   afterView.ActivePack,
	})
	if err != nil {
		return fmt.Errorf("clinicloc: falha ao serializar after_state_json: %w", err)
	}

	var actorUserID pgtype.UUID
	if access.UserID != uuid.Nil {
		actorUserID = pgtype.UUID{Bytes: access.UserID, Valid: true}
	}

	return q.InsertTenantAuditLog(ctx, sqlc.InsertTenantAuditLogParams{
		TenantID:        pgtype.UUID{Bytes: access.TenantID, Valid: true},
		ID:              pgtype.UUID{Bytes: logID, Valid: true},
		UnitID:          pgtype.UUID{Bytes: access.UnitID, Valid: true},
		TimestampUtc:    pgtype.Timestamptz{Time: now, Valid: true},
		ActorUserID:     actorUserID,
		ActorName:       access.UserFullName,
		ActorRole:       access.RoleCode,
		ModuleCode:      entitlements.ModuleCore,
		ActionType:      "CLINIC_LOCALIZATION_UPDATED",
		EntityType:      "unit",
		EntityID:        pgtype.UUID{Bytes: access.UnitID, Valid: true},
		BeforeStateJson: beforeBytes,
		AfterStateJson:  afterBytes,
		IpAddress:       nullableString(access.RequestMeta.IPAddress),
		UserAgent:       nullableString(access.RequestMeta.UserAgent),
		Justification:   nil,
	})
}

func nullableString(val string) *string {
	trimmed := strings.TrimSpace(val)
	if trimmed == "" {
		return nil
	}
	return &trimmed
}
