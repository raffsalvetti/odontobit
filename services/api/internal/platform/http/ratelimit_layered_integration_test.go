package platformhttp_test

import (
	"bytes"
	"context"
	"database/sql"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"net/url"
	"path/filepath"
	"runtime"
	"strconv"
	"strings"
	"testing"
	"time"

	_ "github.com/jackc/pgx/v5/stdlib"
	"github.com/pressly/goose/v3"
	"github.com/testcontainers/testcontainers-go"
	tcpostgres "github.com/testcontainers/testcontainers-go/modules/postgres"
	"github.com/testcontainers/testcontainers-go/wait"

	"github.com/raffsalvetti/odontobit/services/api/internal/modules/loc/br"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/db"
	platformhttp "github.com/raffsalvetti/odontobit/services/api/internal/platform/http"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/logging"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/ratelimit"
)

func httpTestRepoRoot(t *testing.T) string {
	t.Helper()
	_, filename, _, ok := runtime.Caller(0)
	if !ok {
		t.Fatal("falha ao resolver caminho do teste")
	}
	return filepath.Clean(filepath.Join(filepath.Dir(filename), "..", "..", "..", "..", ".."))
}

func startPostgresForHTTPTest(t *testing.T) string {
	t.Helper()
	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Minute)
	defer cancel()

	root := httpTestRepoRoot(t)
	initScript := filepath.Join(root, "docker", "postgres", "initdb", "01-init-roles-and-extensions.sql")

	pgContainer, err := tcpostgres.Run(
		ctx,
		"postgres:16-alpine",
		tcpostgres.WithDatabase("odontobit_http_rl_test"),
		tcpostgres.WithUsername("postgres"),
		tcpostgres.WithPassword("postgres_dev_only"),
		tcpostgres.WithInitScripts(initScript),
		testcontainers.WithWaitStrategy(
			wait.ForLog("database system is ready to accept connections").
				WithOccurrence(2).
				WithStartupTimeout(60*time.Second),
		),
	)
	if err != nil {
		t.Fatalf("falha ao iniciar PostgreSQL 16: %v", err)
	}
	t.Cleanup(func() {
		_ = testcontainers.TerminateContainer(pgContainer)
	})

	connStr, err := pgContainer.ConnectionString(ctx, "sslmode=disable")
	if err != nil {
		t.Fatalf("falha ao obter DSN: %v", err)
	}

	replaceCreds := func(user, pass string) string {
		u, parseErr := url.Parse(connStr)
		if parseErr != nil {
			t.Fatalf("DSN inválido: %v", parseErr)
		}
		u.User = url.UserPassword(user, pass)
		return u.String()
	}

	migratorDSN := replaceCreds("odontobit_migrator", "migrator_dev_only")
	appDSN := replaceCreds("odontobit_app", "app_dev_only")

	sqlDB, err := sql.Open("pgx", migratorDSN)
	if err != nil {
		t.Fatalf("falha ao abrir conexão migrator: %v", err)
	}
	defer func() { _ = sqlDB.Close() }()

	if err := goose.SetDialect("postgres"); err != nil {
		t.Fatalf("falha ao configurar dialect goose: %v", err)
	}
	migrationsDir := filepath.Join(root, "services", "api", "migrations")
	if err := goose.Up(sqlDB, migrationsDir); err != nil {
		t.Fatalf("falha ao aplicar migrations goose: %v", err)
	}

	return appDSN
}

func TestLayeredLimiterAcrossTwoHTTPInstances(t *testing.T) {
	appDSN := startPostgresForHTTPTest(t)

	appPool, err := db.NewAppPool(context.Background(), appDSN)
	if err != nil {
		t.Fatalf("falha ao criar NewAppPool: %v", err)
	}
	defer appPool.Close()

	t.Run("CA-08_layered_limiter_distribuido_duas_instancias_http", func(t *testing.T) {
		now := time.Date(2026, 12, 10, 12, 0, 0, 0, time.UTC)
		clock := func() time.Time { return now }

		buildInstance := func() *platformhttp.Server {
			var logBuf bytes.Buffer
			reg := localization.NewRegistry()
			reg.Register(br.NewPack())
			layered := ratelimit.NewLayeredLimiter(
				ratelimit.NewMemoryLimiter(clock),
				ratelimit.NewPostgresLimiter(appPool, clock),
			)
			return platformhttp.NewServer(platformhttp.ServerOptions{
				Logger:               logging.NewLogger(&logBuf, nil),
				LocalizationRegistry: reg,
				RateLimiter:          layered,
				PublicLocalizationLimit: platformhttp.PublicLocalizationRateLimitConfig{
					Limit:  2,
					Window: 60 * time.Second,
				},
			})
		}

		srv1 := buildInstance()
		srv2 := buildInstance()

		// 1ª requisição na instância 1 -> 200 OK
		req1 := httptest.NewRequestWithContext(context.Background(), http.MethodGet, "/public/v1/localization/countries", http.NoBody)
		req1.RemoteAddr = "203.0.113.50:40001"
		rec1 := httptest.NewRecorder()
		srv1.Router.ServeHTTP(rec1, req1)
		if rec1.Code != http.StatusOK {
			t.Fatalf("1ª requisição (instância 1) esperava 200, obteve %d (body: %s)", rec1.Code, rec1.Body.String())
		}

		// 2ª requisição na instância 2 -> 200 OK
		req2 := httptest.NewRequestWithContext(context.Background(), http.MethodGet, "/public/v1/localization/countries", http.NoBody)
		req2.RemoteAddr = "203.0.113.50:40002"
		rec2 := httptest.NewRecorder()
		srv2.Router.ServeHTTP(rec2, req2)
		if rec2.Code != http.StatusOK {
			t.Fatalf("2ª requisição (instância 2) esperava 200, obteve %d (body: %s)", rec2.Code, rec2.Body.String())
		}

		// 3ª requisição na instância 1 deve estourar a cota distribuída (2) -> 429 RATE_LIMIT_EXCEEDED + Retry-After
		req3 := httptest.NewRequestWithContext(context.Background(), http.MethodGet, "/public/v1/localization/countries", http.NoBody)
		req3.RemoteAddr = "203.0.113.50:40003"
		rec3 := httptest.NewRecorder()
		srv1.Router.ServeHTTP(rec3, req3)
		if rec3.Code != http.StatusTooManyRequests {
			t.Fatalf("3ª requisição (instância 1) esperava 429, obteve %d (body: %s)", rec3.Code, rec3.Body.String())
		}
		assertProblemJSON(t, rec3, http.StatusTooManyRequests)

		var payload struct {
			Code string `json:"code"`
		}
		if err := json.Unmarshal(rec3.Body.Bytes(), &payload); err != nil {
			t.Fatalf("falha ao decodificar 429 RFC 9457: %v", err)
		}
		if payload.Code != "RATE_LIMIT_EXCEEDED" {
			t.Fatalf("code=%q, esperava RATE_LIMIT_EXCEEDED", payload.Code)
		}

		retryAfter := strings.TrimSpace(rec3.Header().Get("Retry-After"))
		if retryAfter == "" {
			t.Fatal("resposta 429 deve conter cabeçalho Retry-After")
		}
		secs, convErr := strconv.Atoi(retryAfter)
		if convErr != nil || secs <= 0 {
			t.Fatalf("cabeçalho Retry-After inválido: %q", retryAfter)
		}
	})
}
