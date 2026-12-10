package localization

import "errors"

var errNotImplemented = errors.New("not implemented")

// GenericPack implementa o pacote neutro global de fallback (ADR-0008).
type GenericPack struct{}

// NewGenericPack cria uma instância do pacote de fallback GENERIC.
func NewGenericPack() *GenericPack {
	return &GenericPack{}
}

func (p *GenericPack) ModuleCode() string {
	return ""
}

func (p *GenericPack) CountryCode() string {
	return ""
}

func (p *GenericPack) DefaultLocale() string {
	return ""
}

func (p *GenericPack) SupportedLocales() []string {
	return nil
}

func (p *GenericPack) DefaultCurrency() string {
	return ""
}

func (p *GenericPack) DefaultTimezone() string {
	return ""
}

func (p *GenericPack) SupportedPaperSizes() []PaperSize {
	return nil
}

func (p *GenericPack) ToothNotation() ToothNotation {
	return ""
}

func (p *GenericPack) ValidatePersonDocument(_, _ string) (NormalizedDocument, error) {
	return NormalizedDocument{}, errNotImplemented
}

func (p *GenericPack) ValidateClinicTaxID(_, _, _ string) (NormalizedDocument, error) {
	return NormalizedDocument{}, errNotImplemented
}

func (p *GenericPack) ValidateProfessionalLicense(_ ProfessionalLicense) (NormalizedLicense, error) {
	return NormalizedLicense{}, errNotImplemented
}

func (p *GenericPack) ValidateAddress(_ Address) (Address, error) {
	return Address{}, errNotImplemented
}

func (p *GenericPack) ValidateClinicMetadata(_ map[string]any) (map[string]any, error) {
	return nil, errNotImplemented
}

func (p *GenericPack) FormatDocument(_, _ string) string {
	return ""
}

func (p *GenericPack) SupportedPaymentMethods() []PaymentMethodSpec {
	return nil
}

func (p *GenericPack) CompliancePolicy() CompliancePolicy {
	return CompliancePolicy{}
}

func (p *GenericPack) ClientMetadata(_ string) ClientLocalizationMetadata {
	return ClientLocalizationMetadata{}
}
