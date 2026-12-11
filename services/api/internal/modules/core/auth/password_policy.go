package auth

import (
	platformauth "github.com/raffsalvetti/odontobit/services/api/internal/platform/auth"
)

// ValidatePasswordPolicy valida a nova senha contra o baseline NIST SP 800-63B (mínimo 10 caracteres + complexidade)
// combinado com tenants.password_policy_json (RF-USR-004, ADR-0003).
// Exportada para reutilização futura na recuperação pública de senha (US-02-04b).
func ValidatePasswordPolicy(_ string, _ platformauth.PasswordPolicy) error {
	return platformauth.ErrNotImplemented
}
