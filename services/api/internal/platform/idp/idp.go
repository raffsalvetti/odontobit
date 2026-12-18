package idp

import (
	"context"
	"errors"
	"time"
)

var (
	// ErrInvalidIDToken indica ID Token ausente, malformado, expirado, revogado ou sem claims obrigatórios.
	ErrInvalidIDToken = errors.New("idp: ID token inválido ou expirado")
	// ErrNotImplemented indica operação de contrato ainda não implementada no adaptador.
	ErrNotImplemented = errors.New("idp: operação não implementada")
)

// CustomClaims representa os claims enxutos gravados no Identity Platform (< 200 bytes — ADR-0003).
// Usa a chave "usr" (em vez de "uid", que é descartada como claim padrão pelo firebase-admin-go VerifyIDToken).
type CustomClaims struct {
	TenantID string `json:"tid"`
	UserID   string `json:"usr"`
}

// ToMap converte os claims para o formato de mapa esperado pelo Firebase Admin SDK.
func (c CustomClaims) ToMap() map[string]any {
	return map[string]any{
		"tid": c.TenantID,
		"usr": c.UserID,
	}
}

// VerifiedIDToken representa os claims validados extraídos exclusivamente do ID Token do Identity Platform (ADR-0003).
type VerifiedIDToken struct {
	FirebaseUID   string
	Email         string
	EmailVerified bool
	TenantID      string
	UserID        string
	AuthTime      time.Time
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

// TokenVerifier valida ID Tokens JWT emitidos pelo Identity Platform / Firebase Auth Emulator.
type TokenVerifier interface {
	VerifyIDToken(ctx context.Context, rawIDToken string) (VerifiedIDToken, error)
}

// AuthClient abstrai operações de autenticação e ciclo de credenciais no Identity Platform (ADR-0003).
type AuthClient interface {
	TokenVerifier
	UpdatePassword(ctx context.Context, firebaseUID, newPassword string) error
	RevokeRefreshTokens(ctx context.Context, firebaseUID string) error
}

// AdminClient abstrai operações administrativas do Identity Platform / Firebase Auth Emulator (ADR-0001, ADR-0009).
type AdminClient interface {
	EnsureUser(ctx context.Context, input EnsureUserInput) (UserRecord, error)
	SetCustomClaims(ctx context.Context, firebaseUID string, claims CustomClaims) error
	GeneratePasswordResetLink(ctx context.Context, email string) (string, error)
}

// ActionLinkAdminClient é uma extensão opcional de AdminClient para links com ActionCodeSettings direcionados ao Manager.
type ActionLinkAdminClient interface {
	GeneratePasswordResetLinkWithURL(ctx context.Context, email, continueURL string) (string, error)
}
