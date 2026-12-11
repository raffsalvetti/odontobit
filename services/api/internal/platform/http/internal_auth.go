package platformhttp

import (
	"context"
	"errors"
	"log/slog"

	"github.com/danielgtaylor/huma/v2"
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
	// ErrInternalAuthNotImpl indica stub de contrato no estágio Red.
	ErrInternalAuthNotImpl = errors.New("http: autenticador interno não implementado")
)

type internalPrincipalCtxKey struct{}

// InternalPrincipal representa a identidade autenticada em chamadas internas (/internal/v1/*).
type InternalPrincipal struct {
	Email          string
	ServiceAccount string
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

type stubInternalTokenVerifier struct{}

func (stubInternalTokenVerifier) Verify(_ context.Context, _ string) (InternalPrincipal, error) {
	return InternalPrincipal{}, ErrInternalAuthNotImpl
}

// NewLocalStaticTokenVerifier cria um verificador de token estático exclusivo para APP_ENV=local (ADR-0009).
func NewLocalStaticTokenVerifier(_ string) InternalTokenVerifier {
	return stubInternalTokenVerifier{}
}

// NewOIDCTokenVerifier cria um verificador OIDC/IAM exigindo audience e Service Account na allowlist.
func NewOIDCTokenVerifier(_ string, _ []string, _ OIDCValidator) InternalTokenVerifier {
	return stubInternalTokenVerifier{}
}

// InternalAuthMiddleware protege rotas /internal/v1/* validando Bearer OIDC/IAM (ou token estático em APP_ENV=local).
// Stub Contract/Red: será implementado no estágio Green.
func InternalAuthMiddleware(_ huma.API, _ InternalTokenVerifier, _ *slog.Logger) func(ctx huma.Context, next func(huma.Context)) {
	return func(ctx huma.Context, next func(huma.Context)) {
		next(ctx)
	}
}
