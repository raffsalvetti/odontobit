package platformhttp

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"net/http"

	"github.com/danielgtaylor/huma/v2"
	"github.com/google/uuid"

	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/clinicloc"
	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/entitlements"
	platformauth "github.com/raffsalvetti/odontobit/services/api/internal/platform/auth"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
)

// ActiveLocalizationPackDTO descreve o CountryPack efetivamente ativo na unidade/clínica.
type ActiveLocalizationPackDTO struct {
	CountryCode       string `json:"country_code" doc:"Código do país do pacote ativo (ISO 3166-1 alpha-2 ou GENERIC)."`
	ModuleCode        string `json:"module_code" doc:"Código do módulo MOD-LOC-<ISO> ou vazio quando GENERIC."`
	IsGenericFallback bool   `json:"is_generic_fallback" doc:"Indica se a unidade está operando sob o fallback GENERIC."`
}

// AvailableLocalizationPackageDTO descreve um pacote de localização instalado e incluso em todos os planos.
type AvailableLocalizationPackageDTO struct {
	CountryCode       string   `json:"country_code" doc:"Código do país do pacote (ISO 3166-1 alpha-2 ou GENERIC)."`
	ModuleCode        string   `json:"module_code" doc:"Código do módulo MOD-LOC-<ISO> ou vazio para GENERIC."`
	IsGenericFallback bool     `json:"is_generic_fallback" doc:"Indica se corresponde ao fallback global GENERIC."`
	IncludedInPlan    bool     `json:"included_in_plan" doc:"Indica que o pacote é incluso automaticamente em todos os planos (RN-LOC-004)."`
	DefaultLocale     string   `json:"default_locale" doc:"Locale BCP 47 padrão do pacote."`
	DefaultCurrency   string   `json:"default_currency" doc:"Código de moeda ISO 4217 padrão do pacote."`
	DefaultTimezone   string   `json:"default_timezone" doc:"Fuso horário IANA padrão do pacote."`
	SupportedLocales  []string `json:"supported_locales" nullable:"false" doc:"Tags BCP 47 suportadas pelo pacote."`
}

// ClinicLocalizationDTO representa o corpo JSON de GET e PUT /api/v1/clinic/localization.
type ClinicLocalizationDTO struct {
	UnitID              uuid.UUID                               `json:"unit_id" doc:"UUID da unidade ativa resolvida via X-Unit-Id ou unidade padrão."`
	Version             int                                     `json:"version" doc:"Versão otimista da unidade (units.version) para ETag e If-Match."`
	CountryCode         string                                  `json:"country_code" doc:"Código ISO 3166-1 alpha-2 efetivo (coalesce unit/tenant)."`
	Locale              string                                  `json:"locale" doc:"Tag BCP 47 efetiva da unidade/clínica (coalesce unit/tenant)."`
	CurrencyCode        string                                  `json:"currency_code" doc:"Código de moeda ISO 4217 efetivo (coalesce unit/tenant)."`
	Timezone            string                                  `json:"timezone" doc:"Fuso horário IANA efetivo da unidade."`
	DataRegion          string                                  `json:"data_region" doc:"Região imutável de residência de dados do tenant (somente leitura)."`
	UserPreferredLocale *string                                 `json:"user_preferred_locale" nullable:"true" doc:"Tag BCP 47 preferida do usuário autenticado (null quando herda da unidade/clínica)."`
	EffectiveUILocale   string                                  `json:"effective_ui_locale" doc:"Tag BCP 47 efetiva da interface (coalesce user/unit/tenant)."`
	ActivePack          ActiveLocalizationPackDTO               `json:"active_pack" doc:"Identificação do CountryPack efetivamente ativo."`
	AvailablePackages   []AvailableLocalizationPackageDTO       `json:"available_packages" nullable:"false" doc:"Pacotes de localização instalados inclusos em todos os planos."`
	Localization        localization.ClientLocalizationMetadata `json:"localization" doc:"Metadados declarativos tipados do CountryPack ativo no idioma efetivo."`
}

// ClinicLocalizationHTTPOutput encapsula a resposta 200 OK com ETag de GET e PUT /api/v1/clinic/localization.
type ClinicLocalizationHTTPOutput struct {
	ETag string `header:"ETag" doc:"ETag da versão atual da unidade no formato \"v<version>\" para concorrência otimista."`
	Body ClinicLocalizationDTO
}

