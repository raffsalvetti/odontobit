package localization

import (
	"slices"
	"strings"

	"github.com/raffsalvetti/odontobit/services/api/internal/platform/currency"
)

const (
	genericDefaultLocale   = "en"
	genericDefaultCurrency = "USD"
	genericDefaultTimezone = "UTC"
	genericPostalMaxLength = 20
)

// GenericPack implementa o pacote neutro global de fallback (ADR-0008).
type GenericPack struct{}

// NewGenericPack cria uma instância do pacote de fallback GENERIC.
func NewGenericPack() *GenericPack {
	return &GenericPack{}
}

// ModuleCode retorna vazio pois GENERIC é embutido no MOD-CORE sem módulo regional exclusivo.
func (p *GenericPack) ModuleCode() string {
	return ""
}

// CountryCode retorna o identificador canônico do fallback global.
func (p *GenericPack) CountryCode() string {
	return CountryCodeGeneric
}

// DefaultLocale retorna o locale BCP 47 padrão neutro do pacote GENERIC.
func (p *GenericPack) DefaultLocale() string {
	return genericDefaultLocale
}

// SupportedLocales retorna os locales suportados pelo pacote GENERIC.
func (p *GenericPack) SupportedLocales() []string {
	return []string{genericDefaultLocale}
}

// DefaultCurrency retorna a moeda ISO 4217 padrão do pacote GENERIC.
func (p *GenericPack) DefaultCurrency() string {
	return genericDefaultCurrency
}

// DefaultTimezone retorna o fuso horário IANA padrão do pacote GENERIC.
func (p *GenericPack) DefaultTimezone() string {
	return genericDefaultTimezone
}

// SupportedPaperSizes retorna os formatos universais de papel suportados pelo pacote GENERIC.
func (p *GenericPack) SupportedPaperSizes() []PaperSize {
	return []PaperSize{PaperSizeA4, PaperSizeLetter, PaperSizeLetterhead}
}

// ToothNotation retorna a notação canônica FDI do odontograma.
func (p *GenericPack) ToothNotation() ToothNotation {
	return ToothNotationFDI
}

// ValidatePersonDocument aplica validação estrutural neutra (alfanumérico, comprimento seguro) para GENERIC.
func (p *GenericPack) ValidatePersonDocument(docType, raw string) (NormalizedDocument, error) {
	normalizedType := strings.ToUpper(strings.TrimSpace(docType))
	if normalizedType == "" {
		return NormalizedDocument{}, &ValidationError{
			Field:      "national_id_type",
			ReasonCode: ReasonUnsupportedDocType,
		}
	}

	cleaned, err := normalizeAlphanumericDocument(raw, "national_id", normalizedType)
	if err != nil {
		return NormalizedDocument{}, err
	}

	return NormalizedDocument{
		Type:       normalizedType,
		Normalized: cleaned,
		Formatted:  cleaned,
	}, nil
}

// ValidateClinicTaxID aplica validação estrutural neutra para identificador fiscal da clínica no GENERIC.
func (p *GenericPack) ValidateClinicTaxID(entityType, docType, raw string) (NormalizedDocument, error) {
	normalizedEntity := strings.ToUpper(strings.TrimSpace(entityType))
	if normalizedEntity != EntityTypeIndividual && normalizedEntity != EntityTypeOrganization {
		return NormalizedDocument{}, &ValidationError{
			Field:      "entity_type",
			ReasonCode: ReasonInvalidFormat,
			Params: map[string]string{
				"entity_type": normalizedEntity,
			},
		}
	}

	normalizedType := strings.ToUpper(strings.TrimSpace(docType))
	if normalizedType == "" {
		return NormalizedDocument{}, &ValidationError{
			Field:      "tax_id_type",
			ReasonCode: ReasonUnsupportedDocType,
		}
	}

	cleaned, err := normalizeAlphanumericDocument(raw, "tax_id", normalizedType)
	if err != nil {
		return NormalizedDocument{}, err
	}

	return NormalizedDocument{
		Type:       normalizedType,
		Normalized: cleaned,
		Formatted:  cleaned,
	}, nil
}

