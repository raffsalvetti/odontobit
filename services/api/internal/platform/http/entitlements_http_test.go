package platformhttp_test

import (
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/danielgtaylor/huma/v2"

	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/entitlements"
	platformhttp "github.com/raffsalvetti/odontobit/services/api/internal/platform/http"
)

func TestEntitlementsHTTPContracts(t *testing.T) {
	// =========================================================================
	// CA-22 — Mapeador HTTP converte violação de cota em RFC 9457 403 PLAN_LIMIT_EXCEEDED
	// =========================================================================
	t.Run("CA-22_mapeador_http_converte_cota_em_403_PLAN_LIMIT_EXCEEDED", func(t *testing.T) {
		limitErr := &entitlements.PlanLimitExceededError{
			LimitKey:     entitlements.LimitKeyMaxActiveDentists,
			CurrentUsage: 3,
			MaxAllowed:   3,
		}

		// 1. Verificação direta do mapeador MapEntitlementsError.
		problem := platformhttp.MapEntitlementsError(context.Background(), limitErr)
		if problem == nil {
			t.Fatalf("MapEntitlementsError retornou nil")
		}
		if problem.Status != http.StatusForbidden {
			t.Fatalf("esperava status 403, obteve %d (code=%q)", problem.Status, problem.Code)
		}
		if problem.Code != "PLAN_LIMIT_EXCEEDED" {
			t.Fatalf("esperava code=PLAN_LIMIT_EXCEEDED, obteve %q", problem.Code)
		}
		if problem.LimitKey != "max_active_dentists" {
			t.Fatalf("esperava limit_key=max_active_dentists, obteve %q", problem.LimitKey)
		}
		if problem.CurrentUsage == nil || *problem.CurrentUsage != 3 {
			t.Fatalf("esperava current_usage=3, obteve %v", problem.CurrentUsage)
		}
		if problem.MaxAllowed == nil || *problem.MaxAllowed != 3 {
			t.Fatalf("esperava max_allowed=3, obteve %v", problem.MaxAllowed)
		}

		// 2. Verificação end-to-end via Huma v2 (rota sintética exclusiva de teste).
		srv := platformhttp.NewServer(platformhttp.ServerOptions{})
		huma.Register(srv.API, huma.Operation{
			OperationID: "test-quota-exceeded",
			Method:      http.MethodPost,
			Path:        "/api/v1/_test/quota-exceeded",
			Hidden:      true,
		}, func(_ context.Context, _ *struct{}) (*struct{}, error) {
			return nil, huma.Error403Forbidden("cota excedida", limitErr)
		})

		req := httptest.NewRequestWithContext(context.Background(), http.MethodPost, "/api/v1/_test/quota-exceeded", http.NoBody)
		rec := httptest.NewRecorder()
		srv.Router.ServeHTTP(rec, req)

		if rec.Code != http.StatusForbidden {
			t.Fatalf("esperava HTTP 403, obteve %d (body: %s)", rec.Code, rec.Body.String())
		}
		ct := rec.Header().Get("Content-Type")
		if !strings.HasPrefix(ct, "application/problem+json") {
			t.Fatalf("esperava Content-Type application/problem+json, obteve %q", ct)
		}

		var body struct {
			Status       int    `json:"status"`
			Code         string `json:"code"`
			LimitKey     string `json:"limit_key"`
			CurrentUsage *int64 `json:"current_usage"`
			MaxAllowed   *int64 `json:"max_allowed"`
			RequestID    string `json:"request_id"`
		}
		if err := json.Unmarshal(rec.Body.Bytes(), &body); err != nil {
			t.Fatalf("JSON RFC 9457 inválido: %v (body: %s)", err, rec.Body.String())
		}
		if body.Status != http.StatusForbidden || body.Code != "PLAN_LIMIT_EXCEEDED" {
			t.Fatalf("esperava status=403 e code=PLAN_LIMIT_EXCEEDED, obteve %+v (body: %s)", body, rec.Body.String())
		}
		if body.LimitKey != "max_active_dentists" {
			t.Fatalf("esperava limit_key=max_active_dentists, obteve %q", body.LimitKey)
		}
		if body.CurrentUsage == nil || *body.CurrentUsage != 3 {
			t.Fatalf("esperava current_usage=3, obteve %v", body.CurrentUsage)
		}
		if body.MaxAllowed == nil || *body.MaxAllowed != 3 {
			t.Fatalf("esperava max_allowed=3, obteve %v", body.MaxAllowed)
		}
		if strings.TrimSpace(body.RequestID) == "" {
			t.Fatalf("esperava request_id preenchido em RFC 9457")
		}
	})
}
