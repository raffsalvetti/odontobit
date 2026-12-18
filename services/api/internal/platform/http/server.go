package platformhttp

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"log/slog"
	"net/http"
	"strings"
	"sync"
	"time"

	"github.com/danielgtaylor/huma/v2"
	"github.com/danielgtaylor/huma/v2/adapters/humachi"
	"github.com/go-chi/chi/v5"
	"github.com/go-chi/chi/v5/middleware"
	"github.com/google/uuid"

	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/clinicloc"
	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/clinicprofile"
	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/entitlements"
	platformauth "github.com/raffsalvetti/odontobit/services/api/internal/platform/auth"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/idp"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/ratelimit"
)

const (
	errorBaseURI   = "https://api.odontobit.com/errors/"
	problemCT      = "application/problem+json"
	headerReqID    = "X-Request-Id"
	corsExposeHdrs = "ETag, X-Request-Id, Retry-After"
	corsAllowHdrs  = "Authorization, Content-Type, X-Session-Id, X-Unit-Id, Idempotency-Key, If-Match, X-Request-Id, x-goog-content-length-range"
	corsAllowMeths = "GET, POST, PUT, PATCH, DELETE, OPTIONS"
)

type requestIDCtxKey struct{}

// Pinger verifica a conectividade com o banco de dados para o probe /readyz.
type Pinger interface {
	Ping(ctx context.Context) error
}

// ProblemDetail representa erros padronizados RFC 9457 enriquecidos com code, request_id e campos opcionais de domínio.
type ProblemDetail struct {
	Type                string              `json:"type" doc:"URI de tipo do problema conforme RFC 9457."`
	Title               string              `json:"title" doc:"Resumo curto do erro HTTP."`
	Status              int                 `json:"status" doc:"Código de status HTTP."`
	Detail              string              `json:"detail" doc:"Descrição legível e segura para o cliente."`
	Code                string              `json:"code" doc:"Código de erro de domínio do OdontoBit."`
	Module              string              `json:"module,omitempty" doc:"Código do módulo desativado quando o erro for MODULE_DISABLED."`
	MissingDependencies []string            `json:"missing_dependencies,omitempty" doc:"Dependências obrigatórias ausentes quando o erro for MODULE_DEPENDENCY_CONFLICT."`
	ActiveDependents    []string            `json:"active_dependents,omitempty" doc:"Módulos dependentes ainda ativos quando o erro for MODULE_DEPENDENCY_CONFLICT."`
	LimitKey            string              `json:"limit_key,omitempty" doc:"Chave da cota comercial excedida quando o erro for PLAN_LIMIT_EXCEEDED."`
	CurrentUsage        *int64              `json:"current_usage,omitempty" nullable:"true" doc:"Uso atual contabilizado quando o erro for PLAN_LIMIT_EXCEEDED."`
	MaxAllowed          *int64              `json:"max_allowed,omitempty" nullable:"true" doc:"Teto máximo permitido pelo plano quando o erro for PLAN_LIMIT_EXCEEDED."`
	RequestID           string              `json:"request_id" doc:"Identificador de correlação da requisição."`
	Field               string              `json:"field,omitempty" doc:"Campo afetado em erros de validação de domínio/localização."`
	ReasonCode          string              `json:"reason_code,omitempty" doc:"Código estruturado traduzível do motivo da falha."`
	Params              map[string]string   `json:"params,omitempty" doc:"Parâmetros estruturados auxiliares para tradução no cliente."`
	Errors              []*huma.ErrorDetail `json:"errors,omitempty" doc:"Detalhes por campo em erros de validação."`
}

// Error implementa a interface error.
func (p *ProblemDetail) Error() string {
	return p.Detail
}

// GetStatus implementa huma.StatusError.
func (p *ProblemDetail) GetStatus() int {
	return p.Status
}

// ContentType garante que respostas de erro do Huma usem application/problem+json.
func (p *ProblemDetail) ContentType(_ string) string {
	return problemCT
}

// RequestIDFromContext recupera o X-Request-Id associado ao contexto da requisição.
func RequestIDFromContext(ctx context.Context) string {
	if ctx == nil {
		return ""
	}
	if id, ok := ctx.Value(requestIDCtxKey{}).(string); ok {
		return id
	}
	return ""
}

