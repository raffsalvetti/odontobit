package provisioning

import (
	"context"
	"errors"
	"net/http"
	"strings"

	"github.com/danielgtaylor/huma/v2"
	"github.com/google/uuid"

	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/entitlements"
	platformhttp "github.com/raffsalvetti/odontobit/services/api/internal/platform/http"
)

type provisionTenantHTTPInput struct {
	IdempotencyKey string `header:"Idempotency-Key" doc:"Chave de idempotência obrigatória para provisionamento."`
	Body           ProvisionTenantRequest
}

type provisionTenantHTTPOutput struct {
	Status int
	Body   ProvisionTenantResult
}

type listTenantsHTTPInput struct {
	Limit int `query:"limit" doc:"Quantidade máxima de itens por página (padrão 20, máximo 100)."`
	Page  int `query:"page" doc:"Página da listagem administrativa (inicia em 1)."`
}

type listTenantsHTTPOutput struct {
	Body ListTenantsResult
}

type getTenantHTTPInput struct {
	TenantID string `path:"tenantId" doc:"UUID do tenant consultado."`
}

type getTenantHTTPOutput struct {
	Body TenantAdminSummary
}

type sendEmailHTTPInput struct {
	IdempotencyKey string `header:"Idempotency-Key" doc:"Chave de idempotência obrigatória do worker de e-mail."`
	Body           SendEmailRequest
}

type sendEmailHTTPOutput struct {
	Body SendEmailResult
}

type listProvisioningRequestsHTTPInput struct {
	Status string `query:"status" doc:"Filtro opcional de status (PENDING, DB_PROVISIONED, COMPLETED)."`
	Limit  int    `query:"limit" doc:"Quantidade máxima de itens (padrão 20, máximo 100)."`
	Page   int    `query:"page" doc:"Página da listagem (inicia em 1)."`
}

type listProvisioningRequestsHTTPOutput struct {
	Body ListProvisioningRequestsResult
}

type reconcileProvisioningHTTPInput struct {
	IdempotencyKey string `path:"idempotencyKey" doc:"Chave de idempotência da solicitação em provisioning_requests."`
	Body           ReconcileProvisioningRequestBody
}

type reconcileProvisioningHTTPOutput struct {
	Body ProvisionTenantResult
}

type updateTenantStatusHTTPInput struct {
	TenantID string `path:"tenantId" doc:"UUID do tenant alvo."`
	Body     UpdateTenantStatusRequest
}

type updateTenantStatusHTTPOutput struct {
	Body TenantAdminSummary
}

