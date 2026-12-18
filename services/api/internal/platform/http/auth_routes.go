package platformhttp

import (
	"context"
	"log/slog"
	"net/http"
	"strings"
	"time"

	"github.com/danielgtaylor/huma/v2"
	"github.com/google/uuid"

	platformauth "github.com/raffsalvetti/odontobit/services/api/internal/platform/auth"
)

const (
	defaultAuthSessionsLimit  = 30
	defaultAuthSessionsWindow = time.Minute
	defaultAuthPasswordLimit  = 10
	defaultAuthPasswordWindow = time.Minute
)

// CreateSessionHTTPInput define os cabeçalhos opcionais do bootstrap de sessão em POST /api/v1/auth/sessions.
type CreateSessionHTTPInput struct {
	UnitID string `header:"X-Unit-Id" doc:"UUID opcional da unidade de atendimento selecionada."`
}

// GetMeHTTPInput define os cabeçalhos opcionais de GET /api/v1/auth/me.
type GetMeHTTPInput struct {
	SessionID string `header:"X-Session-Id" doc:"UUID da sessão ativa em user_sessions."`
	UnitID    string `header:"X-Unit-Id" doc:"UUID opcional da unidade de atendimento selecionada."`
}

// SessionHeaderHTTPInput define o cabeçalho de sessão para operações de sessão corrente.
type SessionHeaderHTTPInput struct {
	SessionID string `header:"X-Session-Id" doc:"UUID da sessão ativa em user_sessions."`
	UnitID    string `header:"X-Unit-Id" doc:"UUID opcional da unidade de atendimento selecionada."`
}

// SessionBootstrapHTTPOutput encapsula a resposta de bootstrap em POST /api/v1/auth/sessions e GET /api/v1/auth/me.
type SessionBootstrapHTTPOutput struct {
	Body platformauth.SessionBootstrap
}

// UpdatePasswordHTTPInput define o payload de PUT /api/v1/auth/password.
type UpdatePasswordHTTPInput struct {
	SessionID string `header:"X-Session-Id" doc:"UUID da sessão ativa em user_sessions."`
	UnitID    string `header:"X-Unit-Id" doc:"UUID opcional da unidade de atendimento selecionada."`
	Body      struct {
		NewPassword string `json:"new_password" required:"true" minLength:"1" doc:"Nova senha validada contra NIST SP 800-63B e tenants.password_policy_json."`
	}
}

// UpdateAuthMeHTTPInput define o payload self-service de PATCH /api/v1/auth/me (preferência pessoal de idioma).
type UpdateAuthMeHTTPInput struct {
	SessionID string `header:"X-Session-Id" doc:"UUID da sessão ativa em user_sessions."`
	UnitID    string `header:"X-Unit-Id" doc:"UUID opcional da unidade de atendimento selecionada."`
	Body      struct {
		PreferredLocale *string `json:"preferred_locale" nullable:"true" doc:"Tag BCP 47 de idioma pessoal da interface, ou null para herdar da unidade/clínica."`
	}
}

// LegalAcceptancesHTTPOutput encapsula a resposta de GET /api/v1/clinic/legal-acceptances.
type LegalAcceptancesHTTPOutput struct {
	Body platformauth.LegalAcceptancesView
}

// RecordLegalAcceptancesHTTPInput define o payload de POST /api/v1/clinic/legal-acceptances.
type RecordLegalAcceptancesHTTPInput struct {
	SessionID string `header:"X-Session-Id" doc:"UUID da sessão ativa em user_sessions."`
	UnitID    string `header:"X-Unit-Id" doc:"UUID opcional da unidade de atendimento selecionada."`
	Body      struct {
		Documents []platformauth.AcceptLegalDocumentInput `json:"documents" required:"true" minItems:"1" doc:"Lista de documentos legais vigentes aceitos pelo Administrador da Clínica."`
	}
}

// RecordLegalAcceptancesHTTPOutput encapsula a resposta 201 Created de POST /api/v1/clinic/legal-acceptances.
type RecordLegalAcceptancesHTTPOutput struct {
	Body platformauth.RecordLegalAcceptancesResult
}

type internalAuthEventHTTPInput struct {
	Body platformauth.InternalAuthEventInput
}

type internalAuthEventHTTPOutput struct {
	Body struct {
		Status string `json:"status" doc:"Confirmação genérica anti-enumeração."`
	}
}

