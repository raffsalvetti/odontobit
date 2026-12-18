package clinicprofile

import (
	"context"
	"errors"
	"time"

	"github.com/google/uuid"

	platformauth "github.com/raffsalvetti/odontobit/services/api/internal/platform/auth"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
)

const (
	// LogoVariantPrimary identifica a logomarca principal colorida da clínica.
	LogoVariantPrimary = "PRIMARY"
	// LogoVariantMonochrome identifica a logomarca monocromática (P&B) para impressos.
	LogoVariantMonochrome = "MONOCHROME"

	// MaxLogoSizeBytes define o limite máximo de 2 MiB para ativos de logomarca (ADR-0005, RF-CLI-003).
	MaxLogoSizeBytes int64 = 2 * 1024 * 1024
	// MaxLogoDimension define o teto máximo determinístico (largura/altura) contra image bombs.
	MaxLogoDimension = 4096

	// DefaultUploadURLTTL define o prazo padrão de vigência da Signed URL de upload em staging.
	DefaultUploadURLTTL = 10 * time.Minute
	// DefaultDownloadURLTTL define o prazo padrão de vigência da Signed URL temporária de leitura (5-15 min).
	DefaultDownloadURLTTL = 10 * time.Minute
)

var (
	// ErrNotImplemented indica contrato ainda não implementado (stub da fase Red).
	ErrNotImplemented = errors.New("clinicprofile: operação não implementada")
	// ErrConcurrentModification indica If-Match ausente ou divergente da versão vigente (412 CONCURRENT_MODIFICATION).
	ErrConcurrentModification = errors.New("clinicprofile: modificação concorrente detectada")
	// ErrValidation indica falha de validação de domínio/negócio (422 VALIDATION_ERROR).
	ErrValidation = errors.New("clinicprofile: erro de validação")
	// ErrNotFound indica perfil ou upload em staging não encontrado (404 NOT_FOUND).
	ErrNotFound = errors.New("clinicprofile: recurso não encontrado")
	// ErrStorageUnavailable indica adaptador de storage não configurado no ambiente (503 SERVICE_UNAVAILABLE).
	ErrStorageUnavailable = errors.New("clinicprofile: serviço de armazenamento indisponível")
)

// ValidationError detalha uma falha de validação retornada como 422 VALIDATION_ERROR.
type ValidationError struct {
	Field   string
	Message string
}

// Error implementa a interface error.
func (e *ValidationError) Error() string {
	return e.Field + ": " + e.Message
}

// Unwrap permite comparação via errors.Is com ErrValidation.
func (e *ValidationError) Unwrap() error {
	return ErrValidation
}

// ClinicContacts consolida os canais institucionais de contato da clínica (telefones em E.164).
type ClinicContacts struct {
	Phone       string            `json:"phone,omitempty" doc:"Telefone institucional em formato E.164 (ex.: +5511999998888)."`
	WhatsApp    string            `json:"whatsapp,omitempty" doc:"WhatsApp institucional em formato E.164 (ex.: +5511999998888)."`
	Email       string            `json:"email,omitempty" doc:"E-mail institucional de contato da clínica."`
	Website     string            `json:"website,omitempty" doc:"Website institucional da clínica."`
	SocialLinks map[string]string `json:"social_links,omitempty" doc:"Links ou perfis em redes sociais da clínica."`
}

// EligibleTechnicalDirector descreve um cirurgião-dentista ativo do tenant elegível como Responsável Técnico (RN-CLI-003).
type EligibleTechnicalDirector struct {
	UserID           uuid.UUID `json:"user_id" doc:"UUID do usuário cirurgião-dentista ativo no tenant."`
	FullName         string    `json:"full_name" doc:"Nome completo do cirurgião-dentista."`
	LicenseFormatted string    `json:"license_formatted" doc:"Registro de conselho formatado (ex.: CRO-SP 12345)."`
}

// ClinicProfileView representa o perfil institucional completo da unidade ativa retornado pela API.
type ClinicProfileView struct {
	UnitID                     uuid.UUID
	Version                    int
	EntityType                 string
	LegalName                  string
	TradeName                  string
	TaxIDType                  *string
	TaxIDNormalized            *string
	TaxIDFormatted             *string
	HealthFacilityReg          *string
	SanitaryLicenseNum         *string
	SanitaryLicenseExpiresAt   *string
	TechnicalDirectorUserID    *uuid.UUID
	EligibleTechnicalDirectors []EligibleTechnicalDirector
	ClinicalDocsReady          bool
	Address                    localization.Address
	CountryMetadata            map[string]any
	Contacts                   ClinicContacts
	PrimaryColor               *string
	FooterText                 *string
	LogoURL                    *string
	LogoMonoURL                *string
}

// UpdateClinicProfileRequest define os dados de entrada de domínio para PUT /api/v1/clinic/profile.
type UpdateClinicProfileRequest struct {
	EntityType               string
	LegalName                string
	TradeName                string
	TaxIDType                *string
	TaxID                    *string
	HealthFacilityReg        *string
	SanitaryLicenseNum       *string
	SanitaryLicenseExpiresAt *string
	TechnicalDirectorUserID  *uuid.UUID
	Address                  localization.Address
	CountryMetadata          map[string]any
	Contacts                 ClinicContacts
	PrimaryColor             *string
	FooterText               *string
}

// RequestLogoUploadURLRequest define o pedido da fase 1 de upload de logomarca (POST /api/v1/clinic/logo/upload-url).
type RequestLogoUploadURLRequest struct {
	Variant     string
	ContentType string
	SizeBytes   int64
}

// LogoUploadURLView retorna a Signed URL temporária e os cabeçalhos obrigatórios de upload para staging.
type LogoUploadURLView struct {
	UploadID        uuid.UUID
	UploadURL       string
	Method          string
	ExpiresAt       time.Time
	RequiredHeaders map[string]string
}

// ConfirmLogoUploadRequest define o pedido da fase 2 de upload de logomarca (POST /api/v1/clinic/logo/confirm).
type ConfirmLogoUploadRequest struct {
	UploadID uuid.UUID
	Variant  string
}

// ConfirmLogoUploadView retorna o estado atualizado do branding após confirmação atômica do ativo.
type ConfirmLogoUploadView struct {
	Version     int
	Variant     string
	LogoURL     *string
	LogoMonoURL *string
	SizeBytes   int64
}

// ClinicProfileService define os casos de uso de cadastro institucional e branding da clínica (US-02-01a).
type ClinicProfileService interface {
	GetClinicProfile(ctx context.Context, access platformauth.AccessContext) (ClinicProfileView, error)
	UpdateClinicProfile(ctx context.Context, access platformauth.AccessContext, ifMatch string, req UpdateClinicProfileRequest) (ClinicProfileView, error)
	RequestLogoUploadURL(ctx context.Context, access platformauth.AccessContext, req RequestLogoUploadURLRequest) (LogoUploadURLView, error)
	ConfirmLogoUpload(ctx context.Context, access platformauth.AccessContext, ifMatch string, req ConfirmLogoUploadRequest) (ConfirmLogoUploadView, error)
}
