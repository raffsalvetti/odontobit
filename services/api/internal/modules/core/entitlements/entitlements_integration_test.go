package entitlements_test

import (
	"bytes"
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"fmt"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"net/url"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"slices"
	"strings"
	"sync"
	"testing"
	"time"

	"github.com/danielgtaylor/huma/v2"
	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	_ "github.com/jackc/pgx/v5/stdlib"
	"github.com/pressly/goose/v3"
	"github.com/testcontainers/testcontainers-go"
	tcpostgres "github.com/testcontainers/testcontainers-go/modules/postgres"
	"github.com/testcontainers/testcontainers-go/wait"

	coreauth "github.com/raffsalvetti/odontobit/services/api/internal/modules/core/auth"
	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/entitlements"
	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/provisioning"
	"github.com/raffsalvetti/odontobit/services/api/internal/modules/loc/br"
	platformauth "github.com/raffsalvetti/odontobit/services/api/internal/platform/auth"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/config"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/db"
	platformhttp "github.com/raffsalvetti/odontobit/services/api/internal/platform/http"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/idp"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/logging"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/ratelimit"
)

const (
	entTestTermsVersion = "v1.0"
	entTestTermsSHA256  = config.DefaultLegalTermsSHA256
	entTestDPAVersion   = "v1.0"
	entTestDPASHA256    = config.DefaultLegalDPASHA256

	entTestOIDCAudience = "https://api.odontobit.com"
	entTestOpsEmail     = "ops@odontobit.com.br"
	entTestDeniedEmail  = "intruso@externo.iam.gserviceaccount.com"
	entTestValidToken   = "oidc-token-ops-valid"
	entTestDeniedToken  = "oidc-token-sa-denied"
)

type fakeEntIDP struct {
	mu     sync.Mutex
	tokens map[string]idp.VerifiedIDToken
}

var (
	_ idp.AuthClient  = (*fakeEntIDP)(nil)
	_ idp.AdminClient = (*fakeEntIDP)(nil)
)

func newFakeEntIDP() *fakeEntIDP {
	return &fakeEntIDP{
		tokens: make(map[string]idp.VerifiedIDToken),
	}
}

func (f *fakeEntIDP) registerToken(rawToken string, verified idp.VerifiedIDToken) {
	f.mu.Lock()
	defer f.mu.Unlock()
	f.tokens[rawToken] = verified
}

func (f *fakeEntIDP) VerifyIDToken(_ context.Context, rawIDToken string) (idp.VerifiedIDToken, error) {
	f.mu.Lock()
	defer f.mu.Unlock()
	verified, ok := f.tokens[strings.TrimSpace(rawIDToken)]
	if !ok {
		return idp.VerifiedIDToken{}, idp.ErrInvalidIDToken
	}
	return verified, nil
}

func (f *fakeEntIDP) UpdatePassword(_ context.Context, _, _ string) error { return nil }

func (f *fakeEntIDP) RevokeRefreshTokens(_ context.Context, _ string) error { return nil }

func (f *fakeEntIDP) EnsureUser(_ context.Context, input idp.EnsureUserInput) (idp.UserRecord, error) {
	uid := strings.TrimSpace(input.FirebaseUID)
	if uid == "" {
		uid = "fb_" + uuid.Must(uuid.NewV7()).String()
	}
	return idp.UserRecord{UID: uid, Email: input.Email, EmailVerified: true}, nil
}

func (f *fakeEntIDP) SetCustomClaims(_ context.Context, _ string, _ idp.CustomClaims) error {
	return nil
}

func (f *fakeEntIDP) GeneratePasswordResetLink(_ context.Context, email string) (string, error) {
	return "https://auth.odontobit.local/reset?email=" + url.QueryEscape(email), nil
}

type entTestHarness struct {
	t               *testing.T
	appPool         *pgxpool.Pool
	provisionerPool *pgxpool.Pool
	idp             *fakeEntIDP
	locRegistry     *localization.Registry
	legalCfg        platformauth.LegalDocumentsConfig
}

type entSeedTenantOpts struct {
	PlanCode               string
	Status                 string
	PlanLimitsJSON         string
	StorageUsedBytes       int64
	PasswordExpirationDays *int
	Modules                map[string]entModuleSeed
	AcceptLegalDocs        bool
}

type entModuleSeed struct {
	Contracted  bool
	Operational bool
}

type entSeededTenant struct {
	TenantID        uuid.UUID
	DefaultUnitID   uuid.UUID
	AdminRoleID     uuid.UUID
	FinanceRoleID   uuid.UUID
	ReceptionRoleID uuid.UUID
}

type entSeedUserOpts struct {
	TenantID          uuid.UUID
	UnitID            uuid.UUID
	RoleID            uuid.UUID
	Email             string
	FullName          string
	Status            string
	IsDentist         bool
	PasswordChangedAt *time.Time
}

type entSeededUser struct {
	UserID      uuid.UUID
	TenantID    uuid.UUID
	UnitID      uuid.UUID
	RoleID      uuid.UUID
	FirebaseUID string
	Token       string
	SessionID   uuid.UUID
}

func entRepoRoot(t *testing.T) string {
	t.Helper()
	_, filename, _, ok := runtime.Caller(0)
	if !ok {
		t.Fatal("falha ao resolver caminho do arquivo de teste")
	}
	return filepath.Clean(filepath.Join(filepath.Dir(filename), "..", "..", "..", "..", "..", ".."))
}

func startMigratedPostgresForEntitlements(t *testing.T) (appDSN, provisionerDSN string) {
	t.Helper()
	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Minute)
	defer cancel()

	root := entRepoRoot(t)
	initScript := filepath.Join(root, "docker", "postgres", "initdb", "01-init-roles-and-extensions.sql")

	pgContainer, err := tcpostgres.Run(
		ctx,
		"postgres:16-alpine",
		tcpostgres.WithDatabase("odontobit_ent_test"),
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

	rawDSN, err := pgContainer.ConnectionString(ctx, "sslmode=disable")
	if err != nil {
		t.Fatalf("falha ao obter connection string do container: %v", err)
	}

	replaceCreds := func(user, pass string) string {
		u, parseErr := url.Parse(rawDSN)
		if parseErr != nil {
			t.Fatalf("DSN inválido %q: %v", rawDSN, parseErr)
		}
		u.User = url.UserPassword(user, pass)
		return u.String()
	}

	migratorDSN := replaceCreds("odontobit_migrator", "migrator_dev_only")
	sqlDB, err := sql.Open("pgx", migratorDSN)
	if err != nil {
		t.Fatalf("falha ao abrir conexão odontobit_migrator: %v", err)
	}
	defer func() { _ = sqlDB.Close() }()

	if err := goose.SetDialect("postgres"); err != nil {
		t.Fatalf("falha ao configurar dialect goose: %v", err)
	}
	migrationsDir := filepath.Join(root, "services", "api", "migrations")
	if err := goose.Up(sqlDB, migrationsDir); err != nil {
		t.Fatalf("falha ao executar goose up: %v", err)
	}

	return replaceCreds("odontobit_app", "app_dev_only"),
		replaceCreds("odontobit_provisioner", "provisioner_dev_only")
}

func newEntTestHarness(t *testing.T) *entTestHarness {
	t.Helper()
	ctx := context.Background()
	appDSN, provDSN := startMigratedPostgresForEntitlements(t)

	appPool, err := db.NewAppPool(ctx, appDSN)
	if err != nil {
		t.Fatalf("falha ao abrir appPool: %v", err)
	}
	t.Cleanup(appPool.Close)

	provPool, err := db.NewProvisionerPool(ctx, provDSN)
	if err != nil {
		t.Fatalf("falha ao abrir provisionerPool: %v", err)
	}
	t.Cleanup(provPool.Close)

	reg := localization.NewRegistry()
	reg.Register(br.NewPack())

	return &entTestHarness{
		t:               t,
		appPool:         appPool,
		provisionerPool: provPool,
		idp:             newFakeEntIDP(),
		locRegistry:     reg,
		legalCfg: platformauth.LegalDocumentsConfig{
			TermsVersion: entTestTermsVersion,
			TermsSHA256:  entTestTermsSHA256,
			DPAVersion:   entTestDPAVersion,
			DPASHA256:    entTestDPASHA256,
		},
	}
}

