package localization

import (
	"errors"
	"strings"
	"unicode"
)

// DocumentSnapshot representa a tupla identificadora (tipo, valor) de um documento persistido ou recebido.
type DocumentSnapshot struct {
	Type  string
	Value string
}

// DocumentChangeResult indica se o documento foi preservado sem revalidação ou revalidado sob o CountryPack ativo.
type DocumentChangeResult struct {
	Revalidated bool
	Document    NormalizedDocument
}

// ValidateDocumentOnChange compara os documentos anterior e atual em forma canônica
// (tipo em maiúsculas e valor alfanumérico normalizado — ex.: "52998224725" vs. "529.982.247-25").
// Quando a tupla identificadora não muda, preserva o documento legado sem revalidar (RN-LOC-004).
// Quando muda, invoca validateFn e retorna o NormalizedDocument validado com Revalidated = true.
func ValidateDocumentOnChange(
	previous DocumentSnapshot,
	current DocumentSnapshot,
	validateFn func(docType, raw string) (NormalizedDocument, error),
) (DocumentChangeResult, error) {
	prevType := strings.ToUpper(strings.TrimSpace(previous.Type))
	currType := strings.ToUpper(strings.TrimSpace(current.Type))
	prevVal := canonicalDocumentValue(previous.Value)
	currVal := canonicalDocumentValue(current.Value)

	if prevType == currType && prevVal == currVal {
		return DocumentChangeResult{
			Revalidated: false,
			Document: NormalizedDocument{
				Type:       prevType,
				Normalized: prevVal,
				Formatted:  strings.TrimSpace(previous.Value),
			},
		}, nil
	}

	if validateFn == nil {
		return DocumentChangeResult{}, errors.New("localization: função validadora de documento não informada")
	}

	doc, err := validateFn(currType, current.Value)
	if err != nil {
		return DocumentChangeResult{}, err
	}

	return DocumentChangeResult{
		Revalidated: true,
		Document:    doc,
	}, nil
}

func canonicalDocumentValue(raw string) string {
	trimmed := strings.TrimSpace(raw)
	if trimmed == "" {
		return ""
	}
	var b strings.Builder
	b.Grow(len(trimmed))
	for _, r := range trimmed {
		switch {
		case unicode.IsSpace(r), r == '-', r == '.', r == '/', r == '_':
			continue
		case r >= 'a' && r <= 'z':
			b.WriteRune(r - ('a' - 'A'))
		default:
			b.WriteRune(r)
		}
	}
	return b.String()
}

// ValidatePersonDocumentOnChange valida documento pessoal apenas quando alterado frente ao snapshot anterior.
func ValidatePersonDocumentOnChange(
	svc *Service,
	pack CountryPack,
	previous DocumentSnapshot,
	current DocumentSnapshot,
	issuingCountry string,
) (DocumentChangeResult, error) {
	return ValidateDocumentOnChange(previous, current, func(docType, raw string) (NormalizedDocument, error) {
		if svc != nil {
			return svc.ValidatePersonDocument(pack, docType, raw, issuingCountry)
		}
		if pack == nil {
			pack = NewGenericPack()
		}
		return pack.ValidatePersonDocument(docType, raw)
	})
}

// ValidateClinicTaxIDOnChange valida identificador fiscal da clínica (com entity_type) apenas quando alterado.
func ValidateClinicTaxIDOnChange(
	pack CountryPack,
	entityType string,
	previous DocumentSnapshot,
	current DocumentSnapshot,
) (DocumentChangeResult, error) {
	return ValidateDocumentOnChange(previous, current, func(docType, raw string) (NormalizedDocument, error) {
		if pack == nil {
			pack = NewGenericPack()
		}
		return pack.ValidateClinicTaxID(entityType, docType, raw)
	})
}
