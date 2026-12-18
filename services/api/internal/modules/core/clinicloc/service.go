package clinicloc

import (
	"context"
	"log/slog"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"

	platformauth "github.com/raffsalvetti/odontobit/services/api/internal/platform/auth"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
)

// ServiceDeps agrupa as dependências de infraestrutura do serviço de localização regional da clínica.
type ServiceDeps struct {
	AppPool              *pgxpool.Pool
	LocalizationRegistry *localization.Registry
	Logger               *slog.Logger
	NowFn                func() time.Time
}

// Service implementa os casos de uso autenticados de localização regional da clínica/unidade (MOD-CORE).
type Service struct {
	deps ServiceDeps
}

var _ ClinicLocalizationService = (*Service)(nil)

// NewService constrói o serviço de localização regional da clínica.
func NewService(deps ServiceDeps) *Service {
	if deps.Logger == nil {
		deps.Logger = slog.Default()
	}
	if deps.NowFn == nil {
		deps.NowFn = time.Now
	}
	if deps.LocalizationRegistry == nil {
		deps.LocalizationRegistry = localization.NewRegistry()
	}
	return &Service{deps: deps}
}

// GetClinicLocalization retorna a configuração regional efetiva da unidade/clínica, pacotes disponíveis e metadados.
func (s *Service) GetClinicLocalization(_ context.Context, _ platformauth.AccessContext) (ClinicLocalizationView, error) {
	return ClinicLocalizationView{}, ErrNotImplemented
}

// UpdateClinicLocalization alterna de forma atômica e auditável a configuração regional da unidade/clínica.
func (s *Service) UpdateClinicLocalization(
	_ context.Context,
	_ platformauth.AccessContext,
	_ string,
	_ UpdateClinicLocalizationRequest,
) (ClinicLocalizationView, error) {
	return ClinicLocalizationView{}, ErrNotImplemented
}
