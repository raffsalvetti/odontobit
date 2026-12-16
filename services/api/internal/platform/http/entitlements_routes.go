package platformhttp

import (
	"context"
	"errors"
	"log/slog"
	"net/http"
	"strings"
	"time"

	"github.com/danielgtaylor/huma/v2"
	"github.com/google/uuid"

	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/entitlements"
	platformauth "github.com/raffsalvetti/odontobit/services/api/internal/platform/auth"
)

// ModuleEntitlementDTO descreve um módulo do tenant no contrato OpenAPI 3.1 de GET /api/v1/modules.
type ModuleEntitlementDTO struct {
	Code               string         `json:"code" doc:"Código canônico do módulo (ex.: MOD-CORE, MOD-FIN, MOD-LOC-<ISO>)."`
	IsBase             bool           `json:"is_base" doc:"Indica se o módulo faz parte da base obrigatória imutável."`
	ContractedEnabled  bool           `json:"contracted_enabled" doc:"Indica se o módulo está habilitado comercialmente na assinatura."`
	OperationalEnabled bool           `json:"operational_enabled" doc:"Indica se o módulo está operacionalmente visível para a clínica."`
	EffectiveEnabled   bool           `json:"effective_enabled" doc:"Estado efetivo (contracted_enabled AND operational_enabled e vigente)."`
	Dependencies       []string       `json:"dependencies" nullable:"false" doc:"Dependências obrigatórias diretas do módulo (RF-MOD-002)."`
	LimitsJSON         map[string]any `json:"limits_json,omitempty" doc:"Limites específicos adicionais configurados para o módulo."`
	ValidUntil         *time.Time     `json:"valid_until,omitempty" doc:"Data limite opcional de vigência ou trial do módulo."`
}

// TenantUsageDTO expõe os contadores agregados reais de consumo comercial do tenant em GET /api/v1/modules.
type TenantUsageDTO struct {
	ActiveDentists   int64 `json:"active_dentists" doc:"Total atual de profissionais ativos/convidados no tenant."`
	ActiveUsers      int64 `json:"active_users" doc:"Total atual de usuários ativos e convidados (ACTIVE + INVITED) no tenant."`
	ActiveUnits      int64 `json:"active_units" doc:"Total atual de unidades ativas no tenant."`
	StorageUsedBytes int64 `json:"storage_used_bytes" doc:"Armazenamento consumido em bytes (tenants.storage_used_bytes)."`
}

// TenantModulesHTTPOutput encapsula o contrato OpenAPI 3.1 de resposta 200 OK de GET /api/v1/modules.
type TenantModulesHTTPOutput struct {
	Body struct {
		PlanCode     string                           `json:"plan_code" doc:"Código do plano comercial vigente do tenant."`
		TenantStatus string                           `json:"tenant_status" doc:"Status operacional da assinatura (PENDING_PAYMENT, ACTIVE, GRACE_PERIOD, READ_ONLY, SUSPENDED)."`
		PlanLimits   platformauth.BootstrapPlanLimits `json:"plan_limits" doc:"Tetos comerciais efetivos do plano do tenant."`
		Usage        TenantUsageDTO                   `json:"usage" doc:"Contadores agregados reais de consumo comercial do tenant."`
		Modules      []ModuleEntitlementDTO           `json:"modules" nullable:"false" doc:"Lista tipada dos módulos do tenant com estado efetivo e dependências."`
	}
}

type updateTenantEntitlementsHTTPInput struct {
	TenantID       string `path:"tenantId" doc:"UUID do tenant alvo."`
	IdempotencyKey string `header:"Idempotency-Key" doc:"Chave de idempotência obrigatória para mutação administrativa."`
	Body           entitlements.UpdateTenantEntitlementsRequest
}

type updateTenantEntitlementsHTTPOutput struct {
	Body entitlements.UpdateTenantEntitlementsResult
}

