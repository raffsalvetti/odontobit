package br

import (
	"slices"
	"strings"

	"github.com/raffsalvetti/odontobit/services/api/internal/platform/currency"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
)

const (
	metaKeyCNES         = "cnes"
	metaKeyCROCL        = "cro_cl"
	metaKeyMunicipalReg = "municipal_reg"
	metaKeyStateReg     = "state_reg"
	metaKeyTaxRegime    = "tax_regime"
	metaKeyIBGECityCode = "ibge_city_code"

	cnesLength         = 7
	ibgeCityCodeLength = 7
)

var validTaxRegimes = []string{
	"SIMPLES_NACIONAL",
	"LUCRO_PRESUMIDO",
	"LUCRO_REAL",
	"AUTONOMO_PF",
}

// ValidateClinicMetadata valida e normaliza as 6 chaves oficiais de clinic_profiles.country_metadata_json
// no MOD-LOC-BR, rejeitando chaves desconhecidas com ReasonUnknownMetadataKey.
func (p *Pack) ValidateClinicMetadata(meta map[string]any) (map[string]any, error) {
	if len(meta) == 0 {
		return map[string]any{}, nil
	}

	keys := make([]string, 0, len(meta))
	for k := range meta {
		keys = append(keys, k)
	}
	slices.Sort(keys)

	normalized := make(map[string]any, len(meta))
	for _, key := range keys {
		rawVal := meta[key]
		if !isOfficialClinicMetadataKey(key) {
			return nil, &localization.ValidationError{
				Field:      "country_metadata." + key,
				ReasonCode: localization.ReasonUnknownMetadataKey,
				Params: map[string]string{
					"key": key,
				},
			}
		}

		if rawVal == nil {
			continue
		}
		strVal, ok := rawVal.(string)
		if !ok {
			return nil, &localization.ValidationError{
				Field:      "country_metadata." + key,
				ReasonCode: localization.ReasonInvalidFormat,
				Params: map[string]string{
					"key": key,
				},
			}
		}

		cleanVal, err := normalizeClinicMetadataValue(key, strVal)
		if err != nil {
			return nil, err
		}
		normalized[key] = cleanVal
	}

	return normalized, nil
}

func isOfficialClinicMetadataKey(key string) bool {
	switch key {
	case metaKeyCNES, metaKeyCROCL, metaKeyMunicipalReg, metaKeyStateReg, metaKeyTaxRegime, metaKeyIBGECityCode:
		return true
	default:
		return false
	}
}

func normalizeClinicMetadataValue(key, raw string) (string, error) {
	trimmed := strings.TrimSpace(raw)
	if trimmed == "" {
		return "", nil
	}

	switch key {
	case metaKeyCNES:
		if len(trimmed) != cnesLength || !isAllASCIIDigits(trimmed) {
			return "", &localization.ValidationError{
				Field:      "country_metadata." + key,
				ReasonCode: localization.ReasonInvalidFormat,
				Params: map[string]string{
					"key":             key,
					"expected_length": "7",
				},
			}
		}
		return trimmed, nil

	case metaKeyIBGECityCode:
		if len(trimmed) != ibgeCityCodeLength || !isAllASCIIDigits(trimmed) {
			return "", &localization.ValidationError{
				Field:      "country_metadata." + key,
				ReasonCode: localization.ReasonInvalidFormat,
				Params: map[string]string{
					"key":             key,
					"expected_length": "7",
				},
			}
		}
		return trimmed, nil

	case metaKeyCROCL, metaKeyStateReg:
		return strings.ToUpper(trimmed), nil

	case metaKeyMunicipalReg:
		return trimmed, nil

	case metaKeyTaxRegime:
		upper := strings.ToUpper(trimmed)
		if !slices.Contains(validTaxRegimes, upper) {
			return "", &localization.ValidationError{
				Field:      "country_metadata." + key,
				ReasonCode: localization.ReasonInvalidFormat,
				Params: map[string]string{
					"key":   key,
					"value": upper,
				},
			}
		}
		return upper, nil

	default:
		return "", &localization.ValidationError{
			Field:      "country_metadata." + key,
			ReasonCode: localization.ReasonUnknownMetadataKey,
			Params: map[string]string{
				"key": key,
			},
		}
	}
}

