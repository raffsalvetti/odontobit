package br_test

import (
	"errors"
	"testing"

	"github.com/raffsalvetti/odontobit/services/api/internal/modules/loc/br"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
)

func TestValidateDocumentOnChange(t *testing.T) {
	pack := br.NewPack()
	previous := localization.DocumentSnapshot{
		Type:  "NATIONAL_ID",
		Value: "CI-884422",
	}

	cases := []struct {
		name           string
		acaoEdicao     string
		novoTipo       string
		novoValor      string
		resultado      string
		expectedReason localization.ReasonCode
	}{
		{
			name:       "CA-05_edicao_apenas_nome_e_telefone",
			acaoEdicao: "edicao_apenas_nome_e_telefone",
			novoTipo:   "NATIONAL_ID",
			novoValor:  "CI-884422",
			resultado:  "permitido_sem_revalidar",
		},
		{
			name:       "CA-05_alteracao_para_cpf_valido",
			acaoEdicao: "alteracao_para_cpf_valido",
			novoTipo:   "CPF",
			novoValor:  "529.982.247-25",
			resultado:  "valido_revalidado",
		},
		{
			name:           "CA-05_alteracao_para_cpf_invalido",
			acaoEdicao:     "alteracao_para_cpf_invalido",
			novoTipo:       "CPF",
			novoValor:      "111.111.111-11",
			resultado:      "rejeitado",
			expectedReason: localization.ReasonInvalidCheckDigit,
		},
		{
			name:           "CA-05_alteracao_para_tipo_invalido",
			acaoEdicao:     "alteracao_para_tipo_invalido",
			novoTipo:       "SSN",
			novoValor:      "123-45-6789",
			resultado:      "rejeitado",
			expectedReason: localization.ReasonUnsupportedDocType,
		},
	}

	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			validateCalled := false
			res, err := localization.ValidateDocumentOnChange(
				previous,
				localization.DocumentSnapshot{
					Type:  tc.novoTipo,
					Value: tc.novoValor,
				},
				func(docType, raw string) (localization.NormalizedDocument, error) {
					validateCalled = true
					return pack.ValidatePersonDocument(docType, raw)
				},
			)

			switch tc.resultado {
			case "permitido_sem_revalidar":
				if err != nil {
					t.Fatalf("esperava preservação sem erro para %s, obteve: %v", tc.acaoEdicao, err)
				}
				if validateCalled {
					t.Fatalf("esperava não invocar callback validador quando documento não mudou")
				}
				if res.Revalidated {
					t.Fatalf("esperava Revalidated=false quando documento não mudou")
				}
				if res.Document.Type != "NATIONAL_ID" {
					t.Fatalf("esperava tipo preservado NATIONAL_ID, obteve %q", res.Document.Type)
				}
			case "valido_revalidado":
				if err != nil {
					t.Fatalf("esperava revalidação bem-sucedida para %s, obteve: %v", tc.acaoEdicao, err)
				}
				if !validateCalled || !res.Revalidated {
					t.Fatalf("esperava Revalidated=true e callback validador acionado")
				}
				if res.Document.Type != "CPF" || res.Document.Normalized != "52998224725" {
					t.Fatalf("esperava CPF normalizado 52998224725, obteve %+v", res.Document)
				}
			case "rejeitado":
				if err == nil {
					t.Fatalf("esperava ValidationError (%s) para %s, obteve nil", tc.expectedReason, tc.acaoEdicao)
				}
				if !validateCalled {
					t.Fatalf("esperava callback validador acionado quando documento mudou")
				}
				var valErr *localization.ValidationError
				if !errors.As(err, &valErr) {
					t.Fatalf("esperava *localization.ValidationError, obteve %T: %v", err, err)
				}
				if valErr.ReasonCode != tc.expectedReason {
					t.Fatalf("esperava ReasonCode=%s, obteve %s", tc.expectedReason, valErr.ReasonCode)
				}
			}
		})
	}

	t.Run("CA-05_equivalencia_canonica_nao_revalida_documento_formatado_vs_normalizado", func(t *testing.T) {
		validateCalled := false
		res, err := localization.ValidateDocumentOnChange(
			localization.DocumentSnapshot{Type: "cpf", Value: "52998224725"},
			localization.DocumentSnapshot{Type: "CPF", Value: "529.982.247-25"},
			func(docType, raw string) (localization.NormalizedDocument, error) {
				validateCalled = true
				return pack.ValidatePersonDocument(docType, raw)
			},
		)
		if err != nil {
			t.Fatalf("esperava equivalência canônica sem erro, obteve: %v", err)
		}
		if validateCalled || res.Revalidated {
			t.Fatalf("esperava não revalidar quando valor normalizado e tipo são idênticos")
		}
	})

	t.Run("CA-05_atalho_ValidateClinicTaxIDOnChange_suporta_entity_type", func(t *testing.T) {
		res, err := localization.ValidateClinicTaxIDOnChange(
			pack,
			localization.EntityTypeOrganization,
			localization.DocumentSnapshot{Type: "TAX_ID", Value: "BO-998877"},
			localization.DocumentSnapshot{Type: "CNPJ", Value: "11.222.333/0001-81"},
		)
		if err != nil {
			t.Fatalf("esperava CNPJ válido revalidado para ORGANIZATION, obteve: %v", err)
		}
		if !res.Revalidated || res.Document.Type != "CNPJ" || res.Document.Normalized != "11222333000181" {
			t.Fatalf("esperava CNPJ normalizado 11222333000181, obteve %+v", res)
		}
	})
}
