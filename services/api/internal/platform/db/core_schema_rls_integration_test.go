package db_test

import (
	"context"
	"database/sql"
	"errors"
	"fmt"
	"path/filepath"
	"slices"
	"strings"
	"sync"
	"testing"
	"time"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgconn"
	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/pressly/goose/v3"

	"github.com/raffsalvetti/odontobit/services/api/internal/platform/db"
)

var canonicalCoreTables = []string{
	"tenants",
	"provisioning_requests",
	"tenant_sequences",
	"tenant_legal_acceptances",
	"tenant_entitlements",
	"units",
	"clinic_profiles",
	"clinic_rooms",
	"clinic_holidays",
	"roles",
	"role_permissions",
	"users",
	"user_units",
	"dentist_profiles",
	"user_sessions",
	"api_idempotency_keys",
	"internal_idempotency_keys",
	"document_verifications",
	"audit_logs",
	"platform_admin_audit_logs",
	"rate_limit_buckets",
}

var rlsEnforcedCoreTables = []string{
	"tenants",
	"tenant_sequences",
	"tenant_legal_acceptances",
	"tenant_entitlements",
	"units",
	"clinic_profiles",
	"clinic_rooms",
	"clinic_holidays",
	"roles",
	"role_permissions",
	"users",
	"user_units",
	"dentist_profiles",
	"user_sessions",
	"api_idempotency_keys",
	"document_verifications",
	"audit_logs",
}

type seededTenant struct {
	TenantID uuid.UUID
	UnitID   uuid.UUID
	RoleID   uuid.UUID
	UserID   uuid.UUID
	AuditID  uuid.UUID
	Slug     string
}

func seedTenantViaProvisioner(t *testing.T, ctx context.Context, provisionerPool *pgxpool.Pool, label string) seededTenant {
	t.Helper()

	s := seededTenant{
		TenantID: uuid.Must(uuid.NewV7()),
		UnitID:   uuid.Must(uuid.NewV7()),
		RoleID:   uuid.Must(uuid.NewV7()),
		UserID:   uuid.Must(uuid.NewV7()),
		AuditID:  uuid.Must(uuid.NewV7()),
		Slug:     fmt.Sprintf("clinica-%s-%s", label, uuid.NewString()[:8]),
	}

	_, err := provisionerPool.Exec(ctx, `
		INSERT INTO tenants (
			id, slug, plan_code, plan_limits_json, status, entity_type,
			country_code, default_locale, currency_code, data_region, password_policy_json
		) VALUES (
			$1, $2, 'ESSENCIAL', '{"max_active_dentists":3,"max_active_users":10,"max_units":1,"max_storage_bytes":53687091200}'::jsonb,
			'ACTIVE', 'ORGANIZATION', 'BR', 'pt-BR', 'BRL', 'southamerica-east1', '{}'::jsonb
		)
	`, s.TenantID, s.Slug)
	if err != nil {
		t.Fatalf("falha ao semear tenants (%s): %v", label, err)
	}

	_, err = provisionerPool.Exec(ctx, `
		INSERT INTO units (
			tenant_id, id, name, is_default, timezone,
			slot_minutes, default_appt_minutes, inactivity_timeout_min, operating_hours_json, status
		) VALUES (
			$1, $2, $3, true, 'America/Sao_Paulo',
			30, 30, 30, '{}'::jsonb, 'ACTIVE'
		)
	`, s.TenantID, s.UnitID, "Unidade "+label)
	if err != nil {
		t.Fatalf("falha ao semear units (%s): %v", label, err)
	}

	_, err = provisionerPool.Exec(ctx, `
		INSERT INTO clinic_profiles (
			tenant_id, unit_id, legal_name, trade_name,
			address_json, country_metadata_json, contacts_json
		) VALUES (
			$1, $2, $3, $4, '{}'::jsonb, '{}'::jsonb, '{}'::jsonb
		)
	`, s.TenantID, s.UnitID, "Clínica "+label+" Ltda", "Clínica "+label)
	if err != nil {
		t.Fatalf("falha ao semear clinic_profiles (%s): %v", label, err)
	}

	_, err = provisionerPool.Exec(ctx, `
		INSERT INTO roles (
			tenant_id, id, code, name, is_system, data_scope, can_view_clinical_data
		) VALUES (
			$1, $2, 'ADMIN', 'Administrador', true, 'TENANT', true
		)
	`, s.TenantID, s.RoleID)
	if err != nil {
		t.Fatalf("falha ao semear roles (%s): %v", label, err)
	}

	_, err = provisionerPool.Exec(ctx, `
		INSERT INTO users (
			tenant_id, id, firebase_uid, role_id, default_unit_id,
			full_name, display_name, email, is_dentist, status
		) VALUES (
			$1, $2, $3, $4, $5,
			$6, $7, $8, true, 'ACTIVE'
		)
	`, s.TenantID, s.UserID, "fb_"+s.UserID.String(), s.RoleID, s.UnitID,
		"Admin "+label, "Admin "+label, fmt.Sprintf("admin-%s@clinica.local", s.Slug))
	if err != nil {
		t.Fatalf("falha ao semear users (%s): %v", label, err)
	}

	_, err = provisionerPool.Exec(ctx, `
		INSERT INTO audit_logs (
			tenant_id, id, unit_id, timestamp_utc, actor_user_id, actor_name,
			actor_role, module_code, action_type, entity_type, entity_id
		) VALUES (
			$1, $2, $3, now(), $4, $5,
			'ADMIN', 'MOD-CORE', 'TENANT_SEED', 'tenant', $1
		)
	`, s.TenantID, s.AuditID, s.UnitID, s.UserID, "Admin "+label)
	if err != nil {
		t.Fatalf("falha ao semear audit_logs (%s): %v", label, err)
	}

	return s
}

