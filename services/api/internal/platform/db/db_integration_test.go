package db_test

import (
	"context"
	"database/sql"
	"errors"
	"fmt"
	"net/url"
	"path/filepath"
	"runtime"
	"testing"
	"time"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	_ "github.com/jackc/pgx/v5/stdlib"
	"github.com/pressly/goose/v3"
	"github.com/testcontainers/testcontainers-go"
	tcpostgres "github.com/testcontainers/testcontainers-go/modules/postgres"
	"github.com/testcontainers/testcontainers-go/wait"

	"github.com/raffsalvetti/odontobit/services/api/internal/platform/db"
)

func repoRoot(t *testing.T) string {
	t.Helper()
	_, filename, _, ok := runtime.Caller(0)
	if !ok {
		t.Fatalf("falha ao resolver caminho do teste")
	}
	// .../services/api/internal/platform/db/db_integration_test.go -> raiz do monorepo
	return filepath.Clean(filepath.Join(filepath.Dir(filename), "..", "..", "..", "..", ".."))
}

func startPostgresContainer(t *testing.T) (superDSN, migratorDSN, appDSN string) {
	t.Helper()
	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Minute)
	defer cancel()

	root := repoRoot(t)
	initScript := filepath.Join(root, "docker", "postgres", "initdb", "01-init-roles-and-extensions.sql")

	pgContainer, err := tcpostgres.Run(
		ctx,
		"postgres:16-alpine",
		tcpostgres.WithDatabase("odontobit_test"),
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
		t.Fatalf("falha ao iniciar container PostgreSQL 16: %v", err)
	}
	t.Cleanup(func() {
		_ = testcontainers.TerminateContainer(pgContainer)
	})

	connStr, err := pgContainer.ConnectionString(ctx, "sslmode=disable")
	if err != nil {
		t.Fatalf("falha ao obter connection string: %v", err)
	}

	return connStr,
		replaceCredentials(t, connStr, "odontobit_migrator", "migrator_dev_only"),
		replaceCredentials(t, connStr, "odontobit_app", "app_dev_only")
}

func replaceCredentials(t *testing.T, rawDSN, user, password string) string {
	t.Helper()
	u, err := url.Parse(rawDSN)
	if err != nil {
		t.Fatalf("DSN inválido %q: %v", rawDSN, err)
	}
	u.User = url.UserPassword(user, password)
	return u.String()
}

func runGooseUp(t *testing.T, migratorDSN string) {
	t.Helper()
	migrationsDir := filepath.Join(repoRoot(t), "services", "api", "migrations")

	sqlDB, err := sql.Open("pgx", migratorDSN)
	if err != nil {
		t.Fatalf("falha ao abrir conexão migrator: %v", err)
	}
	defer func() { _ = sqlDB.Close() }()

	if err := goose.SetDialect("postgres"); err != nil {
		t.Fatalf("falha ao configurar dialect goose: %v", err)
	}
	if err := goose.Up(sqlDB, migrationsDir); err != nil {
		t.Fatalf("falha ao executar goose up: %v", err)
	}
}

