package localization_test

import (
	"errors"
	"testing"

	"github.com/raffsalvetti/odontobit/services/api/internal/modules/loc/br"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
)

func TestLocalizationRegistryAndForeignDocuments(t *testing.T) {
	t.Run("CA-01_registry_resolve_pais_ou_fallback_GENERIC", func(t *testing.T) {
		reg := localization.NewRegistry()
		reg.Register(br.NewPack())

		tests := []struct {
			name             string
			countryCode      string
			brEnabled        bool
			expectedCountry  string
			expectedModule   string
			expectedFallback bool
		}{
			{
				name:             "BR_com_MOD-LOC-BR_habilitado",
				countryCode:      "BR",
				brEnabled:        true,
				expectedCountry:  "BR",
				expectedModule:   "MOD-LOC-BR",
				expectedFallback: false,
			},
			{
				name:             "BR_com_MOD-LOC-BR_desabilitado",
				countryCode:      "BR",
				brEnabled:        false,
				expectedCountry:  "GENERIC",
				expectedModule:   "",
				expectedFallback: true,
			},
			{
				name:             "BO_sem_pacote_registrado",
				countryCode:      "BO",
				brEnabled:        true,
				expectedCountry:  "GENERIC",
				expectedModule:   "",
				expectedFallback: true,
			},
		}

		for _, tc := range tests {
			t.Run(tc.name, func(t *testing.T) {
				pack := reg.Resolve(tc.countryCode, map[string]bool{
					"MOD-LOC-BR": tc.brEnabled,
				})
				if pack == nil {
					t.Fatal("Registry.Resolve retornou nil")
				}
				if got := pack.CountryCode(); got != tc.expectedCountry {
					t.Fatalf("CountryCode()=%q, esperava %q", got, tc.expectedCountry)
				}
				if got := pack.ModuleCode(); got != tc.expectedModule {
					t.Fatalf("ModuleCode()=%q, esperava %q", got, tc.expectedModule)
				}
				meta := pack.ClientMetadata(pack.DefaultLocale())
				if meta.IsGenericFallback != tc.expectedFallback {
					t.Fatalf("ClientMetadata.IsGenericFallback=%v, esperava %v", meta.IsGenericFallback, tc.expectedFallback)
				}
			})
		}
	})

	t.Run("CA-07_service_normaliza_PASSPORT_e_FOREIGN_ID_sem_colisao", func(t *testing.T) {
		reg := localization.NewRegistry()
		brPack := br.NewPack()
		genericPack := localization.NewGenericPack()
		reg.Register(brPack)

		svc := localization.NewService(reg)

		tests := []struct {
			name           string
			pack           localization.CountryPack
			docType        string
			raw            string
			issuingCountry string
			expected       string
		}{
			{
				name:           "MOD-LOC-BR_PASSPORT_AR",
				pack:           brPack,
				docType:        localization.DocTypePassport,
				raw:            "aa-123 456",
				issuingCountry: "AR",
				expected:       "AR:AA123456",
			},
			{
				name:           "MOD-LOC-BR_PASSPORT_UY",
				pack:           brPack,
				docType:        localization.DocTypePassport,
				raw:            "aa-123 456",
				issuingCountry: "UY",
				expected:       "UY:AA123456",
			},
			{
				name:           "GENERIC_FOREIGN_ID_BO",
				pack:           genericPack,
				docType:        localization.DocTypeForeignID,
				raw:            "id-98.765",
				issuingCountry: "BO",
				expected:       "BO:ID98765",
			},
		}

		results := make(map[string]string, len(tests))
		for _, tc := range tests {
			t.Run(tc.name, func(t *testing.T) {
				got, err := svc.ValidatePersonDocument(tc.pack, tc.docType, tc.raw, tc.issuingCountry)
				if err != nil {
					t.Fatalf("ValidatePersonDocument(%q, %q, %q) retornou erro inesperado: %v", tc.docType, tc.raw, tc.issuingCountry, err)
				}
				if got.Type != tc.docType {
					t.Fatalf("Type=%q, esperava %q", got.Type, tc.docType)
				}
				if got.Normalized != tc.expected {
					t.Fatalf("Normalized=%q, esperava %q", got.Normalized, tc.expected)
				}
				results[tc.name] = got.Normalized
			})
		}

		if results["MOD-LOC-BR_PASSPORT_AR"] == results["MOD-LOC-BR_PASSPORT_UY"] {
			t.Fatalf("passaportes de nacionalidades distintas (AR vs UY) colidiram: %q", results["MOD-LOC-BR_PASSPORT_AR"])
		}
	})

	t.Run("CA-08_documentos_estrangeiros_rejeitam_issuing_country_ausente_ou_invalido", func(t *testing.T) {
		reg := localization.NewRegistry()
		brPack := br.NewPack()
		reg.Register(brPack)
		svc := localization.NewService(reg)

		tests := []struct {
			name           string
			docType        string
			issuingCountry string
		}{
			{name: "PASSPORT_sem_emissor", docType: localization.DocTypePassport, issuingCountry: ""},
			{name: "PASSPORT_emissor_numerico_99", docType: localization.DocTypePassport, issuingCountry: "99"},
			{name: "FOREIGN_ID_sem_emissor", docType: localization.DocTypeForeignID, issuingCountry: ""},
		}

		for _, tc := range tests {
			t.Run(tc.name, func(t *testing.T) {
				_, err := svc.ValidatePersonDocument(brPack, tc.docType, "AA123456", tc.issuingCountry)
				if err == nil {
					t.Fatalf("esperava ValidationError para %s com issuing_country=%q, obteve nil", tc.docType, tc.issuingCountry)
				}
				var valErr *localization.ValidationError
				if !errors.As(err, &valErr) {
					t.Fatalf("esperava *localization.ValidationError, obteve %T (%v)", err, err)
				}
				if valErr.Field != "issuing_country" {
					t.Fatalf("Field=%q, esperava %q", valErr.Field, "issuing_country")
				}
				if valErr.ReasonCode != localization.ReasonInvalidFormat {
					t.Fatalf("ReasonCode=%q, esperava %q", valErr.ReasonCode, localization.ReasonInvalidFormat)
				}
			})
		}
	})
}

func TestGenericPackOptionalAddressFields(t *testing.T) {
	pack := localization.NewGenericPack()

	validCases := []struct {
		name  string
		input localization.Address
	}{
		{
			name:  "endereco_totalmente_vazio",
			input: localization.Address{},
		},
		{
			name:  "apenas_cidade",
			input: localization.Address{City: "  La Paz  "},
		},
		{
			name:  "apenas_codigo_postal",
			input: localization.Address{PostalCode: " 10001 "},
		},
		{
			name:  "apenas_pais_iso",
			input: localization.Address{Country: " bo "},
		},
	}

	for _, tc := range validCases {
		t.Run(tc.name, func(t *testing.T) {
			got, err := pack.ValidateAddress(tc.input)
			if err != nil {
				t.Fatalf("esperava endereço opcional válido (%+v), obteve erro: %v", tc.input, err)
			}
			if tc.input.Country != "" && got.Country != "BO" {
				t.Fatalf("Country=%q, esperava BO", got.Country)
			}
		})
	}

	t.Run("pais_invalido_quando_informado_continua_rejeitado", func(t *testing.T) {
		_, err := pack.ValidateAddress(localization.Address{Country: "99"})
		var valErr *localization.ValidationError
		if !errors.As(err, &valErr) || valErr.ReasonCode != localization.ReasonInvalidRegion {
			t.Fatalf("esperava ReasonInvalidRegion para país inválido, obteve %v", err)
		}
	})
}
