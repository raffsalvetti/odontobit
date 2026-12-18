package localization

import "errors"

// ErrNotImplemented indica contrato ainda não implementado (stub da fase Red).
var ErrNotImplemented = errors.New("localization: operação não implementada")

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
	_ DocumentSnapshot,
	_ DocumentSnapshot,
	_ func(docType, raw string) (NormalizedDocument, error),
) (DocumentChangeResult, error) {
	return DocumentChangeResult{}, ErrNotImplemented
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