// NewProblem cria um erro RFC 9457 padronizado do OdontoBit.
func NewProblem(status int, code, slug, detail, requestID string, errs ...*huma.ErrorDetail) *ProblemDetail {
	if requestID == "" {
		requestID = newRequestID()
	}
	return &ProblemDetail{
		Type:      errorBaseURI + slug,
		Title:     http.StatusText(status),
		Status:    status,
		Detail:    detail,
		Code:      code,
		RequestID: requestID,
		Errors:    errs,
	}
}

var configureHumaErrorsOnce sync.Once

func configureHumaErrors() {
	configureHumaErrorsOnce.Do(func() {
		huma.NewError = func(status int, msg string, errs ...error) huma.StatusError {
			return buildProblemFromHuma(context.Background(), status, msg, errs...)
		}
		huma.NewErrorWithContext = func(ctx huma.Context, status int, msg string, errs ...error) huma.StatusError {
			var goCtx context.Context
			if ctx != nil {
				goCtx = ctx.Context()
			}
			return buildProblemFromHuma(goCtx, status, msg, errs...)
		}
	})
}

func buildProblemFromHuma(ctx context.Context, status int, msg string, errs ...error) huma.StatusError {
	for _, err := range errs {
		if err == nil {
			continue
		}
		var valErr *localization.ValidationError
		if errors.As(err, &valErr) {
			return MapLocalizationError(ctx, valErr)
		}
		var limitErr *entitlements.PlanLimitExceededError
		if errors.As(err, &limitErr) {
			return MapEntitlementsError(ctx, limitErr)
		}
		var depErr *entitlements.DependencyConflictError
		if errors.As(err, &depErr) {
			return MapEntitlementsError(ctx, depErr)
		}
	}

	var details []*huma.ErrorDetail
	for _, err := range errs {
		if err == nil {
			continue
		}
		var errDetail *huma.ErrorDetail
		if errors.As(err, &errDetail) {
			details = append(details, errDetail)
			continue
		}
		var detailer huma.ErrorDetailer
		if errors.As(err, &detailer) {
			details = append(details, detailer.ErrorDetail())
		}
	}

	code, slug := mapStatusToCodeAndSlug(status)
	detail := strings.TrimSpace(msg)
	if detail == "" {
		detail = http.StatusText(status)
	}

	return NewProblem(status, code, slug, detail, RequestIDFromContext(ctx), details...)
}

func mapStatusToCodeAndSlug(status int) (code, slug string) {
	switch status {
	case http.StatusBadRequest:
		return "BAD_REQUEST", "bad-request"
	case http.StatusUnauthorized:
		return "AUTH_TOKEN_INVALID", "auth-token-invalid"
	case http.StatusForbidden:
		return "PERMISSION_DENIED", "permission-denied"
	case http.StatusNotFound:
		return "NOT_FOUND", "not-found"
	case http.StatusMethodNotAllowed:
		return "METHOD_NOT_ALLOWED", "method-not-allowed"
	case http.StatusConflict:
		return "CONFLICT", "conflict"
	case http.StatusPreconditionFailed:
		return "CONCURRENT_MODIFICATION", "concurrent-modification"
	case http.StatusUnprocessableEntity:
		return "VALIDATION_ERROR", "validation-error"
	case http.StatusTooManyRequests:
		return "RATE_LIMIT_EXCEEDED", "rate-limit-exceeded"
	case http.StatusNotImplemented:
		return "NOT_IMPLEMENTED", "not-implemented"
	case http.StatusServiceUnavailable:
		return "SERVICE_UNAVAILABLE", "service-unavailable"
	default:
		return "INTERNAL_ERROR", "internal-error"
	}
}

