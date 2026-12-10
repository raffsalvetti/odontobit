package br

import (
	"errors"

	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
)

var errNotImplemented = errors.New("not implemented")

// Pack implementa o contrato localization.CountryPack para o módulo MOD-LOC-BR (Brasil).
type Pack struct{}

// NewPack cria uma instância do pacote MOD-LOC-BR para registro explícito em cmd/api.
func NewPack() *Pack {
	return &Pack{}
}

func (p *Pack) ModuleCode() string {
	return ""
}

func (p *Pack) CountryCode() string {
	return ""
}

func (p *Pack) DefaultLocale() string {
	return ""
}

func (p *Pack) SupportedLocales() []string {
	return nil
}

func (p *Pack) DefaultCurrency() string {
	return ""
}

func (p *Pack) DefaultTimezone() string {
	return ""
}

func (p *Pack) SupportedPaperSizes() []localization.PaperSize {
	return nil
}

func (p *Pack) ToothNotation() localization.ToothNotation {
	return ""
}

func (p *Pack) ValidatePersonDocument(_, _ string) (localization.NormalizedDocument, error) {
	return localization.NormalizedDocument{}, errNotImplemented
}

func (p *Pack) ValidateClinicTaxID(_, _, _ string) (localization.NormalizedDocument, error) {
	return localization.NormalizedDocument{}, errNotImplemented
}

func (p *Pack) ValidateProfessionalLicense(_ localization.ProfessionalLicense) (localization.NormalizedLicense, error) {
	return localization.NormalizedLicense{}, errNotImplemented
}

func (p *Pack) ValidateAddress(_ localization.Address) (localization.Address, error) {
	return localization.Address{}, errNotImplemented
}

func (p *Pack) ValidateClinicMetadata(_ map[string]any) (map[string]any, error) {
	return nil, errNotImplemented
}

func (p *Pack) FormatDocument(_, _ string) string {
	return ""
}

func (p *Pack) SupportedPaymentMethods() []localization.PaymentMethodSpec {
	return nil
}

func (p *Pack) CompliancePolicy() localization.CompliancePolicy {
	return localization.CompliancePolicy{}
}

func (p *Pack) ClientMetadata(_ string) localization.ClientLocalizationMetadata {
	return localization.ClientLocalizationMetadata{}
}