func (h *entTestHarness) buildServer(mountTestRoutes bool) *platformhttp.Server {
	h.t.Helper()

	var logBuf bytes.Buffer
	logger := logging.NewLogger(&logBuf, slog.LevelInfo)

	authSvc := coreauth.NewService(coreauth.ServiceDeps{
		AppPool:              h.appPool,
		ProvisionerPool:      h.provisionerPool,
		IDPClient:            h.idp,
		LocalizationRegistry: h.locRegistry,
		LegalDocuments:       h.legalCfg,
		SessionTTL:           24 * time.Hour,
		Logger:               logger,
	})
	accessStore := coreauth.NewPostgresAccessContextStore(h.appPool, nil)
	entSvc := entitlements.NewService(entitlements.ServiceDeps{
		AppPool:              h.appPool,
		ProvisionerPool:      h.provisionerPool,
		LocalizationRegistry: h.locRegistry,
		Logger:               logger,
	})
	provSvc := provisioning.NewService(provisioning.ServiceDeps{
		ProvisionerPool:      h.provisionerPool,
		LocalizationRegistry: h.locRegistry,
		IDPClient:            h.idp,
		Logger:               logger,
	})

	oidcVerifier := platformhttp.NewOIDCTokenVerifier(
		entTestOIDCAudience,
		[]string{entTestOpsEmail},
		func(_ context.Context, rawToken, audience string) (platformhttp.OIDCClaims, error) {
			switch rawToken {
			case entTestValidToken:
				return platformhttp.OIDCClaims{
					Email:         entTestOpsEmail,
					EmailVerified: true,
					Subject:       "sa-ops",
					Audience:      audience,
				}, nil
			case entTestDeniedToken:
				return platformhttp.OIDCClaims{
					Email:         entTestDeniedEmail,
					EmailVerified: true,
					Subject:       "sa-denied",
					Audience:      audience,
				}, nil
			default:
				return platformhttp.OIDCClaims{}, errors.New("token oidc inválido")
			}
		},
	)

	srv := platformhttp.NewServer(platformhttp.ServerOptions{
		AppEnv:                   config.EnvLocal,
		Logger:                   logger,
		Pinger:                   h.appPool,
		LocalizationRegistry:     h.locRegistry,
		RateLimiter:              ratelimit.NewMemoryLimiter(nil),
		IDPVerifier:              h.idp,
		AccessContextStore:       accessStore,
		AuthService:              authSvc,
		LegalService:             authSvc,
		InternalAuthAudit:        authSvc,
		ModulesService:           entSvc,
		AdminEntitlementsService: entSvc,
		InternalTokenVerifier:    oidcVerifier,
		LegalDocuments:           h.legalCfg,
		AuthSessionsRateLimit:    platformhttp.RateLimitConfig{Limit: 1000, Window: time.Minute},
		AuthPasswordRateLimit:    platformhttp.RateLimitConfig{Limit: 1000, Window: time.Minute},
	})

	provisioning.RegisterInternalRoutes(
		srv.API,
		platformhttp.InternalAuthMiddleware(srv.API, oidcVerifier, logger),
		provSvc,
	)

	// Rotas sintéticas /api/v1/_test/* registradas EXCLUSIVAMENTE neste arquivo *_test.go
	// (nunca montadas em cmd/api nem exportadas em docs/api/openapi.yaml).
	if mountTestRoutes {
		authMW := platformhttp.AuthMiddleware(srv.API, h.idp, logger)
		accessMW := platformhttp.AccessContextMiddleware(srv.API, platformhttp.AccessContextMiddlewareConfig{
			Store:          accessStore,
			ThrottleWindow: 180 * time.Second,
			LegalConfig:    h.legalCfg,
			AppEnv:         config.EnvLocal,
			Logger:         logger,
		})

		type testOKOutput struct {
			Body struct {
				OK bool `json:"ok"`
			}
		}
		okHandler := func(_ context.Context, _ *struct{}) (*testOKOutput, error) {
			out := &testOKOutput{}
			out.Body.OK = true
			return out, nil
		}

		huma.Register(srv.API, huma.Operation{
			OperationID: "test-fin-only",
			Method:      http.MethodGet,
			Path:        "/api/v1/_test/fin-only",
			Hidden:      true,
			Middlewares: huma.Middlewares{
				authMW,
				accessMW,
				platformhttp.RequireModule(srv.API, entitlements.ModuleFin, logger),
			},
		}, okHandler)

		huma.Register(srv.API, huma.Operation{
			OperationID: "test-fin-loc-br",
			Method:      http.MethodGet,
			Path:        "/api/v1/_test/fin-loc-br",
			Hidden:      true,
			Middlewares: huma.Middlewares{
				authMW,
				accessMW,
				platformhttp.RequireModules(srv.API, logger, entitlements.ModuleFin, "MOD-LOC-BR"),
			},
		}, okHandler)

		huma.Register(srv.API, huma.Operation{
			OperationID: "test-rbac-protected",
			Method:      http.MethodPost,
			Path:        "/api/v1/_test/rbac-protected",
			Hidden:      true,
			Middlewares: huma.Middlewares{
				authMW,
				accessMW,
				platformhttp.RequireModule(srv.API, entitlements.ModuleCore, logger),
				platformhttp.RbacGuard(srv.API, "core:roles:edit", logger),
			},
		}, okHandler)

		huma.Register(srv.API, huma.Operation{
			OperationID: "test-operational-write",
			Method:      http.MethodPost,
			Path:        "/api/v1/_test/operational-write",
			Hidden:      true,
			Middlewares: huma.Middlewares{
				authMW,
				accessMW,
				platformhttp.RequireModule(srv.API, entitlements.ModuleCore, logger),
			},
		}, okHandler)

		huma.Register(srv.API, huma.Operation{
			OperationID: "test-readonly-export",
			Method:      http.MethodPost,
			Path:        "/api/v1/_test/readonly-export",
			Hidden:      true,
			Metadata: map[string]any{
				platformhttp.MetadataAllowInReadOnly: true,
			},
			Middlewares: huma.Middlewares{
				authMW,
				accessMW,
				platformhttp.RequireModule(srv.API, entitlements.ModuleCore, logger),
			},
		}, okHandler)
	}

	return srv
}

func (h *entTestHarness) seedTenant(opts entSeedTenantOpts) entSeededTenant {
	h.t.Helper()
	ctx := context.Background()

	planCode := opts.PlanCode
	if planCode == "" {
		planCode = "ESSENCIAL"
	}
	status := opts.Status
	if status == "" {
		status = platformauth.TenantStatusActive
	}
	planLimitsJSON := opts.PlanLimitsJSON
	if planLimitsJSON == "" {
		planLimitsJSON = `{"max_active_dentists":3,"max_active_users":10,"max_units":1,"max_storage_bytes":53687091200}`
	}
	modules := opts.Modules
	if modules == nil {
		modules = map[string]entModuleSeed{
			entitlements.ModuleCore: {Contracted: true, Operational: true},
			entitlements.ModulePac:  {Contracted: true, Operational: true},
			entitlements.ModuleAge:  {Contracted: true, Operational: true},
			"MOD-LOC-BR":            {Contracted: true, Operational: true},
		}
	}

	tenantID := uuid.Must(uuid.NewV7())
	unitID := uuid.Must(uuid.NewV7())
	adminRoleID := uuid.Must(uuid.NewV7())
	financeRoleID := uuid.Must(uuid.NewV7())
	receptionRoleID := uuid.Must(uuid.NewV7())

	tx, err := h.provisionerPool.BeginTx(ctx, pgx.TxOptions{})
	if err != nil {
		h.t.Fatalf("falha ao iniciar tx de seed: %v", err)
	}
	defer func() { _ = tx.Rollback(ctx) }()

	slug := "ent-" + tenantID.String()[len(tenantID.String())-12:]
	if _, err := tx.Exec(ctx, `
		INSERT INTO tenants (
			id, slug, plan_code, plan_limits_json, storage_used_bytes, status,
			entity_type, country_code, default_locale, currency_code, data_region,
			password_policy_json, password_expiration_days
		) VALUES (
			$1, $2, $3, $4::jsonb, $5, $6,
			'ORGANIZATION', 'BR', 'pt-BR', 'BRL', 'southamerica-east1',
			'{}'::jsonb, $7
		)
	`, tenantID, slug, planCode, planLimitsJSON, opts.StorageUsedBytes, status, opts.PasswordExpirationDays); err != nil {
		h.t.Fatalf("falha ao inserir tenant de seed: %v", err)
	}

	if _, err := tx.Exec(ctx, `
		INSERT INTO units (tenant_id, id, name, is_default, timezone, status)
		VALUES ($1, $2, 'Unidade Sede', true, 'America/Sao_Paulo', 'ACTIVE')
	`, tenantID, unitID); err != nil {
		h.t.Fatalf("falha ao inserir unit de seed: %v", err)
	}

	if _, err := tx.Exec(ctx, `
		INSERT INTO clinic_profiles (tenant_id, unit_id, legal_name, trade_name)
		VALUES ($1, $2, 'Clínica Teste Ltda', 'Clínica Teste')
	`, tenantID, unitID); err != nil {
		h.t.Fatalf("falha ao inserir clinic_profile de seed: %v", err)
	}

	for code, seed := range modules {
		if _, err := tx.Exec(ctx, `
			INSERT INTO tenant_entitlements (tenant_id, module_code, contracted_enabled, operational_enabled)
			VALUES ($1, $2, $3, $4)
		`, tenantID, code, seed.Contracted, seed.Operational); err != nil {
			h.t.Fatalf("falha ao inserir tenant_entitlement %s: %v", code, err)
		}
	}

	// Roles padrão: ADMIN, FINANCEIRO e RECEPCAO.
	if _, err := tx.Exec(ctx, `
		INSERT INTO roles (tenant_id, id, code, name, is_system, data_scope, can_view_clinical_data) VALUES
		($1, $2, 'ADMIN', 'Administrador', true, 'TENANT', true),
		($1, $3, 'FINANCEIRO', 'Financeiro', false, 'TENANT', false),
		($1, $4, 'RECEPCAO', 'Recepção', true, 'UNIT', false)
	`, tenantID, adminRoleID, financeRoleID, receptionRoleID); err != nil {
		h.t.Fatalf("falha ao inserir roles de seed: %v", err)
	}

	if _, err := tx.Exec(ctx, `
		INSERT INTO role_permissions (tenant_id, role_id, module_code, resource, action) VALUES
		($1, $2, 'MOD-CORE', 'clinic', 'view'),
		($1, $2, 'MOD-CORE', 'clinic', 'configure'),
		($1, $2, 'MOD-CORE', 'roles', 'edit'),
		($1, $3, 'MOD-CORE', 'clinic', 'view'),
		($1, $3, 'MOD-FIN', 'entries', 'view'),
		($1, $4, 'MOD-CORE', 'clinic', 'view')
	`, tenantID, adminRoleID, financeRoleID, receptionRoleID); err != nil {
		h.t.Fatalf("falha ao inserir role_permissions de seed: %v", err)
	}

	if err := tx.Commit(ctx); err != nil {
		h.t.Fatalf("falha ao comitar seed de tenant: %v", err)
	}

	return entSeededTenant{
		TenantID:        tenantID,
		DefaultUnitID:   unitID,
		AdminRoleID:     adminRoleID,
		FinanceRoleID:   financeRoleID,
		ReceptionRoleID: receptionRoleID,
	}
}

