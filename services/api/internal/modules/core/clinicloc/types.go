package clinicloc

import (
	"context"
	"errors"

	"github.com/google/uuid"

	platformauth "github.com/raffsalvetti/odontobit/services/api/internal/platform/auth"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
)

var (
	// ErrNotImplemented indica contrato ainda não implementado (stub da fase Red).
	ErrNotImplemented = errors.New("clinicloc: operação não implementada")
	// ErrConcurrentModification indica header If-Match ausente ou divergente da versão vigente (412 CONCURRENT_MODIFICATION).
	ErrConcurrentModification = errors.New("clinicloc: modificação concorrente detectada")
	// ErrValidation indica violação de validação de parâmetros regionais ou confirmação de impacto (422 VALIDATION_ERROR).
	ErrValidation = errors.New("clinicloc: erro de validação")
)

// ValidationError detalha uma falha de validação de campo regional retornada como 422 VALIDATION_ERROR.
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

// ActivePackView identifica o CountryPack resolvido para a unidade/clínica.
type ActivePackView struct {
	CountryCode       string
	ModuleCode        string
	IsGenericFallback bool
}

// AvailablePackageView descreve um pacote de localização instalado disponível em todos os planos (RN-LOC-004).
type AvailablePackageView struct {
	CountryCode       string
	ModuleCode        string
	IsGenericFallback bool
	IncludedInPlan    bool
	DefaultLocale     string
	DefaultCurrency   string
	DefaultTimezone   string
	SupportedLocales  []string
}

// ClinicLocalizationView consolida a configuração regional efetiva (coalesce(unit, tenant)),
// versão otimista da unidade, pacote ativo, pacotes disponíveis e metadados tipados.
type ClinicLocalizationView struct {
	UnitID              uuid.UUID
	Version             int
	CountryCode         string
	Locale              string
	CurrencyCode        string
	Timezone            string
	DataRegion          string
	UserPreferredLocale *string
	EffectiveUILocale   string
	ActivePack          ActivePackView
	AvailablePackages   []AvailablePackageView
	Localization        localization.ClientLocalizationMetadata
}

// UpdateClinicLocalizationRequest define o payload de domínio para alternância regional autenticada.
type UpdateClinicLocalizationRequest struct {
	CountryCode   string
	Locale        string
	CurrencyCode  string
	Timezone      string
	ConfirmImpact bool
}

// ClinicLocalizationService define os casos de uso autenticados de GET/PUT /api/v1/clinic/localization.
type ClinicLocalizationService interface {
	GetClinicLocalization(ctx context.Context, access platformauth.AccessContext) (ClinicLocalizationView, error)
	UpdateClinicLocalization(ctx context.Context, access platformauth.AccessContext, ifMatch string, req UpdateClinicLocalizationRequest) (ClinicLocalizationView, error)
}