// MapEntitlementsError converte erros de domínio do pacote entitlements em RFC 9457.
func MapEntitlementsError(ctx context.Context, err error) *ProblemDetail {
	reqID := RequestIDFromContext(ctx)

	if errors.Is(err, entitlements.ErrNotImplemented) {
		return NewProblem(
			http.StatusNotImplemented,
			"NOT_IMPLEMENTED",
			"not-implemented",
			"Operação ainda não implementada.",
			reqID,
		)
	}

	var depErr *entitlements.DependencyConflictError
	if errors.As(err, &depErr) {
		problem := NewProblem(
			http.StatusConflict,
			"MODULE_DEPENDENCY_CONFLICT",
			"module-dependency-conflict",
			depErr.Error(),
			reqID,
		)
		problem.MissingDependencies = depErr.MissingDependencies
		problem.ActiveDependents = depErr.ActiveDependents
		return problem
	}

	var limitErr *entitlements.PlanLimitExceededError
	if errors.As(err, &limitErr) {
		cur := limitErr.CurrentUsage
		maxAllowed := limitErr.MaxAllowed
		problem := NewProblem(
			http.StatusForbidden,
			"PLAN_LIMIT_EXCEEDED",
			"plan-limit-exceeded",
			limitErr.Error(),
			reqID,
		)
		problem.LimitKey = string(limitErr.LimitKey)
		problem.CurrentUsage = &cur
		problem.MaxAllowed = &maxAllowed
		return problem
	}

	var valErr *entitlements.ValidationError
	if errors.As(err, &valErr) {
		return NewProblem(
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
	}

	switch {
	case errors.Is(err, entitlements.ErrIdempotencyKeyConflict):
		return NewProblem(
			http.StatusConflict,
			"IDEMPOTENCY_KEY_CONFLICT",
			"idempotency-key-conflict",
			"A chave de idempotência já foi utilizada com payload divergente ou está em processamento concorrente.",
			reqID,
		)
	case errors.Is(err, entitlements.ErrTenantNotFound):
		return NewProblem(
			http.StatusNotFound,
			"NOT_FOUND",
			"not-found",
			"Tenant não encontrado.",
			reqID,
		)
	case errors.Is(err, entitlements.ErrModuleDependencyConflict):
		return NewProblem(
			http.StatusConflict,
			"MODULE_DEPENDENCY_CONFLICT",
			"module-dependency-conflict",
			err.Error(),
			reqID,
		)
	case errors.Is(err, entitlements.ErrPlanLimitExceeded):
		return NewProblem(
			http.StatusForbidden,
			"PLAN_LIMIT_EXCEEDED",
			"plan-limit-exceeded",
			err.Error(),
			reqID,
		)
	case errors.Is(err, entitlements.ErrValidation):
		return NewProblem(
			http.StatusUnprocessableEntity,
			"VALIDATION_ERROR",
			"validation-error",
			"Os dados informados são inválidos.",
			reqID,
		)
	default:
		return NewProblem(
			http.StatusInternalServerError,
			"INTERNAL_ERROR",
			"internal-error",
			"Erro interno ao processar operação de entitlements.",
			reqID,
		)
	}
}

func registerEntitlementsRoutes(api huma.API, opts ServerOptions, logger *slog.Logger) {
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
		OperationID: "list-tenant-modules",
		Method:      http.MethodGet,
		Path:        "/api/v1/modules",
		Summary:     "Lista módulos, limites comerciais e uso do tenant autenticado",
		Description: "Retorna o catálogo efetivo de módulos do tenant (contracted_enabled, operational_enabled, effective_enabled e dependências), além do resumo de assinatura, plan_limits e uso agregado.",
		Tags:        []string{"Modules"},
		Middlewares: huma.Middlewares{
			authMW,
			accessMW,
			modCore,
		},
	}, func(ctx context.Context, _ *SessionHeaderHTTPInput) (*TenantModulesHTTPOutput, error) {
		if opts.ModulesService == nil {
			return nil, MapEntitlementsError(ctx, entitlements.ErrNotImplemented)
		}
		access, ok := platformauth.AccessContextFromContext(ctx)
		if !ok {
			return nil, mapAuthError(ctx, platformauth.ErrSessionRevoked)
		}
		view, err := opts.ModulesService.GetTenantModules(ctx, access.TenantID)
		if err != nil {
			return nil, MapEntitlementsError(ctx, err)
		}
		return toTenantModulesHTTPOutput(view), nil
	})

	huma.Register(api, huma.Operation{
		OperationID: "internal-update-tenant-entitlements",
		Method:      http.MethodPut,
		Path:        "/internal/v1/tenants/{tenantId}/entitlements",
		Summary:     "Atualiza plano, limites, status e módulos de um tenant (interno SaaS)",
		Description: "Rota administrativa interna via OIDC/IAM executada no pool odontobit_provisioner com idempotência transacional e trilha dupla append-only.",
		Hidden:      true,
		Middlewares: huma.Middlewares{
			InternalAuthMiddleware(api, opts.InternalTokenVerifier, logger),
		},
	}, func(ctx context.Context, input *updateTenantEntitlementsHTTPInput) (*updateTenantEntitlementsHTTPOutput, error) {
		if opts.AdminEntitlementsService == nil {
			return nil, MapEntitlementsError(ctx, entitlements.ErrNotImplemented)
		}
		tenantID, parseErr := uuid.Parse(strings.TrimSpace(input.TenantID))
		if parseErr != nil || tenantID == uuid.Nil {
			return nil, MapEntitlementsError(ctx, &entitlements.ValidationError{
				Field:   "tenantId",
				Message: "Identificador tenantId deve ser um UUID válido.",
			})
		}

		principal, _ := InternalPrincipalFromContext(ctx)
		res, err := opts.AdminEntitlementsService.UpdateTenantEntitlements(
			ctx,
			entitlements.OperatorContext{
				Email:     principal.Email,
				IPAddress: principal.IPAddress,
			},
			tenantID,
			input.IdempotencyKey,
			input.Body,
		)
		if err != nil {
			return nil, MapEntitlementsError(ctx, err)
		}
		return &updateTenantEntitlementsHTTPOutput{Body: res}, nil
	})
}

