package provisioning

import (
	"context"
	"net/http"

	"github.com/danielgtaylor/huma/v2"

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

// RegisterInternalRoutes registra as rotas /internal/v1/* no Huma v2 com Hidden: true para nunca expô-las no openapi.yaml público.
func RegisterInternalRoutes(api huma.API, authMiddleware func(huma.Context, func(huma.Context)), _ UseCase) {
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
	}, func(ctx context.Context, _ *provisionTenantHTTPInput) (*provisionTenantHTTPOutput, error) {
		return nil, platformhttp.NewProblem(
			http.StatusNotImplemented,
			"NOT_IMPLEMENTED",
			"not-implemented",
			"Endpoint interno de provisionamento ainda não implementado.",
			platformhttp.RequestIDFromContext(ctx),
		)
	})

	huma.Register(api, huma.Operation{
		OperationID: "internal-list-tenants",
		Method:      http.MethodGet,
		Path:        "/internal/v1/tenants",
		Hidden:      true,
		Middlewares: mws,
	}, func(ctx context.Context, _ *listTenantsHTTPInput) (*listTenantsHTTPOutput, error) {
		return nil, platformhttp.NewProblem(
			http.StatusNotImplemented,
			"NOT_IMPLEMENTED",
			"not-implemented",
			"Endpoint interno de listagem de tenants ainda não implementado.",
			platformhttp.RequestIDFromContext(ctx),
		)
	})

	huma.Register(api, huma.Operation{
		OperationID: "internal-get-tenant",
		Method:      http.MethodGet,
		Path:        "/internal/v1/tenants/{tenantId}",
		Hidden:      true,
		Middlewares: mws,
	}, func(ctx context.Context, _ *getTenantHTTPInput) (*getTenantHTTPOutput, error) {
		return nil, platformhttp.NewProblem(
			http.StatusNotImplemented,
			"NOT_IMPLEMENTED",
			"not-implemented",
			"Endpoint interno de detalhe de tenant ainda não implementado.",
			platformhttp.RequestIDFromContext(ctx),
		)
	})

	huma.Register(api, huma.Operation{
		OperationID: "internal-send-email-task",
		Method:      http.MethodPost,
		Path:        "/internal/v1/tasks/send-email",
		Hidden:      true,
		Middlewares: mws,
	}, func(ctx context.Context, _ *sendEmailHTTPInput) (*sendEmailHTTPOutput, error) {
		return nil, platformhttp.NewProblem(
			http.StatusNotImplemented,
			"NOT_IMPLEMENTED",
			"not-implemented",
			"Worker interno de envio de e-mail ainda não implementado.",
			platformhttp.RequestIDFromContext(ctx),
		)
	})
}
