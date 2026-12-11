package platformhttp

import (
	"context"
	"errors"
	"log/slog"
	"net/http"
	"time"

	"github.com/danielgtaylor/huma/v2"

	platformauth "github.com/raffsalvetti/odontobit/services/api/internal/platform/auth"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/idp"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/ratelimit"
)

const (
	// MetadataAllowInReadOnly marca operações permitidas quando tenants.status = 'READ_ONLY' (RN-MOD-004, ADR-0003).
	// Também libera rotas de exportação legal em READ_ONLY mesmo com aceite pendente de Termos/DPA.
	MetadataAllowInReadOnly = "AllowInReadOnly"
	// MetadataSkipSessionCheck marca a exceção de bootstrap (POST /api/v1/auth/sessions) que não exige X-Session-Id.
	MetadataSkipSessionCheck = "SkipSessionCheck"
	// MetadataAllowPasswordExpired marca rotas liberadas sob o gate PASSWORD_EXPIRED (me, password, logout).
	MetadataAllowPasswordExpired = "AllowPasswordExpired"
	// MetadataAllowLegalAcceptancePending marca rotas liberadas sob o gate LEGAL_ACCEPTANCE_REQUIRED (me, legal-acceptances, logout).
	MetadataAllowLegalAcceptancePending = "AllowLegalAcceptancePending"
)

// RateLimitConfig define parâmetros configuráveis de janela e teto para middlewares de rate limiting.
type RateLimitConfig struct {
	Limit  int
	Window time.Duration
}

// AccessContextMiddlewareConfig configura o middleware de sessão, gates transversais, módulos e RBAC (ADR-0003).
type AccessContextMiddlewareConfig struct {
	Store          platformauth.AccessContextStore
	ThrottleWindow time.Duration
	LegalConfig    platformauth.LegalDocumentsConfig
	AppEnv         string
	Logger         *slog.Logger
}

// AuthMiddleware valida o ID Token Bearer via Identity Platform e extrai exclusivamente firebase_uid, tid e uid (ADR-0003).
func AuthMiddleware(api huma.API, _ idp.TokenVerifier, logger *slog.Logger) func(ctx huma.Context, next func(huma.Context)) {
	if logger == nil {
		logger = slog.Default()
	}

	return func(ctx huma.Context, _ func(huma.Context)) {
		writeProblemToHuma(api, ctx, logger, NewProblem(
			http.StatusNotImplemented,
			"NOT_IMPLEMENTED",
			"not-implemented",
			"AuthMiddleware não implementado.",
			RequestIDFromContext(ctx.Context()),
		))
	}
}

// AccessContextMiddleware carrega sessão, tenant, unidade, módulos e RBAC do PostgreSQL e aplica os 5 gates na precedência da ADR-0003.
func AccessContextMiddleware(api huma.API, cfg AccessContextMiddlewareConfig) func(ctx huma.Context, next func(huma.Context)) {
	logger := cfg.Logger
	if logger == nil {
		logger = slog.Default()
	}

	return func(ctx huma.Context, _ func(huma.Context)) {
		writeProblemToHuma(api, ctx, logger, NewProblem(
			http.StatusNotImplemented,
			"NOT_IMPLEMENTED",
			"not-implemented",
			"AccessContextMiddleware não implementado.",
			RequestIDFromContext(ctx.Context()),
		))
	}
}

// RequireModule bloqueia rotas cujo módulo não esteja efetivamente ativo no tenant com 403 MODULE_DISABLED (RF-MOD-004).
func RequireModule(api huma.API, _ string, logger *slog.Logger) func(ctx huma.Context, next func(huma.Context)) {
	if logger == nil {
		logger = slog.Default()
	}

	return func(ctx huma.Context, _ func(huma.Context)) {
		writeProblemToHuma(api, ctx, logger, NewProblem(
			http.StatusNotImplemented,
			"NOT_IMPLEMENTED",
			"not-implemented",
			"RequireModule não implementado.",
			RequestIDFromContext(ctx.Context()),
		))
	}
}

// RbacGuard aplica autorização deny-by-default com efeito imediato a partir do AccessContext (RN-PER-002, RN-PER-003).
func RbacGuard(api huma.API, _ string, logger *slog.Logger) func(ctx huma.Context, next func(huma.Context)) {
	if logger == nil {
		logger = slog.Default()
	}

	return func(ctx huma.Context, _ func(huma.Context)) {
		writeProblemToHuma(api, ctx, logger, NewProblem(
			http.StatusNotImplemented,
			"NOT_IMPLEMENTED",
			"not-implemented",
			"RbacGuard não implementado.",
			RequestIDFromContext(ctx.Context()),
		))
	}
}