// UpdateClinicLocalizationHTTPInput define headers e payload de PUT /api/v1/clinic/localization.
type UpdateClinicLocalizationHTTPInput struct {
	SessionID string `header:"X-Session-Id" doc:"UUID da sessão ativa em user_sessions."`
	UnitID    string `header:"X-Unit-Id" doc:"UUID opcional da unidade de atendimento selecionada."`
	IfMatch   string `header:"If-Match" doc:"ETag esperado da versão atual da unidade (formato \"v<version>\"). Obrigatório para evitar lost updates (412 CONCURRENT_MODIFICATION)."`
	Body      struct {
		CountryCode   string `json:"country_code" required:"true" doc:"Código de país ISO 3166-1 alpha-2 (ex.: BR, BO, US)."`
		Locale        string `json:"locale" required:"true" doc:"Tag de idioma/região BCP 47 (ex.: pt-BR, es-BO)."`
		CurrencyCode  string `json:"currency_code" required:"true" doc:"Código de moeda ISO 4217 (ex.: BRL, BOB, USD)."`
		Timezone      string `json:"timezone" required:"true" doc:"Fuso horário IANA (ex.: America/Sao_Paulo, America/La_Paz)."`
		ConfirmImpact bool   `json:"confirm_impact" required:"true" doc:"Confirmação explícita de ciência do impacto da alternância regional (deve ser true)."`
	}
}

// MapClinicLocalizationError converte erros de domínio do pacote clinicloc em RFC 9457 (sem nunca emitir INVALID_COUNTRY_DOCUMENT).
func MapClinicLocalizationError(ctx context.Context, err error) *ProblemDetail {
	reqID := RequestIDFromContext(ctx)

	if errors.Is(err, clinicloc.ErrNotImplemented) {
		return NewProblem(
			http.StatusNotImplemented,
			"NOT_IMPLEMENTED",
			"not-implemented",
			"Operação ainda não implementada.",
			reqID,
		)
	}

	if errors.Is(err, clinicloc.ErrConcurrentModification) {
		return NewProblem(
			http.StatusPreconditionFailed,
			"CONCURRENT_MODIFICATION",
			"concurrent-modification",
			"A configuração regional foi modificada por outra operação. Recarregue a versão atual e tente novamente.",
			reqID,
		)
	}

	var valErr *clinicloc.ValidationError
	if errors.As(err, &valErr) {
		problem := NewProblem(
			http.StatusUnprocessableEntity,
			"VALIDATION_ERROR",
			"validation-error",
			valErr.Message,
			reqID,
			&huma.ErrorDetail{
				Location: valErr.Field,
				Message:  valErr.Message,
			},
		)
		problem.Field = valErr.Field
		return problem
	}

	if errors.Is(err, clinicloc.ErrValidation) {
		return NewProblem(
			http.StatusUnprocessableEntity,
			"VALIDATION_ERROR",
			"validation-error",
			"Os parâmetros regionais informados são inválidos.",
			reqID,
		)
	}

	return NewProblem(
		http.StatusInternalServerError,
		"INTERNAL_ERROR",
		"internal-error",
		"Erro interno ao processar a localização regional da clínica.",
		reqID,
	)
}

