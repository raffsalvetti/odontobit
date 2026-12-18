package idp_test

import (
	"context"
	"encoding/base64"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/raffsalvetti/odontobit/services/api/internal/platform/idp"
)

func TestCustomClaims_UsesNonReservedUsrKeyUnder200Bytes(t *testing.T) {
	claims := idp.CustomClaims{
		TenantID: "01a28a01-b2c4-7cc8-81b0-6e1f56e5ee8c",
		UserID:   "01a28a01-b2c4-7cd2-a8c9-6462d61cee30",
	}

	m := claims.ToMap()
	if len(m) != 2 {
		t.Fatalf("ToMap() deve conter exatamente 2 chaves, obteve %d: %+v", len(m), m)
	}
	if m["tid"] != claims.TenantID {
		t.Fatalf("ToMap()[tid]=%v, esperava %q", m["tid"], claims.TenantID)
	}
	if m["usr"] != claims.UserID {
		t.Fatalf("ToMap()[usr]=%v, esperava %q", m["usr"], claims.UserID)
	}
	if _, hasReservedUID := m["uid"]; hasReservedUID {
		t.Fatalf("ToMap() não pode usar a chave reservada 'uid' (descartada pelo firebase-admin-go VerifyIDToken): %+v", m)
	}

	raw, err := json.Marshal(claims)
	if err != nil {
		t.Fatalf("json.Marshal(claims) falhou: %v", err)
	}
	if len(raw) >= 200 {
		t.Fatalf("CustomClaims JSON excedeu 200 bytes (%d): %s", len(raw), string(raw))
	}
	var decoded map[string]string
	if err := json.Unmarshal(raw, &decoded); err != nil {
		t.Fatalf("json.Unmarshal falhou: %v", err)
	}
	if decoded["tid"] != claims.TenantID || decoded["usr"] != claims.UserID {
		t.Fatalf("JSON serializado divergente: %s", string(raw))
	}
}

func TestFirebaseAdminClient_VerifyIDToken_ExtractsTenantAndUserFromRealSDK(t *testing.T) {
	const (
		projectID   = "demo-odontobit"
		firebaseUID = "DmF0me8YFataQx1Qx42W89HXVjyl"
		tenantID    = "01a28a01-b2c4-7cc8-81b0-6e1f56e5ee8c"
		userID      = "01a28a01-b2c4-7cd2-a8c9-6462d61cee30"
		email       = "admin@clinica.local"
	)

	now := time.Now().UTC().Truncate(time.Second)

	// Emulador HTTP mínimo para o CheckRevoked (accounts:lookup) do firebase-admin-go v4.
	emulator := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if strings.Contains(r.URL.Path, "accounts:lookup") {
			w.Header().Set("Content-Type", "application/json")
			_ = json.NewEncoder(w).Encode(map[string]any{
				"users": []map[string]any{
					{
						"localId":       firebaseUID,
						"email":         email,
						"emailVerified": true,
						"validSince":    "1700000000",
					},
				},
			})
			return
		}
		http.NotFound(w, r)
	}))
	defer emulator.Close()

	t.Setenv("FIREBASE_AUTH_EMULATOR_HOST", strings.TrimPrefix(emulator.URL, "http://"))

	client, err := idp.NewFirebaseAdminClient(context.Background(), projectID)
	if err != nil {
		t.Fatalf("NewFirebaseAdminClient falhou: %v", err)
	}

	// Constrói JWT no mesmo formato unsigned (alg: none) emitido pelo Firebase Auth Emulator,
	// injetando exatamente as chaves produzidas por CustomClaims.ToMap().
	payload := map[string]any{
		"iss":            "https://securetoken.google.com/" + projectID,
		"aud":            projectID,
		"sub":            firebaseUID,
		"user_id":        firebaseUID,
		"email":          email,
		"email_verified": true,
		"auth_time":      now.Unix(),
		"iat":            now.Unix(),
		"exp":            now.Add(time.Hour).Unix(),
		"firebase": map[string]any{
			"sign_in_provider": "password",
		},
	}
	for k, v := range (idp.CustomClaims{TenantID: tenantID, UserID: userID}).ToMap() {
		payload[k] = v
	}

	rawToken := buildUnsignedEmulatorJWT(t, payload)

	verified, err := client.VerifyIDToken(context.Background(), rawToken)
	if err != nil {
		t.Fatalf("VerifyIDToken falhou contra token de emulador válido: %v", err)
	}
	if verified.FirebaseUID != firebaseUID {
		t.Fatalf("FirebaseUID=%q, esperava %q", verified.FirebaseUID, firebaseUID)
	}
	if verified.TenantID != tenantID {
		t.Fatalf("TenantID=%q, esperava %q", verified.TenantID, tenantID)
	}
	if verified.UserID != userID {
		t.Fatalf("UserID=%q, esperava %q (verifique se a chave do custom claim não é reservada no firebase-admin-go)", verified.UserID, userID)
	}
	if !verified.EmailVerified || verified.Email != email {
		t.Fatalf("Email/EmailVerified divergentes: %+v", verified)
	}
}

func buildUnsignedEmulatorJWT(t *testing.T, payload map[string]any) string {
	t.Helper()
	headerBytes, err := json.Marshal(map[string]any{"alg": "none", "typ": "JWT"})
	if err != nil {
		t.Fatalf("marshal header: %v", err)
	}
	payloadBytes, err := json.Marshal(payload)
	if err != nil {
		t.Fatalf("marshal payload: %v", err)
	}
	enc := base64.RawURLEncoding
	return enc.EncodeToString(headerBytes) + "." + enc.EncodeToString(payloadBytes) + "."
}
