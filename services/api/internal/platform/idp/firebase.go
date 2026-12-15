package idp

import (
	"context"
	"errors"
	"fmt"
	"os"
	"strings"
	"time"

	firebase "firebase.google.com/go/v4"
	"firebase.google.com/go/v4/auth"
	"google.golang.org/api/option"
)

// ErrInvalidFirebaseConfig indica configuração inválida ao inicializar o adaptador Firebase Admin SDK.
var ErrInvalidFirebaseConfig = errors.New("idp: configuração Firebase inválida")

// FirebaseAdminClient implementa AdminClient usando o Firebase Admin SDK v4
// (compatível nativamente com Identity Platform em nuvem e Firebase Auth Emulator via FIREBASE_AUTH_EMULATOR_HOST).
type FirebaseAdminClient struct {
	client *auth.Client
}

var (
	_ AdminClient           = (*FirebaseAdminClient)(nil)
	_ ActionLinkAdminClient = (*FirebaseAdminClient)(nil)
	_ AuthClient            = (*FirebaseAdminClient)(nil)
)

// NewFirebaseAdminClient inicializa o cliente de gestão do Firebase Auth / Identity Platform.
func NewFirebaseAdminClient(ctx context.Context, projectID string) (*FirebaseAdminClient, error) {
	trimmedProjectID := strings.TrimSpace(projectID)
	if trimmedProjectID == "" {
		return nil, fmt.Errorf("%w: FIREBASE_PROJECT_ID é obrigatório", ErrInvalidFirebaseConfig)
	}

	var opts []option.ClientOption
	if strings.TrimSpace(os.Getenv("FIREBASE_AUTH_EMULATOR_HOST")) != "" {
		opts = append(opts, option.WithoutAuthentication())
	}

	app, err := firebase.NewApp(ctx, &firebase.Config{ProjectID: trimmedProjectID}, opts...)
	if err != nil {
		return nil, fmt.Errorf("idp: falha ao inicializar Firebase App: %w", err)
	}

	authClient, err := app.Auth(ctx)
	if err != nil {
		return nil, fmt.Errorf("idp: falha ao inicializar Firebase Auth client: %w", err)
	}

	return &FirebaseAdminClient{client: authClient}, nil
}

// EnsureUser cria ou reconcilia um usuário no Identity Platform / Firebase Auth Emulator de forma idempotente.
func (f *FirebaseAdminClient) EnsureUser(ctx context.Context, input EnsureUserInput) (UserRecord, error) {
	uid := strings.TrimSpace(input.FirebaseUID)
	email := strings.TrimSpace(input.Email)
	displayName := strings.TrimSpace(input.DisplayName)

	if uid != "" {
		existing, err := f.client.GetUser(ctx, uid)
		if err == nil {
			return toUserRecord(existing), nil
		}
		if !auth.IsUserNotFound(err) {
			return UserRecord{}, fmt.Errorf("idp: falha ao consultar usuário por UID: %w", err)
		}
	}

	if email != "" {
		existing, err := f.client.GetUserByEmail(ctx, email)
		if err == nil {
			return toUserRecord(existing), nil
		}
		if !auth.IsUserNotFound(err) {
			return UserRecord{}, fmt.Errorf("idp: falha ao consultar usuário por e-mail: %w", err)
		}
	}

	params := (&auth.UserToCreate{}).EmailVerified(false)
	if uid != "" {
		params = params.UID(uid)
	}
	if email != "" {
		params = params.Email(email)
	}
	if displayName != "" {
		params = params.DisplayName(displayName)
	}

	created, err := f.client.CreateUser(ctx, params)
	if err != nil {
		return UserRecord{}, fmt.Errorf("idp: falha ao criar usuário no Identity Platform: %w", err)
	}

	return toUserRecord(created), nil
}

// SetCustomClaims grava exclusivamente os Custom Claims enxutos {"tid","uid"} (< 200 bytes — ADR-0003).
func (f *FirebaseAdminClient) SetCustomClaims(ctx context.Context, firebaseUID string, claims CustomClaims) error {
	if err := f.client.SetCustomUserClaims(ctx, strings.TrimSpace(firebaseUID), claims.ToMap()); err != nil {
		return fmt.Errorf("idp: falha ao definir Custom Claims: %w", err)
	}
	return nil
}

// GeneratePasswordResetLink gera link temporário seguro de definição/redefinição de senha via Identity Platform.
func (f *FirebaseAdminClient) GeneratePasswordResetLink(ctx context.Context, email string) (string, error) {
	link, err := f.client.PasswordResetLink(ctx, strings.TrimSpace(email))
	if err != nil {
		return "", fmt.Errorf("idp: falha ao gerar link seguro de definição de senha: %w", err)
	}
	return link, nil
}

