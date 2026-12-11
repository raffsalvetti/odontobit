package auth

import (
	"fmt"
	"unicode"
	"unicode/utf8"

	platformauth "github.com/raffsalvetti/odontobit/services/api/internal/platform/auth"
)

const (
	minBaselinePasswordLength = 10
	maxBaselinePasswordLength = 128
)

// ValidatePasswordPolicy valida a nova senha contra o baseline NIST SP 800-63B (mínimo 10 caracteres + complexidade)
// combinado com tenants.password_policy_json (RF-USR-004, ADR-0003).
// Exportada para reutilização futura na recuperação pública de senha (US-02-04b).
func ValidatePasswordPolicy(newPassword string, policy platformauth.PasswordPolicy) error {
	minLen := minBaselinePasswordLength
	if policy.MinLength > minLen {
		minLen = policy.MinLength
	}

	runeCount := utf8.RuneCountInString(newPassword)
	if runeCount < minLen {
		return &platformauth.ValidationError{
			Field:   "new_password",
			Message: fmt.Sprintf("a senha deve possuir no mínimo %d caracteres", minLen),
		}
	}
	if runeCount > maxBaselinePasswordLength {
		return &platformauth.ValidationError{
			Field:   "new_password",
			Message: fmt.Sprintf("a senha deve possuir no máximo %d caracteres", maxBaselinePasswordLength),
		}
	}

	var hasUpper, hasLower, hasDigit, hasSpecial bool
	for _, r := range newPassword {
		switch {
		case unicode.IsUpper(r):
			hasUpper = true
		case unicode.IsLower(r):
			hasLower = true
		case unicode.IsDigit(r):
			hasDigit = true
		case unicode.IsPunct(r) || unicode.IsSymbol(r):
			hasSpecial = true
		}
	}

	// Baseline NIST SP 800-63B + complexidade exige ao menos maiúscula, minúscula e dígito,
	// além das exigências específicas configuradas em tenants.password_policy_json.
	if !hasUpper {
		return &platformauth.ValidationError{
			Field:   "new_password",
			Message: "a senha deve conter ao menos uma letra maiúscula",
		}
	}
	if !hasLower {
		return &platformauth.ValidationError{
			Field:   "new_password",
			Message: "a senha deve conter ao menos uma letra minúscula",
		}
	}
	if !hasDigit {
		return &platformauth.ValidationError{
			Field:   "new_password",
			Message: "a senha deve conter ao menos um dígito numérico",
		}
	}
	if policy.RequireSpecial && !hasSpecial {
		return &platformauth.ValidationError{
			Field:   "new_password",
			Message: "a senha deve conter ao menos um caractere especial",
		}
	}

	return nil
}
