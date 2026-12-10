package platformhttp

import (
	"context"
	"errors"
	"log/slog"
	"maps"
	"math"
	"net"
	"net/http"
	"strconv"
	"strings"
	"time"

	"github.com/danielgtaylor/huma/v2"

	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/ratelimit"
)

const (
	defaultPublicLocalizationLimit  = 60
	defaultPublicLocalizationWindow = time.Minute
	publicLocalizationRateKeyPrefix = "public:localization:countries:"
)

// PublicLocalizationRateLimitConfig define os parâmetros de rate limit para descoberta pública de países.
type PublicLocalizationRateLimitConfig struct {
	Limit  int
	Window time.Duration
}

// PublicLocalizationCountriesInput define os parâmetros de consulta de GET /public/v1/localization/countries.
type PublicLocalizationCountriesInput struct {
	Locale string `query:"locale" doc:"Idioma preferido em formato BCP 47 opcional para localização dos metadados."`
}

// PublicLocalizationCountriesResponse define o contrato JSON de GET /public/v1/localization/countries.
type PublicLocalizationCountriesResponse struct {
	Body struct {
		Items []localization.ClientLocalizationMetadata `json:"items" nullable:"false" doc:"Lista tipada dos pacotes de localização disponíveis em memória."`
	}
}

// MapLocalizationError converte *localization.ValidationError em erro RFC 9457 (422 INVALID_COUNTRY_DOCUMENT).
func MapLocalizationError(ctx context.Context, err error) *ProblemDetail {
	if err == nil {
		return nil
	}

	problem := NewProblem(
		http.StatusUnprocessableEntity,
		"INVALID_COUNTRY_DOCUMENT",
		"invalid-country-document",
		"Os dados de localização informados são inválidos.",
		RequestIDFromContext(ctx),
	)

	var valErr *localization.ValidationError
	if errors.As(err, &valErr) {
		problem.Field = valErr.Field
		problem.ReasonCode = string(valErr.ReasonCode)
		if len(valErr.Params) > 0 {
			problem.Params = maps.Clone(valErr.Params)
		}
	}

	return problem
}

func registerPublicLocalizationRoutes(api huma.API, opts ServerOptions, logger *slog.Logger) {
	registry := opts.LocalizationRegistry
	if registry == nil {
		registry = localization.NewRegistry()
	}

	limiter := opts.RateLimiter
	if limiter == nil {
		limiter = ratelimit.NewMemoryLimiter(nil)
	}

	limit := opts.PublicLocalizationLimit.Limit
	if limit <= 0 {
		limit = defaultPublicLocalizationLimit
	}
	window := opts.PublicLocalizationLimit.Window
	if window <= 0 {
		window = defaultPublicLocalizationWindow
	}

	rateLimitMiddleware := func(ctx huma.Context, next func(huma.Context)) {
		clientIP := extractClientIP(ctx.RemoteAddr())
		decision, err := limiter.Allow(ctx.Context(), publicLocalizationRateKeyPrefix+clientIP, limit, window)
		if err != nil {
			logger.Error("falha ao avaliar burst shield em /public/v1/localization/countries",
				slog.String("request_id", RequestIDFromContext(ctx.Context())),
				slog.String("error", err.Error()),
			)
			if writeErr := huma.WriteErr(api, ctx, http.StatusServiceUnavailable, "Serviço temporariamente indisponível."); writeErr != nil {
				logger.Error("falha ao gravar erro 503 no burst shield",
					slog.String("request_id", RequestIDFromContext(ctx.Context())),
					slog.String("error", writeErr.Error()),
				)
			}
			return
		}

		if !decision.Allowed {
			retrySeconds := int(math.Ceil(decision.RetryAfter.Seconds()))
			if retrySeconds < 1 {
				retrySeconds = 1
			}
			ctx.SetHeader("Retry-After", strconv.Itoa(retrySeconds))
			if writeErr := huma.WriteErr(api, ctx, http.StatusTooManyRequests, "Limite de requisições excedido. Tente novamente em instantes."); writeErr != nil {
				logger.Error("falha ao gravar resposta 429 RFC 9457",
					slog.String("request_id", RequestIDFromContext(ctx.Context())),
					slog.String("error", writeErr.Error()),
				)
			}
			return
		}

		next(ctx)
	}

	huma.Register(api, huma.Operation{
		OperationID: "list-public-localization-countries",
		Method:      http.MethodGet,
		Path:        "/public/v1/localization/countries",
		Summary:     "Lista pacotes de localização disponíveis",
		Description: "Retorna os metadados tipados dos pacotes de localização registrados em memória (GENERIC e MOD-LOC-<ISO>) sem exigir login.",
		Tags:        []string{"Localization"},
		Middlewares: huma.Middlewares{rateLimitMiddleware},
	}, func(_ context.Context, input *PublicLocalizationCountriesInput) (*PublicLocalizationCountriesResponse, error) {
		packs := registry.List()
		items := make([]localization.ClientLocalizationMetadata, 0, len(packs))
		requestedLocale := ""
		if input != nil {
			requestedLocale = strings.TrimSpace(input.Locale)
		}

		for _, pack := range packs {
			loc := requestedLocale
			if loc == "" {
				loc = pack.DefaultLocale()
			}
			items = append(items, pack.ClientMetadata(loc))
		}

		resp := &PublicLocalizationCountriesResponse{}
		resp.Body.Items = items
		return resp, nil
	})
}

func extractClientIP(remoteAddr string) string {
	trimmed := strings.TrimSpace(remoteAddr)
	if trimmed == "" {
		return "unknown"
	}
	host, _, err := net.SplitHostPort(trimmed)
	if err == nil && host != "" {
		return host
	}
	return trimmed
}