func (h *entTestHarness) seedUserWithSession(opts entSeedUserOpts, acceptLegalDocs, revokedSession bool) entSeededUser {
	h.t.Helper()
	ctx := context.Background()

	userID := uuid.Must(uuid.NewV7())
	firebaseUID := "fb_" + userID.String()
	email := opts.Email
	if email == "" {
		email = fmt.Sprintf("user-%s@clinica.local", userID.String()[len(userID.String())-8:])
	}
	fullName := opts.FullName
	if fullName == "" {
		fullName = "Usuário Teste"
	}
	status := opts.Status
	if status == "" {
		status = platformauth.UserStatusActive
	}
	now := time.Now().UTC()
	pwdChanged := opts.PasswordChangedAt
	if pwdChanged == nil {
		pwdChanged = &now
	}

	tx, err := h.provisionerPool.BeginTx(ctx, pgx.TxOptions{})
	if err != nil {
		h.t.Fatalf("falha ao abrir tx seed user: %v", err)
	}
	defer func() { _ = tx.Rollback(ctx) }()

	if _, err := tx.Exec(ctx, `
		INSERT INTO users (
			tenant_id, id, firebase_uid, role_id, default_unit_id,
			full_name, display_name, email, is_dentist, status, activated_at, password_changed_at
		) VALUES ($1, $2, $3, $4, $5, $6, $6, $7, $8, $9, $10, $11)
	`, opts.TenantID, userID, firebaseUID, opts.RoleID, opts.UnitID, fullName, email, opts.IsDentist, status, now, pwdChanged); err != nil {
		h.t.Fatalf("falha ao inserir user de seed: %v", err)
	}

	if _, err := tx.Exec(ctx, `
		INSERT INTO user_units (tenant_id, user_id, unit_id) VALUES ($1, $2, $3)
	`, opts.TenantID, userID, opts.UnitID); err != nil {
		h.t.Fatalf("falha ao inserir user_units de seed: %v", err)
	}

	if acceptLegalDocs {
		for _, doc := range h.legalCfg.CurrentDocuments() {
			if _, err := tx.Exec(ctx, `
				INSERT INTO tenant_legal_acceptances (
					tenant_id, id, document_type, document_version, document_sha256, accepted_by_user_id
				) VALUES ($1, $2, $3, $4, $5, $6)
			`, opts.TenantID, uuid.Must(uuid.NewV7()), doc.DocumentType, doc.DocumentVersion, doc.DocumentSHA256, userID); err != nil {
				h.t.Fatalf("falha ao inserir aceite legal de seed: %v", err)
			}
		}
	}

	if err := tx.Commit(ctx); err != nil {
		h.t.Fatalf("falha ao comitar seed user: %v", err)
	}

	sessionID := uuid.Must(uuid.NewV7())
	var revokedAt *time.Time
	if revokedSession {
		r := now.Add(-time.Minute)
		revokedAt = &r
	}
	if err := db.WithTenantTx(ctx, h.appPool, opts.TenantID, func(txCtx context.Context, appTx pgx.Tx) error {
		_, insErr := appTx.Exec(txCtx, `
			INSERT INTO user_sessions (tenant_id, id, user_id, unit_id, created_at, last_seen_at, expires_at, revoked_at)
			VALUES ($1, $2, $3, $4, $5, $5, $6, $7)
		`, opts.TenantID, sessionID, userID, opts.UnitID, now, now.Add(12*time.Hour), revokedAt)
		return insErr
	}); err != nil {
		h.t.Fatalf("falha ao criar user_sessions de seed: %v", err)
	}

	token := "tok_" + userID.String()
	h.idp.registerToken(token, idp.VerifiedIDToken{
		FirebaseUID:   firebaseUID,
		Email:         email,
		EmailVerified: true,
		TenantID:      opts.TenantID.String(),
		UserID:        userID.String(),
		AuthTime:      now,
	})

	return entSeededUser{
		UserID:      userID,
		TenantID:    opts.TenantID,
		UnitID:      opts.UnitID,
		RoleID:      opts.RoleID,
		FirebaseUID: firebaseUID,
		Token:       token,
		SessionID:   sessionID,
	}
}

func doEntRequest(
	srv *platformhttp.Server,
	method, path, bearerToken, sessionID, body string,
	extraHeaders map[string]string,
) *httptest.ResponseRecorder {
	var reader *strings.Reader
	if body != "" {
		reader = strings.NewReader(body)
	} else {
		reader = strings.NewReader("")
	}
	req := httptest.NewRequestWithContext(context.Background(), method, path, reader)
	if body != "" {
		req.Header.Set("Content-Type", "application/json")
	}
	if bearerToken != "" {
		req.Header.Set("Authorization", "Bearer "+bearerToken)
	}
	if sessionID != "" {
		req.Header.Set("X-Session-Id", sessionID)
	}
	for k, v := range extraHeaders {
		req.Header.Set(k, v)
	}
	rec := httptest.NewRecorder()
	srv.Router.ServeHTTP(rec, req)
	return rec
}

type entProblemResponse struct {
	Status              int      `json:"status"`
	Code                string   `json:"code"`
	Detail              string   `json:"detail"`
	Module              string   `json:"module"`
	MissingDependencies []string `json:"missing_dependencies"`
	ActiveDependents    []string `json:"active_dependents"`
	LimitKey            string   `json:"limit_key"`
	CurrentUsage        *int64   `json:"current_usage"`
	MaxAllowed          *int64   `json:"max_allowed"`
	RequestID           string   `json:"request_id"`
}

func assertEntProblem(t *testing.T, rec *httptest.ResponseRecorder, wantStatus int, wantCode string) entProblemResponse {
	t.Helper()
	if rec.Code != wantStatus {
		t.Fatalf("esperava HTTP %d, obteve %d (body: %s)", wantStatus, rec.Code, rec.Body.String())
	}
	ct := rec.Header().Get("Content-Type")
	if !strings.HasPrefix(ct, "application/problem+json") {
		t.Fatalf("esperava Content-Type application/problem+json, obteve %q (body: %s)", ct, rec.Body.String())
	}
	var prob entProblemResponse
	if err := json.Unmarshal(rec.Body.Bytes(), &prob); err != nil {
		t.Fatalf("JSON RFC 9457 inválido: %v (body: %s)", err, rec.Body.String())
	}
	if prob.Status != wantStatus {
		t.Fatalf("RFC 9457 status=%d, esperava %d", prob.Status, wantStatus)
	}
	if prob.Code != wantCode {
		t.Fatalf("RFC 9457 code=%q, esperava %q (body: %s)", prob.Code, wantCode, rec.Body.String())
	}
	return prob
}

