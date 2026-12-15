package platformhttp_test

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/danielgtaylor/huma/v2"

	platformauth "github.com/raffsalvetti/odontobit/services/api/internal/platform/auth"
	platformhttp "github.com/raffsalvetti/odontobit/services/api/internal/platform/http"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/logging"
)

type stubPinger struct {
	err error
}

func (s stubPinger) Ping(_ context.Context) error {
	return s.err
}

func TestHTTPProbesAndContracts(t *testing.T) {
	t.Run("CA-01_healthz_retorna_200_com_X-Request-Id", func(t *testing.T) {
		var logBuf bytes.Buffer
		srv := platformhttp.NewServer(platformhttp.ServerOptions{
			Logger: logging.NewLogger(&logBuf, nil),
			Pinger: stubPinger{},
		})

		req := httptest.NewRequestWithContext(context.Background(), http.MethodGet, "/healthz", http.NoBody)
		rec := httptest.NewRecorder()
		srv.Router.ServeHTTP(rec, req)

		if rec.Code != http.StatusOK {
			t.Fatalf("esperava status 200, obteve %d (body: %s)", rec.Code, rec.Body.String())
		}
		if got := strings.TrimSpace(rec.Header().Get("X-Request-Id")); got == "" {
			t.Fatalf("esperava cabeçalho X-Request-Id não vazio")
		}
	})

	t.Run("CA-02_readyz_retorna_200_quando_postgres_saudavel", func(t *testing.T) {
		var logBuf bytes.Buffer
		srv := platformhttp.NewServer(platformhttp.ServerOptions{
			Logger: logging.NewLogger(&logBuf, nil),
			Pinger: stubPinger{err: nil},
		})

		req := httptest.NewRequestWithContext(context.Background(), http.MethodGet, "/readyz", http.NoBody)
		rec := httptest.NewRecorder()
		srv.Router.ServeHTTP(rec, req)

		if rec.Code != http.StatusOK {
			t.Fatalf("esperava status 200, obteve %d (body: %s)", rec.Code, rec.Body.String())
		}
	})

	t.Run("CA-03_readyz_retorna_503_RFC9457_sem_vazar_detalhes_postgres", func(t *testing.T) {
		var logBuf bytes.Buffer
		srv := platformhttp.NewServer(platformhttp.ServerOptions{
			Logger: logging.NewLogger(&logBuf, nil),
			Pinger: stubPinger{err: errors.New(`failed to connect to host=10.0.0.5 user=odontobit_app database=odontobit: dial tcp 10.0.0.5:5432: connect: connection refused`)},
		})

		req := httptest.NewRequestWithContext(context.Background(), http.MethodGet, "/readyz", http.NoBody)
		rec := httptest.NewRecorder()
		srv.Router.ServeHTTP(rec, req)

		if rec.Code != http.StatusServiceUnavailable {
			t.Fatalf("esperava status 503, obteve %d (body: %s)", rec.Code, rec.Body.String())
		}
		assertProblemJSON(t, rec, http.StatusServiceUnavailable)
		body := rec.Body.String()
		for _, leaked := range []string{"10.0.0.5", "odontobit_app", "5432", "connection refused"} {
			if strings.Contains(body, leaked) {
				t.Fatalf("resposta RFC 9457 vazou detalhe interno do PostgreSQL (%q): %s", leaked, body)
			}
		}
	})

	t.Run("CA-04_erros_4xx_retornam_RFC9457_padronizado", func(t *testing.T) {
		var logBuf bytes.Buffer
		srv := platformhttp.NewServer(platformhttp.ServerOptions{
			Logger: logging.NewLogger(&logBuf, nil),
			Pinger: stubPinger{},
		})

		// Registra rota de teste com validação Huma v2 para cobrir 422 além do 404.
		type echoInput struct {
			Body struct {
				Name string `json:"name" minLength:"3"`
			}
		}
		type echoOutput struct {
			Body struct {
				OK bool `json:"ok"`
			}
		}
		huma.Register(srv.API, huma.Operation{
			OperationID: "test-validation",
			Method:      http.MethodPost,
			Path:        "/test-validation",
		}, func(_ context.Context, _ *echoInput) (*echoOutput, error) {
			out := &echoOutput{}
			out.Body.OK = true
			return out, nil
		})

		// Caso 1: rota inexistente (404)
		req404 := httptest.NewRequestWithContext(context.Background(), http.MethodGet, "/rota-que-nao-existe", http.NoBody)
		rec404 := httptest.NewRecorder()
		srv.Router.ServeHTTP(rec404, req404)
		if rec404.Code != http.StatusNotFound {
			t.Fatalf("esperava 404, obteve %d (body: %s)", rec404.Code, rec404.Body.String())
		}
		assertProblemJSON(t, rec404, http.StatusNotFound)

		// Caso 2: erro de validação Huma v2 (422)
		req422 := httptest.NewRequestWithContext(context.Background(), http.MethodPost, "/test-validation", strings.NewReader(`{"name":"a"}`))
		req422.Header.Set("Content-Type", "application/json")
		rec422 := httptest.NewRecorder()
		srv.Router.ServeHTTP(rec422, req422)
		if rec422.Code != http.StatusUnprocessableEntity {
			t.Fatalf("esperava 422, obteve %d (body: %s)", rec422.Code, rec422.Body.String())
		}
		assertProblemJSON(t, rec422, http.StatusUnprocessableEntity)
	})

	t.Run("CA-05_preflight_CORS_expoe_ETag_e_X-Request-Id", func(t *testing.T) {
		var logBuf bytes.Buffer
		srv := platformhttp.NewServer(platformhttp.ServerOptions{
			Logger:             logging.NewLogger(&logBuf, nil),
			Pinger:             stubPinger{},
			CORSAllowedOrigins: []string{"http://localhost:3000"},
		})

		req := httptest.NewRequestWithContext(context.Background(), http.MethodOptions, "/healthz", http.NoBody)
		req.Header.Set("Origin", "http://localhost:3000")
		req.Header.Set("Access-Control-Request-Method", http.MethodGet)
		rec := httptest.NewRecorder()
		srv.Router.ServeHTTP(rec, req)

		if rec.Code != http.StatusNoContent && rec.Code != http.StatusOK {
			t.Fatalf("esperava 204 ou 200 no preflight CORS, obteve %d", rec.Code)
		}
		if gotOrigin := rec.Header().Get("Access-Control-Allow-Origin"); gotOrigin != "http://localhost:3000" {
			t.Fatalf("esperava Access-Control-Allow-Origin=http://localhost:3000, obteve %q", gotOrigin)
		}
		expose := rec.Header().Get("Access-Control-Expose-Headers")
		if !strings.Contains(expose, "ETag") || !strings.Contains(expose, "X-Request-Id") {
			t.Fatalf("esperava Access-Control-Expose-Headers contendo ETag e X-Request-Id, obteve %q", expose)
		}
		allowHeaders := strings.ToLower(rec.Header().Get("Access-Control-Allow-Headers"))
		if !strings.Contains(allowHeaders, "x-goog-content-length-range") {
			t.Fatalf("esperava Access-Control-Allow-Headers contendo x-goog-content-length-range, obteve %q", allowHeaders)
		}
	})

	t.Run("Onda0_recoverer_converte_panic_em_500_RFC9457_sem_vazar_detalhes", func(t *testing.T) {
		var logBuf bytes.Buffer
		srv := platformhttp.NewServer(platformhttp.ServerOptions{
			Logger: logging.NewLogger(&logBuf, nil),
			Pinger: stubPinger{},
		})

		srv.Router.Get("/test-panic", func(_ http.ResponseWriter, _ *http.Request) {
			panic("super-secret-panic-payload-do-not-leak")
		})

		req := httptest.NewRequestWithContext(context.Background(), http.MethodGet, "/test-panic", http.NoBody)
		rec := httptest.NewRecorder()
		srv.Router.ServeHTTP(rec, req)

		if rec.Code != http.StatusInternalServerError {
			t.Fatalf("esperava status 500 após panic, obteve %d (body: %s)", rec.Code, rec.Body.String())
		}
		assertProblemJSON(t, rec, http.StatusInternalServerError)
		if strings.Contains(rec.Body.String(), "super-secret-panic-payload") {
			t.Fatalf("resposta 500 vazou detalhes do panic: %s", rec.Body.String())
		}
	})

	t.Run("Onda0_public_legal_documents_retorna_200_e_404_para_versao_inexistente", func(t *testing.T) {
		var logBuf bytes.Buffer
		srv := platformhttp.NewServer(platformhttp.ServerOptions{
			Logger: logging.NewLogger(&logBuf, nil),
			Pinger: stubPinger{},
			LegalDocuments: platformauth.LegalDocumentsConfig{
				TermsVersion: "v1.0",
				TermsSHA256:  strings.Repeat("a", 64),
				DPAVersion:   "v1.0",
				DPASHA256:    strings.Repeat("b", 64),
			},
		})

		reqOK := httptest.NewRequestWithContext(context.Background(), http.MethodGet, "/public/v1/legal/documents/TERMS_OF_USE/v1.0", http.NoBody)
		recOK := httptest.NewRecorder()
		srv.Router.ServeHTTP(recOK, reqOK)

		if recOK.Code != http.StatusOK {
			t.Fatalf("esperava 200 em GET /public/v1/legal/documents/TERMS_OF_USE/v1.0, obteve %d (body: %s)", recOK.Code, recOK.Body.String())
		}
		var doc map[string]any
		if err := json.Unmarshal(recOK.Body.Bytes(), &doc); err != nil {
			t.Fatalf("JSON inválido em documento legal público: %v", err)
		}
		if doc["document_type"] != "TERMS_OF_USE" || doc["document_version"] != "v1.0" || strings.TrimSpace(doc["content_markdown"].(string)) == "" {
			t.Fatalf("payload de documento legal incompleto: %+v", doc)
		}

		req404 := httptest.NewRequestWithContext(context.Background(), http.MethodGet, "/public/v1/legal/documents/TERMS_OF_USE/v99.0", http.NoBody)
		rec404 := httptest.NewRecorder()
		srv.Router.ServeHTTP(rec404, req404)
		if rec404.Code != http.StatusNotFound {
			t.Fatalf("esperava 404 para versão inexistente, obteve %d (body: %s)", rec404.Code, rec404.Body.String())
		}
		assertProblemJSON(t, rec404, http.StatusNotFound)
	})
}

func assertProblemJSON(t *testing.T, rec *httptest.ResponseRecorder, expectedStatus int) {
	t.Helper()
	ct := rec.Header().Get("Content-Type")
	if !strings.HasPrefix(ct, "application/problem+json") {
		t.Fatalf("esperava Content-Type application/problem+json, obteve %q", ct)
	}
	var payload map[string]any
	if err := json.Unmarshal(rec.Body.Bytes(), &payload); err != nil {
		t.Fatalf("corpo RFC 9457 inválido: %v (body: %s)", err, rec.Body.String())
	}
	for _, field := range []string{"type", "title", "status", "detail", "code", "request_id"} {
		val, ok := payload[field]
		if !ok || val == nil || val == "" {
			t.Fatalf("campo obrigatório %q ausente ou vazio em RFC 9457: %s", field, rec.Body.String())
		}
	}
	if statusFloat, ok := payload["status"].(float64); !ok || int(statusFloat) != expectedStatus {
		t.Fatalf("esperava status=%d no JSON, obteve %v", expectedStatus, payload["status"])
	}
}
