package provisioning_test

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/provisioning"
	platformhttp "github.com/raffsalvetti/odontobit/services/api/internal/platform/http"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/logging"
)

func assertProblemDetail(t *testing.T, rec *httptest.ResponseRecorder, wantStatus int, wantCode string) string {
	t.Helper()
	if rec.Code != wantStatus {
		t.Fatalf("esperava status HTTP %d, obteve %d (body: %s)", wantStatus, rec.Code, rec.Body.String())
	}
	ct := rec.Header().Get("Content-Type")
	if !strings.HasPrefix(ct, "application/problem+json") {
		t.Fatalf("esperava Content-Type application/problem+json, obteve %q (body: %s)", ct, rec.Body.String())
	}
	var payload struct {
		Status int    `json:"status"`
		Code   string `json:"code"`
		Detail string `json:"detail"`
	}
	if err := json.Unmarshal(rec.Body.Bytes(), &payload); err != nil {
		t.Fatalf("falha ao decodificar resposta RFC 9457: %v (body: %s)", err, rec.Body.String())
	}
	if payload.Status != wantStatus {
		t.Fatalf("RFC 9457 status=%d, esperava %d", payload.Status, wantStatus)
	}
	if payload.Code != wantCode {
		t.Fatalf("RFC 9457 code=%q, esperava %q (body: %s)", payload.Code, wantCode, rec.Body.String())
	}
	return rec.Body.String()
}

func TestInternalAuthAndValidationContracts(t *testing.T) {
	ctx := context.Background()

	var logBuf bytes.Buffer
	logger := logging.NewLogger(&logBuf, nil)

	verifier := platformhttp.NewOIDCTokenVerifier(
		"https://api.odontobit.com",
		[]string{"ops@odontobit.com"},
		func(_ context.Context, rawToken, audience string) (platformhttp.OIDCClaims, error) {
			if audience != "https://api.odontobit.com" {
				return platformhttp.OIDCClaims{}, errors.New("audience mismatch")
			}
			switch rawToken {
			case "valid-ops-token":
				return platformhttp.OIDCClaims{
					Email:         "ops@odontobit.com",
					EmailVerified: true,
					Subject:       "sub-ops",
					Audience:      audience,
				}, nil
			case "unauthorized-sa-token":
				return platformhttp.OIDCClaims{
					Email:         "intruder@other.iam.gserviceaccount.com",
					EmailVerified: true,
					Subject:       "sub-intruder",
					Audience:      audience,
				}, nil
			default:
				return platformhttp.OIDCClaims{}, errors.New("token inválido ou expirado")
			}
		},
	)

	srv := platformhttp.NewServer(platformhttp.ServerOptions{
		Logger: logger,
	})
	svc := provisioning.NewService(provisioning.ServiceDeps{
		Logger: logger,
	})
	provisioning.RegisterInternalRoutes(
		srv.API,
		platformhttp.InternalAuthMiddleware(srv.API, verifier, logger),
		svc,
	)

	t.Run("CA-15_autenticacao_interna_bloqueia_chamadas_nao_autorizadas", func(t *testing.T) {
		cases := []struct {
			name       string
			method     string
			path       string
			authHeader string
			body       string
			wantStatus int
			wantCode   string
		}{
			{
				name:       "GET_tenants_sem_header_authorization",
				method:     http.MethodGet,
				path:       "/internal/v1/tenants",
				authHeader: "",
				wantStatus: http.StatusUnauthorized,
				wantCode:   "AUTH_TOKEN_INVALID",
			},
			{
				name:       "GET_tenants_token_invalido_ou_expirado",
				method:     http.MethodGet,
				path:       "/internal/v1/tenants",
				authHeader: "Bearer expired-or-invalid-token",
				wantStatus: http.StatusUnauthorized,
				wantCode:   "AUTH_TOKEN_INVALID",
			},
			{
				name:       "GET_tenants_service_account_nao_autorizada",
				method:     http.MethodGet,
				path:       "/internal/v1/tenants",
				authHeader: "Bearer unauthorized-sa-token",
				wantStatus: http.StatusForbidden,
				wantCode:   "PERMISSION_DENIED",
			},
			{
				name:       "POST_provision_sem_header_authorization",
				method:     http.MethodPost,
				path:       "/internal/v1/tenants/provision",
				authHeader: "",
				body:       `{}`,
				wantStatus: http.StatusUnauthorized,
				wantCode:   "AUTH_TOKEN_INVALID",
			},
			{
				name:       "POST_send_email_service_account_nao_autorizada",
				method:     http.MethodPost,
				path:       "/internal/v1/tasks/send-email",
				authHeader: "Bearer unauthorized-sa-token",
				body:       `{"to":"a@b.local","subject":"s","body":"b"}`,
				wantStatus: http.StatusForbidden,
				wantCode:   "PERMISSION_DENIED",
			},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				var bodyReader *strings.Reader
				if tc.body != "" {
					bodyReader = strings.NewReader(tc.body)
				} else {
					bodyReader = strings.NewReader("")
				}
				req := httptest.NewRequestWithContext(ctx, tc.method, tc.path, bodyReader)
				if tc.body != "" {
					req.Header.Set("Content-Type", "application/json")
				}
				if tc.authHeader != "" {
					req.Header.Set("Authorization", tc.authHeader)
				}
				rec := httptest.NewRecorder()
				srv.Router.ServeHTTP(rec, req)

				assertProblemDetail(t, rec, tc.wantStatus, tc.wantCode)
			})
		}
	})

	t.Run("CA-16_provision_exige_idempotency_key_e_reason", func(t *testing.T) {
		cases := []struct {
			name           string
			idempotencyKey string
			reason         string
			missingField   string
		}{
			{
				name:           "omite_Idempotency-Key",
				idempotencyKey: "",
				reason:         "onboarding assistido",
				missingField:   "Idempotency-Key",
			},
			{
				name:           "omite_reason",
				idempotencyKey: "onb-val-001",
				reason:         "   ",
				missingField:   "reason",
			},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				payload := provisioning.ProvisionTenantRequest{
					PlanCode:      "CONSULTORIO",
					CountryCode:   "BR",
					DefaultLocale: "pt-BR",
					CurrencyCode:  "BRL",
					Timezone:      "America/Sao_Paulo",
					Reason:        tc.reason,
					MasterUser: provisioning.MasterUserInput{
						FullName: "Dra. Ana",
						Email:    "ana@clinica.local",
					},
				}
				rawBody, err := json.Marshal(payload)
				if err != nil {
					t.Fatalf("falha ao serializar payload: %v", err)
				}

				req := httptest.NewRequestWithContext(ctx, http.MethodPost, "/internal/v1/tenants/provision", bytes.NewReader(rawBody))
				req.Header.Set("Content-Type", "application/json")
				req.Header.Set("Authorization", "Bearer valid-ops-token")
				if tc.idempotencyKey != "" {
					req.Header.Set("Idempotency-Key", tc.idempotencyKey)
				}

				rec := httptest.NewRecorder()
				srv.Router.ServeHTTP(rec, req)

				bodyStr := assertProblemDetail(t, rec, http.StatusUnprocessableEntity, "VALIDATION_ERROR")
				if !strings.Contains(strings.ToLower(bodyStr), strings.ToLower(tc.missingField)) {
					t.Fatalf("resposta 422 VALIDATION_ERROR deveria indicar o campo %q, obteve: %s", tc.missingField, bodyStr)
				}
			})
		}
	})
}
