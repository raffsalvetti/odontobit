package platformhttp

import (
	"context"
	"crypto/subtle"
	"errors"
	"fmt"
	"log/slog"
	"net/http"
	"strings"

	"github.com/danielgtaylor/huma/v2"
	"google.golang.org/api/idtoken"
)

const (
	// LocalDevOperatorEmail é o operator_email padrão gravado em platform_admin_audit_logs no modo local-static-token.
	LocalDevOperatorEmail = "local-dev@odontobit.local"
)

var (
	// ErrInternalAuthInvalid indica ausência, malformação ou expiração de token Bearer interno (401 AUTH_TOKEN_INVALID).
	ErrInternalAuthInvalid = errors.New("http: credencial interna inválida ou expirada")
	// ErrInternalAuthForbidden indica Service Account autenticada porém não autorizada (403 PERMISSION_DENIED).
	ErrInternalAuthForbidden = errors.New("http: service account não autorizada para rota interna")
)

type internalPrincipalCtxKey struct{}

// InternalPrincipal representa a identidade autenticada em chamadas internas (/internal/v1/*).
type InternalPrincipal struct {
	Email          string
	ServiceAccount string
	IPAddress      string
}

// InternalTokenVerifier valida tokens Bearer em rotas administrativas/workers internos (/internal/v1/*).
type InternalTokenVerifier interface {
	Verify(ctx context.Context, bearerToken string) (InternalPrincipal, error)
}

// OIDCClaims representa os campos mínimos extraídos de um token OIDC validado.
type OIDCClaims struct {
	Email         string
	EmailVerified bool
	Subject       string
	Audience      string
}

// OIDCValidator valida criptograficamente um ID Token OIDC contra a audience esperada.
type OIDCValidator func(ctx context.Context, rawToken, audience string) (OIDCClaims, error)

// WithInternalPrincipal associa o operador interno autenticado ao contexto da requisição.
func WithInternalPrincipal(ctx context.Context, principal InternalPrincipal) context.Context {
	return context.WithValue(ctx, internalPrincipalCtxKey{}, principal)
}

// InternalPrincipalFromContext recupera o operador interno autenticado a partir do contexto.
func InternalPrincipalFromContext(ctx context.Context) (InternalPrincipal, bool) {
	if ctx == nil {
		return InternalPrincipal{}, false
	}
	principal, ok := ctx.Value(internalPrincipalCtxKey{}).(InternalPrincipal)
	return principal, ok
}

type localStaticTokenVerifier struct {
	expectedToken string
}

// NewLocalStaticTokenVerifier cria um verificador de token estático exclusivo para APP_ENV=local (ADR-0009).
func NewLocalStaticTokenVerifier(expectedToken string) InternalTokenVerifier {
	return &localStaticTokenVerifier{
		expectedToken: strings.TrimSpace(expectedToken),
	}
}

func (v *localStaticTokenVerifier) Verify(_ context.Context, bearerToken string) (InternalPrincipal, error) {
	token := strings.TrimSpace(bearerToken)
	if v.expectedToken == "" || token == "" {
		return InternalPrincipal{}, ErrInternalAuthInvalid
	}
	if subtle.ConstantTimeCompare([]byte(token), []byte(v.expectedToken)) != 1 {
		return InternalPrincipal{}, ErrInternalAuthInvalid
	}
	return InternalPrincipal{
		Email:          LocalDevOperatorEmail,
		ServiceAccount: LocalDevOperatorEmail,
	}, nil
}

type oidcTokenVerifier struct {
	audience   string
	allowedSAs map[string]struct{}
	validator  OIDCValidator
}

// NewOIDCTokenVerifier cria um verificador OIDC/IAM exigindo audience e Service Account na allowlist.
func NewOIDCTokenVerifier(audience string, allowedServiceAccounts []string, validator OIDCValidator) InternalTokenVerifier {
	if validator == nil {
		validator = GoogleOIDCValidator
	}
	allowed := make(map[string]struct{}, len(allowedServiceAccounts))
	for _, sa := range allowedServiceAccounts {
		if normalized := strings.ToLower(strings.TrimSpace(sa)); normalized != "" {
			allowed[normalized] = struct{}{}
		}
	}
	return &oidcTokenVerifier{
		audience:   strings.TrimSpace(audience),
		allowedSAs: allowed,
		validator:  validator,
	}
}