func toTenantModulesHTTPOutput(view entitlements.TenantModulesView) *TenantModulesHTTPOutput {
	out := &TenantModulesHTTPOutput{}
	out.Body.PlanCode = view.PlanCode
	out.Body.TenantStatus = view.TenantStatus
	out.Body.PlanLimits = platformauth.BootstrapPlanLimits{
		MaxActiveDentists:   view.PlanLimits.MaxActiveDentists,
		MaxActiveUsers:      view.PlanLimits.MaxActiveUsers,
		MaxUnits:            view.PlanLimits.MaxUnits,
		MaxStorageBytes:     view.PlanLimits.MaxStorageBytes,
		MaxPatients:         view.PlanLimits.MaxPatients,
		MaxFiles:            view.PlanLimits.MaxFiles,
		AllowQuotaExpansion: view.PlanLimits.AllowQuotaExpansion,
	}
	out.Body.Usage = TenantUsageDTO{
		ActiveDentists:   view.Usage.ActiveDentists,
		ActiveUsers:      view.Usage.ActiveUsers,
		ActiveUnits:      view.Usage.ActiveUnits,
		StorageUsedBytes: view.Usage.StorageUsedBytes,
	}
	modules := make([]ModuleEntitlementDTO, 0, len(view.Modules))
	for _, m := range view.Modules {
		deps := m.Dependencies
		if deps == nil {
			deps = []string{}
		}
		modules = append(modules, ModuleEntitlementDTO{
			Code:               m.Code,
			IsBase:             m.IsBase,
			ContractedEnabled:  m.ContractedEnabled,
			OperationalEnabled: m.OperationalEnabled,
			EffectiveEnabled:   m.EffectiveEnabled,
			Dependencies:       deps,
			LimitsJSON:         m.LimitsJSON,
			ValidUntil:         m.ValidUntil,
		})
	}
	out.Body.Modules = modules
	return out
}