func TestEntitlementsIntegration(t *testing.T) {
	h := newEntTestHarness(t)

	// =========================================================================
	// CA-06 — Desativar MOD-FIN preserva role_permissions no PostgreSQL e suspende permissões no AccessContext
	// =========================================================================
	t.Run("CA-06_desativar_mod_fin_preserva_role_permissions_e_suspende_no_AccessContext", func(t *testing.T) {
		ten := h.seedTenant(entSeedTenantOpts{
			Modules: map[string]entModuleSeed{
				entitlements.ModuleCore: {Contracted: true, Operational: true},
				entitlements.ModulePac:  {Contracted: true, Operational: true},
				entitlements.ModuleAge:  {Contracted: true, Operational: true},
				entitlements.ModuleFin:  {Contracted: true, Operational: true},
			},
		})
		usr := h.seedUserWithSession(entSeedUserOpts{
			TenantID: ten.TenantID,
			UnitID:   ten.DefaultUnitID,
			RoleID:   ten.FinanceRoleID,
		}, true, false)

		// Desativa comercialmente MOD-FIN em tenant_entitlements (contracted_enabled = false).
		if _, err := h.provisionerPool.Exec(context.Background(), `
			UPDATE tenant_entitlements
			SET contracted_enabled = false, updated_at = now()
			WHERE tenant_id = $1 AND module_code = 'MOD-FIN'
		`, ten.TenantID); err != nil {
			t.Fatalf("falha ao desativar MOD-FIN: %v", err)
		}

		// 1. Todas as linhas de role_permissions do perfil FINANCEIRO permanecem intactas no PostgreSQL.
		var permCount int
		if err := h.provisionerPool.QueryRow(context.Background(), `
			SELECT COUNT(*)
			FROM role_permissions
			WHERE tenant_id = $1 AND role_id = $2
		`, ten.TenantID, ten.FinanceRoleID).Scan(&permCount); err != nil {
			t.Fatalf("falha ao consultar role_permissions: %v", err)
		}
		if permCount != 2 {
			t.Fatalf("role_permissions do perfil FINANCEIRO deveriam permanecer intactas (2 linhas), obteve %d", permCount)
		}

		// 2. AccessContext deve conter core:clinic:view e omitir financial:entries:view.
		store := coreauth.NewPostgresAccessContextStore(h.appPool, nil)
		access, err := store.LoadAccessContext(context.Background(), platformauth.LoadAccessContextInput{
			Claims: platformauth.Claims{
				FirebaseUID:   usr.FirebaseUID,
				TenantID:      ten.TenantID,
				UserID:        usr.UserID,
				EmailVerified: true,
			},
			SessionID:   &usr.SessionID,
			LegalConfig: h.legalCfg,
		})
		if err != nil {
			t.Fatalf("LoadAccessContext falhou: %v", err)
		}
		if !access.HasPermission("core:clinic:view") {
			t.Fatalf("esperava core:clinic:view presente no AccessContext, obteve permissions=%v", access.Permissions)
		}
		if access.HasPermission("financial:entries:view") {
			t.Fatalf("esperava financial:entries:view suspensa no AccessContext enquanto MOD-FIN está desativado, mas estava presente: %v", access.Permissions)
		}
	})

	// =========================================================================
	// CA-07 — Reativar MOD-FIN restaura imediatamente permissões RBAC previamente preservadas
	// =========================================================================
	t.Run("CA-07_reativar_mod_fin_restaura_permissoes_rbac_preservadas", func(t *testing.T) {
		ten := h.seedTenant(entSeedTenantOpts{
			Modules: map[string]entModuleSeed{
				entitlements.ModuleCore: {Contracted: true, Operational: true},
				entitlements.ModulePac:  {Contracted: true, Operational: true},
				entitlements.ModuleAge:  {Contracted: true, Operational: true},
				entitlements.ModuleFin:  {Contracted: false, Operational: true},
			},
		})
		usr := h.seedUserWithSession(entSeedUserOpts{
			TenantID: ten.TenantID,
			UnitID:   ten.DefaultUnitID,
			RoleID:   ten.FinanceRoleID,
		}, true, false)

		store := coreauth.NewPostgresAccessContextStore(h.appPool, nil)
		loadInput := platformauth.LoadAccessContextInput{
			Claims: platformauth.Claims{
				FirebaseUID:   usr.FirebaseUID,
				TenantID:      ten.TenantID,
				UserID:        usr.UserID,
				EmailVerified: true,
			},
			SessionID:   &usr.SessionID,
			LegalConfig: h.legalCfg,
		}

		before, err := store.LoadAccessContext(context.Background(), loadInput)
		if err != nil {
			t.Fatalf("LoadAccessContext antes da reativação falhou: %v", err)
		}
		if before.HasPermission("financial:entries:view") {
			t.Fatalf("pré-condição falhou: financial:entries:view deveria estar suspensa com MOD-FIN desativado")
		}

		// Reativa MOD-FIN sem alterar role_permissions.
		if _, updErr := h.provisionerPool.Exec(context.Background(), `
			UPDATE tenant_entitlements
			SET contracted_enabled = true, operational_enabled = true, updated_at = now()
			WHERE tenant_id = $1 AND module_code = 'MOD-FIN'
		`, ten.TenantID); updErr != nil {
			t.Fatalf("falha ao reativar MOD-FIN: %v", updErr)
		}

		after, err := store.LoadAccessContext(context.Background(), loadInput)
		if err != nil {
			t.Fatalf("LoadAccessContext após reativação falhou: %v", err)
		}
		if !after.HasPermission("financial:entries:view") {
			t.Fatalf("esperava financial:entries:view restaurada imediatamente após reativação de MOD-FIN, obteve permissions=%v", after.Permissions)
		}
	})

	// =========================================================================
	// CA-08 — Estado efetivo do módulo obedece à conjunção contracted_enabled AND operational_enabled
	// =========================================================================
	t.Run("CA-08_estado_efetivo_obedece_conjuncao_contracted_e_operational", func(t *testing.T) {
		cases := []struct {
			name        string
			contracted  bool
			operational bool
			wantEffect  bool
		}{
			{name: "true_true_efetivo_true", contracted: true, operational: true, wantEffect: true},
			{name: "true_false_efetivo_false", contracted: true, operational: false, wantEffect: false},
			{name: "false_true_efetivo_false", contracted: false, operational: true, wantEffect: false},
			{name: "false_false_efetivo_false", contracted: false, operational: false, wantEffect: false},
		}

		srv := h.buildServer(false)
		store := coreauth.NewPostgresAccessContextStore(h.appPool, nil)

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				ten := h.seedTenant(entSeedTenantOpts{
					Modules: map[string]entModuleSeed{
						entitlements.ModuleCore: {Contracted: true, Operational: true},
						entitlements.ModulePac:  {Contracted: true, Operational: true},
						entitlements.ModuleAge:  {Contracted: true, Operational: true},
						entitlements.ModuleFin:  {Contracted: tc.contracted, Operational: tc.operational},
					},
				})
				usr := h.seedUserWithSession(entSeedUserOpts{
					TenantID: ten.TenantID,
					UnitID:   ten.DefaultUnitID,
					RoleID:   ten.AdminRoleID,
				}, true, false)

				access, err := store.LoadAccessContext(context.Background(), platformauth.LoadAccessContextInput{
					Claims: platformauth.Claims{
						FirebaseUID:   usr.FirebaseUID,
						TenantID:      ten.TenantID,
						UserID:        usr.UserID,
						EmailVerified: true,
					},
					SessionID:   &usr.SessionID,
					LegalConfig: h.legalCfg,
				})
				if err != nil {
					t.Fatalf("LoadAccessContext falhou: %v", err)
				}
				if got := access.HasModule(entitlements.ModuleFin); got != tc.wantEffect {
					t.Fatalf("AccessContext.HasModule(MOD-FIN)=%v, esperava %v", got, tc.wantEffect)
				}

				rec := doEntRequest(srv, http.MethodGet, "/api/v1/modules", usr.Token, usr.SessionID.String(), "", nil)
				if rec.Code != http.StatusOK {
					t.Fatalf("GET /api/v1/modules esperava 200, obteve %d (body: %s)", rec.Code, rec.Body.String())
				}
				var view entitlements.TenantModulesView
				if err := json.Unmarshal(rec.Body.Bytes(), &view); err != nil {
					t.Fatalf("JSON inválido em GET /api/v1/modules: %v", err)
				}
				found := false
				for _, m := range view.Modules {
					if m.Code == entitlements.ModuleFin {
						found = true
						if m.ContractedEnabled != tc.contracted || m.OperationalEnabled != tc.operational || m.EffectiveEnabled != tc.wantEffect {
							t.Fatalf("MOD-FIN divergente: obteve %+v, esperava contracted=%v operational=%v effective=%v", m, tc.contracted, tc.operational, tc.wantEffect)
						}
					}
				}
				if !found {
					t.Fatalf("MOD-FIN não encontrado em GET /api/v1/modules: %+v", view.Modules)
				}
			})
		}
	})

	// =========================================================================
	// CA-10 — Downgrade de plano preserva recursos existentes (grandfathering) e SQL real contabiliza ACTIVE+INVITED
	// =========================================================================
	t.Run("CA-10_downgrade_preserva_grandfathering_e_sql_contabiliza_active_e_invited", func(t *testing.T) {
		ten := h.seedTenant(entSeedTenantOpts{
			PlanCode:       "ESSENCIAL",
			PlanLimitsJSON: `{"max_active_dentists":5,"max_active_users":5,"max_units":1,"max_storage_bytes":53687091200}`,
		})

		// 3 ACTIVE + 1 INVITED + 1 INACTIVE + 1 SUSPENDED
		statuses := []string{
			platformauth.UserStatusActive,
			platformauth.UserStatusActive,
			platformauth.UserStatusActive,
			platformauth.UserStatusInvited,
			platformauth.UserStatusInactive,
			platformauth.UserStatusSuspended,
		}
		for i, st := range statuses {
			h.seedUserWithSession(entSeedUserOpts{
				TenantID: ten.TenantID,
				UnitID:   ten.DefaultUnitID,
				RoleID:   ten.ReceptionRoleID,
				Email:    fmt.Sprintf("gf-%d-%s@clinica.local", i, ten.TenantID.String()[len(ten.TenantID.String())-6:]),
				Status:   st,
			}, i == 0, false)
		}

		// Downgrade reduzindo max_active_users de 5 para 2.
		if _, err := h.provisionerPool.Exec(context.Background(), `
			UPDATE tenants
			SET plan_limits_json = '{"max_active_dentists":2,"max_active_users":2,"max_units":1,"max_storage_bytes":32212254720}'::jsonb
			WHERE id = $1
		`, ten.TenantID); err != nil {
			t.Fatalf("falha ao aplicar downgrade em tenants.plan_limits_json: %v", err)
		}

		// Todos os 4 usuários elegíveis (ACTIVE e INVITED) devem permanecer inalterados (grandfathering).
		var eligibleCount int
		if err := h.provisionerPool.QueryRow(context.Background(), `
			SELECT COUNT(*)
			FROM users
			WHERE tenant_id = $1 AND status IN ('ACTIVE', 'INVITED')
		`, ten.TenantID).Scan(&eligibleCount); err != nil {
			t.Fatalf("falha ao contar usuários elegíveis: %v", err)
		}
		if eligibleCount != 4 {
			t.Fatalf("grandfathering violado: esperava 4 usuários ACTIVE+INVITED preservados, obteve %d", eligibleCount)
		}

		// LimitChecker via SQL real deve falhar com PLAN_LIMIT_EXCEEDED (current_usage=4, max_allowed=2).
		checker := entitlements.NewPostgresLimitChecker(h.appPool)
		err := checker.CheckActiveUsers(context.Background(), ten.TenantID, 1)
		if !errors.Is(err, entitlements.ErrPlanLimitExceeded) {
			t.Fatalf("esperava ErrPlanLimitExceeded ao validar 5º usuário após downgrade, obteve: %v", err)
		}
		var limitErr *entitlements.PlanLimitExceededError
		if !errors.As(err, &limitErr) {
			t.Fatalf("esperava *PlanLimitExceededError, obteve %T: %v", err, err)
		}
		if limitErr.LimitKey != entitlements.LimitKeyMaxActiveUsers ||
			limitErr.CurrentUsage != 4 ||
			limitErr.MaxAllowed != 2 {
			t.Fatalf("esperava limit_key=max_active_users current_usage=4 max_allowed=2, obteve: %+v", limitErr)
		}
	})

	// =========================================================================
	// CA-12 — PUT /internal/v1/tenants/{tenantId}/entitlements atualiza plano, limites, status e módulos com trilha dupla
	// =========================================================================
	t.Run("CA-12_put_internal_entitlements_atualiza_atomicamente_com_trilha_dupla", func(t *testing.T) {
		srv := h.buildServer(false)
		ten := h.seedTenant(entSeedTenantOpts{
			PlanCode:       "INDIVIDUAL",
			Status:         platformauth.TenantStatusActive,
			PlanLimitsJSON: `{"max_active_dentists":1,"max_active_users":2,"max_units":1,"max_storage_bytes":32212254720}`,
			Modules: map[string]entModuleSeed{
				entitlements.ModuleCore: {Contracted: true, Operational: true},
				entitlements.ModulePac:  {Contracted: true, Operational: true},
				entitlements.ModuleAge:  {Contracted: true, Operational: true},
				entitlements.ModuleFin:  {Contracted: false, Operational: true},
			},
		})

		payload := `{
			"plan_code": "ESSENCIAL",
			"plan_limits": {
				"max_active_dentists": 3,
				"max_active_users": 10,
				"max_units": 1,
				"max_storage_bytes": 53687091200,
				"allow_quota_expansion": true
			},
			"status": "GRACE_PERIOD",
			"modules": [
				{"code": "MOD-FIN", "contracted_enabled": true}
			],
			"reason": "Upgrade para Essencial com Financeiro"
		}`

		path := fmt.Sprintf("/internal/v1/tenants/%s/entitlements", ten.TenantID)
		rec := doEntRequest(srv, http.MethodPut, path, entTestValidToken, "", payload, map[string]string{
			"Idempotency-Key": "ent-001",
		})
		if rec.Code != http.StatusOK {
			t.Fatalf("esperava HTTP 200, obteve %d (body: %s)", rec.Code, rec.Body.String())
		}

		// 1. Verifica estado persistido atomicamente em tenants e tenant_entitlements.
		var (
			gotPlan       string
			gotStatus     string
			gotLimitsRaw  []byte
			gotFinEnabled bool
		)
		if err := h.provisionerPool.QueryRow(context.Background(), `
			SELECT plan_code, status, plan_limits_json
			FROM tenants WHERE id = $1
		`, ten.TenantID).Scan(&gotPlan, &gotStatus, &gotLimitsRaw); err != nil {
			t.Fatalf("falha ao consultar tenants: %v", err)
		}
		if gotPlan != "ESSENCIAL" || gotStatus != platformauth.TenantStatusGracePeriod {
			t.Fatalf("tenants divergente: plan=%q status=%q", gotPlan, gotStatus)
		}
		var gotLimits entitlements.PlanLimits
		if err := json.Unmarshal(gotLimitsRaw, &gotLimits); err != nil {
			t.Fatalf("plan_limits_json inválido: %v", err)
		}
		if gotLimits.MaxActiveDentists == nil || *gotLimits.MaxActiveDentists != 3 {
			t.Fatalf("max_active_dentists=%v, esperava 3", gotLimits.MaxActiveDentists)
		}
		if gotLimits.AllowQuotaExpansion == nil || !*gotLimits.AllowQuotaExpansion {
			t.Fatalf("allow_quota_expansion=%v, esperava true (7 chaves preservadas)", gotLimits.AllowQuotaExpansion)
		}

		if err := h.provisionerPool.QueryRow(context.Background(), `
			SELECT contracted_enabled
			FROM tenant_entitlements
			WHERE tenant_id = $1 AND module_code = 'MOD-FIN'
		`, ten.TenantID).Scan(&gotFinEnabled); err != nil {
			t.Fatalf("falha ao consultar tenant_entitlements de MOD-FIN: %v", err)
		}
		if !gotFinEnabled {
			t.Fatalf("esperava MOD-FIN contracted_enabled=true após PUT")
		}

		// 2. Verifica trilha append-only em platform_admin_audit_logs.
		var (
			adminOperator string
			adminReason   string
		)
		if err := h.provisionerPool.QueryRow(context.Background(), `
			SELECT operator_email, reason
			FROM platform_admin_audit_logs
			WHERE target_tenant_id = $1
			ORDER BY timestamp_utc DESC
			LIMIT 1
		`, ten.TenantID).Scan(&adminOperator, &adminReason); err != nil {
			t.Fatalf("esperava registro em platform_admin_audit_logs: %v", err)
		}
		if adminOperator != entTestOpsEmail || adminReason != "Upgrade para Essencial com Financeiro" {
			t.Fatalf("platform_admin_audit_logs divergente: operator=%q reason=%q", adminOperator, adminReason)
		}

		// 3. Verifica trilha append-only em audit_logs do tenant (MODULE_TOGGLE, TENANT_STATUS_CHANGE, PLAN_LIMITS_UPDATED).
		rows, err := h.provisionerPool.Query(context.Background(), `
			SELECT action_type
			FROM audit_logs
			WHERE tenant_id = $1
		`, ten.TenantID)
		if err != nil {
			t.Fatalf("falha ao consultar audit_logs: %v", err)
		}
		defer rows.Close()

		actions := make(map[string]bool)
		for rows.Next() {
			var action string
			if scanErr := rows.Scan(&action); scanErr != nil {
				t.Fatalf("falha ao ler action_type de audit_logs: %v", scanErr)
			}
			actions[action] = true
		}
		for _, requiredAction := range []string{"MODULE_TOGGLE", "TENANT_STATUS_CHANGE", "PLAN_LIMITS_UPDATED"} {
			if !actions[requiredAction] {
				t.Fatalf("esperava evento %q em audit_logs do tenant, obteve ações=%v", requiredAction, actions)
			}
		}
	})

	// =========================================================================
	// CA-13 — PUT /internal/v1/tenants/{tenantId}/entitlements rejeita chamadas inválidas sem mutação parcial
	// =========================================================================
	t.Run("CA-13_put_internal_entitlements_rejeita_chamadas_incorretas_sem_mutacao_parcial", func(t *testing.T) {
		srv := h.buildServer(false)
		ten := h.seedTenant(entSeedTenantOpts{
			PlanCode:       "CLINICA",
			Status:         platformauth.TenantStatusActive,
			PlanLimitsJSON: `{"max_active_dentists":5,"max_active_users":20,"max_units":1,"max_storage_bytes":107374182400}`,
			Modules: map[string]entModuleSeed{
				entitlements.ModuleCore: {Contracted: true, Operational: true},
				entitlements.ModulePac:  {Contracted: true, Operational: true},
				entitlements.ModuleAge:  {Contracted: true, Operational: true},
				entitlements.ModuleFin:  {Contracted: true, Operational: true},
				entitlements.ModuleFisc: {Contracted: true, Operational: true},
			},
		})

		cases := []struct {
			name           string
			tenantID       uuid.UUID
			token          string
			idempotencyKey string
			body           string
			wantStatus     int
			wantCode       string
			wantDependent  string
		}{
			{
				name:           "sem_token_oidc",
				tenantID:       ten.TenantID,
				token:          "",
				idempotencyKey: "ent-err-01",
				body:           `{"status":"READ_ONLY","reason":"teste"}`,
				wantStatus:     http.StatusUnauthorized,
				wantCode:       "AUTH_TOKEN_INVALID",
			},
			{
				name:           "service_account_nao_autorizada",
				tenantID:       ten.TenantID,
				token:          entTestDeniedToken,
				idempotencyKey: "ent-err-02",
				body:           `{"status":"READ_ONLY","reason":"teste"}`,
				wantStatus:     http.StatusForbidden,
				wantCode:       "PERMISSION_DENIED",
			},
			{
				name:           "tenant_inexistente",
				tenantID:       uuid.Must(uuid.NewV7()),
				token:          entTestValidToken,
				idempotencyKey: "ent-err-03",
				body:           `{"status":"READ_ONLY","reason":"teste"}`,
				wantStatus:     http.StatusNotFound,
				wantCode:       "NOT_FOUND",
			},
			{
				name:           "sem_idempotency_key",
				tenantID:       ten.TenantID,
				token:          entTestValidToken,
				idempotencyKey: "",
				body:           `{"status":"READ_ONLY","reason":"teste"}`,
				wantStatus:     http.StatusUnprocessableEntity,
				wantCode:       "VALIDATION_ERROR",
			},
			{
				name:           "reason_vazio",
				tenantID:       ten.TenantID,
				token:          entTestValidToken,
				idempotencyKey: "ent-err-05",
				body:           `{"status":"READ_ONLY","reason":"   "}`,
				wantStatus:     http.StatusUnprocessableEntity,
				wantCode:       "VALIDATION_ERROR",
			},
			{
				name:           "limite_negativo",
				tenantID:       ten.TenantID,
				token:          entTestValidToken,
				idempotencyKey: "ent-err-06",
				body:           `{"plan_limits":{"max_active_dentists":-1,"max_active_users":10,"max_units":1,"max_storage_bytes":1000},"reason":"teste"}`,
				wantStatus:     http.StatusUnprocessableEntity,
				wantCode:       "VALIDATION_ERROR",
			},
			{
				name:           "status_assinatura_invalido",
				tenantID:       ten.TenantID,
				token:          entTestValidToken,
				idempotencyKey: "ent-err-07",
				body:           `{"status":"CANCELLED_UNKNOWN","reason":"teste"}`,
				wantStatus:     http.StatusUnprocessableEntity,
				wantCode:       "VALIDATION_ERROR",
			},
			{
				name:           "modulo_desconhecido",
				tenantID:       ten.TenantID,
				token:          entTestValidToken,
				idempotencyKey: "ent-err-08",
				body:           `{"modules":[{"code":"MOD-FANTASMA","contracted_enabled":true}],"reason":"teste"}`,
				wantStatus:     http.StatusUnprocessableEntity,
				wantCode:       "VALIDATION_ERROR",
			},
			{
				name:           "desativar_mod_fin_com_fisc_ativo",
				tenantID:       ten.TenantID,
				token:          entTestValidToken,
				idempotencyKey: "ent-err-09",
				body:           `{"modules":[{"code":"MOD-FIN","contracted_enabled":false}],"cascade_disable":false,"reason":"teste conflito"}`,
				wantStatus:     http.StatusConflict,
				wantCode:       "MODULE_DEPENDENCY_CONFLICT",
				wantDependent:  entitlements.ModuleFisc,
			},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				extra := map[string]string{}
				if tc.idempotencyKey != "" {
					extra["Idempotency-Key"] = tc.idempotencyKey
				}
				path := fmt.Sprintf("/internal/v1/tenants/%s/entitlements", tc.tenantID)
				rec := doEntRequest(srv, http.MethodPut, path, tc.token, "", tc.body, extra)
				prob := assertEntProblem(t, rec, tc.wantStatus, tc.wantCode)
				if tc.wantDependent != "" && !slices.Contains(prob.ActiveDependents, tc.wantDependent) {
					t.Fatalf("esperava active_dependents contendo %q, obteve %v", tc.wantDependent, prob.ActiveDependents)
				}

				// Estado de tenants e tenant_entitlements deve permanecer intacto (zero mutação parcial).
				var gotPlan, gotStatus string
				if err := h.provisionerPool.QueryRow(context.Background(), `SELECT plan_code, status FROM tenants WHERE id = $1`, ten.TenantID).Scan(&gotPlan, &gotStatus); err != nil {
					t.Fatalf("falha ao verificar integridade de tenants: %v", err)
				}
				if gotPlan != "CLINICA" || gotStatus != platformauth.TenantStatusActive {
					t.Fatalf("mutação parcial detectada em tenants: plan=%q status=%q", gotPlan, gotStatus)
				}
				var finOn, fiscOn bool
				if err := h.provisionerPool.QueryRow(context.Background(), `
					SELECT
						bool_or(module_code = 'MOD-FIN' AND contracted_enabled),
						bool_or(module_code = 'MOD-FISC' AND contracted_enabled)
					FROM tenant_entitlements WHERE tenant_id = $1
				`, ten.TenantID).Scan(&finOn, &fiscOn); err != nil {
					t.Fatalf("falha ao verificar integridade de tenant_entitlements: %v", err)
				}
				if !finOn || !fiscOn {
					t.Fatalf("mutação parcial detectada em tenant_entitlements: fin=%v fisc=%v", finOn, fiscOn)
				}
				if tc.idempotencyKey != "" {
					var idemCount int
					if err := h.provisionerPool.QueryRow(context.Background(), `
						SELECT COUNT(*) FROM internal_idempotency_keys WHERE idempotency_key = $1
					`, tc.idempotencyKey).Scan(&idemCount); err != nil {
						t.Fatalf("falha ao consultar internal_idempotency_keys: %v", err)
					}
					if idemCount != 0 {
						t.Fatalf("chave %q não deveria ter sido retida em internal_idempotency_keys após falha HTTP %d", tc.idempotencyKey, tc.wantStatus)
					}
				}
			})
		}
	})

	// =========================================================================
	// CA-14 — Retentativa de PUT /internal/v1/tenants/{tenantId}/entitlements é idempotente e rejeita payload divergente
	// =========================================================================
	t.Run("CA-14_put_internal_entitlements_idempotente_e_rejeita_payload_divergente", func(t *testing.T) {
		srv := h.buildServer(false)
		ten := h.seedTenant(entSeedTenantOpts{
			PlanCode: "INDIVIDUAL",
			Status:   platformauth.TenantStatusActive,
		})
		path := fmt.Sprintf("/internal/v1/tenants/%s/entitlements", ten.TenantID)
		idemKey := "ent-idem-001"

		payload1 := `{
			"plan_code": "ESSENCIAL",
			"modules": [{"code": "MOD-FIN", "contracted_enabled": true}],
			"reason": "Upgrade idempotente"
		}`

		// 1ª chamada -> 200 OK e persistida em internal_idempotency_keys.
		rec1 := doEntRequest(srv, http.MethodPut, path, entTestValidToken, "", payload1, map[string]string{
			"Idempotency-Key": idemKey,
		})
		if rec1.Code != http.StatusOK {
			t.Fatalf("1ª chamada esperava 200, obteve %d (body: %s)", rec1.Code, rec1.Body.String())
		}
		var res1 entitlements.UpdateTenantEntitlementsResult
		if err := json.Unmarshal(rec1.Body.Bytes(), &res1); err != nil {
			t.Fatalf("JSON inválido na 1ª resposta: %v", err)
		}

		var idemStatus string
		if err := h.provisionerPool.QueryRow(context.Background(), `
			SELECT status FROM internal_idempotency_keys WHERE idempotency_key = $1
		`, idemKey).Scan(&idemStatus); err != nil {
			t.Fatalf("esperava registro persistido em internal_idempotency_keys: %v", err)
		}
		if idemStatus != "COMPLETED" {
			t.Fatalf("status em internal_idempotency_keys=%q, esperava COMPLETED", idemStatus)
		}

		var adminLogsBefore, tenantLogsBefore int
		if err := h.provisionerPool.QueryRow(context.Background(), `SELECT COUNT(*) FROM platform_admin_audit_logs WHERE target_tenant_id = $1`, ten.TenantID).Scan(&adminLogsBefore); err != nil {
			t.Fatalf("falha ao contar platform_admin_audit_logs: %v", err)
		}
		if err := h.provisionerPool.QueryRow(context.Background(), `SELECT COUNT(*) FROM audit_logs WHERE tenant_id = $1`, ten.TenantID).Scan(&tenantLogsBefore); err != nil {
			t.Fatalf("falha ao contar audit_logs: %v", err)
		}

		// 2ª chamada idêntica -> 200 OK com mesmo resultado consolidado e zero duplicação de auditoria.
		rec2 := doEntRequest(srv, http.MethodPut, path, entTestValidToken, "", payload1, map[string]string{
			"Idempotency-Key": idemKey,
		})
		if rec2.Code != http.StatusOK {
			t.Fatalf("retentativa idempotente esperava 200, obteve %d (body: %s)", rec2.Code, rec2.Body.String())
		}
		var res2 entitlements.UpdateTenantEntitlementsResult
		if err := json.Unmarshal(rec2.Body.Bytes(), &res2); err != nil {
			t.Fatalf("JSON inválido na retentativa: %v", err)
		}
		if res2.TenantID != res1.TenantID || res2.PlanCode != res1.PlanCode || res2.TenantStatus != res1.TenantStatus {
			t.Fatalf("retentativa retornou resultado divergente: res1=%+v res2=%+v", res1, res2)
		}

		var adminLogsAfter, tenantLogsAfter int
		if err := h.provisionerPool.QueryRow(context.Background(), `SELECT COUNT(*) FROM platform_admin_audit_logs WHERE target_tenant_id = $1`, ten.TenantID).Scan(&adminLogsAfter); err != nil {
			t.Fatalf("falha ao recontar platform_admin_audit_logs: %v", err)
		}
		if err := h.provisionerPool.QueryRow(context.Background(), `SELECT COUNT(*) FROM audit_logs WHERE tenant_id = $1`, ten.TenantID).Scan(&tenantLogsAfter); err != nil {
			t.Fatalf("falha ao recontar audit_logs: %v", err)
		}
		if adminLogsAfter != adminLogsBefore || tenantLogsAfter != tenantLogsBefore {
			t.Fatalf("retentativa idempotente duplicou auditoria: admin(%d->%d) tenant(%d->%d)", adminLogsBefore, adminLogsAfter, tenantLogsBefore, tenantLogsAfter)
		}

		// 3ª chamada com mesma Idempotency-Key e payload divergente -> 409 IDEMPOTENCY_KEY_CONFLICT.
		payloadDivergent := `{
			"plan_code": "CLINICA",
			"modules": [{"code": "MOD-FIN", "contracted_enabled": true}],
			"reason": "Upgrade idempotente"
		}`
		rec3 := doEntRequest(srv, http.MethodPut, path, entTestValidToken, "", payloadDivergent, map[string]string{
			"Idempotency-Key": idemKey,
		})
		assertEntProblem(t, rec3, http.StatusConflict, "IDEMPOTENCY_KEY_CONFLICT")
	})

	// =========================================================================
	// CA-15 — RequireModule bloqueia rota de módulo desativado sem impactar módulos base
	// =========================================================================
	t.Run("CA-15_require_module_bloqueia_modulo_desativado_sem_impactar_base", func(t *testing.T) {
		srv := h.buildServer(true)
		ten := h.seedTenant(entSeedTenantOpts{
			Modules: map[string]entModuleSeed{
				entitlements.ModuleCore: {Contracted: true, Operational: true},
				entitlements.ModulePac:  {Contracted: true, Operational: true},
				entitlements.ModuleAge:  {Contracted: true, Operational: true},
				entitlements.ModuleFin:  {Contracted: false, Operational: true},
			},
		})
		usr := h.seedUserWithSession(entSeedUserOpts{
			TenantID: ten.TenantID,
			UnitID:   ten.DefaultUnitID,
			RoleID:   ten.AdminRoleID,
		}, true, false)

		// 1. Rota financeira protegida por RequireModule("MOD-FIN") -> 403 MODULE_DISABLED com module=MOD-FIN.
		recFin := doEntRequest(srv, http.MethodGet, "/api/v1/_test/fin-only", usr.Token, usr.SessionID.String(), "", nil)
		prob := assertEntProblem(t, recFin, http.StatusForbidden, "MODULE_DISABLED")
		if prob.Module != entitlements.ModuleFin {
			t.Fatalf("esperava module=MOD-FIN, obteve %q", prob.Module)
		}

		// 2. Rota base GET /api/v1/modules -> 200 OK com MOD-FIN effective_enabled=false.
		recMod := doEntRequest(srv, http.MethodGet, "/api/v1/modules", usr.Token, usr.SessionID.String(), "", nil)
		if recMod.Code != http.StatusOK {
			t.Fatalf("esperava HTTP 200 em GET /api/v1/modules, obteve %d (body: %s)", recMod.Code, recMod.Body.String())
		}
		var view entitlements.TenantModulesView
		if err := json.Unmarshal(recMod.Body.Bytes(), &view); err != nil {
			t.Fatalf("JSON inválido em GET /api/v1/modules: %v", err)
		}
		foundFin := false
		for _, m := range view.Modules {
			if m.Code == entitlements.ModuleFin {
				foundFin = true
				if m.EffectiveEnabled {
					t.Fatalf("esperava MOD-FIN effective_enabled=false em GET /api/v1/modules")
				}
			}
		}
		if !foundFin {
			t.Fatalf("MOD-FIN ausente na resposta de GET /api/v1/modules: %+v", view.Modules)
		}
	})

	// =========================================================================
	// CA-16 — Rotas /api/v1/* rejeitam requisições sem token ou com sessão revogada (401)
	// =========================================================================
	t.Run("CA-16_rotas_api_v1_rejeitam_sem_token_ou_sessao_revogada", func(t *testing.T) {
		srv := h.buildServer(false)
		ten := h.seedTenant(entSeedTenantOpts{})
		revokedUsr := h.seedUserWithSession(entSeedUserOpts{
			TenantID: ten.TenantID,
			UnitID:   ten.DefaultUnitID,
			RoleID:   ten.AdminRoleID,
		}, true, true)

		cases := []struct {
			name      string
			token     string
			sessionID string
			wantCode  string
		}{
			{name: "sem_token", token: "", sessionID: "", wantCode: "AUTH_TOKEN_INVALID"},
			{name: "sessao_revogada", token: revokedUsr.Token, sessionID: revokedUsr.SessionID.String(), wantCode: "SESSION_REVOKED"},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				rec := doEntRequest(srv, http.MethodGet, "/api/v1/modules", tc.token, tc.sessionID, "", nil)
				assertEntProblem(t, rec, http.StatusUnauthorized, tc.wantCode)
			})
		}
	})

	// =========================================================================
	// CA-17 — RequireModule e RequireModules retornam 403 MODULE_DISABLED quando algum módulo exigido está inativo
	// =========================================================================
	t.Run("CA-17_require_module_e_require_modules_retornam_403_MODULE_DISABLED", func(t *testing.T) {
		srv := h.buildServer(true)

		cases := []struct {
			name       string
			modules    map[string]entModuleSeed
			path       string
			wantModule string
		}{
			{
				name: "MOD-CORE_desativado_bloqueia_GET_modules",
				modules: map[string]entModuleSeed{
					entitlements.ModuleCore: {Contracted: false, Operational: true},
					entitlements.ModulePac:  {Contracted: true, Operational: true},
					entitlements.ModuleAge:  {Contracted: true, Operational: true},
				},
				path:       "/api/v1/modules",
				wantModule: entitlements.ModuleCore,
			},
			{
				name: "MOD-FIN_desativado_bloqueia_RequireModule",
				modules: map[string]entModuleSeed{
					entitlements.ModuleCore: {Contracted: true, Operational: true},
					entitlements.ModulePac:  {Contracted: true, Operational: true},
					entitlements.ModuleAge:  {Contracted: true, Operational: true},
					entitlements.ModuleFin:  {Contracted: false, Operational: true},
				},
				path:       "/api/v1/_test/fin-only",
				wantModule: entitlements.ModuleFin,
			},
			{
				name: "MOD-FIN_ativo_e_MOD-LOC-BR_desativado_bloqueia_RequireModules",
				modules: map[string]entModuleSeed{
					entitlements.ModuleCore: {Contracted: true, Operational: true},
					entitlements.ModulePac:  {Contracted: true, Operational: true},
					entitlements.ModuleAge:  {Contracted: true, Operational: true},
					entitlements.ModuleFin:  {Contracted: true, Operational: true},
					"MOD-LOC-BR":            {Contracted: false, Operational: true},
				},
				path:       "/api/v1/_test/fin-loc-br",
				wantModule: "MOD-LOC-BR",
			},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				ten := h.seedTenant(entSeedTenantOpts{Modules: tc.modules})
				usr := h.seedUserWithSession(entSeedUserOpts{
					TenantID: ten.TenantID,
					UnitID:   ten.DefaultUnitID,
					RoleID:   ten.AdminRoleID,
				}, true, false)

				rec := doEntRequest(srv, http.MethodGet, tc.path, usr.Token, usr.SessionID.String(), "", nil)
				prob := assertEntProblem(t, rec, http.StatusForbidden, "MODULE_DISABLED")
				if prob.Module != tc.wantModule {
					t.Fatalf("esperava module=%q, obteve %q (body: %s)", tc.wantModule, prob.Module, rec.Body.String())
				}
			})
		}
	})

	// =========================================================================
	// CA-18 — Precedência de gates retorna 403 para PASSWORD_EXPIRED, LEGAL_ACCEPTANCE_REQUIRED e PERMISSION_DENIED
	// =========================================================================
	t.Run("CA-18_precedencia_gates_403_password_legal_rbac", func(t *testing.T) {
		srv := h.buildServer(true)

		t.Run("senha_expirada", func(t *testing.T) {
			expDays := 30
			ten := h.seedTenant(entSeedTenantOpts{PasswordExpirationDays: &expDays})
			expiredAt := time.Now().UTC().AddDate(0, 0, -45)
			usr := h.seedUserWithSession(entSeedUserOpts{
				TenantID:          ten.TenantID,
				UnitID:            ten.DefaultUnitID,
				RoleID:            ten.AdminRoleID,
				PasswordChangedAt: &expiredAt,
			}, true, false)

			rec := doEntRequest(srv, http.MethodGet, "/api/v1/modules", usr.Token, usr.SessionID.String(), "", nil)
			assertEntProblem(t, rec, http.StatusForbidden, "PASSWORD_EXPIRED")
		})

		t.Run("termos_dpa_pendentes", func(t *testing.T) {
			ten := h.seedTenant(entSeedTenantOpts{})
			usr := h.seedUserWithSession(entSeedUserOpts{
				TenantID: ten.TenantID,
				UnitID:   ten.DefaultUnitID,
				RoleID:   ten.AdminRoleID,
			}, false, false)

			rec := doEntRequest(srv, http.MethodGet, "/api/v1/modules", usr.Token, usr.SessionID.String(), "", nil)
			assertEntProblem(t, rec, http.StatusForbidden, "LEGAL_ACCEPTANCE_REQUIRED")
		})

		t.Run("perfil_sem_permissao_rbac", func(t *testing.T) {
			ten := h.seedTenant(entSeedTenantOpts{})
			usr := h.seedUserWithSession(entSeedUserOpts{
				TenantID: ten.TenantID,
				UnitID:   ten.DefaultUnitID,
				RoleID:   ten.ReceptionRoleID, // não possui core:roles:edit
			}, true, false)

			rec := doEntRequest(srv, http.MethodPost, "/api/v1/_test/rbac-protected", usr.Token, usr.SessionID.String(), "", nil)
			assertEntProblem(t, rec, http.StatusForbidden, "PERMISSION_DENIED")
		})
	})

	// =========================================================================
	// CA-19 — Ciclo de assinatura aplica 403 TENANT_READ_ONLY, libera AllowInReadOnly e bloqueia PENDING_PAYMENT/SUSPENDED
	// =========================================================================
	t.Run("CA-19_ciclo_assinatura_readonly_allow_e_suspended", func(t *testing.T) {
		srv := h.buildServer(true)

		cases := []struct {
			name         string
			tenantStatus string
			method       string
			path         string
			wantStatus   int
			wantCode     string
		}{
			{name: "ACTIVE_GET_modules", tenantStatus: platformauth.TenantStatusActive, method: http.MethodGet, path: "/api/v1/modules", wantStatus: http.StatusOK},
			{name: "GRACE_PERIOD_GET_modules", tenantStatus: platformauth.TenantStatusGracePeriod, method: http.MethodGet, path: "/api/v1/modules", wantStatus: http.StatusOK},
			{name: "GRACE_PERIOD_POST_write", tenantStatus: platformauth.TenantStatusGracePeriod, method: http.MethodPost, path: "/api/v1/_test/operational-write", wantStatus: http.StatusOK},
			{name: "READ_ONLY_GET_modules", tenantStatus: platformauth.TenantStatusReadOnly, method: http.MethodGet, path: "/api/v1/modules", wantStatus: http.StatusOK},
			{name: "READ_ONLY_POST_allow_readonly", tenantStatus: platformauth.TenantStatusReadOnly, method: http.MethodPost, path: "/api/v1/_test/readonly-export", wantStatus: http.StatusOK},
			{name: "READ_ONLY_POST_operational_write", tenantStatus: platformauth.TenantStatusReadOnly, method: http.MethodPost, path: "/api/v1/_test/operational-write", wantStatus: http.StatusForbidden, wantCode: "TENANT_READ_ONLY"},
			{name: "SUSPENDED_GET_modules", tenantStatus: platformauth.TenantStatusSuspended, method: http.MethodGet, path: "/api/v1/modules", wantStatus: http.StatusForbidden, wantCode: "TENANT_SUSPENDED"},
			{name: "PENDING_PAYMENT_GET_modules", tenantStatus: platformauth.TenantStatusPendingPayment, method: http.MethodGet, path: "/api/v1/modules", wantStatus: http.StatusForbidden, wantCode: "TENANT_SUSPENDED"},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				ten := h.seedTenant(entSeedTenantOpts{Status: tc.tenantStatus})
				usr := h.seedUserWithSession(entSeedUserOpts{
					TenantID: ten.TenantID,
					UnitID:   ten.DefaultUnitID,
					RoleID:   ten.AdminRoleID,
				}, true, false)

				rec := doEntRequest(srv, tc.method, tc.path, usr.Token, usr.SessionID.String(), "", nil)
				if tc.wantCode != "" {
					assertEntProblem(t, rec, tc.wantStatus, tc.wantCode)
					return
				}
				if rec.Code != tc.wantStatus {
					t.Fatalf("esperava HTTP %d para %s %s (status=%s), obteve %d (body: %s)", tc.wantStatus, tc.method, tc.path, tc.tenantStatus, rec.Code, rec.Body.String())
				}
			})
		}
	})

	// =========================================================================
	// CA-20 — Isolamento multi-tenant impede Tenant A de visualizar entitlements ou uso do Tenant B
	// =========================================================================
	t.Run("CA-20_isolamento_multi_tenant_em_get_api_v1_modules", func(t *testing.T) {
		srv := h.buildServer(false)

		tenA := h.seedTenant(entSeedTenantOpts{
			PlanCode:         "INDIVIDUAL",
			StorageUsedBytes: 1024,
			Modules: map[string]entModuleSeed{
				entitlements.ModuleCore: {Contracted: true, Operational: true},
				entitlements.ModulePac:  {Contracted: true, Operational: true},
				entitlements.ModuleAge:  {Contracted: true, Operational: true},
				entitlements.ModuleFin:  {Contracted: false, Operational: true},
			},
		})
		usrA := h.seedUserWithSession(entSeedUserOpts{
			TenantID: tenA.TenantID,
			UnitID:   tenA.DefaultUnitID,
			RoleID:   tenA.AdminRoleID,
		}, true, false)

		tenB := h.seedTenant(entSeedTenantOpts{
			PlanCode:         "CLINICA",
			StorageUsedBytes: 987654321,
			Modules: map[string]entModuleSeed{
				entitlements.ModuleCore: {Contracted: true, Operational: true},
				entitlements.ModulePac:  {Contracted: true, Operational: true},
				entitlements.ModuleAge:  {Contracted: true, Operational: true},
				entitlements.ModuleFin:  {Contracted: true, Operational: true},
			},
		})
		for i := range 3 {
			h.seedUserWithSession(entSeedUserOpts{
				TenantID:  tenB.TenantID,
				UnitID:    tenB.DefaultUnitID,
				RoleID:    tenB.AdminRoleID,
				Email:     fmt.Sprintf("b-user-%d@clinica.local", i),
				IsDentist: true,
			}, i == 0, false)
		}

		// Tenant A tenta injetar tenantId de Tenant B por query string e header customizado.
		rec := doEntRequest(
			srv,
			http.MethodGet,
			"/api/v1/modules?tenant_id="+tenB.TenantID.String(),
			usrA.Token,
			usrA.SessionID.String(),
			"",
			map[string]string{
				"X-Tenant-Id": tenB.TenantID.String(),
			},
		)
		if rec.Code != http.StatusOK {
			t.Fatalf("esperava HTTP 200, obteve %d (body: %s)", rec.Code, rec.Body.String())
		}

		var view entitlements.TenantModulesView
		if err := json.Unmarshal(rec.Body.Bytes(), &view); err != nil {
			t.Fatalf("JSON inválido: %v", err)
		}
		if view.PlanCode != "INDIVIDUAL" {
			t.Fatalf("vazamento cross-tenant: plan_code=%q, esperava INDIVIDUAL", view.PlanCode)
		}
		if view.Usage.StorageUsedBytes != 1024 || view.Usage.ActiveUsers != 1 {
			t.Fatalf("vazamento cross-tenant nos contadores de uso: %+v", view.Usage)
		}
		for _, m := range view.Modules {
			if m.Code == entitlements.ModuleFin && m.EffectiveEnabled {
				t.Fatalf("vazamento cross-tenant: MOD-FIN deveria ser false para Tenant A")
			}
		}
	})

	// =========================================================================
	// CA-21 — Happy path de GET /api/v1/modules retorna entitlements, limites e uso aderentes ao OpenAPI 3.1
	// =========================================================================
	t.Run("CA-21_happy_path_get_api_v1_modules_e_openapi_check", func(t *testing.T) {
		srv := h.buildServer(false)
		ten := h.seedTenant(entSeedTenantOpts{
			PlanCode:         "ESSENCIAL",
			Status:           platformauth.TenantStatusActive,
			PlanLimitsJSON:   `{"max_active_dentists":3,"max_active_users":10,"max_units":1,"max_storage_bytes":53687091200,"allow_quota_expansion":true}`,
			StorageUsedBytes: 4096,
			Modules: map[string]entModuleSeed{
				entitlements.ModuleCore: {Contracted: true, Operational: true},
				entitlements.ModulePac:  {Contracted: true, Operational: true},
				entitlements.ModuleAge:  {Contracted: true, Operational: true},
				entitlements.ModuleFin:  {Contracted: true, Operational: true},
				"MOD-LOC-BR":            {Contracted: true, Operational: true},
			},
		})
		usr := h.seedUserWithSession(entSeedUserOpts{
			TenantID:  ten.TenantID,
			UnitID:    ten.DefaultUnitID,
			RoleID:    ten.AdminRoleID,
			IsDentist: true,
		}, true, false)

		rec := doEntRequest(srv, http.MethodGet, "/api/v1/modules", usr.Token, usr.SessionID.String(), "", nil)
		if rec.Code != http.StatusOK {
			t.Fatalf("esperava HTTP 200 em GET /api/v1/modules, obteve %d (body: %s)", rec.Code, rec.Body.String())
		}

		var view entitlements.TenantModulesView
		if err := json.Unmarshal(rec.Body.Bytes(), &view); err != nil {
			t.Fatalf("JSON inválido em GET /api/v1/modules: %v (body: %s)", err, rec.Body.String())
		}
		if view.PlanCode != "ESSENCIAL" || view.TenantStatus != platformauth.TenantStatusActive {
			t.Fatalf("resumo de assinatura divergente: plan=%q status=%q", view.PlanCode, view.TenantStatus)
		}
		if view.PlanLimits.MaxActiveDentists == nil || *view.PlanLimits.MaxActiveDentists != 3 {
			t.Fatalf("plan_limits divergente: %+v", view.PlanLimits)
		}
		if view.Usage.ActiveDentists != 1 || view.Usage.ActiveUsers != 1 || view.Usage.ActiveUnits != 1 || view.Usage.StorageUsedBytes != 4096 {
			t.Fatalf("usage divergente: %+v", view.Usage)
		}

		modMap := make(map[string]entitlements.ModuleEntitlementView, len(view.Modules))
		for _, m := range view.Modules {
			modMap[m.Code] = m
		}
		coreMod, ok := modMap[entitlements.ModuleCore]
		if !ok || !coreMod.IsBase || !coreMod.EffectiveEnabled {
			t.Fatalf("MOD-CORE inválido na resposta: ok=%v mod=%+v", ok, coreMod)
		}
		finMod, ok := modMap[entitlements.ModuleFin]
		if !ok || finMod.IsBase || !finMod.ContractedEnabled || !finMod.OperationalEnabled || !finMod.EffectiveEnabled || !slices.Contains(finMod.Dependencies, entitlements.ModuleCore) {
			t.Fatalf("MOD-FIN inválido na resposta: ok=%v mod=%+v", ok, finMod)
		}
		brMod, ok := modMap["MOD-LOC-BR"]
		if !ok || !brMod.EffectiveEnabled || !slices.Contains(brMod.Dependencies, entitlements.ModuleCore) {
			t.Fatalf("MOD-LOC-BR inválido na resposta: ok=%v mod=%+v", ok, brMod)
		}

		// Confirma go run ./cmd/openapi-gen --check e ausência de rotas internas/_test em docs/api/openapi.yaml.
		root := entRepoRoot(t)
		cmd := exec.CommandContext(context.Background(), "go", "run", "./cmd/openapi-gen", "--check")
		cmd.Dir = filepath.Join(root, "services", "api")
		if out, cmdErr := cmd.CombinedOutput(); cmdErr != nil {
			t.Fatalf("go run ./cmd/openapi-gen --check falhou: %v\nsaída: %s", cmdErr, string(out))
		}
		specBytes, err := os.ReadFile(filepath.Join(root, "docs", "api", "openapi.yaml"))
		if err != nil {
			t.Fatalf("falha ao ler docs/api/openapi.yaml: %v", err)
		}
		spec := string(specBytes)
		for _, mustExist := range []string{"/api/v1/modules:", "missing_dependencies:", "active_dependents:", "limit_key:", "current_usage:", "max_allowed:"} {
			if !strings.Contains(spec, mustExist) {
				t.Fatalf("esperava %q presente em docs/api/openapi.yaml", mustExist)
			}
		}
		for _, mustNotExist := range []string{"/internal/v1/tenants/{tenantId}/entitlements", "/api/v1/_test/"} {
			if strings.Contains(spec, mustNotExist) {
				t.Fatalf("rota proibida %q vazou para docs/api/openapi.yaml", mustNotExist)
			}
		}
	})

	// =========================================================================
	// CA-24 — POST /internal/v1/tenants/provision valida grafo RF-MOD-002 e rejeita addon_modules inválidos com 409 sem criação parcial
	// =========================================================================
	t.Run("CA-24_post_internal_provision_valida_grafo_rf_mod_002_sem_criacao_parcial", func(t *testing.T) {
		srv := h.buildServer(false)

		countTable := func(table string) int {
			var n int
			if err := h.provisionerPool.QueryRow(context.Background(), "SELECT COUNT(*) FROM "+table).Scan(&n); err != nil {
				t.Fatalf("falha ao contar %s: %v", table, err)
			}
			return n
		}
		tenantsBefore := countTable("tenants")
		unitsBefore := countTable("units")
		entitlementsBefore := countTable("tenant_entitlements")

		payload := `{
			"plan_code": "ESSENCIAL",
			"addon_modules": ["MOD-FISC"],
			"country_code": "BR",
			"default_locale": "pt-BR",
			"currency_code": "BRL",
			"timezone": "America/Sao_Paulo",
			"reason": "teste grafo",
			"master_user": {
				"firebase_uid": "fb_prov_dep_err_01",
				"full_name": "Dra. Grafo",
				"email": "grafo-err@clinica.local"
			}
		}`

		rec := doEntRequest(srv, http.MethodPost, "/internal/v1/tenants/provision", entTestValidToken, "", payload, map[string]string{
			"Idempotency-Key": "onb-dep-err-01",
		})
		prob := assertEntProblem(t, rec, http.StatusConflict, "MODULE_DEPENDENCY_CONFLICT")
		if !slices.Contains(prob.MissingDependencies, entitlements.ModuleFin) {
			t.Fatalf("esperava missing_dependencies contendo MOD-FIN, obteve %v (body: %s)", prob.MissingDependencies, rec.Body.String())
		}

		if got := countTable("tenants"); got != tenantsBefore {
			t.Fatalf("criação parcial detectada em tenants: antes=%d depois=%d", tenantsBefore, got)
		}
		if got := countTable("units"); got != unitsBefore {
			t.Fatalf("criação parcial detectada em units: antes=%d depois=%d", unitsBefore, got)
		}
		if got := countTable("tenant_entitlements"); got != entitlementsBefore {
			t.Fatalf("criação parcial detectada em tenant_entitlements: antes=%d depois=%d", entitlementsBefore, got)
		}
	})
}
