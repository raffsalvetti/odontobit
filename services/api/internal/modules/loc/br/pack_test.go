package br_test

import (
	"context"
	"errors"
	"fmt"
	"slices"
	"strings"
	"testing"

	"github.com/raffsalvetti/odontobit/services/api/internal/modules/loc/br"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization/loctest"
)

func TestBrazilCountryPack(t *testing.T) {
	pack := br.NewPack()

	t.Run("CA-02_validacao_formatacao_documento_pessoal_BR", func(t *testing.T) {
		tests := []struct {
			name               string
			docType            string
			raw                string
			wantValid          bool
			expectedNormalized string
			expectedFormatted  string
			expectedReason     localization.ReasonCode
		}{
			{
				name:               "CPF_formatado_valido",
				docType:            "CPF",
				raw:                "529.982.247-25",
				wantValid:          true,
				expectedNormalized: "52998224725",
				expectedFormatted:  "529.982.247-25",
			},
			{
				name:               "CPF_apenas_digitos_valido",
				docType:            "CPF",
				raw:                "52998224725",
				wantValid:          true,
				expectedNormalized: "52998224725",
				expectedFormatted:  "529.982.247-25",
			},
			{
				name:           "CPF_digitos_repetidos_111",
				docType:        "CPF",
				raw:            "111.111.111-11",
				wantValid:      false,
				expectedReason: localization.ReasonInvalidCheckDigit,
			},
			{
				name:           "CPF_digito_verificador_incorreto",
				docType:        "CPF",
				raw:            "529.982.247-26",
				wantValid:      false,
				expectedReason: localization.ReasonInvalidCheckDigit,
			},
			{
				name:           "CPF_tamanho_invalido",
				docType:        "CPF",
				raw:            "12345",
				wantValid:      false,
				expectedReason: localization.ReasonInvalidLength,
			},
			{
				name:           "tipo_nao_suportado_SSN",
				docType:        "SSN",
				raw:            "123-45-6789",
				wantValid:      false,
				expectedReason: localization.ReasonUnsupportedDocType,
			},
		}

		// Caso de borda obrigatório: todos os CPFs com dígitos repetidos (000..999).
		for d := range 10 {
			repeated := strings.Repeat(fmt.Sprintf("%d", d), 11)
			formattedRepeated := fmt.Sprintf("%s.%s.%s-%s", repeated[0:3], repeated[3:6], repeated[6:9], repeated[9:11])
			tests = append(tests, struct {
				name               string
				docType            string
				raw                string
				wantValid          bool
				expectedNormalized string
				expectedFormatted  string
				expectedReason     localization.ReasonCode
			}{
				name:           fmt.Sprintf("CPF_repetido_%d", d),
				docType:        "CPF",
				raw:            formattedRepeated,
				wantValid:      false,
				expectedReason: localization.ReasonInvalidCheckDigit,
			})
		}

		for _, tc := range tests {
			t.Run(tc.name, func(t *testing.T) {
				got, err := pack.ValidatePersonDocument(tc.docType, tc.raw)
				if tc.wantValid {
					if err != nil {
						t.Fatalf("esperava CPF válido para %q, obteve erro: %v", tc.raw, err)
					}
					if got.Normalized != tc.expectedNormalized {
						t.Fatalf("Normalized=%q, esperava %q", got.Normalized, tc.expectedNormalized)
					}
					if got.Formatted != tc.expectedFormatted {
						t.Fatalf("Formatted=%q, esperava %q", got.Formatted, tc.expectedFormatted)
					}
					if gotFmt := pack.FormatDocument(tc.docType, got.Normalized); gotFmt != tc.expectedFormatted {
						t.Fatalf("FormatDocument(%q, %q)=%q, esperava %q", tc.docType, got.Normalized, gotFmt, tc.expectedFormatted)
					}
					return
				}

				assertBRValidationError(t, err, tc.expectedReason)
			})
		}
	})

	t.Run("CA-03_validacao_tax_id_clinica_entity_type_BR", func(t *testing.T) {
		tests := []struct {
			name               string
			entityType         string
			docType            string
			raw                string
			wantValid          bool
			expectedNormalized string
			expectedFormatted  string
			expectedReason     localization.ReasonCode
		}{
			{
				name:               "ORGANIZATION_CNPJ_valido_formatado",
				entityType:         localization.EntityTypeOrganization,
				docType:            "CNPJ",
				raw:                "11.222.333/0001-81",
				wantValid:          true,
				expectedNormalized: "11222333000181",
				expectedFormatted:  "11.222.333/0001-81",
			},
			{
				name:               "ORGANIZATION_CNPJ_valido_apenas_digitos",
				entityType:         localization.EntityTypeOrganization,
				docType:            "CNPJ",
				raw:                "11222333000181",
				wantValid:          true,
				expectedNormalized: "11222333000181",
				expectedFormatted:  "11.222.333/0001-81",
			},
			{
				name:           "ORGANIZATION_CNPJ_repetido_111",
				entityType:     localization.EntityTypeOrganization,
				docType:        "CNPJ",
				raw:            "11.111.111/1111-11",
				wantValid:      false,
				expectedReason: localization.ReasonInvalidCheckDigit,
			},
			{
				name:           "ORGANIZATION_CNPJ_digito_verificador_invalido",
				entityType:     localization.EntityTypeOrganization,
				docType:        "CNPJ",
				raw:            "11.222.333/0001-82",
				wantValid:      false,
				expectedReason: localization.ReasonInvalidCheckDigit,
			},
			{
				name:           "ORGANIZATION_CNPJ_tamanho_invalido",
				entityType:     localization.EntityTypeOrganization,
				docType:        "CNPJ",
				raw:            "11222333",
				wantValid:      false,
				expectedReason: localization.ReasonInvalidLength,
			},
			{
				name:               "INDIVIDUAL_CPF_valido",
				entityType:         localization.EntityTypeIndividual,
				docType:            "CPF",
				raw:                "529.982.247-25",
				wantValid:          true,
				expectedNormalized: "52998224725",
				expectedFormatted:  "529.982.247-25",
			},
			{
				name:           "INDIVIDUAL_CNPJ_incompativel",
				entityType:     localization.EntityTypeIndividual,
				docType:        "CNPJ",
				raw:            "11.222.333/0001-81",
				wantValid:      false,
				expectedReason: localization.ReasonUnsupportedDocType,
			},
			{
				name:           "ORGANIZATION_CPF_incompativel",
				entityType:     localization.EntityTypeOrganization,
				docType:        "CPF",
				raw:            "529.982.247-25",
				wantValid:      false,
				expectedReason: localization.ReasonUnsupportedDocType,
			},
		}

		// Caso de borda obrigatório: todos os CNPJs com dígitos repetidos (00..99).
		for d := range 10 {
			repeated := strings.Repeat(fmt.Sprintf("%d", d), 14)
			formattedRepeated := fmt.Sprintf("%s.%s.%s/%s-%s", repeated[0:2], repeated[2:5], repeated[5:8], repeated[8:12], repeated[12:14])
			tests = append(tests, struct {
				name               string
				entityType         string
				docType            string
				raw                string
				wantValid          bool
				expectedNormalized string
				expectedFormatted  string
				expectedReason     localization.ReasonCode
			}{
				name:           fmt.Sprintf("ORGANIZATION_CNPJ_repetido_%d", d),
				entityType:     localization.EntityTypeOrganization,
				docType:        "CNPJ",
				raw:            formattedRepeated,
				wantValid:      false,
				expectedReason: localization.ReasonInvalidCheckDigit,
			})
		}

		for _, tc := range tests {
			t.Run(tc.name, func(t *testing.T) {
				got, err := pack.ValidateClinicTaxID(tc.entityType, tc.docType, tc.raw)
				if tc.wantValid {
					if err != nil {
						t.Fatalf("esperava tax_id válido (%s/%s=%q), obteve erro: %v", tc.entityType, tc.docType, tc.raw, err)
					}
					if got.Normalized != tc.expectedNormalized {
						t.Fatalf("Normalized=%q, esperava %q", got.Normalized, tc.expectedNormalized)
					}
					if got.Formatted != tc.expectedFormatted {
						t.Fatalf("Formatted=%q, esperava %q", got.Formatted, tc.expectedFormatted)
					}
					return
				}

				assertBRValidationError(t, err, tc.expectedReason)
			})
		}
	})

	t.Run("CA-04_validacao_formatacao_licenca_CRO_BR", func(t *testing.T) {
		tests := []struct {
			name              string
			uf                string
			number            string
			wantValid         bool
			expectedFormatted string
			expectedReason    localization.ReasonCode
		}{
			{
				name:              "CRO_SP_valido",
				uf:                "SP",
				number:            "12345",
				wantValid:         true,
				expectedFormatted: "CRO-SP 12345",
			},
			{
				name:           "CRO_UF_invalida_XX",
				uf:             "XX",
				number:         "12345",
				wantValid:      false,
				expectedReason: localization.ReasonInvalidRegion,
			},
			{
				name:           "CRO_numero_alfabetico",
				uf:             "SP",
				number:         "ABC",
				wantValid:      false,
				expectedReason: localization.ReasonInvalidFormat,
			},
			{
				name:           "CRO_numero_vazio",
				uf:             "SP",
				number:         "",
				wantValid:      false,
				expectedReason: localization.ReasonInvalidFormat,
			},
		}

		for _, tc := range tests {
			t.Run(tc.name, func(t *testing.T) {
				got, err := pack.ValidateProfessionalLicense(localization.ProfessionalLicense{
					Authority: "CRO",
					Region:    tc.uf,
					Number:    tc.number,
				})
				if tc.wantValid {
					if err != nil {
						t.Fatalf("esperava licença válida para CRO-%s %s, obteve erro: %v", tc.uf, tc.number, err)
					}
					if got.Formatted != tc.expectedFormatted {
						t.Fatalf("Formatted=%q, esperava %q", got.Formatted, tc.expectedFormatted)
					}
					return
				}

				assertBRValidationError(t, err, tc.expectedReason)
			})
		}

		// Todas as 27 UFs oficiais do Brasil devem ser aceitas.
		officialUFs := []string{
			"AC", "AL", "AM", "AP", "BA", "CE", "DF", "ES", "GO",
			"MA", "MG", "MS", "MT", "PA", "PB", "PE", "PI", "PR",
			"RJ", "RN", "RO", "RR", "RS", "SC", "SE", "SP", "TO",
		}
		for _, uf := range officialUFs {
			t.Run("UF_oficial_"+uf, func(t *testing.T) {
				got, err := pack.ValidateProfessionalLicense(localization.ProfessionalLicense{
					Authority: "CRO",
					Region:    uf,
					Number:    "12345",
				})
				if err != nil {
					t.Fatalf("UF oficial %q deveria ser aceita, obteve erro: %v", uf, err)
				}
				want := fmt.Sprintf("CRO-%s 12345", uf)
				if got.Formatted != want {
					t.Fatalf("Formatted=%q, esperava %q", got.Formatted, want)
				}
			})
		}
	})

	t.Run("CA-05_validacao_normalizacao_endereco_CEP_BR", func(t *testing.T) {
		tests := []struct {
			name               string
			cep                string
			uf                 string
			wantValid          bool
			expectedPostalCode string
			expectedReason     localization.ReasonCode
		}{
			{
				name:               "CEP_com_hifen_valido",
				cep:                "01310-100",
				uf:                 "SP",
				wantValid:          true,
				expectedPostalCode: "01310100",
			},
			{
				name:               "CEP_apenas_digitos_valido",
				cep:                "01310100",
				uf:                 "SP",
				wantValid:          true,
				expectedPostalCode: "01310100",
			},
			{
				name:           "CEP_invalido_curto",
				cep:            "1234",
				uf:             "SP",
				wantValid:      false,
				expectedReason: localization.ReasonInvalidPostalCode,
			},
			{
				name:           "UF_invalida_XX",
				cep:            "01310-100",
				uf:             "XX",
				wantValid:      false,
				expectedReason: localization.ReasonInvalidRegion,
			},
		}

		for _, tc := range tests {
			t.Run(tc.name, func(t *testing.T) {
				got, err := pack.ValidateAddress(localization.Address{
					Street:     "Av. Paulista",
					Number:     "1000",
					District:   "Bela Vista",
					City:       "São Paulo",
					State:      tc.uf,
					PostalCode: tc.cep,
					Country:    "BR",
				})
				if tc.wantValid {
					if err != nil {
						t.Fatalf("esperava endereço válido (CEP=%q, UF=%q), obteve erro: %v", tc.cep, tc.uf, err)
					}
					if got.PostalCode != tc.expectedPostalCode {
						t.Fatalf("PostalCode=%q, esperava %q", got.PostalCode, tc.expectedPostalCode)
					}
					return
				}

				assertBRValidationError(t, err, tc.expectedReason)
			})
		}
	})

	t.Run("CA-06_validate_clinic_metadata_chaves_oficiais_e_desconhecida", func(t *testing.T) {
		t.Run("seis_chaves_oficiais_validas", func(t *testing.T) {
			input := map[string]any{
				"cnes":           " 1234567 ",
				"cro_cl":         " CRO-SP-CL-999 ",
				"municipal_reg":  " 12345 ",
				"state_reg":      " ISENTO ",
				"tax_regime":     " SIMPLES_NACIONAL ",
				"ibge_city_code": " 3550308 ",
			}

			got, err := pack.ValidateClinicMetadata(input)
			if err != nil {
				t.Fatalf("esperava metadados oficiais válidos, obteve erro: %v", err)
			}

			expected := map[string]string{
				"cnes":           "1234567",
				"cro_cl":         "CRO-SP-CL-999",
				"municipal_reg":  "12345",
				"state_reg":      "ISENTO",
				"tax_regime":     "SIMPLES_NACIONAL",
				"ibge_city_code": "3550308",
			}
			for key, want := range expected {
				gotVal, ok := got[key]
				if !ok {
					t.Fatalf("chave oficial %q ausente no resultado normalizado: %v", key, got)
				}
				if gotVal != want {
					t.Fatalf("chave %q=%v, esperava %q", key, gotVal, want)
				}
			}
		})

		t.Run("chave_desconhecida_campo_invalido", func(t *testing.T) {
			_, err := pack.ValidateClinicMetadata(map[string]any{
				"campo_invalido": "bar",
			})
			assertBRValidationError(t, err, localization.ReasonUnknownMetadataKey)
		})
	})

	t.Run("CA-10_suite_RunCountryPackContractTests_GENERIC_e_BR_com_capabilities_dinamicas", func(t *testing.T) {
		genericPack := localization.NewGenericPack()

		t.Run("contract_GENERIC", func(t *testing.T) {
			loctest.RunCountryPackContractTests(t, genericPack, loctest.ContractFixtures{
				ValidPersonDocs: []loctest.DocSample{
					{DocType: "NATIONAL_ID", Raw: "AB-123456"},
				},
				InvalidPersonDocs: []loctest.DocSample{
					{DocType: "NATIONAL_ID", Raw: ""},
				},
				ValidClinicTaxIDs: []loctest.DocSample{
					{EntityType: localization.EntityTypeOrganization, DocType: "TAX_ID", Raw: "TAX-998877"},
				},
				InvalidClinicTaxIDs: []loctest.DocSample{
					{EntityType: localization.EntityTypeOrganization, DocType: "TAX_ID", Raw: ""},
				},
				ValidLicenses: []loctest.LicenseSample{
					{Input: localization.ProfessionalLicense{Authority: "BOARD", Region: "ON", Number: "12345"}},
				},
				InvalidLicenses: []loctest.LicenseSample{
					{Input: localization.ProfessionalLicense{Authority: "", Region: "", Number: ""}},
				},
				ValidAddresses: []loctest.AddressSample{
					{Input: localization.Address{Street: "Main St", Number: "100", City: "La Paz", State: "LP", PostalCode: "0001", Country: "BO"}},
				},
				ValidClinicMetadata: []loctest.ClinicMetadataSample{
					{Input: map[string]any{}},
				},
			})
		})

		t.Run("contract_MOD-LOC-BR", func(t *testing.T) {
			loctest.RunCountryPackContractTests(t, pack, loctest.ContractFixtures{
				ValidPersonDocs: []loctest.DocSample{
					{DocType: "CPF", Raw: "529.982.247-25", Normalized: "52998224725", Formatted: "529.982.247-25"},
				},
				InvalidPersonDocs: []loctest.DocSample{
					{DocType: "CPF", Raw: "111.111.111-11", ReasonCode: localization.ReasonInvalidCheckDigit},
					{DocType: "SSN", Raw: "123-45-6789", ReasonCode: localization.ReasonUnsupportedDocType},
				},
				ValidClinicTaxIDs: []loctest.DocSample{
					{EntityType: localization.EntityTypeOrganization, DocType: "CNPJ", Raw: "11.222.333/0001-81", Normalized: "11222333000181", Formatted: "11.222.333/0001-81"},
					{EntityType: localization.EntityTypeIndividual, DocType: "CPF", Raw: "529.982.247-25", Normalized: "52998224725", Formatted: "529.982.247-25"},
				},
				InvalidClinicTaxIDs: []loctest.DocSample{
					{EntityType: localization.EntityTypeIndividual, DocType: "CNPJ", Raw: "11.222.333/0001-81", ReasonCode: localization.ReasonUnsupportedDocType},
				},
				ValidLicenses: []loctest.LicenseSample{
					{Input: localization.ProfessionalLicense{Authority: "CRO", Region: "SP", Number: "12345"}, Formatted: "CRO-SP 12345"},
				},
				InvalidLicenses: []loctest.LicenseSample{
					{Input: localization.ProfessionalLicense{Authority: "CRO", Region: "XX", Number: "12345"}, ReasonCode: localization.ReasonInvalidRegion},
				},
				ValidAddresses: []loctest.AddressSample{
					{
						Input:              localization.Address{Street: "Av. Paulista", Number: "1000", District: "Bela Vista", City: "São Paulo", State: "SP", PostalCode: "01310-100", Country: "BR"},
						ExpectedPostalCode: "01310100",
					},
				},
				InvalidAddresses: []loctest.AddressSample{
					{
						Input:      localization.Address{Street: "Av. Paulista", Number: "1000", City: "São Paulo", State: "SP", PostalCode: "1234", Country: "BR"},
						ReasonCode: localization.ReasonInvalidPostalCode,
					},
				},
				ValidClinicMetadata: []loctest.ClinicMetadataSample{
					{
						Input:    map[string]any{"cnes": " 1234567 ", "ibge_city_code": " 3550308 "},
						Expected: map[string]any{"cnes": "1234567", "ibge_city_code": "3550308"},
					},
				},
				InvalidClinicMetadata: []loctest.ClinicMetadataSample{
					{
						Input:      map[string]any{"campo_invalido": "bar"},
						ReasonCode: localization.ReasonUnknownMetadataKey,
					},
				},
			})
		})

		// Políticas e capacidades específicas exigidas por CA-10 para MOD-LOC-BR e GENERIC na Sprint 1.
		policy := pack.CompliancePolicy()
		if policy.RetentionYears != 20 || policy.AgeOfMajority != 18 || policy.PrivacyFramework != "LGPD" || !policy.RequiresLicenseOnClinicalDocs {
			t.Fatalf("CompliancePolicy do MOD-LOC-BR divergente: %+v", policy)
		}
		if pack.ToothNotation() != localization.ToothNotationFDI {
			t.Fatalf("ToothNotation=%q, esperava %q", pack.ToothNotation(), localization.ToothNotationFDI)
		}
		papers := pack.SupportedPaperSizes()
		for _, wantPaper := range []localization.PaperSize{
			localization.PaperSizeA4,
			localization.PaperSizeA5,
			localization.PaperSizeLetterhead,
		} {
			if !slices.Contains(papers, wantPaper) {
				t.Fatalf("SupportedPaperSizes %v deve conter %q", papers, wantPaper)
			}
		}

		brMeta := pack.ClientMetadata("pt-BR")
		if brMeta.Capabilities.PostalLookup || brMeta.AddressSchema.SupportsPostalLookup {
			t.Fatalf("MOD-LOC-BR na Sprint 1 não implementa PostalLookupProvider; esperava postal_lookup=false e supports_postal_lookup=false")
		}
		if brMeta.Capabilities.ControlledPrescription {
			t.Fatalf("MOD-LOC-BR na Sprint 1 não implementa ControlledPrescriptionProvider; esperava controlled_prescription=false")
		}
		if brMeta.Capabilities.TaxExports == nil || len(brMeta.Capabilities.TaxExports) != 0 {
			t.Fatalf("MOD-LOC-BR na Sprint 1 esperava tax_exports vazio ([]), obteve %#v", brMeta.Capabilities.TaxExports)
		}
		if !slices.Equal(brMeta.Capabilities.ReferenceCatalogSystems, []string{"TUSS"}) {
			t.Fatalf("MOD-LOC-BR esperava reference_catalog_systems=[TUSS], obteve %v", brMeta.Capabilities.ReferenceCatalogSystems)
		}

		genMeta := genericPack.ClientMetadata(genericPack.DefaultLocale())
		if genMeta.Capabilities.PostalLookup || genMeta.AddressSchema.SupportsPostalLookup || genMeta.Capabilities.ControlledPrescription {
			t.Fatalf("GENERIC esperava capabilities ISP desabilitadas, obteve %+v", genMeta.Capabilities)
		}
		if genMeta.Capabilities.TaxExports == nil || len(genMeta.Capabilities.TaxExports) != 0 {
			t.Fatalf("GENERIC esperava tax_exports=[], obteve %#v", genMeta.Capabilities.TaxExports)
		}
		if genMeta.Capabilities.ReferenceCatalogSystems == nil || len(genMeta.Capabilities.ReferenceCatalogSystems) != 0 {
			t.Fatalf("GENERIC esperava reference_catalog_systems=[], obteve %#v", genMeta.Capabilities.ReferenceCatalogSystems)
		}

		// Prova objetiva de derivação dinâmica por type assertion (não hardcoded).
		spy := &spyCapabilitiesPack{CountryPack: pack}
		derived := localization.DeriveCapabilities(spy, []string{"TUSS"})
		if !derived.PostalLookup {
			t.Fatal("DeriveCapabilities deveria detectar PostalLookupProvider via type assertion")
		}
		if !derived.ControlledPrescription {
			t.Fatal("DeriveCapabilities deveria detectar ControlledPrescriptionProvider via type assertion")
		}
		if !slices.Equal(derived.TaxExports, []string{"br-carne-leao"}) {
			t.Fatalf("DeriveCapabilities deveria extrair TaxExportProvider.SupportedTaxExports(), obteve %v", derived.TaxExports)
		}
		if !slices.Equal(derived.ReferenceCatalogSystems, []string{"TUSS"}) {
			t.Fatalf("DeriveCapabilities deveria preservar reference_catalog_systems=[TUSS], obteve %v", derived.ReferenceCatalogSystems)
		}
	})

	t.Run("CA-11_client_metadata_degrada_para_DefaultLocale_em_locale_nao_suportado", func(t *testing.T) {
		if pack.DefaultLocale() != "pt-BR" {
			t.Fatalf("DefaultLocale()=%q, esperava %q", pack.DefaultLocale(), "pt-BR")
		}

		meta := pack.ClientMetadata("fr-CA")
		if meta.Locale != "pt-BR" {
			t.Fatalf("ClientMetadata(\"fr-CA\").Locale=%q, esperava degradação para %q", meta.Locale, "pt-BR")
		}
		if meta.CountryCode != "BR" || meta.ModuleCode != "MOD-LOC-BR" || meta.IsGenericFallback {
			t.Fatalf("metadados de identificação inválidos no fallback de locale: country=%q module=%q fallback=%v", meta.CountryCode, meta.ModuleCode, meta.IsGenericFallback)
		}
		if meta.CurrencyCode != "BRL" || meta.CurrencyMinorUnits != 2 || meta.DefaultTimezone == "" {
			t.Fatalf("metadados regionais incompletos no fallback de locale: currency=%q minor=%d tz=%q", meta.CurrencyCode, meta.CurrencyMinorUnits, meta.DefaultTimezone)
		}
		if len(meta.SupportedLocales) == 0 || len(meta.PaperSizes) == 0 || meta.ToothNotation != localization.ToothNotationFDI {
			t.Fatalf("metadados de impressão/odontograma incompletos no fallback de locale: %+v", meta)
		}
		if len(meta.PersonDocumentTypes) == 0 || len(meta.ClinicTaxIDTypes) == 0 || len(meta.ExtraClinicFields) == 0 || len(meta.PaymentMethods) == 0 {
			t.Fatalf("listas obrigatórias vazias no fallback de locale: person=%d tax=%d extra=%d pay=%d",
				len(meta.PersonDocumentTypes), len(meta.ClinicTaxIDTypes), len(meta.ExtraClinicFields), len(meta.PaymentMethods))
		}
		if meta.LicenseSchema.AuthorityDefault != "CRO" || meta.AddressSchema.FallbackPostalCodeLabel == "" {
			t.Fatalf("schemas de licença/endereço incompletos no fallback de locale: license=%+v address=%+v", meta.LicenseSchema, meta.AddressSchema)
		}
	})
}