func TestPostgresRolesPoolAndRLS(t *testing.T) {
	ctx := context.Background()
	_, migratorDSN, appDSN := startPostgresContainer(t)

	t.Run("CA-11_migrations_goose_reversiveis_e_idempotentes", func(t *testing.T) {
		migrationsDir := filepath.Join(repoRoot(t), "services", "api", "migrations")
		sqlDB, err := sql.Open("pgx", migratorDSN)
		if err != nil {
			t.Fatalf("falha ao abrir conexão migrator: %v", err)
		}
		defer func() { _ = sqlDB.Close() }()

		if err := goose.SetDialect("postgres"); err != nil {
			t.Fatalf("falha ao configurar dialect goose: %v", err)
		}
		if err := goose.Up(sqlDB, migrationsDir); err != nil {
			t.Fatalf("falha no 1º goose up: %v", err)
		}
		if err := goose.DownTo(sqlDB, migrationsDir, 0); err != nil {
			t.Fatalf("falha no goose down até versão 0: %v", err)
		}
		if err := goose.Up(sqlDB, migrationsDir); err != nil {
			t.Fatalf("falha no 2º goose up: %v", err)
		}
	})

	// Garante migrations aplicadas para os demais cenários.
	runGooseUp(t, migratorDSN)

	t.Run("CA-08_roles_extensoes_e_timeouts_do_pool_odontobit_app", func(t *testing.T) {
		pool, err := db.NewAppPool(ctx, appDSN)
		if err != nil {
			t.Fatalf("falha ao criar NewAppPool: %v", err)
		}
		defer pool.Close()

		// 1. Verifica roles odontobit_app e odontobit_provisioner (NOSUPERUSER, NOBYPASSRLS)
		for _, role := range []string{"odontobit_app", "odontobit_provisioner"} {
			var rolSuper, rolBypassRLS bool
			err := pool.QueryRow(
				ctx,
				`SELECT rolsuper, rolbypassrls FROM pg_roles WHERE rolname = $1`,
				role,
			).Scan(&rolSuper, &rolBypassRLS)
			if err != nil {
				t.Fatalf("falha ao consultar role %s: %v", role, err)
			}
			if rolSuper || rolBypassRLS {
				t.Fatalf("role %s insegura: rolsuper=%v rolbypassrls=%v", role, rolSuper, rolBypassRLS)
			}
		}

		// 2. Verifica existência de odontobit_migrator
		var migratorExists bool
		if err := pool.QueryRow(ctx, `SELECT EXISTS(SELECT 1 FROM pg_roles WHERE rolname = 'odontobit_migrator')`).Scan(&migratorExists); err != nil {
			t.Fatalf("falha ao consultar odontobit_migrator: %v", err)
		}
		if !migratorExists {
			t.Fatalf("role odontobit_migrator não encontrada")
		}

		// 3. Verifica extensões pg_trgm e btree_gist
		for _, ext := range []string{"pg_trgm", "btree_gist"} {
			var extExists bool
			if err := pool.QueryRow(ctx, `SELECT EXISTS(SELECT 1 FROM pg_extension WHERE extname = $1)`, ext).Scan(&extExists); err != nil {
				t.Fatalf("falha ao consultar extensão %s: %v", ext, err)
			}
			if !extExists {
				t.Fatalf("extensão obrigatória %s não instalada", ext)
			}
		}

		// 4. Verifica timeouts de sessão do pool odontobit_app
		var stmtTimeout, idleTxTimeout string
		if err := pool.QueryRow(ctx, `SHOW statement_timeout`).Scan(&stmtTimeout); err != nil {
			t.Fatalf("falha ao consultar statement_timeout: %v", err)
		}
		if err := pool.QueryRow(ctx, `SHOW idle_in_transaction_session_timeout`).Scan(&idleTxTimeout); err != nil {
			t.Fatalf("falha ao consultar idle_in_transaction_session_timeout: %v", err)
		}
		if stmtTimeout != "15s" {
			t.Fatalf("esperava statement_timeout=15s, obteve %q", stmtTimeout)
		}
		if idleTxTimeout != "30s" {
			t.Fatalf("esperava idle_in_transaction_session_timeout=30s, obteve %q", idleTxTimeout)
		}
	})

	t.Run("CA-09_WithTenantTx_define_app_tenant_id_LOCAL_sem_vazamento_no_pool", func(t *testing.T) {
		pool, err := db.NewAppPool(ctx, appDSN, db.PoolConfig{MaxConns: 1})
		if err != nil {
			t.Fatalf("falha ao criar NewAppPool(MaxConns=1): %v", err)
		}
		defer pool.Close()

		tenantID := uuid.MustParse("0195c8a1-0000-7000-8000-000000000001")
		var insideTenant string
		err = db.WithTenantTx(ctx, pool, tenantID, func(txCtx context.Context, tx pgx.Tx) error {
			return tx.QueryRow(txCtx, `SELECT COALESCE(current_setting('app.tenant_id', true), '')`).Scan(&insideTenant)
		})
		if err != nil {
			t.Fatalf("WithTenantTx falhou: %v", err)
		}
		if insideTenant != tenantID.String() {
			t.Fatalf("esperava app.tenant_id=%s dentro da transação, obteve %q", tenantID, insideTenant)
		}

		// Como MaxConns=1, a consulta abaixo reutiliza exatamente a mesma conexão física do pool.
		var outsideTenant string
		if err := pool.QueryRow(ctx, `SELECT COALESCE(current_setting('app.tenant_id', true), '')`).Scan(&outsideTenant); err != nil {
			t.Fatalf("falha ao consultar app.tenant_id fora da transação: %v", err)
		}
		if outsideTenant != "" {
			t.Fatalf("vazamento de tenant no pool! Esperava app.tenant_id vazio fora de WithTenantTx, obteve %q", outsideTenant)
		}
	})

	t.Run("CA-10_WithTenantTx_rejeita_tenant_id_vazio_fail_closed", func(t *testing.T) {
		pool, err := db.NewAppPool(ctx, appDSN)
		if err != nil {
			t.Fatalf("falha ao criar NewAppPool: %v", err)
		}
		defer pool.Close()

		called := false
		err = db.WithTenantTx(ctx, pool, uuid.Nil, func(_ context.Context, _ pgx.Tx) error {
			called = true
			return fmt.Errorf("callback não deveria ter sido executado")
		})
		if !errors.Is(err, db.ErrEmptyTenantID) {
			t.Fatalf("esperava ErrEmptyTenantID, obteve: %v", err)
		}
		if called {
			t.Fatalf("callback foi executado mesmo com tenant_id vazio")
		}
	})
}
