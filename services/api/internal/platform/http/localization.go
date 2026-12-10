package platformhttp

import (
	"context"
	"log/slog"
	"net/http"
	"time"

	"github.com/danielgtaylor/huma/v2"

	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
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
func MapLocalizationError(ctx context.Context, _ error) *ProblemDetail {
	return NewProblem(
		http.StatusNotImplemented,
		"NOT_IMPLEMENTED",
		"not-implemented",
		"Mapeador de erro de localização ainda não implementado.",
		RequestIDFromContext(ctx),
	)
}

func registerPublicLocalizationRoutes(api huma.API, _ ServerOptions, _ *slog.Logger) {
	huma.Register(api, huma.Operation{
		OperationID: "list-public-localization-countries",
		Method:      http.MethodGet,
		Path:        "/public/v1/localization/countries",
		Summary:     "Lista pacotes de localização disponíveis",
		Description: "Retorna os metadados tipados dos pacotes de localização registrados em memória (GENERIC e MOD-LOC-<ISO>) sem exigir login.",
		Tags:        []string{"Localization"},
	}, func(ctx context.Context, _ *PublicLocalizationCountriesInput) (*PublicLocalizationCountriesResponse, error) {
		return nil, NewProblem(
			http.StatusNotImplemented,
			"NOT_IMPLEMENTED",
			"not-implemented",
			"Endpoint de descoberta pública ainda não implementado.",
			RequestIDFromContext(ctx),
		)
	})
}