func assertBRValidationError(t *testing.T, err error, expectedReason localization.ReasonCode) {
	t.Helper()
	if err == nil {
		t.Fatalf("esperava *localization.ValidationError (%s), obteve nil", expectedReason)
	}
	var valErr *localization.ValidationError
	if !errors.As(err, &valErr) {
		t.Fatalf("esperava *localization.ValidationError, obteve %T (%v)", err, err)
	}
	if valErr.Field == "" {
		t.Fatalf("ValidationError deve informar Field não vazio: %+v", valErr)
	}
	if valErr.ReasonCode != expectedReason {
		t.Fatalf("ReasonCode=%q, esperava %q (field=%q)", valErr.ReasonCode, expectedReason, valErr.Field)
	}
}

type spyCapabilitiesPack struct {
	localization.CountryPack
}

func (s *spyCapabilitiesPack) LookupPostalCode(_ context.Context, _ string) (localization.Address, error) {
	return localization.Address{}, nil
}

func (s *spyCapabilitiesPack) ControlledPrescriptionSpec() localization.ControlledPrescriptionSpec {
	return localization.ControlledPrescriptionSpec{Copies: 2}
}

func (s *spyCapabilitiesPack) ValidateControlledPrescription(_ localization.ControlledPrescriptionInput) error {
	return nil
}