// ServerOptions configura o servidor HTTP chi + Huma v2.
type ServerOptions struct {
	AppEnv                    string
	Logger                    *slog.Logger
	Pinger                    Pinger
	CORSAllowedOrigins        []string
	DevStorageHandler         http.Handler
	LocalizationRegistry      *localization.Registry
	RateLimiter               ratelimit.Limiter
	PublicLocalizationLimit   PublicLocalizationRateLimitConfig
	IDPVerifier               idp.TokenVerifier
	AccessContextStore        platformauth.AccessContextStore
	AuthService               platformauth.AuthService
	UserPreferencesService    platformauth.UserPreferencesService
	LegalService              platformauth.LegalService
	InternalAuthAudit         platformauth.InternalAuthAuditService
	ClinicLocalizationService clinicloc.ClinicLocalizationService
	ClinicProfileService      clinicprofile.ClinicProfileService
	ModulesService            entitlements.ModulesReader
	AdminEntitlementsService  entitlements.AdminService
	InternalTokenVerifier     InternalTokenVerifier
	SessionThrottleWindow     time.Duration
	LegalDocuments            platformauth.LegalDocumentsConfig
	AuthSessionsRateLimit     RateLimitConfig
	AuthPasswordRateLimit     RateLimitConfig
}

// Server encapsula o roteador chi e a instância Huma v2.
type Server struct {
	Router chi.Router
	API    huma.API
}

// HealthResponse define o contrato JSON de resposta para /healthz e /readyz.
type HealthResponse struct {
	Body struct {
		Status string `json:"status" example:"ok" doc:"Estado atual do serviço."`
	}
}

// NewServer constrói o servidor HTTP com chi + Huma v2, RFC 9457, CORS, Request-Id e probes.
func NewServer(opts ServerOptions) *Server {
	configureHumaErrors()

	logger := opts.Logger
	if logger == nil {
		logger = slog.Default()
	}

	router := chi.NewRouter()
	router.Use(requestIDMiddleware)
	router.Use(recovererMiddleware(logger))
	router.Use(accessLogMiddleware(logger))
	router.Use(corsMiddleware(opts.CORSAllowedOrigins))

	router.NotFound(func(w http.ResponseWriter, r *http.Request) {
		writeProblemJSON(w, logger, NewProblem(
			http.StatusNotFound,
			"NOT_FOUND",
			"not-found",
			"O recurso solicitado não foi encontrado.",
			RequestIDFromContext(r.Context()),
		))
	})

	router.MethodNotAllowed(func(w http.ResponseWriter, r *http.Request) {
		writeProblemJSON(w, logger, NewProblem(
			http.StatusMethodNotAllowed,
			"METHOD_NOT_ALLOWED",
			"method-not-allowed",
			"Método HTTP não permitido para este recurso.",
			RequestIDFromContext(r.Context()),
		))
	})

	// Rotas dev-only montadas direto no chi (fora do Huma v2) para nunca vazar para OpenAPI.
	if opts.DevStorageHandler != nil {
		router.Mount("/dev/storage", http.StripPrefix("/dev/storage", opts.DevStorageHandler))
	}

	humaCfg := huma.DefaultConfig("OdontoBit API", "0.1.0")
	humaCfg.OpenAPIPath = ""
	humaCfg.DocsPath = ""
	humaCfg.SchemasPath = ""
	api := humachi.New(router, humaCfg)

	registerHealthRoutes(api, opts.Pinger, logger)
	registerPublicLocalizationRoutes(api, opts, logger)
	registerPublicLegalDocumentRoutes(api, opts)
	registerAuthRoutes(api, opts, logger)
	registerLegalAcceptanceRoutes(api, opts, logger)
	registerClinicLocalizationRoutes(api, opts, logger)
	registerClinicProfileRoutes(api, opts, logger)
	registerEntitlementsRoutes(api, opts, logger)
	registerInternalAuthAuditRoutes(api, opts, logger)

	return &Server{
		Router: router,
		API:    api,
	}
}

