package platformhttp_test

import (
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/google/uuid"

	platformauth "github.com/raffsalvetti/odontobit/services/api/internal/platform/auth"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/config"
	platformhttp "github.com/raffsalvetti/odontobit/services/api/internal/platform/http"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/idp"
)

type stubAuthVerifier struct {
	verified idp.VerifiedIDToken
}

func (s stubAuthVerifier) VerifyIDToken(_ context.Context, _ string) (idp.VerifiedIDToken, error) {
	return s.verified, nil
}

type stubAccessStore struct {
	access platformauth.AccessContext
}

func (s stubAccessStore) LoadAccessContext(_ context.Context, _ platformauth.LoadAccessContextInput) (platformauth.AccessContext, error) {
	return s.access, nil
}

type spyAuthService struct {
	createCalls int
	lastMeta    platformauth.RequestMeta
	updateCalls int
}

func (s *spyAuthService) CreateSession(_ context.Context, _ platformauth.Claims, meta platformauth.RequestMeta, _ *uuid.UUID) (platformauth.SessionBootstrap, error) {
	s.createCalls++
	s.lastMeta = meta
	return platformauth.SessionBootstrap{
		SessionID: uuid.Must(uuid.NewV7()),
	}, nil
}

func (s *spyAuthService) GetMe(_ context.Context, access platformauth.AccessContext) (platformauth.SessionBootstrap, error) {
	return platformauth.SessionBootstrap{
		SessionID: access.SessionID,
		TenantID:  access.TenantID,
	}, nil
}

func (s *spyAuthService) LogoutCurrentSession(_ context.Context, _ platformauth.AccessContext) error {
	return nil
}

func (s *spyAuthService) UpdatePassword(_ context.Context, _ platformauth.AccessContext, _ string) error {
	s.updateCalls++
	return nil
}

func TestAuthRegressionFixes(t *testing.T) {
	tenantID := uuid.Must(uuid.NewV7())
	userID := uuid.Must(uuid.NewV7())
	sessionID := uuid.Must(uuid.NewV7())

	verifier := stubAuthVerifier{
		verified: idp.VerifiedIDToken{
			FirebaseUID:   "fb-regression",
			Email:         "admin@clinica.local",
			EmailVerified: true,
			TenantID:      tenantID.String(),
			UserID:        userID.String(),
		},
	}

	t.Run("P1_put_auth_password_nao_sofre_deadlock_quando_senha_expirada_e_termos_pendentes", func(t *testing.T) {
		authSvc := &spyAuthService{}
		store := stubAccessStore{
			access: platformauth.AccessContext{
				TenantID:        tenantID,
				TenantStatus:    platformauth.TenantStatusActive,
				UserID:          userID,
				FirebaseUID:     "fb-regression",
				UserStatus:      platformauth.UserStatusActive,
				SessionID:       sessionID,
				SessionValid:    true,
				PasswordExpired: true,
				PendingLegalAcceptances: []platformauth.LegalDocumentSpec{
					{
						DocumentType:    platformauth.LegalDocTermsOfUse,
						DocumentVersion: "v1.0",
						DocumentSHA256:  config.DefaultLegalTermsSHA256,
					},
				},
			},
		}

		srv := platformhttp.NewServer(platformhttp.ServerOptions{
			AppEnv:             config.EnvLocal,
			IDPVerifier:        verifier,
			AccessContextStore: store,
			AuthService:        authSvc,
		})

		req := httptest.NewRequestWithContext(context.Background(), http.MethodPut, "/api/v1/auth/password", strings.NewReader(`{"new_password":"SenhaForte1234!"}`))
		req.Header.Set("Content-Type", "application/json")
		req.Header.Set("Authorization", "Bearer valid-token")
		req.Header.Set("X-Session-Id", sessionID.String())

		rec := httptest.NewRecorder()
		srv.Router.ServeHTTP(rec, req)

		if rec.Code != http.StatusNoContent {
			t.Fatalf("esperava 204 No Content sem deadlock entre PASSWORD_EXPIRED e LEGAL_ACCEPTANCE_REQUIRED, obteve %d (body: %s)", rec.Code, rec.Body.String())
		}
		if authSvc.updateCalls != 1 {
			t.Fatalf("esperava 1 chamada a UpdatePassword, obteve %d", authSvc.updateCalls)
		}
	})

	t.Run("P1_post_auth_sessions_usa_X_Forwarded_For_fora_de_local_e_ignora_em_local", func(t *testing.T) {
		cases := []struct {
			name       string
			appEnv     string
			expectedIP string
		}{
			{name: "production_usa_ultimo_ip_confiavel_xff", appEnv: config.EnvProduction, expectedIP: "198.51.100.77"},
			{name: "staging_usa_ultimo_ip_confiavel_xff", appEnv: config.EnvStaging, expectedIP: "198.51.100.77"},
			{name: "local_ignora_xff_e_usa_remote_addr", appEnv: config.EnvLocal, expectedIP: "127.0.0.1"},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				authSvc := &spyAuthService{}
				srv := platformhttp.NewServer(platformhttp.ServerOptions{
					AppEnv:      tc.appEnv,
					IDPVerifier: verifier,
					AuthService: authSvc,
				})

				req := httptest.NewRequestWithContext(context.Background(), http.MethodPost, "/api/v1/auth/sessions", http.NoBody)
				req.RemoteAddr = "127.0.0.1:43210"
				req.Header.Set("Authorization", "Bearer valid-token")
				req.Header.Set("X-Forwarded-For", "203.0.113.9, 198.51.100.77")

				rec := httptest.NewRecorder()
				srv.Router.ServeHTTP(rec, req)

				if rec.Code != http.StatusCreated {
					t.Fatalf("esperava 201 Created, obteve %d (body: %s)", rec.Code, rec.Body.String())
				}
				if authSvc.lastMeta.IPAddress != tc.expectedIP {
					t.Fatalf("esperava IPAddress=%q em APP_ENV=%s, obteve %q", tc.expectedIP, tc.appEnv, authSvc.lastMeta.IPAddress)
				}
			})
		}
	})

	t.Run("P2_post_auth_sessions_rejeita_X_Unit_Id_uuid_nil_com_403_PERMISSION_DENIED", func(t *testing.T) {
		authSvc := &spyAuthService{}
		srv := platformhttp.NewServer(platformhttp.ServerOptions{
			AppEnv:      config.EnvLocal,
			IDPVerifier: verifier,
			AuthService: authSvc,
		})

		req := httptest.NewRequestWithContext(context.Background(), http.MethodPost, "/api/v1/auth/sessions", http.NoBody)
		req.Header.Set("Authorization", "Bearer valid-token")
		req.Header.Set("X-Unit-Id", uuid.Nil.String())

		rec := httptest.NewRecorder()
		srv.Router.ServeHTTP(rec, req)

		if rec.Code != http.StatusForbidden {
			t.Fatalf("esperava 403 Forbidden, obteve %d (body: %s)", rec.Code, rec.Body.String())
		}
		var payload map[string]any
		if err := json.Unmarshal(rec.Body.Bytes(), &payload); err != nil {
			t.Fatalf("JSON RFC 9457 inválido: %v", err)
		}
		if code, _ := payload["code"].(string); code != "PERMISSION_DENIED" {
			t.Fatalf("esperava code=PERMISSION_DENIED, obteve %q", code)
		}
		if authSvc.createCalls != 0 {
			t.Fatalf("CreateSession não deveria ser invocado para X-Unit-Id uuid.Nil, obteve %d", authSvc.createCalls)
		}
	})
}