func registerAuthRoutes(api huma.API, opts ServerOptions, logger *slog.Logger) {
	sessionsRateCfg := opts.AuthSessionsRateLimit
	if sessionsRateCfg.Limit <= 0 {
		sessionsRateCfg.Limit = defaultAuthSessionsLimit
	}
	if sessionsRateCfg.Window <= 0 {
		sessionsRateCfg.Window = defaultAuthSessionsWindow
	}

	passwordRateCfg := opts.AuthPasswordRateLimit
	if passwordRateCfg.Limit <= 0 {
		passwordRateCfg.Limit = defaultAuthPasswordLimit
	}
	if passwordRateCfg.Window <= 0 {
		passwordRateCfg.Window = defaultAuthPasswordWindow
	}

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

	sessionsRL := authRateLimitMiddleware(api, opts.RateLimiter, "auth:sessions:", sessionsRateCfg, opts.AppEnv, logger)
	passwordRL := authRateLimitMiddleware(api, opts.RateLimiter, "auth:password:", passwordRateCfg, opts.AppEnv, logger)

	huma.Register(api, huma.Operation{
		OperationID:   "create-auth-session",
		Method:        http.MethodPost,
		Path:          "/api/v1/auth/sessions",
		Summary:       "Cria sessão autenticada e retorna bootstrap completo",
		Description:   "Valida o ID Token (exigindo email_verified = true), promove INVITED para ACTIVE no 1º acesso, cria user_sessions, grava auditoria LOGIN e devolve o contexto regional e de segurança.",
		Tags:          []string{"Auth"},
		DefaultStatus: http.StatusCreated,
		Metadata: map[string]any{
			MetadataAllowInReadOnly:  true,
			MetadataSkipSessionCheck: true,
		},
		Middlewares: huma.Middlewares{sessionsRL, authMW},
	}, func(ctx context.Context, input *CreateSessionHTTPInput) (*SessionBootstrapHTTPOutput, error) {
		if opts.AuthService == nil {
			return nil, mapAuthError(ctx, platformauth.ErrNotImplemented)
		}
		claims, ok := platformauth.ClaimsFromContext(ctx)
		if !ok {
			return nil, mapAuthError(ctx, platformauth.ErrAuthTokenInvalid)
		}

		var requestedUnitID *uuid.UUID
		if input != nil && strings.TrimSpace(input.UnitID) != "" {
			parsed, parseErr := uuid.Parse(strings.TrimSpace(input.UnitID))
			if parseErr != nil || parsed == uuid.Nil {
				return nil, mapAuthError(ctx, platformauth.ErrPermissionDenied)
			}
			requestedUnitID = &parsed
		}

		res, err := opts.AuthService.CreateSession(ctx, claims, requestMetaFromContext(ctx), requestedUnitID)
		if err != nil {
			return nil, mapAuthError(ctx, err)
		}
		return &SessionBootstrapHTTPOutput{Body: res}, nil
	})

	huma.Register(api, huma.Operation{
		OperationID: "get-auth-me",
		Method:      http.MethodGet,
		Path:        "/api/v1/auth/me",
		Summary:     "Consulta bootstrap atualizado da sessão autenticada",
		Description: "Retorna contexto efetivo do usuário, tenant, unidade, localização, módulos ativos e permissões RBAC lidas imediatamente do PostgreSQL.",
		Tags:        []string{"Auth"},
		Metadata: map[string]any{
			MetadataAllowInReadOnly:             true,
			MetadataAllowPasswordExpired:        true,
			MetadataAllowLegalAcceptancePending: true,
		},
		Middlewares: huma.Middlewares{authMW, accessMW},
	}, func(ctx context.Context, _ *GetMeHTTPInput) (*SessionBootstrapHTTPOutput, error) {
		if opts.AuthService == nil {
			return nil, mapAuthError(ctx, platformauth.ErrNotImplemented)
		}
		access, ok := platformauth.AccessContextFromContext(ctx)
		if !ok {
			return nil, mapAuthError(ctx, platformauth.ErrSessionRevoked)
		}
		res, err := opts.AuthService.GetMe(ctx, access)
		if err != nil {
			return nil, mapAuthError(ctx, err)
		}
		return &SessionBootstrapHTTPOutput{Body: res}, nil
	})

	modCore := RequireModule(api, "MOD-CORE", logger)
	huma.Register(api, huma.Operation{
		OperationID: "update-auth-me",
		Method:      http.MethodPatch,
		Path:        "/api/v1/auth/me",
		Summary:     "Atualiza a preferência pessoal de idioma da interface do usuário autenticado",
		Description: "Permite a qualquer usuário autenticado atualizar users.preferred_locale (tag BCP 47 válida ou null para herdar da clínica/unidade) sem alterar o CountryPack da clínica nem outros usuários, retornando o SessionBootstrap atualizado.",
		Tags:        []string{"Auth"},
		Middlewares: huma.Middlewares{authMW, accessMW, modCore},
	}, func(ctx context.Context, input *UpdateAuthMeHTTPInput) (*SessionBootstrapHTTPOutput, error) {
		if opts.UserPreferencesService == nil {
			return nil, mapAuthError(ctx, platformauth.ErrNotImplemented)
		}
		access, ok := platformauth.AccessContextFromContext(ctx)
		if !ok {
			return nil, mapAuthError(ctx, platformauth.ErrSessionRevoked)
		}
		var preferredLocale *string
		if input != nil {
			preferredLocale = input.Body.PreferredLocale
		}
		res, err := opts.UserPreferencesService.UpdatePreferredLocale(ctx, access, preferredLocale)
		if err != nil {
			return nil, mapAuthError(ctx, err)
		}
		return &SessionBootstrapHTTPOutput{Body: res}, nil
	})

	huma.Register(api, huma.Operation{
		OperationID:   "delete-current-auth-session",
		Method:        http.MethodDelete,
		Path:          "/api/v1/auth/sessions/current",
		Summary:       "Encerra exclusivamente a sessão atual",
		Description:   "Marca revoked_at na sessão atual em user_sessions (sem revogar outros dispositivos) e registra LOGOUT em audit_logs.",
		Tags:          []string{"Auth"},
		DefaultStatus: http.StatusNoContent,
		Metadata: map[string]any{
			MetadataAllowInReadOnly:             true,
			MetadataAllowPasswordExpired:        true,
			MetadataAllowLegalAcceptancePending: true,
		},
		Middlewares: huma.Middlewares{authMW, accessMW},
	}, func(ctx context.Context, _ *SessionHeaderHTTPInput) (*struct{}, error) {
		if opts.AuthService == nil {
			return nil, mapAuthError(ctx, platformauth.ErrNotImplemented)
		}
		access, ok := platformauth.AccessContextFromContext(ctx)
		if !ok {
			return nil, mapAuthError(ctx, platformauth.ErrSessionRevoked)
		}
		if err := opts.AuthService.LogoutCurrentSession(ctx, access); err != nil {
			return nil, mapAuthError(ctx, err)
		}
		return nil, nil
	})

	huma.Register(api, huma.Operation{
		OperationID:   "update-auth-password",
		Method:        http.MethodPut,
		Path:          "/api/v1/auth/password",
		Summary:       "Altera a senha do usuário autenticado",
		Description:   "Valida força contra NIST SP 800-63B e tenants.password_policy_json, atualiza a senha no Identity Platform, renova password_changed_at, revoga demais sessões e audita o evento.",
		Tags:          []string{"Auth"},
		DefaultStatus: http.StatusNoContent,
		Metadata: map[string]any{
			MetadataAllowInReadOnly:             true,
			MetadataAllowPasswordExpired:        true,
			MetadataAllowLegalAcceptancePending: true,
		},
		Middlewares: huma.Middlewares{passwordRL, authMW, accessMW},
	}, func(ctx context.Context, input *UpdatePasswordHTTPInput) (*struct{}, error) {
		if opts.AuthService == nil {
			return nil, mapAuthError(ctx, platformauth.ErrNotImplemented)
		}
		access, ok := platformauth.AccessContextFromContext(ctx)
		if !ok {
			return nil, mapAuthError(ctx, platformauth.ErrSessionRevoked)
		}
		newPassword := ""
		if input != nil {
			newPassword = input.Body.NewPassword
		}
		if err := opts.AuthService.UpdatePassword(ctx, access, newPassword); err != nil {
			return nil, mapAuthError(ctx, err)
		}
		return nil, nil
	})
}

