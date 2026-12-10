package br

import (
	"strings"

	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
)

const (
	docTypeCPF       = "CPF"
	docTypeCNPJ      = "CNPJ"
	authorityCRO     = "CRO"
	cpfLength        = 11
	cnpjLength       = 14
	croNumberMaxSize = 10
)

// ValidatePersonDocument valida, normaliza e formata CPF para pessoas físicas no MOD-LOC-BR.
func (p *Pack) ValidatePersonDocument(docType, raw string) (localization.NormalizedDocument, error) {
	normalizedType := strings.ToUpper(strings.TrimSpace(docType))
	if normalizedType != docTypeCPF {
		return localization.NormalizedDocument{}, &localization.ValidationError{
			Field:      "national_id_type",
			ReasonCode: localization.ReasonUnsupportedDocType,
			Params: map[string]string{
				"doc_type": normalizedType,
			},
		}
	}

	return validateCPF(raw, "national_id")
}

// ValidateClinicTaxID valida a compatibilidade entity_type x tax_id_type e o dígito verificador (CPF ou CNPJ).
func (p *Pack) ValidateClinicTaxID(entityType, docType, raw string) (localization.NormalizedDocument, error) {
	normalizedEntity := strings.ToUpper(strings.TrimSpace(entityType))
	normalizedType := strings.ToUpper(strings.TrimSpace(docType))

	switch {
	case normalizedEntity == localization.EntityTypeIndividual && normalizedType == docTypeCPF:
		return validateCPF(raw, "tax_id")
	case normalizedEntity == localization.EntityTypeOrganization && normalizedType == docTypeCNPJ:
		return validateCNPJ(raw, "tax_id")
	default:
		return localization.NormalizedDocument{}, &localization.ValidationError{
			Field:      "tax_id_type",
			ReasonCode: localization.ReasonUnsupportedDocType,
			Params: map[string]string{
				"entity_type": normalizedEntity,
				"doc_type":    normalizedType,
			},
		}
	}
}

// ValidateProfessionalLicense valida conselho CRO, UF oficial (27 UFs) e número numérico da inscrição.
func (p *Pack) ValidateProfessionalLicense(lic localization.ProfessionalLicense) (localization.NormalizedLicense, error) {
	authority := strings.ToUpper(strings.TrimSpace(lic.Authority))
	if authority != authorityCRO {
		return localization.NormalizedLicense{}, &localization.ValidationError{
			Field:      "license.authority",
			ReasonCode: localization.ReasonInvalidFormat,
			Params: map[string]string{
				"expected_authority": authorityCRO,
			},
		}
	}

	region := strings.ToUpper(strings.TrimSpace(lic.Region))
	if !isOfficialUF(region) {
		return localization.NormalizedLicense{}, &localization.ValidationError{
			Field:      "license.region",
			ReasonCode: localization.ReasonInvalidRegion,
			Params: map[string]string{
				"region": region,
			},
		}
	}

	number := strings.TrimSpace(lic.Number)
	if number == "" || len(number) > croNumberMaxSize || !isAllASCIIDigits(number) {
		return localization.NormalizedLicense{}, &localization.ValidationError{
			Field:      "license.number",
			ReasonCode: localization.ReasonInvalidFormat,
			Params: map[string]string{
				"authority": authorityCRO,
			},
		}
	}

	return localization.NormalizedLicense{
		Authority: authorityCRO,
		Region:    region,
		Number:    number,
		Formatted: authorityCRO + "-" + region + " " + number,
	}, nil
}

// FormatDocument aplica a formatação canônica brasileira para CPF e CNPJ (usada em PDFs server-side e UI).
func (p *Pack) FormatDocument(docType, normalized string) string {
	trimmed := strings.TrimSpace(normalized)
	switch strings.ToUpper(strings.TrimSpace(docType)) {
	case docTypeCPF:
		if len(trimmed) == cpfLength && isAllASCIIDigits(trimmed) {
			return formatCPF(trimmed)
		}
		return trimmed
	case docTypeCNPJ:
		if len(trimmed) == cnpjLength && isAllASCIIDigits(trimmed) {
			return formatCNPJ(trimmed)
		}
		return trimmed
	default:
		return trimmed
	}
}

