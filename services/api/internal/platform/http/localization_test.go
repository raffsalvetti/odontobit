package platformhttp_test

import (
	"bytes"
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"slices"
	"strconv"
	"strings"
	"testing"
	"time"

	"github.com/danielgtaylor/huma/v2"

	"github.com/raffsalvetti/odontobit/services/api/internal/modules/loc/br"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/config"
	platformhttp "github.com/raffsalvetti/odontobit/services/api/internal/platform/http"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/logging"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/ratelimit"
)

func TestLocalizationHTTPContracts(t *testing.T) {
	t.Run("CA-12_mapeador_HTTP_converte_ValidationError_para_RFC9457_422", func(t *testing.T) {
		var logBuf bytes.Buffer
		srv := platformhttp.NewServer(platformhttp.ServerOptions{
			Logger: logging.NewLogger(&logBuf, nil),
		})

		domainErr := &localization.ValidationError{
			Field:      "national_id",
			ReasonCode: localization.ReasonInvalidCheckDigit,
			Params: map[string]string{
				"doc_type": "CPF",
			},
		}

		// Verifica também o helper exportado MapLocalizationError diretamente.
		mapped := platformhttp.MapLocalizationError(context.Background(), domainErr)
		if mapped == nil {
			t.Fatal("MapLocalizationError retornou nil")
		}
		if mapped.Status != http.StatusUnprocessableEntity ||
			mapped.Code != "INVALID_COUNTRY_DOCUMENT" ||
			mapped.Field != "national_id" ||
			mapped.ReasonCode != string(localization.ReasonInvalidCheckDigit) ||
			mapped.Params["doc_type"] != "CPF" {
			t.Fatalf("MapLocalizationError retornou problema inesperado: %+v", mapped)
		}

		// Verifica mapeamento integrado via Huma v2 em uma requisição HTTP real.
		huma.Register(srv.API, huma.Operation{
			OperationID: "test-localization-error",
			Method:      http.MethodPost,
			Path:        "/test-localization-error",
		}, func(_ context.Context, _ *struct{}) (*struct{}, error) {
			return nil, domainErr
		})

		req := httptest.NewRequestWithContext(context.Background(), http.MethodPost, "/test-localization-error", http.NoBody)
		rec := httptest.NewRecorder()
		srv.Router.ServeHTTP(rec, req)

		if rec.Code != http.StatusUnprocessableEntity {
			t.Fatalf("esperava status 422, obteve %d (body: %s)", rec.Code, rec.Body.String())
		}
		assertProblemJSON(t, rec, http.StatusUnprocessableEntity)

		var payload struct {
			Code       string            `json:"code"`
			Field      string            `json:"field"`
			ReasonCode string            `json:"reason_code"`
			Params     map[string]string `json:"params"`
		}
		if err := json.Unmarshal(rec.Body.Bytes(), &payload); err != nil {
			t.Fatalf("falha ao decodificar resposta RFC 9457: %v", err)
		}
		if payload.Code != "INVALID_COUNTRY_DOCUMENT" {
			t.Fatalf("code=%q, esperava %q", payload.Code, "INVALID_COUNTRY_DOCUMENT")
		}
		if payload.Field != "national_id" {
			t.Fatalf("field=%q, esperava %q", payload.Field, "national_id")
		}
		if payload.ReasonCode != "INVALID_CHECK_DIGIT" {
			t.Fatalf("reason_code=%q, esperava %q", payload.ReasonCode, "INVALID_CHECK_DIGIT")
		}
		if payload.Params["doc_type"] != "CPF" {
			t.Fatalf("params.doc_type=%q, esperava %q", payload.Params["doc_type"], "CPF")
		}
	})

	t.Run("CA-13_public_localization_countries_retorna_pacotes_em_memoria_sem_login", func(t *testing.T) {
		var logBuf bytes.Buffer
		reg := localization.NewRegistry()
		reg.Register(br.NewPack())

		fixedNow := time.Date(2026, 12, 10, 12, 0, 0, 0, time.UTC)
		srv := platformhttp.NewServer(platformhttp.ServerOptions{
			Logger:               logging.NewLogger(&logBuf, nil),
			Pinger:               nil, // prova zero dependência de PostgreSQL
			LocalizationRegistry: reg,
			RateLimiter:          ratelimit.NewMemoryLimiter(func() time.Time { return fixedNow }),
			PublicLocalizationLimit: platformhttp.PublicLocalizationRateLimitConfig{
				Limit:  60,
				Window: time.Minute,
			},
		})

		req := httptest.NewRequestWithContext(context.Background(), http.MethodGet, "/public/v1/localization/countries", http.NoBody)
		rec := httptest.NewRecorder()
		srv.Router.ServeHTTP(rec, req)

		if rec.Code != http.StatusOK {
			t.Fatalf("esperava status 200 sem token, obteve %d (body: %s)", rec.Code, rec.Body.String())
		}

		var body struct {
			Items []localization.ClientLocalizationMetadata `json:"items"`
		}
		if err := json.Unmarshal(rec.Body.Bytes(), &body); err != nil {
			t.Fatalf("falha ao decodificar resposta de /public/v1/localization/countries: %v (body: %s)", err, rec.Body.String())
		}

		byCountry := make(map[string]localization.ClientLocalizationMetadata, len(body.Items))
		for _, item := range body.Items {
			byCountry[item.CountryCode] = item
		}

		genericItem, hasGeneric := byCountry[localization.CountryCodeGeneric]
		if !hasGeneric {
			t.Fatalf("resposta deve incluir pacote GENERIC; itens recebidos: %v", body.Items)
		}
		if !genericItem.IsGenericFallback || genericItem.ModuleCode != "" {
			t.Fatalf("item GENERIC inválido: module=%q fallback=%v", genericItem.ModuleCode, genericItem.IsGenericFallback)
		}

		brItem, hasBR := byCountry["BR"]
		if !hasBR {
			t.Fatalf("resposta deve incluir pacote BR; itens recebidos: %v", body.Items)
		}
		if brItem.ModuleCode != "MOD-LOC-BR" || brItem.IsGenericFallback {
			t.Fatalf("item BR inválido: module=%q fallback=%v", brItem.ModuleCode, brItem.IsGenericFallback)
		}
		if brItem.CurrencyCode != "BRL" || brItem.CurrencyMinorUnits != 2 {
			t.Fatalf("moeda BR inválida: currency=%q minor_units=%d", brItem.CurrencyCode, brItem.CurrencyMinorUnits)
		}
		if brItem.DefaultTimezone == "" || brItem.Locale != "pt-BR" || !slices.Contains(brItem.SupportedLocales, "pt-BR") {
			t.Fatalf("parâmetros regionais BR inválidos: tz=%q locale=%q supported=%v", brItem.DefaultTimezone, brItem.Locale, brItem.SupportedLocales)
		}
		for _, wantPaper := range []localization.PaperSize{
			localization.PaperSizeA4,
			localization.PaperSizeA5,
			localization.PaperSizeLetterhead,
		} {
			if !slices.Contains(brItem.PaperSizes, wantPaper) {
				t.Fatalf("paper_sizes BR %v deve conter %q", brItem.PaperSizes, wantPaper)
			}
		}
		if brItem.ToothNotation != localization.ToothNotationFDI {
			t.Fatalf("tooth_notation BR=%q, esperava FDI", brItem.ToothNotation)
		}

		// person_document_types deve incluir CPF e PASSPORT.
		docTypes := make(map[string]localization.PersonDocumentTypeSpec, len(brItem.PersonDocumentTypes))
		for _, dt := range brItem.PersonDocumentTypes {
			docTypes[dt.Code] = dt
		}
		if _, ok := docTypes["CPF"]; !ok {
			t.Fatalf("person_document_types BR deve incluir CPF: %+v", brItem.PersonDocumentTypes)
		}
		passportSpec, ok := docTypes[localization.DocTypePassport]
		if !ok || !passportSpec.RequiresIssuingCountry {
			t.Fatalf("person_document_types BR deve incluir PASSPORT com requires_issuing_country=true: %+v", brItem.PersonDocumentTypes)
		}

		// clinic_tax_id_types deve declarar CPF (INDIVIDUAL) e CNPJ (ORGANIZATION).
		if len(brItem.ClinicTaxIDTypes) < 2 {
			t.Fatalf("clinic_tax_id_types BR incompleto: %+v", brItem.ClinicTaxIDTypes)
		}

		// extra_clinic_fields deve conter as 6 chaves oficiais declarando aplicabilidade por entity_type.
		extraFields := make(map[string]localization.ExtraClinicFieldSpec, len(brItem.ExtraClinicFields))
		for _, ef := range brItem.ExtraClinicFields {
			extraFields[ef.Key] = ef
			if len(ef.EntityTypes) == 0 {
				t.Fatalf("extra_clinic_fields[%q] deve declarar entity_types aplicáveis", ef.Key)
			}
			for _, et := range ef.EntityTypes {
				if et != localization.EntityTypeIndividual && et != localization.EntityTypeOrganization {
					t.Fatalf("extra_clinic_fields[%q] contém entity_type inválido %q", ef.Key, et)
				}
			}
		}
		for _, wantKey := range []string{"cnes", "cro_cl", "municipal_reg", "state_reg", "tax_regime", "ibge_city_code"} {
			if _, ok := extraFields[wantKey]; !ok {
				t.Fatalf("extra_clinic_fields BR deve incluir chave oficial %q: %+v", wantKey, brItem.ExtraClinicFields)
			}
		}

		if brItem.LicenseSchema.AuthorityDefault != "CRO" || !brItem.LicenseSchema.RegionRequired || len(brItem.LicenseSchema.AllowedRegions) != 27 {
			t.Fatalf("license_schema BR inválido: %+v", brItem.LicenseSchema)
		}
		if brItem.AddressSchema.FallbackPostalCodeLabel == "" || brItem.AddressSchema.SupportsPostalLookup {
			t.Fatalf("address_schema BR inválido: %+v", brItem.AddressSchema)
		}
		if len(brItem.PaymentMethods) == 0 {
			t.Fatal("payment_methods BR não pode ser vazio")
		}
		if brItem.Compliance.RetentionYears != 20 || brItem.Compliance.AgeOfMajority != 18 || brItem.Compliance.PrivacyFramework != "LGPD" {
			t.Fatalf("compliance BR inválido: %+v", brItem.Compliance)
		}
		if brItem.Capabilities.PostalLookup || brItem.Capabilities.ControlledPrescription ||
			len(brItem.Capabilities.TaxExports) != 0 ||
			!slices.Equal(brItem.Capabilities.ReferenceCatalogSystems, []string{"TUSS"}) {
			t.Fatalf("capabilities BR inválido na Sprint 1: %+v", brItem.Capabilities)
		}
	})

	t.Run("CA-14_burst_shield_limita_rajadas_e_CORS_expoe_Retry_After", func(t *testing.T) {
		var logBuf bytes.Buffer
		reg := localization.NewRegistry()
		reg.Register(br.NewPack())

		now := time.Date(2026, 12, 10, 12, 0, 0, 0, time.UTC)
		limiter := ratelimit.NewMemoryLimiter(func() time.Time { return now })

		srv := platformhttp.NewServer(platformhttp.ServerOptions{
			Logger:               logging.NewLogger(&logBuf, nil),
			CORSAllowedOrigins:   []string{"http://localhost:3000"},
			LocalizationRegistry: reg,
			RateLimiter:          limiter,
			PublicLocalizationLimit: platformhttp.PublicLocalizationRateLimitConfig{
				Limit:  2,
				Window: time.Minute,
			},
		})

		// Primeiras 2 requisições dentro do limite devem passar com 200.
		for i := 1; i <= 2; i++ {
			req := httptest.NewRequestWithContext(context.Background(), http.MethodGet, "/public/v1/localization/countries", http.NoBody)
			req.RemoteAddr = "203.0.113.10:4000" + strconv.Itoa(i)
			rec := httptest.NewRecorder()
			srv.Router.ServeHTTP(rec, req)
			if rec.Code != http.StatusOK {
				t.Fatalf("requisição %d dentro do limite esperava 200, obteve %d (body: %s)", i, rec.Code, rec.Body.String())
			}
		}

		// 3ª requisição do mesmo IP deve ser bloqueada com 429 RATE_LIMIT_EXCEEDED + Retry-After.
		reqBlocked := httptest.NewRequestWithContext(context.Background(), http.MethodGet, "/public/v1/localization/countries", http.NoBody)
		reqBlocked.RemoteAddr = "203.0.113.10:40003"
		recBlocked := httptest.NewRecorder()
		srv.Router.ServeHTTP(recBlocked, reqBlocked)

		if recBlocked.Code != http.StatusTooManyRequests {
			t.Fatalf("esperava 429 na requisição excedente, obteve %d (body: %s)", recBlocked.Code, recBlocked.Body.String())
		}
		assertProblemJSON(t, recBlocked, http.StatusTooManyRequests)

		var payload struct {
			Code string `json:"code"`
		}
		if err := json.Unmarshal(recBlocked.Body.Bytes(), &payload); err != nil {
			t.Fatalf("falha ao decodificar 429 RFC 9457: %v", err)
		}
		if payload.Code != "RATE_LIMIT_EXCEEDED" {
			t.Fatalf("code=%q, esperava RATE_LIMIT_EXCEEDED", payload.Code)
		}

		retryAfter := strings.TrimSpace(recBlocked.Header().Get("Retry-After"))
		if retryAfter == "" {
			t.Fatal("resposta 429 deve incluir cabeçalho Retry-After")
		}
		secs, err := strconv.Atoi(retryAfter)
		if err != nil || secs <= 0 {
			t.Fatalf("cabeçalho Retry-After inválido (%q): deve ser inteiro positivo em segundos", retryAfter)
		}

		// Após avançar o relógio além da janela, a cota deve ser restaurada deterministicamente.
		now = now.Add(61 * time.Second)
		reqAfterWindow := httptest.NewRequestWithContext(context.Background(), http.MethodGet, "/public/v1/localization/countries", http.NoBody)
		reqAfterWindow.RemoteAddr = "203.0.113.10:40004"
		recAfterWindow := httptest.NewRecorder()
		srv.Router.ServeHTTP(recAfterWindow, reqAfterWindow)
		if recAfterWindow.Code != http.StatusOK {
			t.Fatalf("após expirar a janela, esperava 200, obteve %d (body: %s)", recAfterWindow.Code, recAfterWindow.Body.String())
		}

		// Preflight CORS autorizado deve expor ETag, X-Request-Id e Retry-After.
		reqCORS := httptest.NewRequestWithContext(context.Background(), http.MethodOptions, "/public/v1/localization/countries", http.NoBody)
		reqCORS.Header.Set("Origin", "http://localhost:3000")
		reqCORS.Header.Set("Access-Control-Request-Method", http.MethodGet)
		recCORS := httptest.NewRecorder()
		srv.Router.ServeHTTP(recCORS, reqCORS)

		if recCORS.Code != http.StatusNoContent && recCORS.Code != http.StatusOK {
			t.Fatalf("preflight CORS esperava 204 ou 200, obteve %d", recCORS.Code)
		}
		expose := recCORS.Header().Get("Access-Control-Expose-Headers")
		for _, hdr := range []string{"ETag", "X-Request-Id", "Retry-After"} {
			if !strings.Contains(expose, hdr) {
				t.Fatalf("Access-Control-Expose-Headers (%q) deve conter %q", expose, hdr)
			}
		}
	})
}