func authRateLimitMiddleware(_ huma.API, _ ratelimit.Limiter, _ string, _ RateLimitConfig, _ string, _ *slog.Logger) func(ctx huma.Context, next func(huma.Context)) {
	return func(ctx huma.Context, next func(huma.Context)) {
		// Stub da fase Red: delega ao próximo middleware (AuthMiddleware retorna 501).
		next(ctx)
	}
}

// NewModuleDisabledProblem constrói um erro RFC 9457 403 MODULE_DISABLED populando o campo module.
func NewModuleDisabledProblem(requestID, moduleCode string) *ProblemDetail {
	problem := NewProblem(
		http.StatusForbidden,
		"MODULE_DISABLED",
		"module-disabled",
		"O módulo "+moduleCode+" não está ativo para esta clínica.",
		requestID,
	)
	problem.Module = moduleCode
	return problem
}

func writeProblemToHuma(api huma.API, ctx huma.Context, logger *slog.Logger, problem *ProblemDetail) {
	if problem == nil {
		return
	}
	ctx.SetHeader("Content-Type", problemCT)
	ctx.SetStatus(problem.Status)
	if err := api.Marshal(ctx.BodyWriter(), problemCT, problem); err != nil {
		logger.Error("falha ao serializar resposta RFC 9457 no Huma",
			slog.String("request_id", problem.RequestID),
			slog.String("error", err.Error()),
		)
	}
}

func mapAuthError(ctx context.Context, err error) *ProblemDetail {
	reqID := RequestIDFromContext(ctx)

	if errors.Is(err, platformauth.ErrNotImplemented) {
		return NewProblem(
			http.StatusNotImplemented,
			"NOT_IMPLEMENTED",
			"not-implemented",
			"Operação ainda não implementada.",
			reqID,
		)
	}

	var valErr *platformauth.ValidationError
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

	var modErr *platformauth.ModuleDisabledError
	if errors.As(err, &modErr) {
		return NewModuleDisabledProblem(reqID, modErr.ModuleCode)
	}

	switch {
	case errors.Is(err, platformauth.ErrAuthTokenInvalid):
		return NewProblem(http.StatusUnauthorized, "AUTH_TOKEN_INVALID", "auth-token-invalid", "Token de autenticação inválido ou expirado.", reqID)
	case errors.Is(err, platformauth.ErrSessionRevoked):
		return NewProblem(http.StatusUnauthorized, "SESSION_REVOKED", "session-revoked", "Sessão revogada ou expirada. Faça login novamente.", reqID)
	case errors.Is(err, platformauth.ErrEmailNotVerified):
		return NewProblem(http.StatusForbidden, "EMAIL_NOT_VERIFIED", "email-not-verified", "É necessário verificar seu endereço de e-mail antes de iniciar a sessão.", reqID)
	case errors.Is(err, platformauth.ErrTenantSuspended):
		return NewProblem(http.StatusForbidden, "TENANT_SUSPENDED", "tenant-suspended", "A assinatura desta clínica está pendente de ativação ou suspensa.", reqID)
	case errors.Is(err, platformauth.ErrTenantReadOnly):
		return NewProblem(http.StatusForbidden, "TENANT_READ_ONLY", "tenant-read-only", "A assinatura desta clínica está em modo somente leitura.", reqID)
	case errors.Is(err, platformauth.ErrPasswordExpired):
		return NewProblem(http.StatusForbidden, "PASSWORD_EXPIRED", "password-expired", "Sua senha expirou e precisa ser alterada antes de continuar.", reqID)
	case errors.Is(err, platformauth.ErrLegalAcceptanceRequired):
		return NewProblem(http.StatusForbidden, "LEGAL_ACCEPTANCE_REQUIRED", "legal-acceptance-required", "O aceite dos Termos de Uso e DPA vigentes é obrigatório para continuar.", reqID)
	case errors.Is(err, platformauth.ErrPermissionDenied):
		return NewProblem(http.StatusForbidden, "PERMISSION_DENIED", "permission-denied", "Você não possui permissão para executar esta operação.", reqID)
	case errors.Is(err, platformauth.ErrValidation):
		return NewProblem(http.StatusUnprocessableEntity, "VALIDATION_ERROR", "validation-error", "Os dados informados são inválidos.", reqID)
	default:
		return NewProblem(http.StatusInternalServerError, "INTERNAL_ERROR", "internal-error", "Erro interno ao processar operação de autenticação.", reqID)
	}
}