func registerHealthRoutes(api huma.API, pinger Pinger, logger *slog.Logger) {
	huma.Register(api, huma.Operation{
		OperationID: "get-healthz",
		Method:      http.MethodGet,
		Path:        "/healthz",
		Summary:     "Liveness probe",
		Description: "Verifica se o processo HTTP do services/api está vivo.",
		Tags:        []string{"Health"},
	}, func(_ context.Context, _ *struct{}) (*HealthResponse, error) {
		resp := &HealthResponse{}
		resp.Body.Status = "ok"
		return resp, nil
	})

	huma.Register(api, huma.Operation{
		OperationID: "get-readyz",
		Method:      http.MethodGet,
		Path:        "/readyz",
		Summary:     "Readiness probe",
		Description: "Verifica se o services/api possui conectividade ativa com o PostgreSQL.",
		Tags:        []string{"Health"},
	}, func(ctx context.Context, _ *struct{}) (*HealthResponse, error) {
		if pinger == nil {
			logger.Error("probe readyz falhou: pinger não configurado", slog.String("request_id", RequestIDFromContext(ctx)))
			return nil, NewProblem(
				http.StatusServiceUnavailable,
				"SERVICE_UNAVAILABLE",
				"service-unavailable",
				"Serviço temporariamente indisponível.",
				RequestIDFromContext(ctx),
			)
		}

		if err := pinger.Ping(ctx); err != nil {
			logger.Error("probe readyz falhou ao consultar PostgreSQL",
				slog.String("request_id", RequestIDFromContext(ctx)),
				slog.String("error", err.Error()),
			)
			return nil, NewProblem(
				http.StatusServiceUnavailable,
				"SERVICE_UNAVAILABLE",
				"service-unavailable",
				"Serviço temporariamente indisponível.",
				RequestIDFromContext(ctx),
			)
		}

		resp := &HealthResponse{}
		resp.Body.Status = "ok"
		return resp, nil
	})
}

func requestIDMiddleware(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		reqID := strings.TrimSpace(r.Header.Get(headerReqID))
		if reqID == "" || len(reqID) > 64 {
			reqID = newRequestID()
		}
		w.Header().Set(headerReqID, reqID)
		ctx := context.WithValue(r.Context(), requestIDCtxKey{}, reqID)
		next.ServeHTTP(w, r.WithContext(ctx))
	})
}

func recovererMiddleware(logger *slog.Logger) func(http.Handler) http.Handler {
	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			reqID := RequestIDFromContext(r.Context())
			defer func() {
				if rec := recover(); rec != nil {
					logger.Error("pânico recuperado no servidor HTTP",
						slog.String("request_id", reqID),
						slog.String("method", r.Method),
						slog.String("path", r.URL.Path),
						slog.String("panic", fmt.Sprint(rec)),
					)
					writeProblemJSON(w, logger, NewProblem(
						http.StatusInternalServerError,
						"INTERNAL_ERROR",
						"internal-error",
						"Erro interno inesperado ao processar a requisição.",
						reqID,
					))
				}
			}()
			next.ServeHTTP(w, r)
		})
	}
}

func accessLogMiddleware(logger *slog.Logger) func(http.Handler) http.Handler {
	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			start := time.Now()
			ww := middleware.NewWrapResponseWriter(w, r.ProtoMajor)
			next.ServeHTTP(ww, r)

			status := ww.Status()
			if status == 0 {
				status = http.StatusOK
			}
			logger.Info("http request",
				slog.String("request_id", RequestIDFromContext(r.Context())),
				slog.String("method", r.Method),
				slog.String("path", r.URL.Path),
				slog.Int("status", status),
				slog.Int64("duration_ms", time.Since(start).Milliseconds()),
			)
		})
	}
}

type publicLegalDocumentHTTPInput struct {
	DocumentType string `path:"documentType" enum:"TERMS_OF_USE,DPA" doc:"Tipo do documento legal (TERMS_OF_USE ou DPA)."`
	Version      string `path:"version" minLength:"1" doc:"Versão oficial do documento legal."`
}

type publicLegalDocumentHTTPOutput struct {
	Body struct {
		DocumentType    string `json:"document_type" doc:"Tipo do documento legal."`
		DocumentVersion string `json:"document_version" doc:"Versão oficial do documento legal."`
		DocumentSHA256  string `json:"document_sha256" doc:"Hash SHA-256 hexadecimal oficial do documento."`
		Title           string `json:"title" doc:"Título legível do documento legal."`
		ContentMarkdown string `json:"content_markdown" doc:"Conteúdo oficial em Markdown para exibição no gate de aceite."`
	}
}

