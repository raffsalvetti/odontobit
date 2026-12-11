package idp

import "context"

// CustomClaims representa os claims enxutos gravados no Identity Platform (< 200 bytes — ADR-0003).
type CustomClaims struct {
	TenantID string `json:"tid"`
	UserID   string `json:"uid"`
}

// ToMap converte os claims para o formato de mapa esperado pelo Firebase Admin SDK.
func (c CustomClaims) ToMap() map[string]any {
	return map[string]any{
		"tid": c.TenantID,
		"uid": c.UserID,
	}
}

// EnsureUserInput descreve os dados para criação ou reconciliação idempotente de usuário no IdP.
type EnsureUserInput struct {
	FirebaseUID string
	Email       string
	DisplayName string
}

// UserRecord representa o registro mínimo retornado pelo IdP.
type UserRecord struct {
	UID           string
	Email         string
	EmailVerified bool
}

// AdminClient abstrai operações administrativas do Identity Platform / Firebase Auth Emulator (ADR-0001, ADR-0009).
type AdminClient interface {
	EnsureUser(ctx context.Context, input EnsureUserInput) (UserRecord, error)
	SetCustomClaims(ctx context.Context, firebaseUID string, claims CustomClaims) error
	GeneratePasswordResetLink(ctx context.Context, email string) (string, error)
}