// RegisterInternalRoutes registra as rotas /internal/v1/* no Huma v2 com Hidden: true para nunca expô-las no openapi.yaml público.
func RegisterInternalRoutes(api huma.API, authMiddleware func(huma.Context, func(huma.Context)), useCase UseCase) {
	var mws huma.Middlewares
	if authMiddleware != nil {
		mws = huma.Middlewares{authMiddleware}
	}

	huma.Register(api, huma.Operation{
		OperationID:   "internal-provision-tenant",
		Method:        http.MethodPost,
		Path:          "/internal/v1/tenants/provision",
		DefaultStatus: http.StatusCreated,
		Hidden:        true,
		Middlewares:   mws,
	}, func(ctx context.Context, input *provisionTenantHTTPInput) (*provisionTenantHTTPOutput, error) {
		if strings.TrimSpace(input.IdempotencyKey) == "" {
			return nil, validationProblem(ctx, "Idempotency-Key", "Cabeçalho Idempotency-Key é obrigatório.")
		}
		if strings.TrimSpace(input.Body.Reason) == "" {
			return nil, validationProblem(ctx, "reason", "Justificativa reason é obrigatória.")
		}
		if useCase == nil {
			return nil, serviceUnavailableProblem(ctx)
		}

		res, err := useCase.ProvisionTenant(ctx, operatorFromContext(ctx), input.IdempotencyKey, input.Body)
		if err != nil {
			return nil, mapProvisioningError(ctx, err)
		}

		status := http.StatusOK
		if res.Created {
			status = http.StatusCreated
		}
		return &provisionTenantHTTPOutput{
			Status: status,
			Body:   res,
		}, nil
	})

	huma.Register(api, huma.Operation{
		OperationID: "internal-list-tenants",
		Method:      http.MethodGet,
		Path:        "/internal/v1/tenants",
		Hidden:      true,
		Middlewares: mws,
	}, func(ctx context.Context, input *listTenantsHTTPInput) (*listTenantsHTTPOutput, error) {
		if useCase == nil {
			return nil, serviceUnavailableProblem(ctx)
		}

		res, err := useCase.ListTenants(ctx, operatorFromContext(ctx), input.Limit, input.Page)
		if err != nil {
			return nil, mapProvisioningError(ctx, err)
		}

		return &listTenantsHTTPOutput{Body: res}, nil
	})

	huma.Register(api, huma.Operation{
		OperationID: "internal-get-tenant",
		Method:      http.MethodGet,
		Path:        "/internal/v1/tenants/{tenantId}",
		Hidden:      true,
		Middlewares: mws,
	}, func(ctx context.Context, input *getTenantHTTPInput) (*getTenantHTTPOutput, error) {
		tenantID, parseErr := uuid.Parse(strings.TrimSpace(input.TenantID))
		if parseErr != nil {
			return nil, validationProblem(ctx, "tenantId", "Identificador tenantId deve ser um UUID válido.")
		}
		if useCase == nil {
			return nil, serviceUnavailableProblem(ctx)
		}

		res, err := useCase.GetTenant(ctx, operatorFromContext(ctx), tenantID)
		if err != nil {
			return nil, mapProvisioningError(ctx, err)
		}

		return &getTenantHTTPOutput{Body: res}, nil
	})

	huma.Register(api, huma.Operation{
		OperationID: "internal-send-email-task",
		Method:      http.MethodPost,
		Path:        "/internal/v1/tasks/send-email",
		Hidden:      true,
		Middlewares: mws,
	}, func(ctx context.Context, input *sendEmailHTTPInput) (*sendEmailHTTPOutput, error) {
		if strings.TrimSpace(input.IdempotencyKey) == "" {
			return nil, validationProblem(ctx, "Idempotency-Key", "Cabeçalho Idempotency-Key é obrigatório.")
		}
		if useCase == nil {
			return nil, serviceUnavailableProblem(ctx)
		}

		res, err := useCase.SendEmail(ctx, operatorFromContext(ctx), input.IdempotencyKey, input.Body)
		if err != nil {
			return nil, mapProvisioningError(ctx, err)
		}

		return &sendEmailHTTPOutput{Body: res}, nil
	})

	huma.Register(api, huma.Operation{
		OperationID: "internal-list-provisioning-requests",
		Method:      http.MethodGet,
		Path:        "/internal/v1/provisioning-requests",
		Hidden:      true,
		Middlewares: mws,
	}, func(ctx context.Context, input *listProvisioningRequestsHTTPInput) (*listProvisioningRequestsHTTPOutput, error) {
		if useCase == nil {
			return nil, serviceUnavailableProblem(ctx)
		}
		res, err := useCase.ListProvisioningRequests(ctx, operatorFromContext(ctx), input.Status, input.Limit, input.Page)
		if err != nil {
			return nil, mapProvisioningError(ctx, err)
		}
		return &listProvisioningRequestsHTTPOutput{Body: res}, nil
	})

	huma.Register(api, huma.Operation{
		OperationID: "internal-reconcile-provisioning-request",
		Method:      http.MethodPost,
		Path:        "/internal/v1/provisioning-requests/{idempotencyKey}/reconcile",
		Hidden:      true,
		Middlewares: mws,
	}, func(ctx context.Context, input *reconcileProvisioningHTTPInput) (*reconcileProvisioningHTTPOutput, error) {
		if useCase == nil {
			return nil, serviceUnavailableProblem(ctx)
		}
		res, err := useCase.ReconcileProvisioningRequest(ctx, operatorFromContext(ctx), input.IdempotencyKey, input.Body.Reason)
		if err != nil {
			return nil, mapProvisioningError(ctx, err)
		}
		return &reconcileProvisioningHTTPOutput{Body: res}, nil
	})

	huma.Register(api, huma.Operation{
		OperationID: "internal-update-tenant-status-fallback",
		Method:      http.MethodPatch,
		Path:        "/internal/v1/tenants/{tenantId}/status",
		Hidden:      true,
		Middlewares: mws,
	}, func(ctx context.Context, input *updateTenantStatusHTTPInput) (*updateTenantStatusHTTPOutput, error) {
		tenantID, parseErr := uuid.Parse(strings.TrimSpace(input.TenantID))
		if parseErr != nil {
			return nil, validationProblem(ctx, "tenantId", "Identificador tenantId deve ser um UUID válido.")
		}
		if useCase == nil {
			return nil, serviceUnavailableProblem(ctx)
		}
		res, err := useCase.UpdateTenantStatus(ctx, operatorFromContext(ctx), tenantID, input.Body)
		if err != nil {
			return nil, mapProvisioningError(ctx, err)
		}
		return &updateTenantStatusHTTPOutput{Body: res}, nil
	})
}