func assertPgErrorCode(t *testing.T, err error, wantCode, contextMsg string) *pgconn.PgError {
	t.Helper()
	if err == nil {
		t.Fatalf("%s: esperava erro PostgreSQL SQLSTATE %s, mas obteve nil", contextMsg, wantCode)
	}
	var pgErr *pgconn.PgError
	if !errors.As(err, &pgErr) {
		t.Fatalf("%s: esperava *pgconn.PgError (SQLSTATE %s), obteve %T: %v", contextMsg, wantCode, err, err)
	}
	if pgErr.Code != wantCode {
		t.Fatalf("%s: esperava SQLSTATE %s, obteve %s (%s)", contextMsg, wantCode, pgErr.Code, pgErr.Message)
	}
	return pgErr
}

func TestCoreSchemaRLSImmutabilityAndSequences(t *testing.T) {
	ctx := context.Background()
	superDSN, migratorDSN, appDSN := startPostgresContainer(t)
	provisionerDSN := replaceCredentials(t, superDSN, "odontobit_provisioner", "provisioner_dev_only")
	migrationsDir := filepath.Join(repoRoot(t), "services", "api", "migrations")

	superPool, superErr := pgxpool.New(ctx, superDSN)
	if superErr != nil {
		t.Fatalf("falha ao abrir superPool: %v", superErr)
	}
	defer superPool.Close()

	migratorPool, migErr := pgxpool.New(ctx, migratorDSN)
	if migErr != nil {
		t.Fatalf("falha ao abrir migratorPool: %v", migErr)
	}
	defer migratorPool.Close()

	t.Run("CA-01_migration_00002_reversivel_schema_rls_unlogged", func(t *testing.T) {
		sqlDB, openErr := sql.Open("pgx", migratorDSN)
		if openErr != nil {
			t.Fatalf("falha ao abrir sql.DB migrator: %v", openErr)
		}
		defer func() { _ = sqlDB.Close() }()

		if err := goose.SetDialect("postgres"); err != nil {
			t.Fatalf("falha ao configurar dialect goose: %v", err)
		}
		if err := goose.Up(sqlDB, migrationsDir); err != nil {
			t.Fatalf("1º goose up falhou: %v", err)
		}
		if err := goose.DownTo(sqlDB, migrationsDir, 1); err != nil {
			t.Fatalf("goose down até versão 1 falhou: %v", err)
		}

		// Após down para versão 1, nenhuma das 21 tabelas da 00002 pode restar no schema public.
		for _, tbl := range canonicalCoreTables {
			var exists bool
			if err := superPool.QueryRow(ctx, `
				SELECT EXISTS (
					SELECT 1 FROM information_schema.tables
					WHERE table_schema = 'public' AND table_name = $1
				)
			`, tbl).Scan(&exists); err != nil {
				t.Fatalf("falha ao verificar remoção da tabela %s após goose down: %v", tbl, err)
			}
			if exists {
				t.Fatalf("tabela %s permaneceu após goose down para versão 1", tbl)
			}
		}

		if err := goose.Up(sqlDB, migrationsDir); err != nil {
			t.Fatalf("2º goose up falhou: %v", err)
		}

		// 1. Todas as 21 tabelas canônicas de MOD-CORE devem existir.
		for _, tbl := range canonicalCoreTables {
			var exists bool
			if err := superPool.QueryRow(ctx, `
				SELECT EXISTS (
					SELECT 1 FROM information_schema.tables
					WHERE table_schema = 'public' AND table_name = $1
				)
			`, tbl).Scan(&exists); err != nil {
				t.Fatalf("falha ao verificar existência da tabela %s: %v", tbl, err)
			}
			if !exists {
				t.Fatalf("tabela canônica obrigatória %q não foi criada pela migration 00002", tbl)
			}
		}

		// 2. ENABLE + FORCE ROW LEVEL SECURITY em todas as tabelas de escopo de tenant.
		for _, tbl := range rlsEnforcedCoreTables {
			var rowSec, forceRowSec bool
			if err := superPool.QueryRow(ctx, `
				SELECT c.relrowsecurity, c.relforcerowsecurity
				FROM pg_class c
				JOIN pg_namespace n ON n.oid = c.relnamespace
				WHERE n.nspname = 'public' AND c.relname = $1
			`, tbl).Scan(&rowSec, &forceRowSec); err != nil {
				t.Fatalf("falha ao consultar RLS da tabela %s: %v", tbl, err)
			}
			if !rowSec || !forceRowSec {
				t.Fatalf("tabela %s exige ENABLE e FORCE ROW LEVEL SECURITY (obteve relrowsecurity=%v, relforcerowsecurity=%v)", tbl, rowSec, forceRowSec)
			}
		}

		// 3. version INT NOT NULL DEFAULT 1 em tenants, units, clinic_profiles, roles e users.
		for _, tbl := range []string{"tenants", "units", "clinic_profiles", "roles", "users"} {
			var dataType, isNullable, colDefault string
			if err := superPool.QueryRow(ctx, `
				SELECT data_type, is_nullable, COALESCE(column_default, '')
				FROM information_schema.columns
				WHERE table_schema = 'public' AND table_name = $1 AND column_name = 'version'
			`, tbl).Scan(&dataType, &isNullable, &colDefault); err != nil {
				t.Fatalf("coluna version ausente na tabela %s: %v", tbl, err)
			}
			if dataType != "integer" || isNullable != "NO" || colDefault != "1" {
				t.Fatalf("tabela %s coluna version inválida: type=%q nullable=%q default=%q (esperava integer/NO/1)", tbl, dataType, isNullable, colDefault)
			}
		}

		// 4. logo_size_bytes e logo_mono_size_bytes em clinic_profiles com BIGINT NOT NULL DEFAULT 0 e CHECK >= 0.
		for _, col := range []string{"logo_size_bytes", "logo_mono_size_bytes"} {
			var dataType, isNullable, colDefault string
			if err := superPool.QueryRow(ctx, `
				SELECT data_type, is_nullable, COALESCE(column_default, '')
				FROM information_schema.columns
				WHERE table_schema = 'public' AND table_name = 'clinic_profiles' AND column_name = $1
			`, col).Scan(&dataType, &isNullable, &colDefault); err != nil {
				t.Fatalf("coluna %s ausente em clinic_profiles: %v", col, err)
			}
			if dataType != "bigint" || isNullable != "NO" || colDefault != "0" {
				t.Fatalf("clinic_profiles.%s inválida: type=%q nullable=%q default=%q (esperava bigint/NO/0)", col, dataType, isNullable, colDefault)
			}
		}

		rows, qErr := superPool.Query(ctx, `
			SELECT pg_get_constraintdef(con.oid)
			FROM pg_constraint con
			JOIN pg_class rel ON rel.oid = con.conrelid
			JOIN pg_namespace nsp ON nsp.oid = rel.relnamespace
			WHERE nsp.nspname = 'public' AND rel.relname = 'clinic_profiles' AND con.contype = 'c'
		`)
		if qErr != nil {
			t.Fatalf("falha ao consultar CHECK constraints de clinic_profiles: %v", qErr)
		}
		var hasLogoCheck, hasLogoMonoCheck bool
		for rows.Next() {
			var def string
			if scanErr := rows.Scan(&def); scanErr != nil {
				rows.Close()
				t.Fatalf("falha ao ler constraint de clinic_profiles: %v", scanErr)
			}
			if strings.Contains(def, "logo_size_bytes") && strings.Contains(def, ">= 0") {
				hasLogoCheck = true
			}
			if strings.Contains(def, "logo_mono_size_bytes") && strings.Contains(def, ">= 0") {
				hasLogoMonoCheck = true
			}
		}
		rows.Close()
		if err := rows.Err(); err != nil {
			t.Fatalf("erro ao iterar constraints de clinic_profiles: %v", err)
		}
		if !hasLogoCheck || !hasLogoMonoCheck {
			t.Fatalf("clinic_profiles deve possuir CHECK (>= 0) para logo_size_bytes (%v) e logo_mono_size_bytes (%v)", hasLogoCheck, hasLogoMonoCheck)
		}

		// 5. rate_limit_buckets deve possuir relpersistence = 'u' (UNLOGGED).
		var persistence string
		if err := superPool.QueryRow(ctx, `
			SELECT c.relpersistence::text
			FROM pg_class c
			JOIN pg_namespace n ON n.oid = c.relnamespace
			WHERE n.nspname = 'public' AND c.relname = 'rate_limit_buckets'
		`).Scan(&persistence); err != nil {
			t.Fatalf("falha ao consultar relpersistence de rate_limit_buckets: %v", err)
		}
		if persistence != "u" {
			t.Fatalf("rate_limit_buckets deve ser UNLOGGED (relpersistence='u'), obteve %q", persistence)
		}

		// 6. document_verifications aplica RLS estrita para odontobit_app (sem USING(true)) e exposição pública via public_verify_document().
		appPool, err := db.NewAppPool(ctx, appDSN)
		if err != nil {
			t.Fatalf("falha ao criar appPool: %v", err)
		}
		defer appPool.Close()

		provisionerPool, err := db.NewProvisionerPool(ctx, provisionerDSN)
		if err != nil {
			t.Fatalf("falha ao criar provisionerPool: %v", err)
		}
		defer provisionerPool.Close()

		tenantDocA := seedTenantViaProvisioner(t, ctx, provisionerPool, "doc-a")
		tenantDocB := seedTenantViaProvisioner(t, ctx, provisionerPool, "doc-b")
		verCode := "VER-" + uuid.NewString()[:8]
		sha := "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"

		if err := db.WithTenantTx(ctx, appPool, tenantDocA.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
			_, execErr := tx.Exec(txCtx, `
				INSERT INTO document_verifications (
					verification_code, tenant_id, doc_category, clinic_name, issuer_name, issuer_license, issued_at, sha256_hash
				) VALUES ($1, $2, 'CLINICAL', 'Clínica A', 'Dra. Ana', 'CRO-SP 12345', now(), $3)
			`, verCode, tenantDocA.TenantID, sha)
			return execErr
		}); err != nil {
			t.Fatalf("INSERT próprio em document_verifications via WithTenantTx falhou: %v", err)
		}

		// SELECT direto em document_verifications SEM app.tenant_id deve ser fail-closed (0 linhas).
		var directHash string
		if directErr := appPool.QueryRow(ctx, `SELECT sha256_hash FROM document_verifications WHERE verification_code = $1`, verCode).Scan(&directHash); !errors.Is(directErr, pgx.ErrNoRows) {
			t.Fatalf("SELECT direto sem app.tenant_id em document_verifications deveria retornar ErrNoRows, obteve hash=%q err=%v", directHash, directErr)
		}

		// Verificação pública via função SECURITY DEFINER public_verify_document() deve retornar ISSUED inicialmente e REVOKED após evento.
		var gotHash, gotStatus string
		if err := appPool.QueryRow(ctx, `SELECT sha256_hash, current_status FROM public_verify_document($1)`, verCode).Scan(&gotHash, &gotStatus); err != nil {
			t.Fatalf("public_verify_document falhou: %v", err)
		}
		if gotHash != sha || gotStatus != "ISSUED" {
			t.Fatalf("public_verify_document=(%q,%q), esperava (%q,ISSUED)", gotHash, gotStatus, sha)
		}

		if err := db.WithTenantTx(ctx, appPool, tenantDocA.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
			_, execErr := tx.Exec(txCtx, `
				INSERT INTO document_verification_events (
					tenant_id, id, verification_code, event_type, reason
				) VALUES ($1, $2, $3, 'REVOKED', 'Recibo estornado')
			`, tenantDocA.TenantID, uuid.Must(uuid.NewV7()), verCode)
			return execErr
		}); err != nil {
			t.Fatalf("INSERT em document_verification_events falhou: %v", err)
		}
		if err := appPool.QueryRow(ctx, `SELECT current_status FROM public_verify_document($1)`, verCode).Scan(&gotStatus); err != nil {
			t.Fatalf("public_verify_document pós-revogação falhou: %v", err)
		}
		if gotStatus != "REVOKED" {
			t.Fatalf("public_verify_document pós-revogação status=%q, esperava REVOKED", gotStatus)
		}

		// 7. GRANT UPDATE restrito por coluna em tenants: odontobit_app NÃO pode alterar status ou plan_code (42501).
		privEscalationErr := db.WithTenantTx(ctx, appPool, tenantDocA.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
			_, execErr := tx.Exec(txCtx, `UPDATE tenants SET status = 'SUSPENDED' WHERE id = $1`, tenantDocA.TenantID)
			return execErr
		})
		assertPgErrorCode(t, privEscalationErr, "42501", "UPDATE tenants.status por odontobit_app")

		// 8. audit_logs deve ser tabela particionada (relkind='p').
		var auditRelKind string
		if err := superPool.QueryRow(ctx, `
			SELECT c.relkind::text
			FROM pg_class c
			JOIN pg_namespace n ON n.oid = c.relnamespace
			WHERE n.nspname = 'public' AND c.relname = 'audit_logs'
		`).Scan(&auditRelKind); err != nil {
			t.Fatalf("falha ao consultar relkind de audit_logs: %v", err)
		}
		if auditRelKind != "p" {
			t.Fatalf("audit_logs deve ser tabela particionada (relkind='p'), obteve %q", auditRelKind)
		}

		// INSERT cruzado em document_verifications com tenant_id de outro tenant deve ser rejeitado (42501).
		crossErr := db.WithTenantTx(ctx, appPool, tenantDocA.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
			_, execErr := tx.Exec(txCtx, `
				INSERT INTO document_verifications (
					verification_code, tenant_id, doc_category, clinic_name, issuer_name, issuer_license, issued_at, sha256_hash
				) VALUES ($1, $2, 'CLINICAL', 'Clínica B', 'Dr. Bob', 'CRO-SP 99999', now(), $3)
			`, "VER-CROSS-"+uuid.NewString()[:8], tenantDocB.TenantID, sha)
			return execErr
		})
		assertPgErrorCode(t, crossErr, "42501", "INSERT cruzado em document_verifications")
	})

	// Garante migrations aplicadas para os demais cenários (CA-02..CA-06).
	runGooseUp(t, migratorDSN)

	appPool, err := db.NewAppPool(ctx, appDSN)
	if err != nil {
		t.Fatalf("falha ao criar appPool: %v", err)
	}
	defer appPool.Close()

	provisionerPool, err := db.NewProvisionerPool(ctx, provisionerDSN)
	if err != nil {
		t.Fatalf("falha ao criar provisionerPool: %v", err)
	}
	defer provisionerPool.Close()

	tenantA := seedTenantViaProvisioner(t, ctx, provisionerPool, "tenant-a")
	tenantB := seedTenantViaProvisioner(t, ctx, provisionerPool, "tenant-b")

	// Semeia 1 sequência em tenant_sequences para Tenant A via odontobit_app (WithTenantTx) para testar CA-02.
	if err := db.WithTenantTx(ctx, appPool, tenantA.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
		_, execErr := tx.Exec(txCtx, `
			INSERT INTO tenant_sequences (tenant_id, sequence_key, current_value, updated_at)
			VALUES ($1, 'seed_probe', 1, now())
		`, tenantA.TenantID)
		return execErr
	}); err != nil {
		t.Fatalf("falha ao semear tenant_sequences para CA-02: %v", err)
	}

	t.Run("CA-02_odontobit_app_sem_tenant_id_fail_closed", func(t *testing.T) {
		cases := []struct {
			table    string
			gucState string
		}{
			{table: "tenants", gucState: "nao_definida"},
			{table: "tenants", gucState: "string_vazia"},
			{table: "units", gucState: "nao_definida"},
			{table: "units", gucState: "string_vazia"},
			{table: "clinic_profiles", gucState: "string_vazia"},
			{table: "users", gucState: "nao_definida"},
			{table: "users", gucState: "string_vazia"},
			{table: "audit_logs", gucState: "nao_definida"},
			{table: "tenant_sequences", gucState: "string_vazia"},
		}

		for _, tc := range cases {
			t.Run(tc.table+"_"+tc.gucState, func(t *testing.T) {
				tx, txErr := appPool.Begin(ctx)
				if txErr != nil {
					t.Fatalf("falha ao abrir tx: %v", txErr)
				}
				defer func() { _ = tx.Rollback(ctx) }()

				if tc.gucState == "string_vazia" {
					if _, err := tx.Exec(ctx, `SELECT set_config('app.tenant_id', '', true)`); err != nil {
						t.Fatalf("falha ao limpar app.tenant_id para string vazia: %v", err)
					}
				}

				var count int
				if err := tx.QueryRow(ctx, `SELECT count(*) FROM `+tc.table).Scan(&count); err != nil {
					t.Fatalf("SELECT em %s (%s) falhou inesperadamente (possível erro de cast UUID): %v", tc.table, tc.gucState, err)
				}
				if count != 0 {
					t.Fatalf("SELECT fail-closed em %s (%s) deveria retornar 0 linhas, retornou %d", tc.table, tc.gucState, count)
				}

				var insertErr error
				switch tc.table {
				case "tenants":
					_, insertErr = tx.Exec(ctx, `
						INSERT INTO tenants (
							id, slug, plan_code, plan_limits_json, status, entity_type,
							country_code, default_locale, currency_code, data_region, password_policy_json
						) VALUES ($1, $2, 'CONSULTORIO', '{}'::jsonb, 'ACTIVE', 'ORGANIZATION', 'BR', 'pt-BR', 'BRL', 'southamerica-east1', '{}'::jsonb)
					`, uuid.Must(uuid.NewV7()), "fail-closed-"+uuid.NewString()[:8])
				case "units":
					_, insertErr = tx.Exec(ctx, `
						INSERT INTO units (
							tenant_id, id, name, is_default, timezone,
							slot_minutes, default_appt_minutes, inactivity_timeout_min, operating_hours_json, status
						) VALUES ($1, $2, 'Unidade Bloqueada', false, 'America/Sao_Paulo', 30, 30, 30, '{}'::jsonb, 'ACTIVE')
					`, tenantA.TenantID, uuid.Must(uuid.NewV7()))
				case "clinic_profiles":
					_, insertErr = tx.Exec(ctx, `
						INSERT INTO clinic_profiles (
							tenant_id, unit_id, legal_name, trade_name,
							address_json, country_metadata_json, contacts_json
						) VALUES ($1, $2, 'Bloqueada', 'Bloqueada', '{}'::jsonb, '{}'::jsonb, '{}'::jsonb)
					`, tenantA.TenantID, uuid.Must(uuid.NewV7()))
				case "users":
					uid := uuid.Must(uuid.NewV7())
					_, insertErr = tx.Exec(ctx, `
						INSERT INTO users (
							tenant_id, id, firebase_uid, role_id, default_unit_id,
							full_name, display_name, email, is_dentist, status
						) VALUES ($1, $2, $3, $4, $5, 'Bloqueado', 'Bloqueado', $6, false, 'ACTIVE')
					`, tenantA.TenantID, uid, "fb_"+uid.String(), tenantA.RoleID, tenantA.UnitID, "bloq-"+uid.String()+"@local")
				case "audit_logs":
					_, insertErr = tx.Exec(ctx, `
						INSERT INTO audit_logs (
							tenant_id, id, unit_id, timestamp_utc, actor_user_id, actor_name,
							actor_role, module_code, action_type, entity_type, entity_id
						) VALUES ($1, $2, $3, now(), $4, 'Bloqueado', 'ADMIN', 'MOD-CORE', 'PROBE', 'tenant', $1)
					`, tenantA.TenantID, uuid.Must(uuid.NewV7()), tenantA.UnitID, tenantA.UserID)
				case "tenant_sequences":
					_, insertErr = tx.Exec(ctx, `
						INSERT INTO tenant_sequences (tenant_id, sequence_key, current_value, updated_at)
						VALUES ($1, 'blocked_seq', 1, now())
					`, tenantA.TenantID)
				}
				assertPgErrorCode(t, insertErr, "42501", fmt.Sprintf("INSERT fail-closed em %s (%s)", tc.table, tc.gucState))
			})
		}
	})

	t.Run("CA-03_isolamento_estrito_tenant_a_vs_tenant_b", func(t *testing.T) {
		err := db.WithTenantTx(ctx, appPool, tenantA.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
			// Verifica tenants
			var gotTenantIDs []uuid.UUID
			rows, qErr := tx.Query(txCtx, `SELECT id FROM tenants`)
			if qErr != nil {
				return fmt.Errorf("SELECT tenants: %w", qErr)
			}
			for rows.Next() {
				var id uuid.UUID
				if scanErr := rows.Scan(&id); scanErr != nil {
					rows.Close()
					return scanErr
				}
				gotTenantIDs = append(gotTenantIDs, id)
			}
			rows.Close()
			if err := rows.Err(); err != nil {
				return err
			}
			if !slices.Equal(gotTenantIDs, []uuid.UUID{tenantA.TenantID}) {
				t.Fatalf("tenants vazou registros de outro tenant: obteve %v, esperava [%s]", gotTenantIDs, tenantA.TenantID)
			}

			// Verifica demais tabelas de domínio
			for _, tbl := range []string{"units", "clinic_profiles", "roles", "users", "audit_logs"} {
				tblRows, tblErr := tx.Query(txCtx, `SELECT tenant_id FROM `+tbl)
				if tblErr != nil {
					return fmt.Errorf("SELECT %s: %w", tbl, tblErr)
				}
				count := 0
				for tblRows.Next() {
					var tid uuid.UUID
					if scanErr := tblRows.Scan(&tid); scanErr != nil {
						tblRows.Close()
						return scanErr
					}
					if tid != tenantA.TenantID {
						tblRows.Close()
						t.Fatalf("tabela %s retornou tenant_id=%s fora do Tenant A (%s)", tbl, tid, tenantA.TenantID)
					}
					count++
				}
				tblRows.Close()
				if err := tblRows.Err(); err != nil {
					return err
				}
				if count == 0 {
					t.Fatalf("tabela %s não retornou registros do Tenant A dentro de WithTenantTx", tbl)
				}
			}

			return nil
		})
		if err != nil {
			t.Fatalf("WithTenantTx Tenant A falhou: %v", err)
		}

		// Tentativa de INSERT em units com tenant_id do Tenant B deve ser bloqueada por RLS WITH CHECK.
		crossInsertErr := db.WithTenantTx(ctx, appPool, tenantA.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
			_, execErr := tx.Exec(txCtx, `
				INSERT INTO units (
					tenant_id, id, name, is_default, timezone,
					slot_minutes, default_appt_minutes, inactivity_timeout_min, operating_hours_json, status
				) VALUES ($1, $2, 'Unidade Invasora', false, 'America/Sao_Paulo', 30, 30, 30, '{}'::jsonb, 'ACTIVE')
			`, tenantB.TenantID, uuid.Must(uuid.NewV7()))
			return execErr
		})
		assertPgErrorCode(t, crossInsertErr, "42501", "INSERT cruzado Tenant A -> Tenant B em units")
	})

	t.Run("CA-04_tabelas_append_only_rejeitam_update_e_delete", func(t *testing.T) {
		// Semeia 1 registro em cada uma das 4 tabelas append-only.
		adminAuditID := uuid.Must(uuid.NewV7())
		_, err := provisionerPool.Exec(ctx, `
			INSERT INTO platform_admin_audit_logs (
				id, timestamp_utc, operator_email, target_tenant_id, action_type, payload_summary_json, reason, ip_address
			) VALUES ($1, now(), 'ops@odontobit.com', $2, 'APPEND_ONLY_PROBE', '{}'::jsonb, 'teste imutabilidade', '198.51.100.10')
		`, adminAuditID, tenantA.TenantID)
		if err != nil {
			t.Fatalf("falha ao semear platform_admin_audit_logs: %v", err)
		}

		legalID := uuid.Must(uuid.NewV7())
		sha := "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"
		_, err = provisionerPool.Exec(ctx, `
			INSERT INTO tenant_legal_acceptances (
				tenant_id, id, document_type, document_version, document_sha256,
				accepted_by_user_id, accepted_at, ip_address, user_agent
			) VALUES ($1, $2, 'TERMS_OF_USE', '2026-12', $3, $4, now(), '198.51.100.10', 'test-agent')
		`, tenantA.TenantID, legalID, sha, tenantA.UserID)
		if err != nil {
			t.Fatalf("falha ao semear tenant_legal_acceptances: %v", err)
		}

		docVerCode := "VER-IMMUT-" + uuid.NewString()[:8]
		if err := db.WithTenantTx(ctx, appPool, tenantA.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
			_, execErr := tx.Exec(txCtx, `
				INSERT INTO document_verifications (
					verification_code, tenant_id, doc_category, clinic_name, issuer_name, issuer_license, issued_at, sha256_hash
				) VALUES ($1, $2, 'RECEIPT', 'Clínica A', 'Admin A', 'CRO-SP 12345', now(), $3)
			`, docVerCode, tenantA.TenantID, sha)
			return execErr
		}); err != nil {
			t.Fatalf("falha ao semear document_verifications: %v", err)
		}

		type appendCase struct {
			table           string
			operation       string
			runtimeAsApp    bool
			stmt            string
			args            []any
			verifyExistStmt string
			verifyArgs      []any
		}

		cases := []appendCase{
			{
				table:           "audit_logs",
				operation:       "UPDATE",
				runtimeAsApp:    true,
				stmt:            `UPDATE audit_logs SET action_type = 'TAMPERED' WHERE tenant_id = $1 AND id = $2`,
				args:            []any{tenantA.TenantID, tenantA.AuditID},
				verifyExistStmt: `SELECT count(*) FROM audit_logs WHERE tenant_id = $1 AND id = $2 AND action_type = 'TENANT_SEED'`,
				verifyArgs:      []any{tenantA.TenantID, tenantA.AuditID},
			},
			{
				table:           "audit_logs",
				operation:       "DELETE",
				runtimeAsApp:    true,
				stmt:            `DELETE FROM audit_logs WHERE tenant_id = $1 AND id = $2`,
				args:            []any{tenantA.TenantID, tenantA.AuditID},
				verifyExistStmt: `SELECT count(*) FROM audit_logs WHERE tenant_id = $1 AND id = $2`,
				verifyArgs:      []any{tenantA.TenantID, tenantA.AuditID},
			},
			{
				table:           "platform_admin_audit_logs",
				operation:       "UPDATE",
				runtimeAsApp:    false,
				stmt:            `UPDATE platform_admin_audit_logs SET reason = 'tampered' WHERE id = $1`,
				args:            []any{adminAuditID},
				verifyExistStmt: `SELECT count(*) FROM platform_admin_audit_logs WHERE id = $1 AND reason = 'teste imutabilidade'`,
				verifyArgs:      []any{adminAuditID},
			},
			{
				table:           "platform_admin_audit_logs",
				operation:       "DELETE",
				runtimeAsApp:    false,
				stmt:            `DELETE FROM platform_admin_audit_logs WHERE id = $1`,
				args:            []any{adminAuditID},
				verifyExistStmt: `SELECT count(*) FROM platform_admin_audit_logs WHERE id = $1`,
				verifyArgs:      []any{adminAuditID},
			},
			{
				table:           "tenant_legal_acceptances",
				operation:       "UPDATE",
				runtimeAsApp:    true,
				stmt:            `UPDATE tenant_legal_acceptances SET document_version = 'tampered' WHERE tenant_id = $1 AND id = $2`,
				args:            []any{tenantA.TenantID, legalID},
				verifyExistStmt: `SELECT count(*) FROM tenant_legal_acceptances WHERE tenant_id = $1 AND id = $2 AND document_version = '2026-12'`,
				verifyArgs:      []any{tenantA.TenantID, legalID},
			},
			{
				table:           "tenant_legal_acceptances",
				operation:       "DELETE",
				runtimeAsApp:    true,
				stmt:            `DELETE FROM tenant_legal_acceptances WHERE tenant_id = $1 AND id = $2`,
				args:            []any{tenantA.TenantID, legalID},
				verifyExistStmt: `SELECT count(*) FROM tenant_legal_acceptances WHERE tenant_id = $1 AND id = $2`,
				verifyArgs:      []any{tenantA.TenantID, legalID},
			},
			{
				table:           "document_verifications",
				operation:       "UPDATE",
				runtimeAsApp:    true,
				stmt:            `UPDATE document_verifications SET clinic_name = 'Tampered' WHERE verification_code = $1`,
				args:            []any{docVerCode},
				verifyExistStmt: `SELECT count(*) FROM document_verifications WHERE verification_code = $1 AND clinic_name = 'Clínica A'`,
				verifyArgs:      []any{docVerCode},
			},
			{
				table:           "document_verifications",
				operation:       "DELETE",
				runtimeAsApp:    true,
				stmt:            `DELETE FROM document_verifications WHERE verification_code = $1`,
				args:            []any{docVerCode},
				verifyExistStmt: `SELECT count(*) FROM document_verifications WHERE verification_code = $1`,
				verifyArgs:      []any{docVerCode},
			},
		}

		for _, tc := range cases {
			t.Run(tc.table+"_"+tc.operation, func(t *testing.T) {
				// 1. Role de runtime deve ser rejeitada por REVOKE (SQLSTATE 42501 / permission denied).
				var runtimeErr error
				if tc.runtimeAsApp {
					runtimeErr = db.WithTenantTx(ctx, appPool, tenantA.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
						_, execErr := tx.Exec(txCtx, tc.stmt, tc.args...)
						return execErr
					})
				} else {
					_, runtimeErr = provisionerPool.Exec(ctx, tc.stmt, tc.args...)
				}
				pgRuntimeErr := assertPgErrorCode(t, runtimeErr, "42501", fmt.Sprintf("runtime %s em %s", tc.operation, tc.table))
				if !strings.Contains(strings.ToLower(pgRuntimeErr.Message), "permission denied") {
					t.Fatalf("esperava 'permission denied' por REVOKE em %s %s, obteve: %s", tc.operation, tc.table, pgRuntimeErr.Message)
				}

				// 2. Role dona odontobit_migrator deve ser rejeitada pelo trigger append-only (não 42501).
				_, ownerErr := migratorPool.Exec(ctx, tc.stmt, tc.args...)
				if ownerErr == nil {
					t.Fatalf("odontobit_migrator conseguiu executar %s em tabela append-only %s (trigger ausente!)", tc.operation, tc.table)
				}
				var pgOwnerErr *pgconn.PgError
				if !errors.As(ownerErr, &pgOwnerErr) {
					t.Fatalf("esperava *pgconn.PgError do trigger em %s %s, obteve %T: %v", tc.operation, tc.table, ownerErr, ownerErr)
				}
				if pgOwnerErr.Code == "42501" {
					t.Fatalf("esperava exceção do trigger append-only (ex.: P0001) para odontobit_migrator em %s %s, mas obteve 42501 (%s)", tc.operation, tc.table, pgOwnerErr.Message)
				}

				// 3. Registro original permanece intacto.
				var intact int
				if err := superPool.QueryRow(ctx, tc.verifyExistStmt, tc.verifyArgs...).Scan(&intact); err != nil {
					t.Fatalf("falha ao verificar integridade de %s: %v", tc.table, err)
				}
				if intact != 1 {
					t.Fatalf("registro original em %s foi alterado ou removido após %s (count=%d)", tc.table, tc.operation, intact)
				}
			})
		}
	})

	t.Run("CA-05_segregacao_privilegios_provisioner_vs_app", func(t *testing.T) {
		// Confirma que ambas as roles são NOSUPERUSER NOBYPASSRLS.
		for _, role := range []string{"odontobit_app", "odontobit_provisioner"} {
			var rolSuper, rolBypass bool
			if err := superPool.QueryRow(ctx, `SELECT rolsuper, rolbypassrls FROM pg_roles WHERE rolname = $1`, role).Scan(&rolSuper, &rolBypass); err != nil {
				t.Fatalf("falha ao consultar pg_roles para %s: %v", role, err)
			}
			if rolSuper || rolBypass {
				t.Fatalf("role %s não respeita NOSUPERUSER NOBYPASSRLS: super=%v bypass=%v", role, rolSuper, rolBypass)
			}
		}

		// Cria tabela patients_probe como odontobit_migrator simulando tabela clínica futura (valida ALTER DEFAULT PRIVILEGES).
		if _, err := migratorPool.Exec(ctx, `
			CREATE TABLE IF NOT EXISTS public.patients_probe (
				tenant_id UUID NOT NULL,
				id UUID NOT NULL,
				full_name TEXT NOT NULL,
				PRIMARY KEY (tenant_id, id)
			)
		`); err != nil {
			t.Fatalf("falha ao criar tabela patients_probe como odontobit_migrator: %v", err)
		}
		t.Cleanup(func() {
			_, _ = migratorPool.Exec(ctx, `DROP TABLE IF EXISTS public.patients_probe`)
		})

		cases := []struct {
			role  string
			table string
			pool  *pgxpool.Pool
		}{
			{role: "odontobit_provisioner", table: "tenant_sequences", pool: provisionerPool},
			{role: "odontobit_provisioner", table: "user_sessions", pool: provisionerPool},
			{role: "odontobit_provisioner", table: "clinic_rooms", pool: provisionerPool},
			{role: "odontobit_provisioner", table: "clinic_holidays", pool: provisionerPool},
			{role: "odontobit_provisioner", table: "api_idempotency_keys", pool: provisionerPool},
			{role: "odontobit_provisioner", table: "document_verifications", pool: provisionerPool},
			{role: "odontobit_provisioner", table: "rate_limit_buckets", pool: provisionerPool},
			{role: "odontobit_provisioner", table: "patients_probe", pool: provisionerPool},
			{role: "odontobit_app", table: "provisioning_requests", pool: appPool},
			{role: "odontobit_app", table: "internal_idempotency_keys", pool: appPool},
			{role: "odontobit_app", table: "platform_admin_audit_logs", pool: appPool},
		}

		for _, tc := range cases {
			t.Run(tc.role+"_sem_acesso_"+tc.table, func(t *testing.T) {
				var dummy int
				err := tc.pool.QueryRow(ctx, `SELECT 1 FROM `+tc.table+` LIMIT 1`).Scan(&dummy)
				pgErr := assertPgErrorCode(t, err, "42501", fmt.Sprintf("SELECT de %s em %s", tc.role, tc.table))
				if !strings.Contains(strings.ToLower(pgErr.Message), "permission denied") {
					t.Fatalf("esperava 'permission denied' para %s em %s, obteve: %s", tc.role, tc.table, pgErr.Message)
				}
			})
		}
	})

	t.Run("CA-06_next_tenant_sequence_concorrencia_e_isolamento", func(t *testing.T) {
		seqTenantA := seedTenantViaProvisioner(t, ctx, provisionerPool, "seq-a")
		seqTenantB := seedTenantViaProvisioner(t, ctx, provisionerPool, "seq-b")

		const workersA = 20
		resultsA := make([]int64, workersA)
		errsA := make([]error, workersA)
		var (
			resultB int64
			errB    error
		)

		startCh := make(chan struct{})
		var wg sync.WaitGroup

		for i := range workersA {
			wg.Add(1)
			go func(idx int) {
				defer wg.Done()
				<-startCh
				var val int64
				txErr := db.WithTenantTx(ctx, appPool, seqTenantA.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
					nextVal, seqErr := db.NextTenantSequence(txCtx, tx, seqTenantA.TenantID, "patient_record")
					if seqErr != nil {
						return seqErr
					}
					val = nextVal
					return nil
				})
				resultsA[idx] = val
				errsA[idx] = txErr
			}(i)
		}

		wg.Add(1)
		go func() {
			defer wg.Done()
			<-startCh
			errB = db.WithTenantTx(ctx, appPool, seqTenantB.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
				nextVal, seqErr := db.NextTenantSequence(txCtx, tx, seqTenantB.TenantID, "patient_record")
				if seqErr != nil {
					return seqErr
				}
				resultB = nextVal
				return nil
			})
		}()

		// Dispara todas as 21 goroutines simultaneamente para maximizar contenção real.
		close(startCh)

		done := make(chan struct{})
		go func() {
			wg.Wait()
			close(done)
		}()

		select {
		case <-done:
		case <-time.After(30 * time.Second):
			t.Fatal("timeout aguardando concorrência em NextTenantSequence")
		}

		for i, wErr := range errsA {
			if wErr != nil {
				t.Fatalf("goroutine %d do Tenant A falhou em NextTenantSequence: %v", i, wErr)
			}
		}
		if errB != nil {
			t.Fatalf("chamada do Tenant B falhou em NextTenantSequence: %v", errB)
		}

		slices.Sort(resultsA)
		for i := range workersA {
			want := int64(i + 1)
			if resultsA[i] != want {
				t.Fatalf("Tenant A sequência divergente na posição %d: obteve %d, esperava %d (completo: %v)", i, resultsA[i], want, resultsA)
			}
		}
		if resultB != 1 {
			t.Fatalf("Tenant B deveria retornar 1 de forma isolada, obteve %d", resultB)
		}
	})
}