// ClientMetadata retorna os metadados declarativos fortemente tipados do MOD-LOC-BR com fallback para pt-BR.
func (p *Pack) ClientMetadata(locale string) localization.ClientLocalizationMetadata {
	effectiveLocale := p.DefaultLocale()
	if trimmed := strings.TrimSpace(locale); slices.Contains(p.SupportedLocales(), trimmed) {
		effectiveLocale = trimmed
	}

	minorUnits, _ := currency.MinorUnits(p.DefaultCurrency())
	caps := localization.DeriveCapabilities(p, []string{"TUSS"})

	taxRegimeOptions := make([]string, len(validTaxRegimes))
	copy(taxRegimeOptions, validTaxRegimes)

	return localization.ClientLocalizationMetadata{
		CountryCode:        p.CountryCode(),
		ModuleCode:         p.ModuleCode(),
		IsGenericFallback:  false,
		Locale:             effectiveLocale,
		SupportedLocales:   p.SupportedLocales(),
		CurrencyCode:       p.DefaultCurrency(),
		CurrencyMinorUnits: minorUnits,
		DefaultTimezone:    p.DefaultTimezone(),
		PaperSizes:         p.SupportedPaperSizes(),
		ToothNotation:      p.ToothNotation(),
		PersonDocumentTypes: []localization.PersonDocumentTypeSpec{
			{
				Code:          docTypeCPF,
				LabelKey:      "loc.br.doc.cpf",
				FallbackLabel: "CPF",
				Mask:          "###.###.###-##",
				Pattern:       `^\d{11}$`,
				IsDefault:     true,
			},
			{
				Code:                   localization.DocTypePassport,
				LabelKey:               "loc.common.doc.passport",
				FallbackLabel:          "Passaporte",
				RequiresIssuingCountry: true,
				IsDefault:              false,
			},
			{
				Code:                   localization.DocTypeForeignID,
				LabelKey:               "loc.common.doc.foreign_id",
				FallbackLabel:          "Documento Estrangeiro",
				RequiresIssuingCountry: true,
				IsDefault:              false,
			},
		},
		ClinicTaxIDTypes: []localization.ClinicTaxIDTypeSpec{
			{
				Code:          docTypeCPF,
				EntityType:    localization.EntityTypeIndividual,
				LabelKey:      "loc.br.doc.cpf",
				FallbackLabel: "CPF",
				Mask:          "###.###.###-##",
				Pattern:       `^\d{11}$`,
			},
			{
				Code:          docTypeCNPJ,
				EntityType:    localization.EntityTypeOrganization,
				LabelKey:      "loc.br.doc.cnpj",
				FallbackLabel: "CNPJ",
				Mask:          "##.###.###/####-##",
				Pattern:       `^\d{14}$`,
			},
		},
		LicenseSchema: localization.LicenseSchemaMetadata{
			AuthorityDefault:       authorityCRO,
			AuthorityLabelKey:      "loc.br.license.authority",
			FallbackAuthorityLabel: "Conselho (CRO)",
			RegionRequired:         true,
			RegionLabelKey:         "loc.br.license.region",
			FallbackRegionLabel:    "UF",
			AllowedRegions:         cloneOfficialUFs(),
		},
		AddressSchema: localization.AddressSchemaMetadata{
			PostalCodeLabelKey:      "loc.br.address.cep",
			FallbackPostalCodeLabel: "CEP",
			PostalCodeMask:          "#####-###",
			SupportsPostalLookup:    caps.PostalLookup,
			StateLabelKey:           "loc.br.address.state",
			FallbackStateLabel:      "Estado (UF)",
			DistrictVisible:         true,
		},
		ExtraClinicFields: []localization.ExtraClinicFieldSpec{
			{
				Key:           metaKeyCNES,
				Type:          "string",
				LabelKey:      "loc.br.clinic.cnes",
				FallbackLabel: "CNES",
				Mask:          "#######",
				Pattern:       `^\d{7}$`,
				MaxLength:     7,
				EntityTypes:   []string{localization.EntityTypeIndividual, localization.EntityTypeOrganization},
				Required:      false,
			},
			{
				Key:           metaKeyCROCL,
				Type:          "string",
				LabelKey:      "loc.br.clinic.cro_cl",
				FallbackLabel: "CRO-CL / EPAO",
				MaxLength:     32,
				EntityTypes:   []string{localization.EntityTypeOrganization},
				Required:      false,
			},
			{
				Key:           metaKeyMunicipalReg,
				Type:          "string",
				LabelKey:      "loc.br.clinic.municipal_reg",
				FallbackLabel: "Inscrição Municipal",
				MaxLength:     32,
				EntityTypes:   []string{localization.EntityTypeIndividual, localization.EntityTypeOrganization},
				Required:      false,
			},
			{
				Key:           metaKeyStateReg,
				Type:          "string",
				LabelKey:      "loc.br.clinic.state_reg",
				FallbackLabel: "Inscrição Estadual",
				MaxLength:     32,
				EntityTypes:   []string{localization.EntityTypeOrganization},
				Required:      false,
			},
			{
				Key:           metaKeyTaxRegime,
				Type:          "enum",
				LabelKey:      "loc.br.clinic.tax_regime",
				FallbackLabel: "Regime Tributário",
				EntityTypes:   []string{localization.EntityTypeIndividual, localization.EntityTypeOrganization},
				Options:       taxRegimeOptions,
				OptionSpecs: []localization.SelectOptionSpec{
					{Value: "SIMPLES_NACIONAL", LabelKey: "loc.br.tax_regime.simples_nacional", FallbackLabel: "Simples Nacional"},
					{Value: "LUCRO_PRESUMIDO", LabelKey: "loc.br.tax_regime.lucro_presumido", FallbackLabel: "Lucro Presumido"},
					{Value: "LUCRO_REAL", LabelKey: "loc.br.tax_regime.lucro_real", FallbackLabel: "Lucro Real"},
					{Value: "AUTONOMO_PF", LabelKey: "loc.br.tax_regime.autonomo_pf", FallbackLabel: "Autônomo (PF)"},
				},
				Required: false,
			},
			{
				Key:           metaKeyIBGECityCode,
				Type:          "string",
				LabelKey:      "loc.br.clinic.ibge_city_code",
				FallbackLabel: "Código IBGE do Município",
				Mask:          "#######",
				Pattern:       `^\d{7}$`,
				MaxLength:     7,
				EntityTypes:   []string{localization.EntityTypeIndividual, localization.EntityTypeOrganization},
				Required:      false,
			},
		},
		PaymentMethods: p.SupportedPaymentMethods(),
		Compliance:     p.CompliancePolicy(),
		Capabilities:   caps,
	}
}