func registerClinicLocalizationRoutes(api huma.API, opts ServerOptions, logger *slog.Logger) {
	throttleWindow := opts.SessionThrottleWindow
	if throttleWindow <= 0 {
		throttleWindow = platformauth.DefaultSessionThrottleWindow
	}

	authMW := authMiddlewareWithEnv(api, opts.IDPVerifier, opts.AppEnv, logger)
	accessMW := AccessContextMiddleware(api, AccessContextMiddlewareConfig{
		Store:          opts.AccessContextStore,
		ThrottleWindow: throttleWindow,
		LegalConfig:    opts.LegalDocuments,
		AppEnv:         opts.AppEnv,
		Logger:         logger,
	})
	modCore := RequireModule(api, entitlements.ModuleCore, logger)

	huma.Register(api, huma.Operation{
		OperationID: "get-clinic-localization",
		Method:      http.MethodGet,
		Path:        "/api/v1/clinic/localization",
		Summary:     "Consulta a localização regional efetiva da clínica/unidade e pacotes disponíveis",
		Description: "Resolve parâmetros regionais efetivos via coalesce(unit, tenant), expõe data_region somente leitura, pacote ativo (MOD-LOC-<ISO> ou GENERIC), pacotes inclusos em todos os planos, preferência pessoal de idioma, ETag e ClientLocalizationMetadata.",
		Tags:        []string{"Clinic"},
		Middlewares: huma.Middlewares{
			authMW,
			accessMW,
			modCore,
			RbacGuard(api, "core:clinic:view", logger),
		},
	}, func(ctx context.Context, _ *SessionHeaderHTTPInput) (*ClinicLocalizationHTTPOutput, error) {
		if opts.ClinicLocalizationService == nil {
			return nil, MapClinicLocalizationError(ctx, clinicloc.ErrNotImplemented)
		}
		access, ok := platformauth.AccessContextFromContext(ctx)
		if !ok {
			return nil, mapAuthError(ctx, platformauth.ErrSessionRevoked)
		}
		view, err := opts.ClinicLocalizationService.GetClinicLocalization(ctx, access)
		if err != nil {
			return nil, MapClinicLocalizationError(ctx, err)
		}
		return toClinicLocalizationHTTPOutput(view), nil
	})

	huma.Register(api, huma.Operation{
		OperationID: "update-clinic-localization",
		Method:      http.MethodPut,
		Path:        "/api/v1/clinic/localization",
		Summary:     "Alterna a configuração regional da clínica/unidade com confirmação explícita e ETag",
		Description: "Valida ISO 3166-1 alpha-2, BCP 47, ISO 4217, fuso IANA, If-Match e confirm_impact=true; atualiza unidade/tenant atomicamente, sincroniza MOD-LOC-<ISO> em tenant_entitlements preservando histórico/data_region e grava diff completo em audit_logs.",
		Tags:        []string{"Clinic"},
		Middlewares: huma.Middlewares{
			authMW,
			accessMW,
			modCore,
			RbacGuard(api, "core:clinic:configure", logger),
		},
	}, func(ctx context.Context, input *UpdateClinicLocalizationHTTPInput) (*ClinicLocalizationHTTPOutput, error) {
		if opts.ClinicLocalizationService == nil {
			return nil, MapClinicLocalizationError(ctx, clinicloc.ErrNotImplemented)
		}
		access, ok := platformauth.AccessContextFromContext(ctx)
		if !ok {
			return nil, mapAuthError(ctx, platformauth.ErrSessionRevoked)
		}
		var (
			ifMatch string
			req     clinicloc.UpdateClinicLocalizationRequest
		)
		if input != nil {
			ifMatch = input.IfMatch
			req = clinicloc.UpdateClinicLocalizationRequest{
				CountryCode:   input.Body.CountryCode,
				Locale:        input.Body.Locale,
				CurrencyCode:  input.Body.CurrencyCode,
				Timezone:      input.Body.Timezone,
				ConfirmImpact: input.Body.ConfirmImpact,
			}
		}
		view, err := opts.ClinicLocalizationService.UpdateClinicLocalization(ctx, access, ifMatch, req)
		if err != nil {
			return nil, MapClinicLocalizationError(ctx, err)
		}
		return toClinicLocalizationHTTPOutput(view), nil
	})
}

func toClinicLocalizationHTTPOutput(view clinicloc.ClinicLocalizationView) *ClinicLocalizationHTTPOutput {
	pkgs := make([]AvailableLocalizationPackageDTO, 0, len(view.AvailablePackages))
	for _, pkg := range view.AvailablePackages {
		supported := pkg.SupportedLocales
		if supported == nil {
			supported = []string{}
		}
		pkgs = append(pkgs, AvailableLocalizationPackageDTO{
			CountryCode:       pkg.CountryCode,
			ModuleCode:        pkg.ModuleCode,
			IsGenericFallback: pkg.IsGenericFallback,
			IncludedInPlan:    pkg.IncludedInPlan,
			DefaultLocale:     pkg.DefaultLocale,
			DefaultCurrency:   pkg.DefaultCurrency,
			DefaultTimezone:   pkg.DefaultTimezone,
			SupportedLocales:  supported,
		})
	}

	return &ClinicLocalizationHTTPOutput{
		ETag: fmt.Sprintf(`"v%d"`, view.Version),
		Body: ClinicLocalizationDTO{
			UnitID:              view.UnitID,
			Version:             view.Version,
			CountryCode:         view.CountryCode,
			Locale:              view.Locale,
			CurrencyCode:        view.CurrencyCode,
			Timezone:            view.Timezone,
			DataRegion:          view.DataRegion,
			UserPreferredLocale: view.UserPreferredLocale,
			EffectiveUILocale:   view.EffectiveUILocale,
			ActivePack: ActiveLocalizationPackDTO{
				CountryCode:       view.ActivePack.CountryCode,
				ModuleCode:        view.ActivePack.ModuleCode,
				IsGenericFallback: view.ActivePack.IsGenericFallback,
			},
			AvailablePackages: pkgs,
			Localization:      view.Localization,
		},
	}
}