func (s *spyCapabilitiesPack) SupportedTaxExports() []localization.TaxExportSpec {
	return []localization.TaxExportSpec{
		{Code: "br-carne-leao", Scope: localization.EntityTypeIndividual, Period: "MONTHLY"},
	}
}

func (s *spyCapabilitiesPack) ValidateTaxExport(_ context.Context, _ localization.TaxExportRequest) (localization.TaxExportValidationResult, error) {
	return localization.TaxExportValidationResult{Valid: true}, nil
}

func (s *spyCapabilitiesPack) GenerateTaxExport(_ context.Context, _ localization.TaxExportRequest) (localization.TaxExportArtifact, error) {
	return localization.TaxExportArtifact{}, nil
}

func TestBrazilPackOptionalAddressFields(t *testing.T) {
	pack := br.NewPack()

	validCases := []struct {
		name     string
		input    localization.Address
		wantCEP  string
		wantUF   string
		wantCity string
	}{
		{
			name:  "endereco_totalmente_vazio",
			input: localization.Address{},
		},
		{
			name:     "apenas_cidade",
			input:    localization.Address{City: "  São Paulo  "},
			wantCity: "São Paulo",
		},
		{
			name:    "apenas_cep_valido",
			input:   localization.Address{PostalCode: "01310-100"},
			wantCEP: "01310100",
		},
		{
			name:   "apenas_uf_valida",
			input:  localization.Address{State: " sp "},
			wantUF: "SP",
		},
	}

	for _, tc := range validCases {
		t.Run(tc.name, func(t *testing.T) {
			got, err := pack.ValidateAddress(tc.input)
			if err != nil {
				t.Fatalf("esperava endereço opcional válido (%+v), obteve erro: %v", tc.input, err)
			}
			if got.PostalCode != tc.wantCEP || got.State != tc.wantUF || got.City != tc.wantCity {
				t.Fatalf("normalização inesperada: obteve %+v", got)
			}
		})
	}
}