func registerPublicLegalDocumentRoutes(api huma.API, opts ServerOptions) {
	huma.Register(api, huma.Operation{
		OperationID: "get-public-legal-document",
		Method:      http.MethodGet,
		Path:        "/public/v1/legal/documents/{documentType}/{version}",
		Summary:     "Consulta o texto versionado oficial de Termos de Uso ou DPA",
		Description: "Retorna o conteúdo oficial e o hash SHA-256 correspondente aos documentos legais vigentes referenciados por LegalDocumentSpec.content_url.",
		Tags:        []string{"Public"},
	}, func(ctx context.Context, input *publicLegalDocumentHTTPInput) (*publicLegalDocumentHTTPOutput, error) {
		docType := strings.ToUpper(strings.TrimSpace(input.DocumentType))
		version := strings.TrimSpace(input.Version)

		for _, spec := range opts.LegalDocuments.CurrentDocuments() {
			if spec.DocumentType != docType || spec.DocumentVersion != version || spec.DocumentVersion == "" {
				continue
			}
			out := &publicLegalDocumentHTTPOutput{}
			out.Body.DocumentType = spec.DocumentType
			out.Body.DocumentVersion = spec.DocumentVersion
			out.Body.DocumentSHA256 = spec.DocumentSHA256
			out.Body.Title, out.Body.ContentMarkdown = legalDocumentContent(spec.DocumentType, spec.DocumentVersion)
			return out, nil
		}

		return nil, NewProblem(
			http.StatusNotFound,
			"NOT_FOUND",
			"not-found",
			"Documento legal ou versão solicitada não encontrada.",
			RequestIDFromContext(ctx),
		)
	})
}

func legalDocumentContent(docType, version string) (title, body string) {
	switch docType {
	case platformauth.LegalDocDPA:
		return "Acordo de Processamento de Dados (DPA) — OdontoBit " + version,
			"# Acordo de Processamento de Dados (DPA — " + version + ")\n\n" +
				"A Clínica atua como Controladora dos dados pessoais e sensíveis de saúde de seus pacientes e o OdontoBit atua como Operador.\n\n" +
				"- Isolamento lógico estrito por tenant (`PostgreSQL RLS`).\n" +
				"- Guarda médico-legal e imutabilidade de documentos conforme a legislação aplicável.\n" +
				"- Acesso operacional SaaS estritamente restrito a metadados administrativos (sem acesso a prontuários, pacientes ou financeiro).\n" +
				"- Garantia de portabilidade e exportação do acervo em caso de inadimplência (`READ_ONLY`) ou encerramento."
	default:
		return "Termos de Uso — OdontoBit " + version,
			"# Termos de Uso — OdontoBit (" + version + ")\n\n" +
				"Estes Termos regem o uso da plataforma OdontoBit pelo consultório ou clínica contratante.\n\n" +
				"- O uso das funcionalidades clínicas e emissões de documentos é de responsabilidade exclusiva de profissionais habilitados.\n" +
				"- A clínica é responsável pela gestão de acessos (RBAC), sigilo odontológico e veracidade dos dados cadastrais.\n" +
				"- Em caso de inadimplência após período de carência, o acesso transita para modo somente leitura preservando consultas e exportações legais."
	}
}

func corsMiddleware(allowedOrigins []string) func(http.Handler) http.Handler {
	allowed := make(map[string]struct{}, len(allowedOrigins))
	for _, origin := range allowedOrigins {
		if trimmed := strings.TrimSpace(origin); trimmed != "" {
			allowed[trimmed] = struct{}{}
		}
	}

	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			origin := strings.TrimSpace(r.Header.Get("Origin"))
			if origin != "" {
				if _, ok := allowed[origin]; ok {
					w.Header().Add("Vary", "Origin")
					w.Header().Set("Access-Control-Allow-Origin", origin)
					w.Header().Set("Access-Control-Allow-Methods", corsAllowMeths)
					w.Header().Set("Access-Control-Allow-Headers", corsAllowHdrs)
					w.Header().Set("Access-Control-Expose-Headers", corsExposeHdrs)
					if r.Method == http.MethodOptions {
						w.WriteHeader(http.StatusNoContent)
						return
					}
				}
			}
			next.ServeHTTP(w, r)
		})
	}
}

func writeProblemJSON(w http.ResponseWriter, logger *slog.Logger, problem *ProblemDetail) {
	w.Header().Set("Content-Type", problemCT)
	w.WriteHeader(problem.Status)
	if err := json.NewEncoder(w).Encode(problem); err != nil {
		logger.Error("falha ao serializar resposta RFC 9457",
			slog.String("request_id", problem.RequestID),
			slog.String("error", err.Error()),
		)
	}
}

func newRequestID() string {
	id, err := uuid.NewV7()
	if err != nil {
		return uuid.NewString()
	}
	return id.String()
}