func validateCPF(raw, field string) (localization.NormalizedDocument, error) {
	digits, ok := extractDigitsAllowing(raw, '.', '-', ' ')
	if !ok {
		return localization.NormalizedDocument{}, &localization.ValidationError{
			Field:      field,
			ReasonCode: localization.ReasonInvalidFormat,
			Params: map[string]string{
				"doc_type": docTypeCPF,
			},
		}
	}
	if len(digits) != cpfLength {
		return localization.NormalizedDocument{}, &localization.ValidationError{
			Field:      field,
			ReasonCode: localization.ReasonInvalidLength,
			Params: map[string]string{
				"doc_type":        docTypeCPF,
				"expected_length": "11",
			},
		}
	}
	if allSameByte(digits) || !checkCPFDigits(digits) {
		return localization.NormalizedDocument{}, &localization.ValidationError{
			Field:      field,
			ReasonCode: localization.ReasonInvalidCheckDigit,
			Params: map[string]string{
				"doc_type": docTypeCPF,
			},
		}
	}

	return localization.NormalizedDocument{
		Type:       docTypeCPF,
		Normalized: digits,
		Formatted:  formatCPF(digits),
	}, nil
}

func validateCNPJ(raw, field string) (localization.NormalizedDocument, error) {
	digits, ok := extractDigitsAllowing(raw, '.', '/', '-', ' ')
	if !ok {
		return localization.NormalizedDocument{}, &localization.ValidationError{
			Field:      field,
			ReasonCode: localization.ReasonInvalidFormat,
			Params: map[string]string{
				"doc_type": docTypeCNPJ,
			},
		}
	}
	if len(digits) != cnpjLength {
		return localization.NormalizedDocument{}, &localization.ValidationError{
			Field:      field,
			ReasonCode: localization.ReasonInvalidLength,
			Params: map[string]string{
				"doc_type":        docTypeCNPJ,
				"expected_length": "14",
			},
		}
	}
	if allSameByte(digits) || !checkCNPJDigits(digits) {
		return localization.NormalizedDocument{}, &localization.ValidationError{
			Field:      field,
			ReasonCode: localization.ReasonInvalidCheckDigit,
			Params: map[string]string{
				"doc_type": docTypeCNPJ,
			},
		}
	}

	return localization.NormalizedDocument{
		Type:       docTypeCNPJ,
		Normalized: digits,
		Formatted:  formatCNPJ(digits),
	}, nil
}

func checkCPFDigits(digits string) bool {
	sum := 0
	for i := range 9 {
		sum += int(digits[i]-'0') * (10 - i)
	}
	d1 := (sum * 10) % 11
	if d1 == 10 {
		d1 = 0
	}
	if d1 != int(digits[9]-'0') {
		return false
	}

	sum = 0
	for i := range 10 {
		sum += int(digits[i]-'0') * (11 - i)
	}
	d2 := (sum * 10) % 11
	if d2 == 10 {
		d2 = 0
	}
	return d2 == int(digits[10]-'0')
}

func checkCNPJDigits(digits string) bool {
	weights1 := [12]int{5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2}
	sum := 0
	for i, w := range weights1 {
		sum += int(digits[i]-'0') * w
	}
	rem := sum % 11
	d1 := 0
	if rem >= 2 {
		d1 = 11 - rem
	}
	if d1 != int(digits[12]-'0') {
		return false
	}

	weights2 := [13]int{6, 5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2}
	sum = 0
	for i, w := range weights2 {
		sum += int(digits[i]-'0') * w
	}
	rem = sum % 11
	d2 := 0
	if rem >= 2 {
		d2 = 11 - rem
	}
	return d2 == int(digits[13]-'0')
}

func formatCPF(digits string) string {
	return digits[0:3] + "." + digits[3:6] + "." + digits[6:9] + "-" + digits[9:11]
}

func formatCNPJ(digits string) string {
	return digits[0:2] + "." + digits[2:5] + "." + digits[5:8] + "/" + digits[8:12] + "-" + digits[12:14]
}

func extractDigitsAllowing(raw string, allowedPunct ...rune) (string, bool) {
	trimmed := strings.TrimSpace(raw)
	if trimmed == "" {
		return "", true
	}

	var b strings.Builder
	b.Grow(len(trimmed))
	for _, r := range trimmed {
		if r >= '0' && r <= '9' {
			b.WriteRune(r)
			continue
		}
		allowed := false
		for _, p := range allowedPunct {
			if r == p {
				allowed = true
				break
			}
		}
		if !allowed {
			return "", false
		}
	}
	return b.String(), true
}

func allSameByte(s string) bool {
	if len(s) <= 1 {
		return true
	}
	first := s[0]
	for i := 1; i < len(s); i++ {
		if s[i] != first {
			return false
		}
	}
	return true
}

func isAllASCIIDigits(s string) bool {
	if s == "" {
		return false
	}
	for i := range len(s) {
		if s[i] < '0' || s[i] > '9' {
			return false
		}
	}
	return true
}
