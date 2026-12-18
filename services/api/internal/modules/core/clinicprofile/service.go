package clinicprofile

import (
	"context"
	"log/slog"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"

	platformauth "github.com/raffsalvetti/odontobit/services/api/internal/platform/auth"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/storage"
)

// ServiceDeps agrupa as dependências do serviço de perfil institucional e branding da clínica.
type ServiceDeps struct {
	AppPool              *pgxpool.Pool
	LocalizationRegistry *localization.Registry
	StorageClient        storage.Client
	Logger               *slog.Logger
	Now                  func() time.Time
	UploadURLTTL         time.Duration
	DownloadURLTTL       time.Duration
}

// Service implementa ClinicProfileService sobre PostgreSQL sob RLS e storage privado.
type Service struct {
	appPool        *pgxpool.Pool
	locRegistry    *localization.Registry
	storageClient  storage.Client
	logger         *slog.Logger
	now            func() time.Time
	uploadURLTTL   time.Duration
	downloadURLTTL time.Duration
}

var _ ClinicProfileService = (*Service)(nil)

// NewService constrói o serviço de perfil institucional e branding da clínica.
func NewService(deps ServiceDeps) *Service {
	logger := deps.Logger
	if logger == nil {
		logger = slog.Default()
	}
	nowFn := deps.Now
	if nowFn == nil {
		nowFn = time.Now
	}
	uploadTTL := deps.UploadURLTTL
	if uploadTTL <= 0 {
		uploadTTL = DefaultUploadURLTTL
	}
	downloadTTL := deps.DownloadURLTTL
	if downloadTTL <= 0 {
		downloadTTL = DefaultDownloadURLTTL
	}
	return &Service{
		appPool:        deps.AppPool,
		locRegistry:    deps.LocalizationRegistry,
		storageClient:  deps.StorageClient,
		logger:         logger,
		now:            nowFn,
		uploadURLTTL:   uploadTTL,
		downloadURLTTL: downloadTTL,
	}
}

// GetClinicProfile consulta o perfil institucional da unidade ativa, diretores elegíveis e Signed URLs de branding.
func (s *Service) GetClinicProfile(_ context.Context, _ platformauth.AccessContext) (ClinicProfileView, error) {
	return ClinicProfileView{}, ErrNotImplemented
}

// UpdateClinicProfile valida sob CountryPack e persiste o perfil institucional da clínica com If-Match e auditoria.
func (s *Service) UpdateClinicProfile(_ context.Context, _ platformauth.AccessContext, _ string, _ UpdateClinicProfileRequest) (ClinicProfileView, error) {
	return ClinicProfileView{}, ErrNotImplemented
}

// RequestLogoUploadURL emite Signed URL V4 de staging e required_headers após validar tipo, tamanho e cota.
func (s *Service) RequestLogoUploadURL(_ context.Context, _ platformauth.AccessContext, _ RequestLogoUploadURLRequest) (LogoUploadURLView, error) {
	return LogoUploadURLView{}, ErrNotImplemented
}

// ConfirmLogoUpload verifica ativo em staging, revalida cota com FOR UPDATE, promove para branding e audita.
func (s *Service) ConfirmLogoUpload(_ context.Context, _ platformauth.AccessContext, _ string, _ ConfirmLogoUploadRequest) (ConfirmLogoUploadView, error) {
	return ConfirmLogoUploadView{}, ErrNotImplemented
}