// ValidateProfessionalLicense aplica validação estrutural neutra para registro de conselho no GENERIC.
func (p *GenericPack) ValidateProfessionalLicense(lic ProfessionalLicense) (NormalizedLicense, error) {
	authority := strings.ToUpper(strings.TrimSpace(lic.Authority))
	if authority == "" {
		return NormalizedLicense{}, &ValidationError{
			Field:      "license.authority",
			ReasonCode: ReasonInvalidFormat,
		}
	}

	number := strings.TrimSpace(lic.Number)
	if number == "" {
		return NormalizedLicense{}, &ValidationError{
			Field:      "license.number",
			ReasonCode: ReasonInvalidFormat,
		}
	}

	region := strings.ToUpper(strings.TrimSpace(lic.Region))
	formatted := authority + " " + number
	if region != "" {
		formatted = authority + "-" + region + " " + number
	}

	return NormalizedLicense{
		Authority: authority,
		Region:    region,
		Number:    number,
		Formatted: formatted,
	}, nil
}

// ValidateAddress normaliza campos de endereço em formato global agnóstico.
func (p *GenericPack) ValidateAddress(addr Address) (Address, error) {
	normalized := Address{
		Street:     strings.TrimSpace(addr.Street),
		Number:     strings.TrimSpace(addr.Number),
		Complement: strings.TrimSpace(addr.Complement),
		District:   strings.TrimSpace(addr.District),
		City:       strings.TrimSpace(addr.City),
		State:      strings.TrimSpace(addr.State),
		PostalCode: strings.TrimSpace(addr.PostalCode),
		Country:    strings.ToUpper(strings.TrimSpace(addr.Country)),
	}

	if normalized.Street == "" {
		return Address{}, &ValidationError{
			Field:      "address.street",
			ReasonCode: ReasonInvalidFormat,
		}
	}
	if normalized.City == "" {
		return Address{}, &ValidationError{
			Field:      "address.city",
			ReasonCode: ReasonInvalidFormat,
		}
	}
	if len(normalized.PostalCode) > genericPostalMaxLength {
		return Address{}, &ValidationError{
			Field:      "address.postal_code",
			ReasonCode: ReasonInvalidPostalCode,
		}
	}
	if normalized.Country != "" && !isValidISO3166Alpha2(normalized.Country) {
		return Address{}, &ValidationError{
			Field:      "address.country",
			ReasonCode: ReasonInvalidRegion,
			Params: map[string]string{
				"country": normalized.Country,
			},
		}
	}

	return normalized, nil
}

// ValidateClinicMetadata valida metadados específicos de clínica (GENERIC não declara chaves extras).
func (p *GenericPack) ValidateClinicMetadata(meta map[string]any) (map[string]any, error) {
	if len(meta) == 0 {
		return map[string]any{}, nil
	}

	keys := make([]string, 0, len(meta))
	for k := range meta {
		keys = append(keys, k)
	}
	slices.Sort(keys)

	return nil, &ValidationError{
		Field:      "country_metadata." + keys[0],
		ReasonCode: ReasonUnknownMetadataKey,
		Params: map[string]string{
			"key": keys[0],
		},
	}
}

// FormatDocument retorna a representação formatada do documento normalizado para PDFs e UI.
func (p *GenericPack) FormatDocument(_, normalized string) string {
	return strings.TrimSpace(normalized)
}

// SupportedPaymentMethods retorna os meios de pagamento universais suportados pelo fallback GENERIC.
func (p *GenericPack) SupportedPaymentMethods() []PaymentMethodSpec {
	return []PaymentMethodSpec{
		{
			Code:          "CASH",
			LabelKey:      "fin.payment.cash",
			FallbackLabel: "Cash",
		},
		{
			Code:          "CREDIT_CARD",
			LabelKey:      "fin.payment.credit_card",
			FallbackLabel: "Credit Card",
		},
		{
			Code:          "DEBIT_CARD",
			LabelKey:      "fin.payment.debit_card",
			FallbackLabel: "Debit Card",
		},
		{
			Code:          "BANK_TRANSFER",
			LabelKey:      "fin.payment.bank_transfer",
			FallbackLabel: "Bank Transfer",
		},
	}
}