func (v *oidcTokenVerifier) Verify(ctx context.Context, bearerToken string) (InternalPrincipal, error) {
	token := strings.TrimSpace(bearerToken)
	if token == "" {
		return InternalPrincipal{}, ErrInternalAuthInvalid
	}

	claims, err := v.validator(ctx, token, v.audience)
	if err != nil {
		return InternalPrincipal{}, fmt.Errorf("%w: %w", ErrInternalAuthInvalid, err)
	}

	if v.audience != "" && strings.TrimSpace(claims.Audience) != v.audience {
		return InternalPrincipal{}, fmt.Errorf("%w: audience ausente ou divergente", ErrInternalAuthInvalid)
	}

	email := strings.TrimSpace(claims.Email)
	if !claims.EmailVerified || email == "" {
		return InternalPrincipal{}, fmt.Errorf("%w: e-mail do token OIDC ausente ou não verificado", ErrInternalAuthInvalid)
	}

	if _, ok := v.allowedSAs[strings.ToLower(email)]; !ok {
		return InternalPrincipal{}, fmt.Errorf("%w: %s", ErrInternalAuthForbidden, email)
	}

	return InternalPrincipal{
		Email:          email,
		ServiceAccount: email,
	}, nil
}

// GoogleOIDCValidator valida criptograficamente tokens OIDC emitidos pelo Google Cloud IAM.
func GoogleOIDCValidator(ctx context.Context, rawToken, audience string) (OIDCClaims, error) {
	payload, err := idtoken.Validate(ctx, rawToken, audience)
	if err != nil {
		return OIDCClaims{}, fmt.Errorf("idtoken: validação falhou: %w", err)
	}

	var email string
	if rawEmail, ok := payload.Claims["email"].(string); ok {
		email = rawEmail
	}
	var emailVerified bool
	if rawVerified, ok := payload.Claims["email_verified"].(bool); ok {
		emailVerified = rawVerified
	}

	return OIDCClaims{
		Email:         email,
		EmailVerified: emailVerified,
		Subject:       payload.Subject,
		Audience:      payload.Audience,
	}, nil
}

// InternalAuthMiddleware protege rotas /internal/v1/* validando Bearer OIDC/IAM (ou token estático em APP_ENV=local).
func InternalAuthMiddleware(api huma.API, verifier InternalTokenVerifier, logger *slog.Logger) func(ctx huma.Context, next func(huma.Context)) {
	if logger == nil {
		logger = slog.Default()
	}

	return func(ctx huma.Context, next func(huma.Context)) {
		if verifier == nil {
			writeInternalAuthErr(api, ctx, logger, http.StatusUnauthorized, "Credencial interna não configurada.")
			return
		}

		token, ok := extractBearerToken(ctx.Header("Authorization"))
		if !ok {
			writeInternalAuthErr(api, ctx, logger, http.StatusUnauthorized, "Cabeçalho Authorization Bearer ausente ou inválido.")
			return
		}

		principal, err := verifier.Verify(ctx.Context(), token)
		if err != nil {
			if errors.Is(err, ErrInternalAuthForbidden) {
				logger.Warn("chamada interna bloqueada por service account não autorizada",
					slog.String("request_id", RequestIDFromContext(ctx.Context())),
				)
				writeInternalAuthErr(api, ctx, logger, http.StatusForbidden, "Service Account não autorizada para esta operação interna.")
				return
			}
			logger.Warn("chamada interna bloqueada por credencial inválida",
				slog.String("request_id", RequestIDFromContext(ctx.Context())),
			)
			writeInternalAuthErr(api, ctx, logger, http.StatusUnauthorized, "Token interno inválido ou expirado.")
			return
		}

		principal.IPAddress = extractRemoteIP(ctx.RemoteAddr())
		if xffIP := extractIPFromXForwardedFor(ctx.Header("X-Forwarded-For")); xffIP != "" {
			principal.IPAddress = xffIP
		}

		ctx = huma.WithContext(ctx, WithInternalPrincipal(ctx.Context(), principal))
		next(ctx)
	}
}

func extractBearerToken(headerVal string) (string, bool) {
	trimmed := strings.TrimSpace(headerVal)
	if len(trimmed) <= len("Bearer ") {
		return "", false
	}
	if !strings.EqualFold(trimmed[:len("Bearer ")], "Bearer ") {
		return "", false
	}
	token := strings.TrimSpace(trimmed[len("Bearer "):])
	if token == "" {
		return "", false
	}
	return token, true
}

func writeInternalAuthErr(api huma.API, ctx huma.Context, logger *slog.Logger, status int, msg string) {
	if err := huma.WriteErr(api, ctx, status, msg); err != nil {
		logger.Error("falha ao gravar erro RFC 9457 de autenticação interna",
			slog.String("request_id", RequestIDFromContext(ctx.Context())),
			slog.String("error", err.Error()),
		)
	}
}