// GeneratePasswordResetLinkWithURL gera link de definição/redefinição de senha com ActionCodeSettings apontando para o Manager.
func (f *FirebaseAdminClient) GeneratePasswordResetLinkWithURL(ctx context.Context, email, continueURL string) (string, error) {
	trimmedURL := strings.TrimSpace(continueURL)
	if trimmedURL == "" {
		return f.GeneratePasswordResetLink(ctx, email)
	}
	link, err := f.client.PasswordResetLinkWithSettings(ctx, strings.TrimSpace(email), &auth.ActionCodeSettings{
		URL:             trimmedURL,
		HandleCodeInApp: true,
	})
	if err != nil {
		return "", fmt.Errorf("idp: falha ao gerar link seguro com ActionCodeSettings: %w", err)
	}
	return link, nil
}

// VerifyIDToken valida criptograficamente assinatura, expiração e revogação do ID Token no Identity Platform (ADR-0003).
func (f *FirebaseAdminClient) VerifyIDToken(ctx context.Context, rawIDToken string) (VerifiedIDToken, error) {
	if f == nil || f.client == nil {
		return VerifiedIDToken{}, ErrInvalidIDToken
	}

	token := strings.TrimSpace(rawIDToken)
	if token == "" {
		return VerifiedIDToken{}, ErrInvalidIDToken
	}

	verified, err := f.client.VerifyIDTokenAndCheckRevoked(ctx, token)
	if err != nil || verified == nil {
		return VerifiedIDToken{}, fmt.Errorf("%w: %w", ErrInvalidIDToken, err)
	}

	firebaseUID := strings.TrimSpace(verified.UID)
	if firebaseUID == "" {
		return VerifiedIDToken{}, ErrInvalidIDToken
	}

	email := stringClaim(verified.Claims, "email")
	emailVerified := boolClaim(verified.Claims, "email_verified")
	tenantID := stringClaim(verified.Claims, "tid")
	userID := stringClaim(verified.Claims, "uid")
	authTime := unixTimeClaim(verified.Claims, "auth_time")

	return VerifiedIDToken{
		FirebaseUID:   firebaseUID,
		Email:         strings.TrimSpace(email),
		EmailVerified: emailVerified,
		TenantID:      strings.TrimSpace(tenantID),
		UserID:        strings.TrimSpace(userID),
		AuthTime:      authTime,
	}, nil
}

func unixTimeClaim(claims map[string]any, key string) time.Time {
	raw, exists := claims[key]
	if !exists || raw == nil {
		return time.Time{}
	}
	switch v := raw.(type) {
	case float64:
		if v > 0 {
			return time.Unix(int64(v), 0).UTC()
		}
	case int64:
		if v > 0 {
			return time.Unix(v, 0).UTC()
		}
	}
	return time.Time{}
}

func stringClaim(claims map[string]any, key string) string {
	raw, exists := claims[key]
	if !exists || raw == nil {
		return ""
	}
	str, ok := raw.(string)
	if !ok {
		return ""
	}
	return str
}

func boolClaim(claims map[string]any, key string) bool {
	raw, exists := claims[key]
	if !exists || raw == nil {
		return false
	}
	b, ok := raw.(bool)
	if !ok {
		return false
	}
	return b
}

// UpdatePassword atualiza a senha do usuário no Identity Platform via Admin SDK.
func (f *FirebaseAdminClient) UpdatePassword(ctx context.Context, firebaseUID, newPassword string) error {
	if f == nil || f.client == nil {
		return errors.New("idp: cliente Firebase Auth não inicializado")
	}

	uid := strings.TrimSpace(firebaseUID)
	if uid == "" || newPassword == "" {
		return errors.New("idp: firebase_uid e nova senha são obrigatórios")
	}

	if _, err := f.client.UpdateUser(ctx, uid, (&auth.UserToUpdate{}).Password(newPassword)); err != nil {
		return fmt.Errorf("idp: falha ao atualizar senha no Identity Platform: %w", err)
	}
	return nil
}

// RevokeRefreshTokens revoga globalmente os refresh tokens do usuário no Identity Platform.
func (f *FirebaseAdminClient) RevokeRefreshTokens(ctx context.Context, firebaseUID string) error {
	if f == nil || f.client == nil {
		return errors.New("idp: cliente Firebase Auth não inicializado")
	}

	uid := strings.TrimSpace(firebaseUID)
	if uid == "" {
		return errors.New("idp: firebase_uid é obrigatório")
	}

	if err := f.client.RevokeRefreshTokens(ctx, uid); err != nil {
		return fmt.Errorf("idp: falha ao revogar refresh tokens no Identity Platform: %w", err)
	}
	return nil
}

func toUserRecord(rec *auth.UserRecord) UserRecord {
	if rec == nil {
		return UserRecord{}
	}
	return UserRecord{
		UID:           rec.UID,
		Email:         rec.Email,
		EmailVerified: rec.EmailVerified,
	}
}