func registerLegalAcceptanceRoutes(api huma.API, opts ServerOptions, logger *slog.Logger) {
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
	modCore := RequireModule(api, "MOD-CORE", logger)

	huma.Register(api, huma.Operation{
		OperationID: "list-clinic-legal-acceptances",
		Method:      http.MethodGet,
		Path:        "/api/v1/clinic/legal-acceptances",
		Summary:     "Consulta Termos de Uso/DPA vigentes, pendências e histórico",
		Description: "Retorna os documentos legais vigentes da plataforma, pendências atuais e histórico append-only de tenant_legal_acceptances.",
		Tags:        []string{"Clinic"},
		Metadata: map[string]any{
			MetadataAllowInReadOnly:             true,
			MetadataAllowLegalAcceptancePending: true,
		},
		Middlewares: huma.Middlewares{
			authMW,
			accessMW,
			modCore,
			RbacGuard(api, "core:clinic:view", logger),
		},
	}, func(ctx context.Context, _ *SessionHeaderHTTPInput) (*LegalAcceptancesHTTPOutput, error) {
		if opts.LegalService == nil {
			return nil, mapAuthError(ctx, platformauth.ErrNotImplemented)
		}
		access, ok := platformauth.AccessContextFromContext(ctx)
		if !ok {
			return nil, mapAuthError(ctx, platformauth.ErrSessionRevoked)
		}
		res, err := opts.LegalService.GetLegalAcceptances(ctx, access)
		if err != nil {
			return nil, mapAuthError(ctx, err)
		}
		return &LegalAcceptancesHTTPOutput{Body: res}, nil
	})

	huma.Register(api, huma.Operation{
		OperationID:   "record-clinic-legal-acceptances",
		Method:        http.MethodPost,
		Path:          "/api/v1/clinic/legal-acceptances",
		Summary:       "Registra aceite versionado de Termos de Uso e DPA",
		Description:   "Grava aceite legal append-only em tenant_legal_acceptances exclusivamente pelo Administrador da Clínica (core:clinic:configure) e audita o evento.",
		Tags:          []string{"Clinic"},
		DefaultStatus: http.StatusCreated,
		Metadata: map[string]any{
			MetadataAllowInReadOnly:             true,
			MetadataAllowLegalAcceptancePending: true,
		},
		Middlewares: huma.Middlewares{
			authMW,
			accessMW,
			modCore,
			RbacGuard(api, "core:clinic:configure", logger),
		},
	}, func(ctx context.Context, input *RecordLegalAcceptancesHTTPInput) (*RecordLegalAcceptancesHTTPOutput, error) {
		if opts.LegalService == nil {
			return nil, mapAuthError(ctx, platformauth.ErrNotImplemented)
		}
		access, ok := platformauth.AccessContextFromContext(ctx)
		if !ok {
			return nil, mapAuthError(ctx, platformauth.ErrSessionRevoked)
		}
		var docs []platformauth.AcceptLegalDocumentInput
		if input != nil {
			docs = input.Body.Documents
		}
		res, err := opts.LegalService.RecordLegalAcceptances(ctx, access, docs)
		if err != nil {
			return nil, mapAuthError(ctx, err)
		}
		return &RecordLegalAcceptancesHTTPOutput{Body: res}, nil
	})
}

