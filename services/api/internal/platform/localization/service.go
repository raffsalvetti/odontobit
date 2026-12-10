package localization

import (
	"strings"
	"unicode"
)

const (
	foreignDocMinLength = 3
	foreignDocMaxLength = 32
)

// Service centraliza validações agnósticas (PASSPORT/FOREIGN_ID) antes de delegar ao CountryPack ativo.
type Service struct {
	registry *Registry
}

// NewService constrói o serviço central de localização.
func NewService(registry *Registry) *Service {
	return &Service{registry: registry}
}

// Resolve delega ao Registry configurado.
func (s *Service) Resolve(effectiveCountryCode string, enabledModules map[string]bool) CountryPack {
	if s == nil || s.registry == nil {
		return NewGenericPack()
	}
	return s.registry.Resolve(effectiveCountryCode, enabledModules)
}

// ValidatePersonDocument intercepta PASSPORT e FOREIGN_ID com prefixo <ISO>:<NUM>
// e delega demais tipos de documento ao CountryPack informado.
func (s *Service) ValidatePersonDocument(pack CountryPack, docType, raw, issuingCountry string) (NormalizedDocument, error) {
	normalizedType := strings.ToUpper(strings.TrimSpace(docType))
	if normalizedType == DocTypePassport || normalizedType == DocTypeForeignID {
		return validateForeignDocument(normalizedType, raw, issuingCountry)
	}

	if pack == nil {
		pack = NewGenericPack()
	}
	return pack.ValidatePersonDocument(docType, raw)
}

func validateForeignDocument(docType, raw, issuingCountry string) (NormalizedDocument, error) {
	country := strings.ToUpper(strings.TrimSpace(issuingCountry))
	if !isValidISO3166Alpha2(country) {
		return NormalizedDocument{}, &ValidationError{
			Field:      "issuing_country",
			ReasonCode: ReasonInvalidFormat,
			Params: map[string]string{
				"doc_type": docType,
			},
		}
	}

	cleaned, err := normalizeAlphanumericDocument(raw, "national_id", docType)
	if err != nil {
		return NormalizedDocument{}, err
	}

	normalized := country + ":" + cleaned
	return NormalizedDocument{
		Type:       docType,
		Normalized: normalized,
		Formatted:  normalized,
	}, nil
}

func normalizeAlphanumericDocument(raw, field, docType string) (string, error) {
	trimmed := strings.TrimSpace(raw)
	if trimmed == "" {
		return "", &ValidationError{
			Field:      field,
			ReasonCode: ReasonInvalidFormat,
			Params: map[string]string{
				"doc_type": docType,
			},
		}
	}

	var b strings.Builder
	b.Grow(len(trimmed))
	for _, r := range trimmed {
		switch {
		case unicode.IsSpace(r), r == '-', r == '.', r == '/', r == '_':
			continue
		case r >= '0' && r <= '9':
			b.WriteRune(r)
		case r >= 'a' && r <= 'z':
			b.WriteRune(r - ('a' - 'A'))
		case r >= 'A' && r <= 'Z':
			b.WriteRune(r)
		default:
			return "", &ValidationError{
				Field:      field,
				ReasonCode: ReasonInvalidFormat,
				Params: map[string]string{
					"doc_type": docType,
				},
			}
		}
	}

	cleaned := b.String()
	if cleaned == "" {
		return "", &ValidationError{
			Field:      field,
			ReasonCode: ReasonInvalidFormat,
			Params: map[string]string{
				"doc_type": docType,
			},
		}
	}
	if len(cleaned) < foreignDocMinLength || len(cleaned) > foreignDocMaxLength {
		return "", &ValidationError{
			Field:      field,
			ReasonCode: ReasonInvalidLength,
			Params: map[string]string{
				"doc_type":   docType,
				"min_length": "3",
				"max_length": "32",
			},
		}
	}
	return cleaned, nil
}
