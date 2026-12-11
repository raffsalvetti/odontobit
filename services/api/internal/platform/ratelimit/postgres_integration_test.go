package ratelimit_test

import (
	"context"
	"database/sql"
	"net/url"
	"path/filepath"
	"runtime"
	"testing"
	"time"

	_ "github.com/jackc/pgx/v5/stdlib"
	"github.com/pressly/goose/v3"
	"github.com/testcontainers/testcontainers-go"
	tcpostgres "github.com/testcontainers/testcontainers-go/modules/postgres"
	"github.com/testcontainers/testcontainers-go/wait"

	"github.com/raffsalvetti/odontobit/services/api/internal/platform/db"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/ratelimit"
)

func repoRoot(t *testing.T) string {
	t.Helper()
	_, filename, _, ok := runtime.Caller(0)
	if !ok {
		t.Fatal("falha ao resolver caminho do teste")
	}
	return filepath.Clean(filepath.Join(filepath.Dir(filename), "..", "..", "..", "..", ".."))
}

func startMigratedPostgresAppDSN(t *testing.T) string {
	t.Helper()
	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Minute)
	defer cancel()

	root := repoRoot(t)
	initScript := filepath.Join(root, "docker", "postgres", "initdb", "01-init-roles-and-extensions.sql")

	pgContainer, err := tcpostgres.Run(
		ctx,
		"postgres:16-alpine",
		tcpostgres.WithDatabase("odontobit_rl_test"),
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

func TestPostgresLimiterDistributedAndPrune(t *testing.T) {
	ctx := context.Background()
	appDSN := startMigratedPostgresAppDSN(t)

	appPool, err := db.NewAppPool(ctx, appDSN)
	if err != nil {
		t.Fatalf("falha ao criar NewAppPool: %v", err)
	}
	defer appPool.Close()

	t.Run("CA-07_postgres_limiter_compartilhado_e_prune_expired", func(t *testing.T) {
		now := time.Date(2026, 12, 10, 12, 0, 0, 0, time.UTC)
		clock := func() time.Time { return now }

		// Semeia 1 bucket previamente expirado em rate_limit_buckets.
		const expiredKey = "public:expired:198.51.100.1"
		if _, execErr := appPool.Exec(ctx, `
			INSERT INTO rate_limit_buckets (bucket_key, window_start, hits, expires_at)
			VALUES ($1, $2, 5, $3)
		`, expiredKey, now.Add(-10*time.Minute), now.Add(-9*time.Minute)); execErr != nil {
			t.Fatalf("falha ao semear bucket expirado em rate_limit_buckets: %v", execErr)
		}

		inst1 := ratelimit.NewPostgresLimiter(appPool, clock)
		inst2 := ratelimit.NewPostgresLimiter(appPool, clock)

		const (
			activeKey = "public:countries:203.0.113.10"
			limit     = 3
			window    = 60 * time.Second
		)

		// Alterna 4 chamadas entre duas instâncias independentes.
		callers := []*ratelimit.PostgresLimiter{inst1, inst2, inst1, inst2}
		for i, limiter := range callers {
			dec, allowErr := limiter.Allow(ctx, activeKey, limit, window)
			if allowErr != nil {
				t.Fatalf("chamada %d em PostgresLimiter.Allow falhou: %v", i+1, allowErr)
			}
			if i < 3 {
				if !dec.Allowed {
					t.Fatalf("chamada %d deveria ser permitida (Allowed=true), obteve %+v", i+1, dec)
				}
			} else {
				if dec.Allowed {
					t.Fatalf("4ª chamada deveria ser bloqueada (Allowed=false), obteve %+v", dec)
				}
				if dec.RetryAfter <= 0 {
					t.Fatalf("4ª chamada bloqueada deve retornar RetryAfter > 0, obteve %v", dec.RetryAfter)
				}
			}
		}

		// PruneExpired deve remover apenas o bucket expirado, preservando o bucket ativo.
		pruned, pruneErr := inst1.PruneExpired(ctx)
		if pruneErr != nil {
			t.Fatalf("PruneExpired falhou: %v", pruneErr)
		}
		if pruned != 1 {
			t.Fatalf("PruneExpired deveria remover exatamente 1 bucket expirado, removeu %d", pruned)
		}

		var expiredCount, activeCount int
		if err := appPool.QueryRow(ctx, `SELECT count(*) FROM rate_limit_buckets WHERE bucket_key = $1`, expiredKey).Scan(&expiredCount); err != nil {
			t.Fatalf("falha ao consultar bucket expirado: %v", err)
		}
		if err := appPool.QueryRow(ctx, `SELECT count(*) FROM rate_limit_buckets WHERE bucket_key = $1`, activeKey).Scan(&activeCount); err != nil {
			t.Fatalf("falha ao consultar bucket ativo: %v", err)
		}
		if expiredCount != 0 {
			t.Fatalf("bucket expirado deveria ter sido removido, count=%d", expiredCount)
		}
		if activeCount != 1 {
			t.Fatalf("bucket ativo deveria ser preservado, count=%d", activeCount)
		}
	})
}
