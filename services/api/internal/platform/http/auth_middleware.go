package platformhttp

import (
	"context"
	"errors"
	"log/slog"
	"math"
	"net/http"
	"strconv"
	"strings"
	"time"

	"github.com/danielgtaylor/huma/v2"
	"github.com/google/uuid"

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
func AuthMiddleware(api huma.API, verifier idp.TokenVerifier, logger *slog.Logger) func(ctx huma.Context, next func(huma.Context)) {
	return authMiddlewareWithEnv(api, verifier, "", logger)
}

func authMiddlewareWithEnv(api huma.API, verifier idp.TokenVerifier, appEnv string, logger *slog.Logger) func(ctx huma.Context, next func(huma.Context)) {
	if logger == nil {
		logger = slog.Default()
	}

	return func(ctx huma.Context, next func(huma.Context)) {
		if verifier == nil {
			writeProblemToHuma(api, ctx, logger, mapAuthError(ctx.Context(), platformauth.ErrAuthTokenInvalid))
			return
		}

		token, ok := extractBearerToken(ctx.Header("Authorization"))
		if !ok {
			writeProblemToHuma(api, ctx, logger, mapAuthError(ctx.Context(), platformauth.ErrAuthTokenInvalid))
			return
		}

		verified, err := verifier.VerifyIDToken(ctx.Context(), token)
		if err != nil {
			writeProblemToHuma(api, ctx, logger, mapAuthError(ctx.Context(), platformauth.ErrAuthTokenInvalid))
			return
		}

		firebaseUID := strings.TrimSpace(verified.FirebaseUID)
		tenantID, err := uuid.Parse(strings.TrimSpace(verified.TenantID))
		if err != nil || tenantID == uuid.Nil || firebaseUID == "" {
			writeProblemToHuma(api, ctx, logger, mapAuthError(ctx.Context(), platformauth.ErrAuthTokenInvalid))
			return
		}

		userID, err := uuid.Parse(strings.TrimSpace(verified.UserID))
		if err != nil || userID == uuid.Nil {
			writeProblemToHuma(api, ctx, logger, mapAuthError(ctx.Context(), platformauth.ErrAuthTokenInvalid))
			return
		}

		claims := platformauth.Claims{
			FirebaseUID:   firebaseUID,
			Email:         strings.TrimSpace(verified.Email),
			EmailVerified: verified.EmailVerified,
			TenantID:      tenantID,
			UserID:        userID,
			AuthTime:      verified.AuthTime,
		}
		meta := platformauth.RequestMeta{
			IPAddress: extractClientIP(ctx, appEnv),
			UserAgent: strings.TrimSpace(ctx.Header("User-Agent")),
		}

		goCtx := platformauth.WithClaims(ctx.Context(), claims)
		goCtx = WithRequestMeta(goCtx, meta)
		next(huma.WithContext(ctx, goCtx))
	}
}

// AccessContextMiddleware carrega sessão, tenant, unidade, módulos e RBAC do PostgreSQL e aplica os 5 gates na precedência da ADR-0003.
func AccessContextMiddleware(api huma.API, cfg AccessContextMiddlewareConfig) func(ctx huma.Context, next func(huma.Context)) {
	logger := cfg.Logger
	if logger == nil {
		logger = slog.Default()
	}
	throttleWindow := cfg.ThrottleWindow
	if throttleWindow <= 0 {
		throttleWindow = platformauth.DefaultSessionThrottleWindow
	}

	return func(ctx huma.Context, next func(huma.Context)) {
		claims, ok := platformauth.ClaimsFromContext(ctx.Context())
		if !ok {
			writeProblemToHuma(api, ctx, logger, mapAuthError(ctx.Context(), platformauth.ErrAuthTokenInvalid))
			return
		}
		if cfg.Store == nil {
			writeProblemToHuma(api, ctx, logger, mapAuthError(ctx.Context(), platformauth.ErrNotImplemented))
			return
		}

		op := ctx.Operation()
		skipSession := hasBoolMetadata(op, MetadataSkipSessionCheck)

		var sessionID *uuid.UUID
		if !skipSession {
			if rawSessionID := strings.TrimSpace(ctx.Header("X-Session-Id")); rawSessionID != "" {
				if parsed, parseErr := uuid.Parse(rawSessionID); parseErr == nil && parsed != uuid.Nil {
					sessionID = &parsed
				}
			}
		}

		var requestedUnitID *uuid.UUID
		invalidUnitHeader := false
		if rawUnitID := strings.TrimSpace(ctx.Header("X-Unit-Id")); rawUnitID != "" {
			parsed, parseErr := uuid.Parse(rawUnitID)
			if parseErr != nil || parsed == uuid.Nil {
				invalidUnitHeader = true
			} else {
				requestedUnitID = &parsed
			}
		}

		meta := platformauth.RequestMeta{
			IPAddress: extractClientIP(ctx, cfg.AppEnv),
			UserAgent: strings.TrimSpace(ctx.Header("User-Agent")),
		}

		access, err := cfg.Store.LoadAccessContext(ctx.Context(), platformauth.LoadAccessContextInput{
			Claims:          claims,
			SessionID:       sessionID,
			RequestedUnitID: requestedUnitID,
			ThrottleWindow:  throttleWindow,
			LegalConfig:     cfg.LegalConfig,
			RequestMeta:     meta,
		})
		if err != nil {
			if isUnexpectedAccessError(err) {
				logger.Error("falha ao carregar contexto de acesso no PostgreSQL",
					slog.String("request_id", RequestIDFromContext(ctx.Context())),
					slog.String("error", err.Error()),
				)
			}
			writeProblemToHuma(api, ctx, logger, mapAuthError(ctx.Context(), err))
			return
		}

		if gateErr := evaluateAccessGates(op, access, skipSession, invalidUnitHeader); gateErr != nil {
			writeProblemToHuma(api, ctx, logger, mapAuthError(ctx.Context(), gateErr))
			return
		}

		access.RequestMeta = meta
		goCtx := platformauth.WithAccessContext(ctx.Context(), access)
		goCtx = WithRequestMeta(goCtx, meta)
		next(huma.WithContext(ctx, goCtx))
	}
}

// RequireModule bloqueia rotas cujo módulo não esteja efetivamente ativo no tenant com 403 MODULE_DISABLED (RF-MOD-004).
func RequireModule(api huma.API, moduleCode string, logger *slog.Logger) func(ctx huma.Context, next func(huma.Context)) {
	if logger == nil {
		logger = slog.Default()
	}

	return func(ctx huma.Context, next func(huma.Context)) {
		access, ok := platformauth.AccessContextFromContext(ctx.Context())
		if !ok {
			writeProblemToHuma(api, ctx, logger, mapAuthError(ctx.Context(), platformauth.ErrSessionRevoked))
			return
		}
		if !access.HasModule(moduleCode) {
			writeProblemToHuma(api, ctx, logger, NewModuleDisabledProblem(RequestIDFromContext(ctx.Context()), moduleCode))
			return
		}
		next(ctx)
	}
}

// RequireModules bloqueia rotas quando qualquer um dos módulos exigidos não estiver efetivamente ativo no tenant,
// retornando RFC 9457 403 MODULE_DISABLED indicando o primeiro módulo desativado (RF-MOD-004, ADR-0008).
func RequireModules(api huma.API, logger *slog.Logger, moduleCodes ...string) func(ctx huma.Context, next func(huma.Context)) {
	if logger == nil {
		logger = slog.Default()
	}

	return func(ctx huma.Context, next func(huma.Context)) {
		access, ok := platformauth.AccessContextFromContext(ctx.Context())
		if !ok {
			writeProblemToHuma(api, ctx, logger, mapAuthError(ctx.Context(), platformauth.ErrSessionRevoked))
			return
		}
		for _, code := range moduleCodes {
			norm := strings.ToUpper(strings.TrimSpace(code))
			if norm == "" {
				continue
			}
			if !access.HasModule(norm) {
				writeProblemToHuma(api, ctx, logger, NewModuleDisabledProblem(RequestIDFromContext(ctx.Context()), norm))
				return
			}
		}
		next(ctx)
	}
}

// RbacGuard aplica autorização deny-by-default com efeito imediato a partir do AccessContext (RN-PER-002, RN-PER-003).
func RbacGuard(api huma.API, permission string, logger *slog.Logger) func(ctx huma.Context, next func(huma.Context)) {
	if logger == nil {
		logger = slog.Default()
	}

	return func(ctx huma.Context, next func(huma.Context)) {
		access, ok := platformauth.AccessContextFromContext(ctx.Context())
		if !ok {
			writeProblemToHuma(api, ctx, logger, mapAuthError(ctx.Context(), platformauth.ErrSessionRevoked))
			return
		}
		if !access.HasPermission(permission) {
			writeProblemToHuma(api, ctx, logger, mapAuthError(ctx.Context(), platformauth.ErrPermissionDenied))
			return
		}
		next(ctx)
	}
}

func authRateLimitMiddleware(api huma.API, limiter ratelimit.Limiter, keyPrefix string, cfg RateLimitConfig, appEnv string, logger *slog.Logger) func(ctx huma.Context, next func(huma.Context)) {
	if logger == nil {
		logger = slog.Default()
	}

	return func(ctx huma.Context, next func(huma.Context)) {
		if limiter == nil || cfg.Limit <= 0 || cfg.Window <= 0 {
			next(ctx)
			return
		}

		clientIP := extractClientIP(ctx, appEnv)
		decision, err := limiter.Allow(ctx.Context(), keyPrefix+clientIP, cfg.Limit, cfg.Window)
		if err != nil {
			logger.Error("falha ao avaliar rate limit de autenticação",
				slog.String("request_id", RequestIDFromContext(ctx.Context())),
				slog.String("error", err.Error()),
			)
			writeProblemToHuma(api, ctx, logger, NewProblem(
				http.StatusServiceUnavailable,
				"SERVICE_UNAVAILABLE",
				"service-unavailable",
				"Serviço temporariamente indisponível.",
				RequestIDFromContext(ctx.Context()),
			))
			return
		}

		if !decision.Allowed {
			retrySeconds := int(math.Ceil(decision.RetryAfter.Seconds()))
			if retrySeconds < 1 {
				retrySeconds = 1
			}
			ctx.SetHeader("Retry-After", strconv.Itoa(retrySeconds))
			writeProblemToHuma(api, ctx, logger, NewProblem(
				http.StatusTooManyRequests,
				"RATE_LIMIT_EXCEEDED",
				"rate-limit-exceeded",
				"Limite de requisições excedido. Tente novamente em instantes.",
				RequestIDFromContext(ctx.Context()),
			))
			return
		}

		next(ctx)
	}
}

func evaluateAccessGates(op *huma.Operation, access platformauth.AccessContext, skipSession, invalidUnitHeader bool) error {
	// 1. Status do tenant e da conta do usuário (ADR-0003).
	if access.TenantStatus == platformauth.TenantStatusPendingPayment || access.TenantStatus == platformauth.TenantStatusSuspended {
		return platformauth.ErrTenantSuspended
	}
	if access.UserStatus != platformauth.UserStatusActive {
		return platformauth.ErrPermissionDenied
	}

	// 2. Sessão ativa em user_sessions (401 SESSION_REVOKED).
	if !skipSession && !access.SessionValid {
		return platformauth.ErrSessionRevoked
	}

	if invalidUnitHeader {
		return platformauth.ErrPermissionDenied
	}

	// 3. Expiração opcional de senha (403 PASSWORD_EXPIRED).
	if access.PasswordExpired && !hasBoolMetadata(op, MetadataAllowPasswordExpired) {
		return platformauth.ErrPasswordExpired
	}

	// 4. Aceite pendente de Termos/DPA (403 LEGAL_ACCEPTANCE_REQUIRED),
	// preservando rotas AllowInReadOnly de exportação legal quando em READ_ONLY.
	if len(access.PendingLegalAcceptances) > 0 {
		allowedPending := hasBoolMetadata(op, MetadataAllowLegalAcceptancePending)
		allowedInReadOnly := access.TenantStatus == platformauth.TenantStatusReadOnly && hasBoolMetadata(op, MetadataAllowInReadOnly)
		if !allowedPending && !allowedInReadOnly {
			return platformauth.ErrLegalAcceptanceRequired
		}
	}

	// 5. Modo somente leitura (403 TENANT_READ_ONLY — RN-MOD-004).
	if access.TenantStatus == platformauth.TenantStatusReadOnly {
		method := ""
		if op != nil {
			method = op.Method
		}
		if method != http.MethodGet && method != http.MethodHead && !hasBoolMetadata(op, MetadataAllowInReadOnly) {
			return platformauth.ErrTenantReadOnly
		}
	}

	return nil
}

func hasBoolMetadata(op *huma.Operation, key string) bool {
	if op == nil || op.Metadata == nil {
		return false
	}
	val, ok := op.Metadata[key].(bool)
	return ok && val
}

func isUnexpectedAccessError(err error) bool {
	return !errors.Is(err, platformauth.ErrAuthTokenInvalid) &&
		!errors.Is(err, platformauth.ErrSessionRevoked) &&
		!errors.Is(err, platformauth.ErrTenantSuspended) &&
		!errors.Is(err, platformauth.ErrTenantReadOnly) &&
		!errors.Is(err, platformauth.ErrPasswordExpired) &&
		!errors.Is(err, platformauth.ErrLegalAcceptanceRequired) &&
		!errors.Is(err, platformauth.ErrPermissionDenied)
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