func TestPublicLocalizationRateLimitClientIPByAppEnv(t *testing.T) {
	newTestServer := func(appEnv string) *platformhttp.Server {
		var logBuf bytes.Buffer
		reg := localization.NewRegistry()
		reg.Register(br.NewPack())
		fixedNow := time.Date(2026, 12, 10, 12, 0, 0, 0, time.UTC)

		return platformhttp.NewServer(platformhttp.ServerOptions{
			AppEnv:               appEnv,
			Logger:               logging.NewLogger(&logBuf, nil),
			LocalizationRegistry: reg,
			RateLimiter:          ratelimit.NewMemoryLimiter(func() time.Time { return fixedNow }),
			PublicLocalizationLimit: platformhttp.PublicLocalizationRateLimitConfig{
				Limit:  1,
				Window: time.Minute,
			},
		})
	}

	t.Run("APP_ENV_local_ignora_X_Forwarded_For_e_usa_RemoteAddr", func(t *testing.T) {
		srv := newTestServer(config.EnvLocal)

		req1 := httptest.NewRequestWithContext(context.Background(), http.MethodGet, "/public/v1/localization/countries", http.NoBody)
		req1.RemoteAddr = "127.0.0.1:41001"
		req1.Header.Set("X-Forwarded-For", "198.51.100.10")
		rec1 := httptest.NewRecorder()
		srv.Router.ServeHTTP(rec1, req1)
		if rec1.Code != http.StatusOK {
			t.Fatalf("1ª requisição em APP_ENV=local esperava 200, obteve %d", rec1.Code)
		}

		// Mesmo RemoteAddr com X-Forwarded-For diferente deve compartilhar o mesmo balde e retornar 429.
		req2 := httptest.NewRequestWithContext(context.Background(), http.MethodGet, "/public/v1/localization/countries", http.NoBody)
		req2.RemoteAddr = "127.0.0.1:41002"
		req2.Header.Set("X-Forwarded-For", "198.51.100.20")
		rec2 := httptest.NewRecorder()
		srv.Router.ServeHTTP(rec2, req2)
		if rec2.Code != http.StatusTooManyRequests {
			t.Fatalf("2ª requisição do mesmo RemoteAddr em APP_ENV=local deveria ignorar X-Forwarded-For e retornar 429, obteve %d", rec2.Code)
		}
		assertProblemJSON(t, rec2, http.StatusTooManyRequests)
	})

	t.Run("APP_ENV_production_extrai_IP_do_X_Forwarded_For_do_balanceador", func(t *testing.T) {
		srv := newTestServer(config.EnvProduction)

		// Duas origens distintas atrás do mesmo IP interno do balanceador devem cair em baldes separados.
		reqClientA1 := httptest.NewRequestWithContext(context.Background(), http.MethodGet, "/public/v1/localization/countries", http.NoBody)
		reqClientA1.RemoteAddr = "10.0.0.1:50001"
		reqClientA1.Header.Set("X-Forwarded-For", "203.0.113.10")
		recClientA1 := httptest.NewRecorder()
		srv.Router.ServeHTTP(recClientA1, reqClientA1)
		if recClientA1.Code != http.StatusOK {
			t.Fatalf("1ª requisição do cliente A em production esperava 200, obteve %d", recClientA1.Code)
		}

		reqClientB1 := httptest.NewRequestWithContext(context.Background(), http.MethodGet, "/public/v1/localization/countries", http.NoBody)
		reqClientB1.RemoteAddr = "10.0.0.1:50002"
		reqClientB1.Header.Set("X-Forwarded-For", "203.0.113.20")
		recClientB1 := httptest.NewRecorder()
		srv.Router.ServeHTTP(recClientB1, reqClientB1)
		if recClientB1.Code != http.StatusOK {
			t.Fatalf("1ª requisição do cliente B atrás do mesmo proxy esperava 200, obteve %d", recClientB1.Code)
		}

		// 2ª requisição do cliente A deve estourar o limite apenas para o cliente A.
		reqClientA2 := httptest.NewRequestWithContext(context.Background(), http.MethodGet, "/public/v1/localization/countries", http.NoBody)
		reqClientA2.RemoteAddr = "10.0.0.1:50003"
		reqClientA2.Header.Set("X-Forwarded-For", "203.0.113.10")
		recClientA2 := httptest.NewRecorder()
		srv.Router.ServeHTTP(recClientA2, reqClientA2)
		if recClientA2.Code != http.StatusTooManyRequests {
			t.Fatalf("2ª requisição do cliente A esperava 429, obteve %d", recClientA2.Code)
		}
		assertProblemJSON(t, recClientA2, http.StatusTooManyRequests)
	})

	t.Run("APP_ENV_staging_previne_spoofing_a_esquerda_e_faz_fallback_para_RemoteAddr", func(t *testing.T) {
		srv := newTestServer(config.EnvStaging)

		// Cliente tenta forjar IPs diferentes à esquerda enquanto o balanceador anexa o IP real à direita.
		reqSpoof1 := httptest.NewRequestWithContext(context.Background(), http.MethodGet, "/public/v1/localization/countries", http.NoBody)
		reqSpoof1.RemoteAddr = "10.0.0.2:60001"
		reqSpoof1.Header.Set("X-Forwarded-For", "1.1.1.1, 203.0.113.50")
		recSpoof1 := httptest.NewRecorder()
		srv.Router.ServeHTTP(recSpoof1, reqSpoof1)
		if recSpoof1.Code != http.StatusOK {
			t.Fatalf("1ª requisição com X-Forwarded-For encadeado esperava 200, obteve %d", recSpoof1.Code)
		}

		reqSpoof2 := httptest.NewRequestWithContext(context.Background(), http.MethodGet, "/public/v1/localization/countries", http.NoBody)
		reqSpoof2.RemoteAddr = "10.0.0.2:60002"
		reqSpoof2.Header.Set("X-Forwarded-For", "2.2.2.2, 203.0.113.50")
		recSpoof2 := httptest.NewRecorder()
		srv.Router.ServeHTTP(recSpoof2, reqSpoof2)
		if recSpoof2.Code != http.StatusTooManyRequests {
			t.Fatalf("spoofing à esquerda em X-Forwarded-For deveria manter o mesmo balde (203.0.113.50) e retornar 429, obteve %d", recSpoof2.Code)
		}

		// Sem X-Forwarded-For válido, faz fallback seguro para RemoteAddr.
		reqFallback1 := httptest.NewRequestWithContext(context.Background(), http.MethodGet, "/public/v1/localization/countries", http.NoBody)
		reqFallback1.RemoteAddr = "10.0.0.99:60003"
		reqFallback1.Header.Set("X-Forwarded-For", "not-an-ip")
		recFallback1 := httptest.NewRecorder()
		srv.Router.ServeHTTP(recFallback1, reqFallback1)
		if recFallback1.Code != http.StatusOK {
			t.Fatalf("1ª requisição em fallback esperava 200, obteve %d", recFallback1.Code)
		}

		reqFallback2 := httptest.NewRequestWithContext(context.Background(), http.MethodGet, "/public/v1/localization/countries", http.NoBody)
		reqFallback2.RemoteAddr = "10.0.0.99:60004"
		recFallback2 := httptest.NewRecorder()
		srv.Router.ServeHTTP(recFallback2, reqFallback2)
		if recFallback2.Code != http.StatusTooManyRequests {
			t.Fatalf("2ª requisição em fallback para mesmo RemoteAddr esperava 429, obteve %d", recFallback2.Code)
		}
	})
}