// CompliancePolicy retorna a política de conformidade conservadora do fallback GENERIC.
func (p *GenericPack) CompliancePolicy() CompliancePolicy {
	return CompliancePolicy{
		RetentionYears:                20,
		AgeOfMajority:                 18,
		PrivacyFramework:              CountryCodeGeneric,
		RequiresLicenseOnClinicalDocs: true,
	}
}

// ClientMetadata retorna os metadados declarativos fortemente tipados do pacote GENERIC.
func (p *GenericPack) ClientMetadata(locale string) ClientLocalizationMetadata {
	effectiveLocale := p.DefaultLocale()
	if slices.Contains(p.SupportedLocales(), strings.TrimSpace(locale)) {
		effectiveLocale = strings.TrimSpace(locale)
	}

	minorUnits, _ := currency.MinorUnits(p.DefaultCurrency())
	caps := DeriveCapabilities(p, []string{})

	return ClientLocalizationMetadata{
		CountryCode:        p.CountryCode(),
		ModuleCode:         p.ModuleCode(),
		IsGenericFallback:  true,
		Locale:             effectiveLocale,
		SupportedLocales:   p.SupportedLocales(),
		CurrencyCode:       p.DefaultCurrency(),
		CurrencyMinorUnits: minorUnits,
		DefaultTimezone:    p.DefaultTimezone(),
		PaperSizes:         p.SupportedPaperSizes(),
		ToothNotation:      p.ToothNotation(),
		PersonDocumentTypes: []PersonDocumentTypeSpec{
			{
				Code:          "NATIONAL_ID",
				LabelKey:      "loc.generic.doc.national_id",
				FallbackLabel: "National ID",
				IsDefault:     true,
			},
			{
				Code:                   DocTypePassport,
				LabelKey:               "loc.common.doc.passport",
				FallbackLabel:          "Passport",
				RequiresIssuingCountry: true,
				IsDefault:              false,
			},
			{
				Code:                   DocTypeForeignID,
				LabelKey:               "loc.common.doc.foreign_id",
				FallbackLabel:          "Foreign ID",
				RequiresIssuingCountry: true,
				IsDefault:              false,
			},
		},
		ClinicTaxIDTypes: []ClinicTaxIDTypeSpec{
			{
				Code:          "TAX_ID",
				EntityType:    EntityTypeIndividual,
				LabelKey:      "loc.generic.doc.tax_id",
				FallbackLabel: "Tax ID",
			},
			{
				Code:          "TAX_ID",
				EntityType:    EntityTypeOrganization,
				LabelKey:      "loc.generic.doc.tax_id",
				FallbackLabel: "Tax ID",
			},
		},
		LicenseSchema: LicenseSchemaMetadata{
			AuthorityDefault:       "",
			AuthorityLabelKey:      "loc.generic.license.authority",
			FallbackAuthorityLabel: "License Authority",
			RegionRequired:         false,
			RegionLabelKey:         "loc.generic.license.region",
			FallbackRegionLabel:    "Region",
			AllowedRegions:         []string{},
		},
		AddressSchema: AddressSchemaMetadata{
			PostalCodeLabelKey:      "loc.generic.address.postal_code",
			FallbackPostalCodeLabel: "Postal Code",
			SupportsPostalLookup:    caps.PostalLookup,
			StateLabelKey:           "loc.generic.address.state",
			FallbackStateLabel:      "State / Province",
			DistrictVisible:         false,
		},
		ExtraClinicFields: []ExtraClinicFieldSpec{},
		PaymentMethods:    p.SupportedPaymentMethods(),
		Compliance:        p.CompliancePolicy(),
		Capabilities:      caps,
	}
}