func registerInternalAuthAuditRoutes(api huma.API, opts ServerOptions, logger *slog.Logger) {
	huma.Register(api, huma.Operation{
		OperationID:   "internal-record-auth-audit-event",
		Method:        http.MethodPost,
		Path:          "/internal/v1/audit/auth-events",
		Summary:       "Registra eventos internos de falha de autenticação",
		Description:   "Recebe eventos LOGIN_FAILED e bloqueios por força bruta via Cloud Audit Logs / Cloud Tasks sem vazar enumeração de e-mails.",
		DefaultStatus: http.StatusAccepted,
		Hidden:        true,
		Middlewares:   huma.Middlewares{InternalAuthMiddleware(api, opts.InternalTokenVerifier, logger)},
	}, func(ctx context.Context, input *internalAuthEventHTTPInput) (*internalAuthEventHTTPOutput, error) {
		if opts.InternalAuthAudit == nil {
			return nil, mapAuthError(ctx, platformauth.ErrNotImplemented)
		}
		if err := opts.InternalAuthAudit.RecordAuthEvent(ctx, input.Body); err != nil {
			return nil, mapAuthError(ctx, err)
		}
		out := &internalAuthEventHTTPOutput{}
		out.Body.Status = "accepted"
		return out, nil
	})
}

type requestMetaCtxKey struct{}

// WithRequestMeta armazena metadados de origem da requisição (IP e User-Agent) no contexto.
func WithRequestMeta(ctx context.Context, meta platformauth.RequestMeta) context.Context {
	return context.WithValue(ctx, requestMetaCtxKey{}, meta)
}

func requestMetaFromContext(ctx context.Context) platformauth.RequestMeta {
	if ctx == nil {
		return platformauth.RequestMeta{}
	}
	if meta, ok := ctx.Value(requestMetaCtxKey{}).(platformauth.RequestMeta); ok {
		return meta
	}
	return platformauth.RequestMeta{}
}