func operatorFromContext(ctx context.Context) OperatorContext {
	principal, _ := platformhttp.InternalPrincipalFromContext(ctx)
	return OperatorContext{
		Email:     principal.Email,
		IPAddress: principal.IPAddress,
	}
}

func validationProblem(ctx context.Context, field, detail string) *platformhttp.ProblemDetail {
	return platformhttp.NewProblem(
		http.StatusUnprocessableEntity,
		"VALIDATION_ERROR",
		"validation-error",
		detail,
		platformhttp.RequestIDFromContext(ctx),
		&huma.ErrorDetail{
			Location: field,
			Message:  detail,
		},
	)
}

func serviceUnavailableProblem(ctx context.Context) *platformhttp.ProblemDetail {
	return platformhttp.NewProblem(
		http.StatusServiceUnavailable,
		"SERVICE_UNAVAILABLE",
		"service-unavailable",
		"Serviço de gestão indisponível.",
		platformhttp.RequestIDFromContext(ctx),
	)
}

func mapProvisioningError(ctx context.Context, err error) *platformhttp.ProblemDetail {
	reqID := platformhttp.RequestIDFromContext(ctx)

	var valErr *ValidationError
	if errors.As(err, &valErr) {
		return validationProblem(ctx, valErr.Field, valErr.Message)
	}

	if errors.Is(err, entitlements.ErrModuleDependencyConflict) || errors.Is(err, entitlements.ErrValidation) {
		return platformhttp.MapEntitlementsError(ctx, err)
	}

	if errors.Is(err, ErrIdempotencyKeyConflict) {
		return platformhttp.NewProblem(
			http.StatusConflict,
			"IDEMPOTENCY_KEY_CONFLICT",
			"idempotency-key-conflict",
			"A chave de idempotência já foi utilizada com payload divergente ou está em processamento concorrente.",
			reqID,
		)
	}

	if errors.Is(err, ErrEmailAlreadyInUseOtherTenant) {
		return platformhttp.NewProblem(
			http.StatusConflict,
			"EMAIL_ALREADY_IN_USE_OTHER_TENANT",
			"email-already-in-use-other-tenant",
			"O e-mail ou identidade informada já está vinculada a outra clínica ativa.",
			reqID,
		)
	}

	if errors.Is(err, ErrTenantNotFound) || errors.Is(err, ErrProvisioningRequestNotFound) {
		return platformhttp.NewProblem(
			http.StatusNotFound,
			"NOT_FOUND",
			"not-found",
			"Recurso administrativo não encontrado.",
			reqID,
		)
	}

	return platformhttp.NewProblem(
		http.StatusInternalServerError,
		"INTERNAL_ERROR",
		"internal-error",
		"Erro interno ao processar operação administrativa.",
		reqID,
	)
}
