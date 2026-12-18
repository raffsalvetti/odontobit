package localization

import (
	"errors"
	"strings"
	"time"
	_ "time/tzdata" //nolint:revive // Embute base IANA tzdata para validação determinística sem depender do SO.

	"golang.org/x/text/language"
)

var (
	// ErrInvalidBCP47Locale indica tag BCP 47 ausente ou malformada.
	ErrInvalidBCP47Locale = errors.New("localization: tag de idioma BCP 47 inválida")
	// ErrInvalidIANATimezone indica fuso horário IANA inexistente ou inválido.
	ErrInvalidIANATimezone = errors.New("localization: fuso horário IANA inválido")
)

// ValidateBCP47Locale valida uma tag BCP 47 via golang.org/x/text/language,
// rejeitando string vazia, underscore `_`, espaços internos e language.Und.
func ValidateBCP47Locale(raw string) (string, error) {
	trimmed := strings.TrimSpace(raw)
	if trimmed == "" || strings.Contains(trimmed, "_") || strings.ContainsAny(trimmed, " \t\r\n") {
		return "", ErrInvalidBCP47Locale
	}

	tag, err := language.Parse(trimmed)
	if err != nil || tag == language.Und || tag.IsRoot() {
		return "", ErrInvalidBCP47Locale
	}

	return tag.String(), nil
}

// ValidateIANATimezone valida um identificador de fuso horário IANA usando a base tzdata embutida.
func ValidateIANATimezone(raw string) (string, error) {
	tz := strings.TrimSpace(raw)
	if tz == "" || strings.EqualFold(tz, "Local") || strings.ContainsAny(tz, " \t\r\n") {
		return "", ErrInvalidIANATimezone
	}

	loc, err := time.LoadLocation(tz)
	if err != nil || loc == nil {
		return "", ErrInvalidIANATimezone
	}

	return loc.String(), nil
}
