package localization

import "fmt"

// ReasonCode identifica estruturalmente o motivo de uma falha de validação regional (ADR-0008).
type ReasonCode string

const (
	ReasonUnsupportedDocType ReasonCode = "UNSUPPORTED_DOC_TYPE"
	ReasonInvalidFormat      ReasonCode = "INVALID_FORMAT"
	ReasonInvalidLength      ReasonCode = "INVALID_LENGTH"
	ReasonInvalidCheckDigit  ReasonCode = "INVALID_CHECK_DIGIT"
	ReasonInvalidRegion      ReasonCode = "INVALID_REGION"
	ReasonInvalidPostalCode  ReasonCode = "INVALID_POSTAL_CODE"
	ReasonRequiredMetadata   ReasonCode = "REQUIRED_METADATA"
	ReasonUnknownMetadataKey ReasonCode = "UNKNOWN_METADATA_KEY"
)

// ValidationError representa uma falha estruturada e traduzível de validação de localização.
type ValidationError struct {
	Field      string
	ReasonCode ReasonCode
	Params     map[string]string
}

// Error implementa a interface error sem acoplar mensagem fixa a um idioma de UI.
func (e *ValidationError) Error() string {
	if e == nil {
		return ""
	}
	return fmt.Sprintf("localization validation failed: field=%s reason=%s", e.Field, e.ReasonCode)
}
