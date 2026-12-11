package auth_test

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
	"strconv"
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
	testTermsVersion = "v1.0"
	testTermsSHA256  = config.DefaultLegalTermsSHA256
	testDPAVersion   = "v1.0"
	testDPASHA256    = config.DefaultLegalDPASHA256

	testOIDCAudience    = "https://api.odontobit.com"
	testAllowedAuditSA  = "audit-sink@odontobit.iam.gserviceaccount.com"
	testDeniedAuditSA   = "intruso@externo.iam.gserviceaccount.com"
	testTokenAllowedSA  = "oidc-token-allowed-sa"
	testTokenDeniedSA   = "oidc-token-denied-sa"
	testStrongPassword  = "SenhaForte1234!"
	testDefaultPassword = "SenhaInicial123!"
)

type updatePasswordCall struct {
	FirebaseUID string
	NewPassword string
}

type fakeAuthIDP struct {
	mu          sync.Mutex
	tokens      map[string]idp.VerifiedIDToken
	updateCalls []updatePasswordCall
	revokeCalls []string
	updateErr   error
	revokeErr   error
}

var _ idp.AuthClient = (*fakeAuthIDP)(nil)

func newFakeAuthIDP() *fakeAuthIDP {
	return &fakeAuthIDP{
		tokens: make(map[string]idp.VerifiedIDToken),
	}
}

func (f *fakeAuthIDP) registerToken(rawToken string, verified idp.VerifiedIDToken) {
	f.mu.Lock()
	defer f.mu.Unlock()
	f.tokens[rawToken] = verified
}

func (f *fakeAuthIDP) VerifyIDToken(_ context.Context, rawIDToken string) (idp.VerifiedIDToken, error) {
	f.mu.Lock()
	defer f.mu.Unlock()
	verified, ok := f.tokens[strings.TrimSpace(rawIDToken)]
	if !ok {
		return idp.VerifiedIDToken{}, idp.ErrInvalidIDToken
	}
	return verified, nil
}

func (f *fakeAuthIDP) UpdatePassword(_ context.Context, firebaseUID, newPassword string) error {
	f.mu.Lock()
	defer f.mu.Unlock()
	if f.updateErr != nil {
		return f.updateErr
	}
	f.updateCalls = append(f.updateCalls, updatePasswordCall{
		FirebaseUID: firebaseUID,
		NewPassword: newPassword,
	})
	return nil
}

func (f *fakeAuthIDP) RevokeRefreshTokens(_ context.Context, firebaseUID string) error {
	f.mu.Lock()
	defer f.mu.Unlock()
	if f.revokeErr != nil {
		return f.revokeErr
	}
	f.revokeCalls = append(f.revokeCalls, firebaseUID)
	return nil
}

func (f *fakeAuthIDP) snapshotUpdateCalls() []updatePasswordCall {
	f.mu.Lock()
	defer f.mu.Unlock()
	out := make([]updatePasswordCall, len(f.updateCalls))
	copy(out, f.updateCalls)
	return out
}

func (f *fakeAuthIDP) snapshotRevokeCalls() []string {
	f.mu.Lock()
	defer f.mu.Unlock()
	out := make([]string, len(f.revokeCalls))
	copy(out, f.revokeCalls)
	return out
}

func (f *fakeAuthIDP) resetCalls() {
	f.mu.Lock()
	defer f.mu.Unlock()
	f.updateCalls = nil
	f.revokeCalls = nil
}

type authTestHarness struct {
	t               *testing.T
	appPool         *pgxpool.Pool
	provisionerPool *pgxpool.Pool
	idp             *fakeAuthIDP
	locRegistry     *localization.Registry
	legalCfg        platformauth.LegalDocumentsConfig
}

type seedTenantOptions struct {
	Status                 string
	CountryCode            string
	DefaultLocale          string
	CurrencyCode           string
	Timezone               string
	UnitName               string
	ClinicTradeName        string
	InactivityTimeoutMin   int
	PasswordPolicyJSON     string
	PasswordExpirationDays *int
	Modules                map[string]bool
	AcceptLegalDocs        bool
}

type seededTenant struct {
	TenantID        uuid.UUID
	DefaultUnitID   uuid.UUID
	AdminRoleID     uuid.UUID
	ReceptionRoleID uuid.UUID
}

type seedUserOptions struct {
	TenantID          uuid.UUID
	UnitID            uuid.UUID
	RoleID            uuid.UUID
	Email             string
	FullName          string
	Status            string
	PreferredLocale   *string
	PasswordChangedAt *time.Time
	ActivatedAt       *time.Time
	EmailVerified     bool
	LinkUnit          bool
}

type seededUser struct {
	UserID      uuid.UUID
	TenantID    uuid.UUID
	UnitID      uuid.UUID
	RoleID      uuid.UUID
	FirebaseUID string
	Email       string
	Token       string
}

type serverBuildOpts struct {
	Logger                *slog.Logger
	RateLimiter           ratelimit.Limiter
	ThrottleWindow        time.Duration
	AuthSessionsRateLimit platformhttp.RateLimitConfig
	AuthPasswordRateLimit platformhttp.RateLimitConfig
	MountTestRoutes       bool
}

func authRepoRoot(t *testing.T) string {
	t.Helper()
	_, filename, _, ok := runtime.Caller(0)
	if !ok {
		t.Fatal("falha ao resolver caminho do arquivo de teste")
	}
	// .../services/api/internal/modules/core/auth/auth_integration_test.go -> raiz do monorepo
	return filepath.Clean(filepath.Join(filepath.Dir(filename), "..", "..", "..", "..", "..", ".."))
}

func startMigratedPostgresForAuth(t *testing.T) (appDSN, provisionerDSN string) {
	t.Helper()
	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Minute)
	defer cancel()

	root := authRepoRoot(t)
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

func newAuthTestHarness(t *testing.T) *authTestHarness {
	t.Helper()
	ctx := context.Background()
	appDSN, provDSN := startMigratedPostgresForAuth(t)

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

	return &authTestHarness{
		t:               t,
		appPool:         appPool,
		provisionerPool: provPool,
		idp:             newFakeAuthIDP(),
		locRegistry:     reg,
		legalCfg: platformauth.LegalDocumentsConfig{
			TermsVersion: testTermsVersion,
			TermsSHA256:  testTermsSHA256,
			DPAVersion:   testDPAVersion,
			DPASHA256:    testDPASHA256,
		},
	}
}

func (h *authTestHarness) buildServer(opts serverBuildOpts) *platformhttp.Server {
	h.t.Helper()

	logger := opts.Logger
	if logger == nil {
		var discard bytes.Buffer
		logger = logging.NewLogger(&discard, slog.LevelInfo)
	}
	limiter := opts.RateLimiter
	if limiter == nil {
		limiter = ratelimit.NewMemoryLimiter(nil)
	}
	throttleWindow := opts.ThrottleWindow
	if throttleWindow <= 0 {
		throttleWindow = 180 * time.Second
	}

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

	oidcVerifier := platformhttp.NewOIDCTokenVerifier(
		testOIDCAudience,
		[]string{testAllowedAuditSA},
		func(_ context.Context, rawToken, audience string) (platformhttp.OIDCClaims, error) {
			switch rawToken {
			case testTokenAllowedSA:
				return platformhttp.OIDCClaims{
					Email:         testAllowedAuditSA,
					EmailVerified: true,
					Subject:       "sa-allowed",
					Audience:      audience,
				}, nil
			case testTokenDeniedSA:
				return platformhttp.OIDCClaims{
					Email:         testDeniedAuditSA,
					EmailVerified: true,
					Subject:       "sa-denied",
					Audience:      audience,
				}, nil
			default:
				return platformhttp.OIDCClaims{}, errors.New("invalid oidc token")
			}
		},
	)

	sessionsRL := opts.AuthSessionsRateLimit
	if sessionsRL.Limit <= 0 {
		sessionsRL = platformhttp.RateLimitConfig{Limit: 1000, Window: time.Minute}
	}
	passwordRL := opts.AuthPasswordRateLimit
	if passwordRL.Limit <= 0 {
		passwordRL = platformhttp.RateLimitConfig{Limit: 1000, Window: time.Minute}
	}

	srv := platformhttp.NewServer(platformhttp.ServerOptions{
		AppEnv:                config.EnvLocal,
		Logger:                logger,
		Pinger:                h.appPool,
		LocalizationRegistry:  h.locRegistry,
		RateLimiter:           limiter,
		IDPVerifier:           h.idp,
		AccessContextStore:    accessStore,
		AuthService:           authSvc,
		LegalService:          authSvc,
		InternalAuthAudit:     authSvc,
		InternalTokenVerifier: oidcVerifier,
		SessionThrottleWindow: throttleWindow,
		LegalDocuments:        h.legalCfg,
		AuthSessionsRateLimit: sessionsRL,
		AuthPasswordRateLimit: passwordRL,
	})

	// Rotas sintéticas /api/v1/_test/* registradas EXCLUSIVAMENTE neste arquivo *_test.go
	// (nunca montadas em cmd/api nem exportadas por cmd/openapi-gen).
	if opts.MountTestRoutes {
		authMW := platformhttp.AuthMiddleware(srv.API, h.idp, logger)
		accessMW := platformhttp.AccessContextMiddleware(srv.API, platformhttp.AccessContextMiddlewareConfig{
			Store:          accessStore,
			ThrottleWindow: throttleWindow,
			LegalConfig:    h.legalCfg,
			AppEnv:         config.EnvLocal,
			Logger:         logger,
		})

		type testOKOutput struct {
			Body struct {
				OK bool `json:"ok"`
			}
		}

		huma.Register(srv.API, huma.Operation{
			OperationID: "test-operational-mutation",
			Method:      http.MethodPost,
			Path:        "/api/v1/_test/operational-mutation",
			Hidden:      true,
			Middlewares: huma.Middlewares{
				authMW,
				accessMW,
				platformhttp.RequireModule(srv.API, "MOD-CORE", logger),
			},
		}, func(_ context.Context, _ *struct{}) (*testOKOutput, error) {
			out := &testOKOutput{}
			out.Body.OK = true
			return out, nil
		})

		huma.Register(srv.API, huma.Operation{
			OperationID: "test-legal-export-allowlist",
			Method:      http.MethodPost,
			Path:        "/api/v1/_test/legal-export-allowlist",
			Hidden:      true,
			Metadata: map[string]any{
				platformhttp.MetadataAllowInReadOnly: true,
			},
			Middlewares: huma.Middlewares{
				authMW,
				accessMW,
				platformhttp.RequireModule(srv.API, "MOD-CORE", logger),
			},
		}, func(_ context.Context, _ *struct{}) (*testOKOutput, error) {
			out := &testOKOutput{}
			out.Body.OK = true
			return out, nil
		})

		huma.Register(srv.API, huma.Operation{
			OperationID: "test-mod-fin-probe",
			Method:      http.MethodGet,
			Path:        "/api/v1/_test/mod-fin-probe",
			Hidden:      true,
			Middlewares: huma.Middlewares{
				authMW,
				accessMW,
				platformhttp.RequireModule(srv.API, "MOD-FIN", logger),
			},
		}, func(_ context.Context, _ *struct{}) (*testOKOutput, error) {
			out := &testOKOutput{}
			out.Body.OK = true
			return out, nil
		})
	}

	return srv
}

func (h *authTestHarness) seedTenant(opts seedTenantOptions) seededTenant {
	h.t.Helper()
	ctx := context.Background()

	if opts.Status == "" {
		opts.Status = platformauth.TenantStatusActive
	}
	if opts.CountryCode == "" {
		opts.CountryCode = "BR"
	}
	if opts.DefaultLocale == "" {
		opts.DefaultLocale = "pt-BR"
	}
	if opts.CurrencyCode == "" {
		opts.CurrencyCode = "BRL"
	}
	if opts.Timezone == "" {
		opts.Timezone = "America/Sao_Paulo"
	}
	if opts.UnitName == "" {
		opts.UnitName = "Unidade Matriz"
	}
	if opts.ClinicTradeName == "" {
		opts.ClinicTradeName = "Clínica Sorriso"
	}
	if opts.InactivityTimeoutMin <= 0 {
		opts.InactivityTimeoutMin = 30
	}
	if opts.PasswordPolicyJSON == "" {
		opts.PasswordPolicyJSON = `{"min_length":10,"require_uppercase":true,"require_lowercase":true,"require_digit":true,"require_special":true}`
	}
	if opts.Modules == nil {
		opts.Modules = map[string]bool{
			"MOD-CORE":   true,
			"MOD-PAC":    true,
			"MOD-AGE":    true,
			"MOD-LOC-BR": true,
			"MOD-FIN":    false,
		}
	}

	tenantID := uuid.Must(uuid.NewV7())
	unitID := uuid.Must(uuid.NewV7())
	adminRoleID := uuid.Must(uuid.NewV7())
	receptionRoleID := uuid.Must(uuid.NewV7())

	planLimitsJSON := `{"max_active_dentists":5,"max_active_users":10,"max_units":2,"max_storage_bytes":5368709120}`

	_, err := h.provisionerPool.Exec(ctx, `
		INSERT INTO tenants (
			id, slug, plan_code, plan_limits_json, storage_used_bytes, status, entity_type,
			country_code, default_locale, currency_code, data_region,
			password_policy_json, password_expiration_days
		) VALUES (
			$1, $2, 'CLINICA', $3::jsonb, 0, $4, 'ORGANIZATION',
			$5, $6, $7, 'southamerica-east1',
			$8::jsonb, $9
		)
	`, tenantID, "cli-"+tenantID.String(), planLimitsJSON, opts.Status,
		opts.CountryCode, opts.DefaultLocale, opts.CurrencyCode,
		opts.PasswordPolicyJSON, opts.PasswordExpirationDays)
	if err != nil {
		h.t.Fatalf("falha ao criar tenant de teste: %v", err)
	}

	_, err = h.provisionerPool.Exec(ctx, `
		INSERT INTO units (
			tenant_id, id, name, is_default, country_code, locale, currency_code,
			timezone, slot_minutes, default_appt_minutes, inactivity_timeout_min, status
		) VALUES (
			$1, $2, $3, true, $4, $5, $6,
			$7, 30, 30, $8, 'ACTIVE'
		)
	`, tenantID, unitID, opts.UnitName, opts.CountryCode, opts.DefaultLocale, opts.CurrencyCode, opts.Timezone, opts.InactivityTimeoutMin)
	if err != nil {
		h.t.Fatalf("falha ao criar unidade default de teste: %v", err)
	}

	_, err = h.provisionerPool.Exec(ctx, `
		INSERT INTO clinic_profiles (tenant_id, unit_id, legal_name, trade_name)
		VALUES ($1, $2, $3, $4)
	`, tenantID, unitID, opts.ClinicTradeName+" Ltda", opts.ClinicTradeName)
	if err != nil {
		h.t.Fatalf("falha ao criar clinic_profiles de teste: %v", err)
	}

	for modCode, active := range opts.Modules {
		_, err = h.provisionerPool.Exec(ctx, `
			INSERT INTO tenant_entitlements (tenant_id, module_code, contracted_enabled, operational_enabled)
			VALUES ($1, $2, $3, $3)
		`, tenantID, modCode, active)
		if err != nil {
			h.t.Fatalf("falha ao inserir entitlement %s: %v", modCode, err)
		}
	}

	// Roles: ADMIN e RECEPTIONIST
	_, err = h.provisionerPool.Exec(ctx, `
		INSERT INTO roles (tenant_id, id, code, name, is_system, data_scope, can_view_clinical_data)
		VALUES
			($1, $2, 'ADMIN', 'Administrador', true, 'TENANT', true),
			($1, $3, 'RECEPTIONIST', 'Recepção', true, 'UNIT', false)
	`, tenantID, adminRoleID, receptionRoleID)
	if err != nil {
		h.t.Fatalf("falha ao criar roles de teste: %v", err)
	}

	adminPerms := [][3]string{
		{"MOD-CORE", "clinic", "view"},
		{"MOD-CORE", "clinic", "edit"},
		{"MOD-CORE", "clinic", "configure"},
		{"MOD-CORE", "users", "view"},
		{"MOD-CORE", "audit", "view"},
		{"MOD-PAC", "records", "view"},
		{"MOD-PAC", "records", "export"},
	}
	for _, p := range adminPerms {
		_, err = h.provisionerPool.Exec(ctx, `
			INSERT INTO role_permissions (tenant_id, role_id, module_code, resource, action)
			VALUES ($1, $2, $3, $4, $5)
		`, tenantID, adminRoleID, p[0], p[1], p[2])
		if err != nil {
			h.t.Fatalf("falha ao inserir permissão ADMIN %v: %v", p, err)
		}
	}

	receptionPerms := [][3]string{
		{"MOD-CORE", "clinic", "view"},
		{"MOD-PAC", "records", "view"},
	}
	for _, p := range receptionPerms {
		_, err = h.provisionerPool.Exec(ctx, `
			INSERT INTO role_permissions (tenant_id, role_id, module_code, resource, action)
			VALUES ($1, $2, $3, $4, $5)
		`, tenantID, receptionRoleID, p[0], p[1], p[2])
		if err != nil {
			h.t.Fatalf("falha ao inserir permissão RECEPTIONIST %v: %v", p, err)
		}
	}

	return seededTenant{
		TenantID:        tenantID,
		DefaultUnitID:   unitID,
		AdminRoleID:     adminRoleID,
		ReceptionRoleID: receptionRoleID,
	}
}

func (h *authTestHarness) seedExtraUnit(tenantID uuid.UUID, name string) uuid.UUID {
	h.t.Helper()
	unitID := uuid.Must(uuid.NewV7())
	_, err := h.provisionerPool.Exec(context.Background(), `
		INSERT INTO units (
			tenant_id, id, name, is_default, timezone, inactivity_timeout_min, status
		) VALUES ($1, $2, $3, false, 'America/Sao_Paulo', 30, 'ACTIVE')
	`, tenantID, unitID, name)
	if err != nil {
		h.t.Fatalf("falha ao criar unidade extra %q: %v", name, err)
	}
	return unitID
}

func (h *authTestHarness) seedUser(opts seedUserOptions) seededUser {
	h.t.Helper()
	ctx := context.Background()

	userID := uuid.Must(uuid.NewV7())
	fbUID := "fb_" + userID.String()
	email := opts.Email
	if email == "" {
		email = fmt.Sprintf("user-%s@clinica.local", userID.String())
	}
	fullName := opts.FullName
	if fullName == "" {
		fullName = "Dra. Ana Paula"
	}
	status := opts.Status
	if status == "" {
		status = platformauth.UserStatusActive
	}

	_, err := h.provisionerPool.Exec(ctx, `
		INSERT INTO users (
			tenant_id, id, firebase_uid, role_id, default_unit_id,
			full_name, display_name, email, preferred_locale,
			is_dentist, status, activated_at, password_changed_at
		) VALUES (
			$1, $2, $3, $4, $5,
			$6, $7, $8, $9,
			true, $10, $11, $12
		)
	`, opts.TenantID, userID, fbUID, opts.RoleID, opts.UnitID,
		fullName, fullName, email, opts.PreferredLocale,
		status, opts.ActivatedAt, opts.PasswordChangedAt)
	if err != nil {
		h.t.Fatalf("falha ao criar usuário de teste %q: %v", email, err)
	}

	if opts.LinkUnit {
		_, err = h.provisionerPool.Exec(ctx, `
			INSERT INTO user_units (tenant_id, user_id, unit_id) VALUES ($1, $2, $3)
		`, opts.TenantID, userID, opts.UnitID)
		if err != nil {
			h.t.Fatalf("falha ao vincular user_units: %v", err)
		}
	}

	token := "tok_" + userID.String()
	h.idp.registerToken(token, idp.VerifiedIDToken{
		FirebaseUID:   fbUID,
		Email:         email,
		EmailVerified: opts.EmailVerified,
		TenantID:      opts.TenantID.String(),
		UserID:        userID.String(),
	})

	return seededUser{
		UserID:      userID,
		TenantID:    opts.TenantID,
		UnitID:      opts.UnitID,
		RoleID:      opts.RoleID,
		FirebaseUID: fbUID,
		Email:       email,
		Token:       token,
	}
}

func (h *authTestHarness) seedAcceptedLegalDocs(tenantID, acceptedByUserID uuid.UUID) {
	h.t.Helper()
	ctx := context.Background()
	for _, doc := range h.legalCfg.CurrentDocuments() {
		_, err := h.provisionerPool.Exec(ctx, `
			INSERT INTO tenant_legal_acceptances (
				tenant_id, id, document_type, document_version, document_sha256,
				accepted_by_user_id, accepted_at, ip_address, user_agent
			) VALUES ($1, $2, $3, $4, $5, $6, now(), '127.0.0.1', 'seed-test')
		`, tenantID, uuid.Must(uuid.NewV7()), doc.DocumentType, doc.DocumentVersion, doc.DocumentSHA256, acceptedByUserID)
		if err != nil {
			h.t.Fatalf("falha ao semear aceite legal %s: %v", doc.DocumentType, err)
		}
	}
}

func (h *authTestHarness) seedSession(tenantID, userID, unitID uuid.UUID, lastSeenAt, expiresAt time.Time, revokedAt *time.Time) uuid.UUID {
	h.t.Helper()
	sessionID := uuid.Must(uuid.NewV7())
	err := db.WithTenantTx(context.Background(), h.appPool, tenantID, func(ctx context.Context, tx pgx.Tx) error {
		_, execErr := tx.Exec(ctx, `
			INSERT INTO user_sessions (
				tenant_id, id, user_id, unit_id, ip_address, user_agent,
				created_at, last_seen_at, expires_at, revoked_at
			) VALUES ($1, $2, $3, $4, '127.0.0.1', 'seed-session', $5, $6, $7, $8)
		`, tenantID, sessionID, userID, unitID, lastSeenAt, lastSeenAt, expiresAt, revokedAt)
		return execErr
	})
	if err != nil {
		h.t.Fatalf("falha ao semear user_sessions: %v", err)
	}
	return sessionID
}

func doJSONRequest(srv *platformhttp.Server, method, path, bearerToken, sessionID, unitID, body string, extraHeaders map[string]string) *httptest.ResponseRecorder {
	var reader *strings.Reader
	if body != "" {
		reader = strings.NewReader(body)
	}
	var req *http.Request
	if reader != nil {
		req = httptest.NewRequestWithContext(context.Background(), method, path, reader)
		req.Header.Set("Content-Type", "application/json")
	} else {
		req = httptest.NewRequestWithContext(context.Background(), method, path, http.NoBody)
	}
	req.RemoteAddr = "203.0.113.10:54321"
	if bearerToken != "" {
		req.Header.Set("Authorization", "Bearer "+bearerToken)
	}
	if sessionID != "" {
		req.Header.Set("X-Session-Id", sessionID)
	}
	if unitID != "" {
		req.Header.Set("X-Unit-Id", unitID)
	}
	for k, v := range extraHeaders {
		req.Header.Set(k, v)
	}

	rec := httptest.NewRecorder()
	srv.Router.ServeHTTP(rec, req)
	return rec
}

func assertProblemCode(t *testing.T, rec *httptest.ResponseRecorder, expectedStatus int, expectedCode string) map[string]any {
	t.Helper()
	if rec.Code != expectedStatus {
		t.Fatalf("esperava status HTTP %d, obteve %d (body: %s)", expectedStatus, rec.Code, rec.Body.String())
	}
	ct := rec.Header().Get("Content-Type")
	if !strings.HasPrefix(ct, "application/problem+json") {
		t.Fatalf("esperava Content-Type application/problem+json, obteve %q (body: %s)", ct, rec.Body.String())
	}
	var payload map[string]any
	if err := json.Unmarshal(rec.Body.Bytes(), &payload); err != nil {
		t.Fatalf("corpo RFC 9457 inválido: %v (body: %s)", err, rec.Body.String())
	}
	if gotCode, _ := payload["code"].(string); gotCode != expectedCode {
		t.Fatalf("esperava code=%q, obteve %q (body: %s)", expectedCode, gotCode, rec.Body.String())
	}
	if statusVal, ok := payload["status"].(float64); !ok || int(statusVal) != expectedStatus {
		t.Fatalf("esperava status=%d no corpo RFC 9457, obteve %v", expectedStatus, payload["status"])
	}
	return payload
}

func TestAuthSessionsGatesAndLegalAcceptances(t *testing.T) {
	h := newAuthTestHarness(t)

	// =========================================================================
	// CA-01 — POST /api/v1/auth/sessions cria sessão e retorna bootstrap completo
	// =========================================================================
	t.Run("CA-01_post_auth_sessions_cria_sessao_e_retorna_bootstrap_completo", func(t *testing.T) {
		srv := h.buildServer(serverBuildOpts{})
		ten := h.seedTenant(seedTenantOptions{
			Status:               platformauth.TenantStatusActive,
			CountryCode:          "BR",
			DefaultLocale:        "pt-BR",
			CurrencyCode:         "BRL",
			Timezone:             "America/Sao_Paulo",
			UnitName:             "Matriz Centro",
			ClinicTradeName:      "Sorriso BR",
			InactivityTimeoutMin: 25,
		})
		now := time.Now().UTC()
		usr := h.seedUser(seedUserOptions{
			TenantID:          ten.TenantID,
			UnitID:            ten.DefaultUnitID,
			RoleID:            ten.AdminRoleID,
			Status:            platformauth.UserStatusActive,
			ActivatedAt:       &now,
			PasswordChangedAt: &now,
			EmailVerified:     true,
			LinkUnit:          true,
		})
		h.seedAcceptedLegalDocs(ten.TenantID, usr.UserID)

		rec := doJSONRequest(srv, http.MethodPost, "/api/v1/auth/sessions", usr.Token, "", "", "", nil)
		if rec.Code != http.StatusCreated {
			t.Fatalf("esperava 201 Created, obteve %d (body: %s)", rec.Code, rec.Body.String())
		}

		var body platformauth.SessionBootstrap
		if err := json.Unmarshal(rec.Body.Bytes(), &body); err != nil {
			t.Fatalf("JSON de bootstrap inválido: %v (body: %s)", err, rec.Body.String())
		}

		if body.SessionID == uuid.Nil {
			t.Fatal("esperava session_id não nulo no bootstrap")
		}
		if body.TenantID != ten.TenantID {
			t.Fatalf("tenant_id=%s, esperava %s", body.TenantID, ten.TenantID)
		}
		if body.User.ID != usr.UserID || body.User.RoleCode != "ADMIN" {
			t.Fatalf("user inesperado no bootstrap: %+v", body.User)
		}
		if body.TenantStatus != platformauth.TenantStatusActive {
			t.Fatalf("tenant_status=%q, esperava ACTIVE", body.TenantStatus)
		}
		if body.PasswordExpired {
			t.Fatal("esperava password_expired = false")
		}
		if len(body.PendingLegalAcceptances) != 0 {
			t.Fatalf("esperava pending_legal_acceptances vazio, obteve %+v", body.PendingLegalAcceptances)
		}
		if body.PlanLimits.MaxActiveDentists == nil || *body.PlanLimits.MaxActiveDentists != 5 {
			t.Fatalf("plan_limits inesperado: %+v", body.PlanLimits)
		}
		if body.CountryCode != "BR" || body.Locale != "pt-BR" || body.CurrencyCode != "BRL" || body.Timezone != "America/Sao_Paulo" {
			t.Fatalf("parâmetros regionais inesperados: country=%q locale=%q currency=%q tz=%q",
				body.CountryCode, body.Locale, body.CurrencyCode, body.Timezone)
		}
		if body.UserPreferredLocale != nil {
			t.Fatalf("esperava user_preferred_locale=nil, obteve %q", *body.UserPreferredLocale)
		}
		if body.EffectiveUILocale != "pt-BR" {
			t.Fatalf("effective_ui_locale=%q, esperava pt-BR", body.EffectiveUILocale)
		}
		if body.Localization.CountryCode != "BR" || body.Localization.ModuleCode != "MOD-LOC-BR" || body.Localization.IsGenericFallback {
			t.Fatalf("localization inesperado: %+v", body.Localization)
		}
		if !slices.Contains(body.EnabledModules, "MOD-CORE") || !slices.Contains(body.EnabledModules, "MOD-LOC-BR") {
			t.Fatalf("enabled_modules inesperado: %v", body.EnabledModules)
		}
		if !slices.Contains(body.Permissions, "core:clinic:configure") || !slices.Contains(body.Permissions, "core:clinic:view") {
			t.Fatalf("permissions inesperado: %v", body.Permissions)
		}
		if body.Unit.ID != ten.DefaultUnitID || body.Unit.Name != "Matriz Centro" || body.Unit.ClinicName != "Sorriso BR" || body.Unit.InactivityTimeoutMin != 25 {
			t.Fatalf("unit inesperado no bootstrap: %+v", body.Unit)
		}

		// Verifica persistência real em user_sessions e audit_logs sob RLS.
		err := db.WithTenantTx(context.Background(), h.appPool, ten.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
			var sessionCount int
			if qErr := tx.QueryRow(txCtx, `
				SELECT count(*) FROM user_sessions
				WHERE tenant_id = $1 AND id = $2 AND user_id = $3 AND revoked_at IS NULL
			`, ten.TenantID, body.SessionID, usr.UserID).Scan(&sessionCount); qErr != nil {
				return qErr
			}
			if sessionCount != 1 {
				t.Fatalf("esperava 1 sessão ativa em user_sessions para %s, obteve %d", body.SessionID, sessionCount)
			}

			var loginAuditCount int
			if qErr := tx.QueryRow(txCtx, `
				SELECT count(*) FROM audit_logs
				WHERE tenant_id = $1 AND actor_user_id = $2 AND action_type = 'LOGIN' AND entity_id = $3
			`, ten.TenantID, usr.UserID, body.SessionID).Scan(&loginAuditCount); qErr != nil {
				return qErr
			}
			if loginAuditCount != 1 {
				t.Fatalf("esperava 1 evento LOGIN em audit_logs para sessão %s, obteve %d", body.SessionID, loginAuditCount)
			}
			return nil
		})
		if err != nil {
			t.Fatalf("erro ao verificar banco em CA-01: %v", err)
		}
	})

	// =========================================================================
	// CA-02 — Primeiro acesso verificado promove usuário INVITED -> ACTIVE
	// =========================================================================
	t.Run("CA-02_primeiro_acesso_verificado_promove_INVITED_para_ACTIVE_atomicamente", func(t *testing.T) {
		srv := h.buildServer(serverBuildOpts{})
		ten := h.seedTenant(seedTenantOptions{})
		usr := h.seedUser(seedUserOptions{
			TenantID:          ten.TenantID,
			UnitID:            ten.DefaultUnitID,
			RoleID:            ten.AdminRoleID,
			Status:            platformauth.UserStatusInvited,
			ActivatedAt:       nil,
			PasswordChangedAt: nil,
			EmailVerified:     true,
			LinkUnit:          true,
		})
		h.seedAcceptedLegalDocs(ten.TenantID, usr.UserID)

		rec := doJSONRequest(srv, http.MethodPost, "/api/v1/auth/sessions", usr.Token, "", "", "", nil)
		if rec.Code != http.StatusCreated {
			t.Fatalf("esperava 201 Created, obteve %d (body: %s)", rec.Code, rec.Body.String())
		}

		var body platformauth.SessionBootstrap
		if err := json.Unmarshal(rec.Body.Bytes(), &body); err != nil {
			t.Fatalf("JSON inválido: %v", err)
		}
		if body.SessionID == uuid.Nil {
			t.Fatal("esperava session_id válido")
		}

		err := db.WithTenantTx(context.Background(), h.appPool, ten.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
			var status string
			var activatedAt, passwordChangedAt *time.Time
			if qErr := tx.QueryRow(txCtx, `
				SELECT status, activated_at, password_changed_at
				FROM users WHERE tenant_id = $1 AND id = $2
			`, ten.TenantID, usr.UserID).Scan(&status, &activatedAt, &passwordChangedAt); qErr != nil {
				return qErr
			}
			if status != platformauth.UserStatusActive {
				t.Fatalf("esperava users.status=ACTIVE, obteve %q", status)
			}
			if activatedAt == nil {
				t.Fatal("esperava users.activated_at preenchido após ativação")
			}
			if passwordChangedAt == nil {
				t.Fatal("esperava users.password_changed_at preenchido após ativação")
			}

			for _, actionType := range []string{"USER_ACTIVATED", "LOGIN"} {
				var count int
				if qErr := tx.QueryRow(txCtx, `
					SELECT count(*) FROM audit_logs
					WHERE tenant_id = $1 AND actor_user_id = $2 AND action_type = $3
				`, ten.TenantID, usr.UserID, actionType).Scan(&count); qErr != nil {
					return qErr
				}
				if count != 1 {
					t.Fatalf("esperava 1 evento %s em audit_logs, obteve %d", actionType, count)
				}
			}
			return nil
		})
		if err != nil {
			t.Fatalf("erro ao verificar banco em CA-02: %v", err)
		}
	})

	// =========================================================================
	// CA-03 — Bootstrap exige email_verified = true para INVITED e ACTIVE
	// =========================================================================
	t.Run("CA-03_bootstrap_exige_email_verified_para_INVITED_e_ACTIVE", func(t *testing.T) {
		srv := h.buildServer(serverBuildOpts{})
		for _, initialStatus := range []string{platformauth.UserStatusInvited, platformauth.UserStatusActive} {
			t.Run("status_"+initialStatus, func(t *testing.T) {
				ten := h.seedTenant(seedTenantOptions{})
				var activatedAt *time.Time
				if initialStatus == platformauth.UserStatusActive {
					now := time.Now().UTC()
					activatedAt = &now
				}
				usr := h.seedUser(seedUserOptions{
					TenantID:      ten.TenantID,
					UnitID:        ten.DefaultUnitID,
					RoleID:        ten.AdminRoleID,
					Status:        initialStatus,
					ActivatedAt:   activatedAt,
					EmailVerified: false,
					LinkUnit:      true,
				})

				rec := doJSONRequest(srv, http.MethodPost, "/api/v1/auth/sessions", usr.Token, "", "", "", nil)
				assertProblemCode(t, rec, http.StatusForbidden, "EMAIL_NOT_VERIFIED")

				err := db.WithTenantTx(context.Background(), h.appPool, ten.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
					var sessions int
					if qErr := tx.QueryRow(txCtx, `SELECT count(*) FROM user_sessions WHERE tenant_id = $1 AND user_id = $2`, ten.TenantID, usr.UserID).Scan(&sessions); qErr != nil {
						return qErr
					}
					if sessions != 0 {
						t.Fatalf("nenhuma sessão deveria ser criada com email_verified=false, obteve %d", sessions)
					}
					var dbStatus string
					if qErr := tx.QueryRow(txCtx, `SELECT status FROM users WHERE tenant_id = $1 AND id = $2`, ten.TenantID, usr.UserID).Scan(&dbStatus); qErr != nil {
						return qErr
					}
					if dbStatus != initialStatus {
						t.Fatalf("status do usuário mudou indevidamente de %q para %q", initialStatus, dbStatus)
					}
					return nil
				})
				if err != nil {
					t.Fatalf("erro ao verificar banco em CA-03: %v", err)
				}
			})
		}
	})

	// =========================================================================
	// CA-04 — GET /api/v1/auth/me ignora spoofing e resolve locale efetivo
	// =========================================================================
	t.Run("CA-04_get_auth_me_ignora_spoofing_e_resolve_localization_no_locale_efetivo", func(t *testing.T) {
		srv := h.buildServer(serverBuildOpts{})
		ten := h.seedTenant(seedTenantOptions{
			CountryCode:          "BR",
			DefaultLocale:        "pt-BR",
			CurrencyCode:         "BRL",
			UnitName:             "Unidade Sul",
			ClinicTradeName:      "Odonto Sul",
			InactivityTimeoutMin: 20,
		})
		prefLocale := "en-US"
		now := time.Now().UTC()
		usr := h.seedUser(seedUserOptions{
			TenantID:          ten.TenantID,
			UnitID:            ten.DefaultUnitID,
			RoleID:            ten.ReceptionRoleID, // Recepcionista — prova que ?role=ADMIN é ignorado
			Status:            platformauth.UserStatusActive,
			PreferredLocale:   &prefLocale,
			ActivatedAt:       &now,
			PasswordChangedAt: &now,
			EmailVerified:     true,
			LinkUnit:          true,
		})
		h.seedAcceptedLegalDocs(ten.TenantID, usr.UserID)
		sessID := h.seedSession(ten.TenantID, usr.UserID, ten.DefaultUnitID, now, now.Add(12*time.Hour), nil)

		spoofedPath := "/api/v1/auth/me?tenant_id=0195c8a1-0000-7000-8000-999999999999&role=ADMIN"
		rec := doJSONRequest(srv, http.MethodGet, spoofedPath, usr.Token, sessID.String(), "", "", nil)
		if rec.Code != http.StatusOK {
			t.Fatalf("esperava 200 OK, obteve %d (body: %s)", rec.Code, rec.Body.String())
		}

		var body platformauth.SessionBootstrap
		if err := json.Unmarshal(rec.Body.Bytes(), &body); err != nil {
			t.Fatalf("JSON inválido: %v", err)
		}
		if body.TenantID != ten.TenantID {
			t.Fatalf("tenant_id sofreu spoofing: obteve %s, esperava %s", body.TenantID, ten.TenantID)
		}
		if body.User.ID != usr.UserID || body.User.RoleCode != "RECEPTIONIST" {
			t.Fatalf("user/role sofreu spoofing: %+v", body.User)
		}
		if slices.Contains(body.Permissions, "core:clinic:configure") {
			t.Fatalf("recepcionista não deveria possuir core:clinic:configure: %v", body.Permissions)
		}
		if !slices.Contains(body.Permissions, "core:clinic:view") {
			t.Fatalf("esperava core:clinic:view nas permissões da recepcionista: %v", body.Permissions)
		}
		if body.UserPreferredLocale == nil || *body.UserPreferredLocale != "en-US" {
			t.Fatalf("esperava user_preferred_locale=en-US, obteve %v", body.UserPreferredLocale)
		}
		if body.EffectiveUILocale != "en-US" {
			t.Fatalf("esperava effective_ui_locale=en-US, obteve %q", body.EffectiveUILocale)
		}
		if body.Localization.CountryCode != "BR" || body.Localization.ModuleCode != "MOD-LOC-BR" {
			t.Fatalf("localization inesperado para tenant BR: %+v", body.Localization)
		}
		if body.Unit.ID != ten.DefaultUnitID || body.Unit.Name != "Unidade Sul" || body.Unit.ClinicName != "Odonto Sul" || body.Unit.InactivityTimeoutMin != 20 {
			t.Fatalf("unit inesperado: %+v", body.Unit)
		}
	})

	// =========================================================================
	// CA-05 — Write-throttling de user_sessions.last_seen_at (180s)
	// =========================================================================
	t.Run("CA-05_write_throttling_de_last_seen_at", func(t *testing.T) {
		srv := h.buildServer(serverBuildOpts{ThrottleWindow: 180 * time.Second})
		cases := []struct {
			name          string
			ageSeconds    int
			expectUpdated bool
		}{
			{name: "30s_inalterado", ageSeconds: 30, expectUpdated: false},
			{name: "360s_atualizado", ageSeconds: 360, expectUpdated: true},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				ten := h.seedTenant(seedTenantOptions{InactivityTimeoutMin: 60})
				now := time.Now().UTC().Truncate(time.Microsecond)
				usr := h.seedUser(seedUserOptions{
					TenantID:          ten.TenantID,
					UnitID:            ten.DefaultUnitID,
					RoleID:            ten.AdminRoleID,
					Status:            platformauth.UserStatusActive,
					ActivatedAt:       &now,
					PasswordChangedAt: &now,
					EmailVerified:     true,
					LinkUnit:          true,
				})
				h.seedAcceptedLegalDocs(ten.TenantID, usr.UserID)
				initialLastSeen := now.Add(-time.Duration(tc.ageSeconds) * time.Second)
				sessID := h.seedSession(ten.TenantID, usr.UserID, ten.DefaultUnitID, initialLastSeen, now.Add(12*time.Hour), nil)

				var before time.Time
				if err := db.WithTenantTx(context.Background(), h.appPool, ten.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
					return tx.QueryRow(txCtx, `SELECT last_seen_at FROM user_sessions WHERE tenant_id = $1 AND id = $2`, ten.TenantID, sessID).Scan(&before)
				}); err != nil {
					t.Fatalf("falha ao ler last_seen_at inicial: %v", err)
				}

				rec := doJSONRequest(srv, http.MethodGet, "/api/v1/auth/me", usr.Token, sessID.String(), "", "", nil)
				if rec.Code != http.StatusOK {
					t.Fatalf("esperava 200 OK, obteve %d (body: %s)", rec.Code, rec.Body.String())
				}

				var after time.Time
				if err := db.WithTenantTx(context.Background(), h.appPool, ten.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
					return tx.QueryRow(txCtx, `SELECT last_seen_at FROM user_sessions WHERE tenant_id = $1 AND id = $2`, ten.TenantID, sessID).Scan(&after)
				}); err != nil {
					t.Fatalf("falha ao ler last_seen_at final: %v", err)
				}

				if tc.expectUpdated && !after.After(before) {
					t.Fatalf("esperava last_seen_at atualizado após %ds (before=%s after=%s)", tc.ageSeconds, before, after)
				}
				if !tc.expectUpdated && !after.Equal(before) {
					t.Fatalf("esperava last_seen_at inalterado dentro da janela de throttling (before=%s after=%s)", before, after)
				}
			})
		}
	})

	// =========================================================================
	// CA-06 — DELETE /api/v1/auth/sessions/current revoga só a sessão atual
	// =========================================================================
	t.Run("CA-06_delete_sessions_current_revoga_somente_sessao_atual_e_grava_LOGOUT", func(t *testing.T) {
		h.idp.resetCalls()
		srv := h.buildServer(serverBuildOpts{})
		ten := h.seedTenant(seedTenantOptions{})
		now := time.Now().UTC()
		usr := h.seedUser(seedUserOptions{
			TenantID:          ten.TenantID,
			UnitID:            ten.DefaultUnitID,
			RoleID:            ten.AdminRoleID,
			Status:            platformauth.UserStatusActive,
			ActivatedAt:       &now,
			PasswordChangedAt: &now,
			EmailVerified:     true,
			LinkUnit:          true,
		})
		h.seedAcceptedLegalDocs(ten.TenantID, usr.UserID)
		sessA := h.seedSession(ten.TenantID, usr.UserID, ten.DefaultUnitID, now, now.Add(12*time.Hour), nil)
		sessB := h.seedSession(ten.TenantID, usr.UserID, ten.DefaultUnitID, now, now.Add(12*time.Hour), nil)

		rec := doJSONRequest(srv, http.MethodDelete, "/api/v1/auth/sessions/current", usr.Token, sessA.String(), "", "", nil)
		if rec.Code != http.StatusNoContent {
			t.Fatalf("esperava 204 No Content, obteve %d (body: %s)", rec.Code, rec.Body.String())
		}

		if revokes := h.idp.snapshotRevokeCalls(); len(revokes) != 0 {
			t.Fatalf("logout de sessão única não deveria chamar RevokeRefreshTokens no IdP, obteve %v", revokes)
		}

		err := db.WithTenantTx(context.Background(), h.appPool, ten.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
			var revA, revB *time.Time
			if qErr := tx.QueryRow(txCtx, `SELECT revoked_at FROM user_sessions WHERE tenant_id = $1 AND id = $2`, ten.TenantID, sessA).Scan(&revA); qErr != nil {
				return qErr
			}
			if qErr := tx.QueryRow(txCtx, `SELECT revoked_at FROM user_sessions WHERE tenant_id = $1 AND id = $2`, ten.TenantID, sessB).Scan(&revB); qErr != nil {
				return qErr
			}
			if revA == nil {
				t.Fatal("esperava sessao-A revogada (revoked_at preenchido)")
			}
			if revB != nil {
				t.Fatalf("esperava sessao-B ainda ativa, obteve revoked_at=%s", revB)
			}

			var logoutCount int
			if qErr := tx.QueryRow(txCtx, `
				SELECT count(*) FROM audit_logs
				WHERE tenant_id = $1 AND actor_user_id = $2 AND action_type = 'LOGOUT' AND entity_id = $3
			`, ten.TenantID, usr.UserID, sessA).Scan(&logoutCount); qErr != nil {
				return qErr
			}
			if logoutCount != 1 {
				t.Fatalf("esperava 1 evento LOGOUT vinculado à sessao-A, obteve %d", logoutCount)
			}
			return nil
		})
		if err != nil {
			t.Fatalf("erro ao verificar banco em CA-06: %v", err)
		}
	})

	// =========================================================================
	// CA-07 — Sessão expirada por inatividade ou expires_at retorna 401 SESSION_REVOKED
	// =========================================================================
	t.Run("CA-07_sessao_expirada_por_inatividade_ou_expires_at_retorna_401_SESSION_REVOKED", func(t *testing.T) {
		srv := h.buildServer(serverBuildOpts{})
		now := time.Now().UTC()

		cases := []struct {
			name       string
			lastSeenAt time.Time
			expiresAt  time.Time
		}{
			{
				name:       "last_seen_at_ha_45_minutos",
				lastSeenAt: now.Add(-45 * time.Minute),
				expiresAt:  now.Add(12 * time.Hour),
			},
			{
				name:       "expires_at_no_passado",
				lastSeenAt: now.Add(-1 * time.Minute),
				expiresAt:  now.Add(-1 * time.Minute),
			},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				ten := h.seedTenant(seedTenantOptions{InactivityTimeoutMin: 30})
				usr := h.seedUser(seedUserOptions{
					TenantID:          ten.TenantID,
					UnitID:            ten.DefaultUnitID,
					RoleID:            ten.AdminRoleID,
					Status:            platformauth.UserStatusActive,
					ActivatedAt:       &now,
					PasswordChangedAt: &now,
					EmailVerified:     true,
					LinkUnit:          true,
				})
				h.seedAcceptedLegalDocs(ten.TenantID, usr.UserID)
				sessID := h.seedSession(ten.TenantID, usr.UserID, ten.DefaultUnitID, tc.lastSeenAt, tc.expiresAt, nil)

				rec := doJSONRequest(srv, http.MethodGet, "/api/v1/auth/me", usr.Token, sessID.String(), "", "", nil)
				assertProblemCode(t, rec, http.StatusUnauthorized, "SESSION_REVOKED")
			})
		}
	})

	// =========================================================================
	// CA-08 — PUT /api/v1/auth/password rejeita senha fora da política sem chamar IdP nem vazar em logs
	// =========================================================================
	t.Run("CA-08_put_auth_password_rejeita_senha_fraca_sem_chamar_idp_nem_vazar_em_logs", func(t *testing.T) {
		invalidPasswords := []string{
			"Ab1!short",
			"SenhaForteSemNumero!",
			"SenhaForte1234",
		}

		for _, badPwd := range invalidPasswords {
			t.Run("senha_"+badPwd, func(t *testing.T) {
				h.idp.resetCalls()
				var logBuf bytes.Buffer
				srv := h.buildServer(serverBuildOpts{
					Logger: logging.NewLogger(&logBuf, slog.LevelDebug),
				})
				ten := h.seedTenant(seedTenantOptions{
					PasswordPolicyJSON: `{"min_length":10,"require_uppercase":true,"require_lowercase":true,"require_digit":true,"require_special":true}`,
				})
				now := time.Now().UTC()
				usr := h.seedUser(seedUserOptions{
					TenantID:          ten.TenantID,
					UnitID:            ten.DefaultUnitID,
					RoleID:            ten.AdminRoleID,
					Status:            platformauth.UserStatusActive,
					ActivatedAt:       &now,
					PasswordChangedAt: &now,
					EmailVerified:     true,
					LinkUnit:          true,
				})
				h.seedAcceptedLegalDocs(ten.TenantID, usr.UserID)
				sessID := h.seedSession(ten.TenantID, usr.UserID, ten.DefaultUnitID, now, now.Add(12*time.Hour), nil)

				payload := fmt.Sprintf(`{"new_password":%q}`, badPwd)
				rec := doJSONRequest(srv, http.MethodPut, "/api/v1/auth/password", usr.Token, sessID.String(), "", payload, nil)
				assertProblemCode(t, rec, http.StatusUnprocessableEntity, "VALIDATION_ERROR")

				if calls := h.idp.snapshotUpdateCalls(); len(calls) != 0 {
					t.Fatalf("IdP não deveria ser chamado para senha fraca, obteve %d chamada(s)", len(calls))
				}
				if strings.Contains(logBuf.String(), badPwd) {
					t.Fatalf("senha em claro vazou na saída do logger slog: %s", logBuf.String())
				}
				if strings.Contains(rec.Body.String(), badPwd) {
					t.Fatalf("senha em claro vazou na resposta RFC 9457: %s", rec.Body.String())
				}
			})
		}
	})

	// =========================================================================
	// CA-09 — PUT /api/v1/auth/password válido atualiza senha, renova password_changed_at, revoga demais sessões e audita
	// =========================================================================
	t.Run("CA-09_put_auth_password_valido_atualiza_renova_revoga_demais_sessoes_e_audita", func(t *testing.T) {
		h.idp.resetCalls()
		var logBuf bytes.Buffer
		srv := h.buildServer(serverBuildOpts{
			Logger: logging.NewLogger(&logBuf, slog.LevelDebug),
		})
		expDays := 90
		ten := h.seedTenant(seedTenantOptions{
			PasswordExpirationDays: &expDays,
		})
		now := time.Now().UTC()
		expiredAt := now.Add(-120 * 24 * time.Hour)
		usr := h.seedUser(seedUserOptions{
			TenantID:          ten.TenantID,
			UnitID:            ten.DefaultUnitID,
			RoleID:            ten.AdminRoleID,
			Status:            platformauth.UserStatusActive,
			ActivatedAt:       &expiredAt,
			PasswordChangedAt: &expiredAt,
			EmailVerified:     true,
			LinkUnit:          true,
		})
		h.seedAcceptedLegalDocs(ten.TenantID, usr.UserID)
		sessCurrent := h.seedSession(ten.TenantID, usr.UserID, ten.DefaultUnitID, now, now.Add(12*time.Hour), nil)
		sessOther := h.seedSession(ten.TenantID, usr.UserID, ten.DefaultUnitID, now, now.Add(12*time.Hour), nil)

		payload := fmt.Sprintf(`{"new_password":%q}`, testStrongPassword)
		rec := doJSONRequest(srv, http.MethodPut, "/api/v1/auth/password", usr.Token, sessCurrent.String(), "", payload, nil)
		if rec.Code != http.StatusNoContent {
			t.Fatalf("esperava 204 No Content, obteve %d (body: %s)", rec.Code, rec.Body.String())
		}

		updateCalls := h.idp.snapshotUpdateCalls()
		if len(updateCalls) != 1 || updateCalls[0].FirebaseUID != usr.FirebaseUID {
			t.Fatalf("esperava 1 chamada UpdatePassword para %s, obteve %+v", usr.FirebaseUID, updateCalls)
		}
		revokeCalls := h.idp.snapshotRevokeCalls()
		if len(revokeCalls) != 1 || revokeCalls[0] != usr.FirebaseUID {
			t.Fatalf("esperava 1 chamada RevokeRefreshTokens para %s, obteve %+v", usr.FirebaseUID, revokeCalls)
		}
		if strings.Contains(logBuf.String(), testStrongPassword) {
			t.Fatal("nova senha vazou nos logs slog")
		}

		err := db.WithTenantTx(context.Background(), h.appPool, ten.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
			var pwdChangedAt *time.Time
			if qErr := tx.QueryRow(txCtx, `SELECT password_changed_at FROM users WHERE tenant_id = $1 AND id = $2`, ten.TenantID, usr.UserID).Scan(&pwdChangedAt); qErr != nil {
				return qErr
			}
			if pwdChangedAt == nil || pwdChangedAt.Before(now.Add(-1*time.Minute)) {
				t.Fatalf("esperava users.password_changed_at atualizado para agora, obteve %v", pwdChangedAt)
			}

			var revCurrent, revOther *time.Time
			if qErr := tx.QueryRow(txCtx, `SELECT revoked_at FROM user_sessions WHERE tenant_id = $1 AND id = $2`, ten.TenantID, sessCurrent).Scan(&revCurrent); qErr != nil {
				return qErr
			}
			if qErr := tx.QueryRow(txCtx, `SELECT revoked_at FROM user_sessions WHERE tenant_id = $1 AND id = $2`, ten.TenantID, sessOther).Scan(&revOther); qErr != nil {
				return qErr
			}
			if revCurrent != nil {
				t.Fatalf("sessão atual deveria permanecer válida, obteve revoked_at=%s", revCurrent)
			}
			if revOther == nil {
				t.Fatal("sessão do outro dispositivo deveria ter sido revogada")
			}

			var afterState []byte
			if qErr := tx.QueryRow(txCtx, `
				SELECT coalesce(after_state_json, '{}'::jsonb) FROM audit_logs
				WHERE tenant_id = $1 AND actor_user_id = $2 AND action_type = 'PASSWORD_CHANGED'
				ORDER BY timestamp_utc DESC LIMIT 1
			`, ten.TenantID, usr.UserID).Scan(&afterState); qErr != nil {
				return fmt.Errorf("evento PASSWORD_CHANGED ausente em audit_logs: %w", qErr)
			}
			if strings.Contains(string(afterState), testStrongPassword) {
				t.Fatal("senha em claro foi gravada em audit_logs.after_state_json")
			}
			return nil
		})
		if err != nil {
			t.Fatalf("erro ao verificar banco em CA-09: %v", err)
		}

		// Gate PASSWORD_EXPIRED deve estar liberado imediatamente após a troca.
		afterRec := doJSONRequest(srv, http.MethodGet, "/api/v1/clinic/legal-acceptances", usr.Token, sessCurrent.String(), "", "", nil)
		if afterRec.Code != http.StatusOK {
			t.Fatalf("esperava 200 após liberar PASSWORD_EXPIRED, obteve %d (body: %s)", afterRec.Code, afterRec.Body.String())
		}
	})

	// =========================================================================
	// CA-10 — Gate PASSWORD_EXPIRED bloqueia rotas operacionais e libera me, password e logout
	// =========================================================================
	t.Run("CA-10_gate_PASSWORD_EXPIRED_bloqueia_operacionais_e_libera_me_e_logout", func(t *testing.T) {
		srv := h.buildServer(serverBuildOpts{})
		expDays := 90
		cases := []struct {
			name         string
			method       string
			path         string
			expectedHTTP int
			expectedCode string
		}{
			{name: "legal_acceptances_bloqueada", method: http.MethodGet, path: "/api/v1/clinic/legal-acceptances", expectedHTTP: http.StatusForbidden, expectedCode: "PASSWORD_EXPIRED"},
			{name: "auth_me_liberada", method: http.MethodGet, path: "/api/v1/auth/me", expectedHTTP: http.StatusOK},
			{name: "logout_liberado", method: http.MethodDelete, path: "/api/v1/auth/sessions/current", expectedHTTP: http.StatusNoContent},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				ten := h.seedTenant(seedTenantOptions{PasswordExpirationDays: &expDays})
				now := time.Now().UTC()
				oldPwd := now.Add(-120 * 24 * time.Hour)
				usr := h.seedUser(seedUserOptions{
					TenantID:          ten.TenantID,
					UnitID:            ten.DefaultUnitID,
					RoleID:            ten.AdminRoleID,
					Status:            platformauth.UserStatusActive,
					ActivatedAt:       &oldPwd,
					PasswordChangedAt: &oldPwd,
					EmailVerified:     true,
					LinkUnit:          true,
				})
				h.seedAcceptedLegalDocs(ten.TenantID, usr.UserID)
				sessID := h.seedSession(ten.TenantID, usr.UserID, ten.DefaultUnitID, now, now.Add(12*time.Hour), nil)

				rec := doJSONRequest(srv, tc.method, tc.path, usr.Token, sessID.String(), "", "", nil)
				if tc.expectedCode != "" {
					assertProblemCode(t, rec, tc.expectedHTTP, tc.expectedCode)
					return
				}
				if rec.Code != tc.expectedHTTP {
					t.Fatalf("esperava %d, obteve %d (body: %s)", tc.expectedHTTP, rec.Code, rec.Body.String())
				}
			})
		}
	})

	// =========================================================================
	// CA-11 — Precedência determinística dos gates transversais conforme ADR-0003
	// =========================================================================
	t.Run("CA-11_precedencia_deterministica_dos_gates_transversais", func(t *testing.T) {
		srv := h.buildServer(serverBuildOpts{MountTestRoutes: true})
		expDays := 90

		cases := []struct {
			name           string
			tenantStatus   string
			revokeSession  bool
			expirePassword bool
			pendingLegal   bool
			method         string
			path           string
			expectedHTTP   int
			expectedCode   string
		}{
			{
				name:          "tenant_SUSPENDED_ganha_de_sessao_revogada",
				tenantStatus:  platformauth.TenantStatusSuspended,
				revokeSession: true,
				method:        http.MethodGet,
				path:          "/api/v1/auth/me",
				expectedHTTP:  http.StatusForbidden,
				expectedCode:  "TENANT_SUSPENDED",
			},
			{
				name:           "sessao_revogada_ganha_de_senha_expirada",
				tenantStatus:   platformauth.TenantStatusActive,
				revokeSession:  true,
				expirePassword: true,
				method:         http.MethodGet,
				path:           "/api/v1/auth/me",
				expectedHTTP:   http.StatusUnauthorized,
				expectedCode:   "SESSION_REVOKED",
			},
			{
				name:           "senha_expirada_ganha_de_termos_pendentes",
				tenantStatus:   platformauth.TenantStatusActive,
				expirePassword: true,
				pendingLegal:   true,
				method:         http.MethodGet,
				path:           "/api/v1/clinic/legal-acceptances",
				expectedHTTP:   http.StatusForbidden,
				expectedCode:   "PASSWORD_EXPIRED",
			},
			{
				name:         "termos_pendentes_ganha_de_tenant_READ_ONLY_em_mutacao_de_negocio",
				tenantStatus: platformauth.TenantStatusReadOnly,
				pendingLegal: true,
				method:       http.MethodPost,
				path:         "/api/v1/_test/operational-mutation",
				expectedHTTP: http.StatusForbidden,
				expectedCode: "LEGAL_ACCEPTANCE_REQUIRED",
			},
			{
				name:         "termos_pendentes_mais_READ_ONLY_libera_exportacao_legal_AllowInReadOnly",
				tenantStatus: platformauth.TenantStatusReadOnly,
				pendingLegal: true,
				method:       http.MethodPost,
				path:         "/api/v1/_test/legal-export-allowlist",
				expectedHTTP: http.StatusOK,
			},
			{
				name:         "termos_pendentes_mais_ACTIVE_libera_logout",
				tenantStatus: platformauth.TenantStatusActive,
				pendingLegal: true,
				method:       http.MethodDelete,
				path:         "/api/v1/auth/sessions/current",
				expectedHTTP: http.StatusNoContent,
			},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				tenOpts := seedTenantOptions{Status: tc.tenantStatus}
				if tc.expirePassword {
					tenOpts.PasswordExpirationDays = &expDays
				}
				ten := h.seedTenant(tenOpts)

				now := time.Now().UTC()
				pwdTime := now
				if tc.expirePassword {
					pwdTime = now.Add(-120 * 24 * time.Hour)
				}
				usr := h.seedUser(seedUserOptions{
					TenantID:          ten.TenantID,
					UnitID:            ten.DefaultUnitID,
					RoleID:            ten.AdminRoleID,
					Status:            platformauth.UserStatusActive,
					ActivatedAt:       &pwdTime,
					PasswordChangedAt: &pwdTime,
					EmailVerified:     true,
					LinkUnit:          true,
				})
				if !tc.pendingLegal {
					h.seedAcceptedLegalDocs(ten.TenantID, usr.UserID)
				}

				var revokedAt *time.Time
				if tc.revokeSession {
					rev := now.Add(-1 * time.Minute)
					revokedAt = &rev
				}
				sessID := h.seedSession(ten.TenantID, usr.UserID, ten.DefaultUnitID, now, now.Add(12*time.Hour), revokedAt)

				rec := doJSONRequest(srv, tc.method, tc.path, usr.Token, sessID.String(), "", "", nil)
				if tc.expectedCode != "" {
					assertProblemCode(t, rec, tc.expectedHTTP, tc.expectedCode)
					return
				}
				if rec.Code != tc.expectedHTTP {
					t.Fatalf("esperava %d, obteve %d (body: %s)", tc.expectedHTTP, rec.Code, rec.Body.String())
				}
			})
		}
	})

	// =========================================================================
	// CA-12 — GET /api/v1/clinic/legal-acceptances lista vigentes, pendências e histórico sob READ_ONLY
	// =========================================================================
	t.Run("CA-12_get_legal_acceptances_lista_vigentes_pendencias_e_historico_sob_gate", func(t *testing.T) {
		srv := h.buildServer(serverBuildOpts{})
		ten := h.seedTenant(seedTenantOptions{Status: platformauth.TenantStatusReadOnly})
		now := time.Now().UTC()
		usr := h.seedUser(seedUserOptions{
			TenantID:          ten.TenantID,
			UnitID:            ten.DefaultUnitID,
			RoleID:            ten.ReceptionRoleID, // possui core:clinic:view
			Status:            platformauth.UserStatusActive,
			ActivatedAt:       &now,
			PasswordChangedAt: &now,
			EmailVerified:     true,
			LinkUnit:          true,
		})
		sessID := h.seedSession(ten.TenantID, usr.UserID, ten.DefaultUnitID, now, now.Add(12*time.Hour), nil)

		rec := doJSONRequest(srv, http.MethodGet, "/api/v1/clinic/legal-acceptances", usr.Token, sessID.String(), "", "", nil)
		if rec.Code != http.StatusOK {
			t.Fatalf("esperava 200 OK, obteve %d (body: %s)", rec.Code, rec.Body.String())
		}

		var body platformauth.LegalAcceptancesView
		if err := json.Unmarshal(rec.Body.Bytes(), &body); err != nil {
			t.Fatalf("JSON inválido: %v", err)
		}
		if len(body.CurrentDocuments) != 2 {
			t.Fatalf("esperava 2 documentos vigentes (TERMS_OF_USE e DPA), obteve %+v", body.CurrentDocuments)
		}
		if len(body.PendingDocuments) != 2 {
			t.Fatalf("esperava 2 documentos pendentes, obteve %+v", body.PendingDocuments)
		}
		if len(body.History) != 0 {
			t.Fatalf("esperava histórico vazio, obteve %+v", body.History)
		}
	})

	// =========================================================================
	// CA-13 — POST /api/v1/clinic/legal-acceptances grava aceite append-only do Admin e audita
	// =========================================================================
	t.Run("CA-13_post_legal_acceptances_grava_aceite_append_only_e_audita", func(t *testing.T) {
		srv := h.buildServer(serverBuildOpts{})
		ten := h.seedTenant(seedTenantOptions{})
		now := time.Now().UTC()
		usr := h.seedUser(seedUserOptions{
			TenantID:          ten.TenantID,
			UnitID:            ten.DefaultUnitID,
			RoleID:            ten.AdminRoleID,
			Status:            platformauth.UserStatusActive,
			ActivatedAt:       &now,
			PasswordChangedAt: &now,
			EmailVerified:     true,
			LinkUnit:          true,
		})
		sessID := h.seedSession(ten.TenantID, usr.UserID, ten.DefaultUnitID, now, now.Add(12*time.Hour), nil)

		reqBody := fmt.Sprintf(`{"documents":[
			{"document_type":"TERMS_OF_USE","document_version":%q,"document_sha256":%q},
			{"document_type":"DPA","document_version":%q,"document_sha256":%q}
		]}`, testTermsVersion, testTermsSHA256, testDPAVersion, testDPASHA256)

		rec := doJSONRequest(srv, http.MethodPost, "/api/v1/clinic/legal-acceptances", usr.Token, sessID.String(), "", reqBody, map[string]string{
			"User-Agent": "OdontoBit-Manager-Test/1.0",
		})
		if rec.Code != http.StatusCreated {
			t.Fatalf("esperava 201 Created, obteve %d (body: %s)", rec.Code, rec.Body.String())
		}

		err := db.WithTenantTx(context.Background(), h.appPool, ten.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
			rows, qErr := tx.Query(txCtx, `
				SELECT document_type, document_version, document_sha256, accepted_by_user_id, accepted_at, coalesce(ip_address, ''), coalesce(user_agent, '')
				FROM tenant_legal_acceptances
				WHERE tenant_id = $1
				ORDER BY document_type
			`, ten.TenantID)
			if qErr != nil {
				return qErr
			}
			defer rows.Close()

			count := 0
			for rows.Next() {
				var docType, docVer, docSHA, ipAddr, userAgent string
				var acceptedBy uuid.UUID
				var acceptedAt time.Time
				if scanErr := rows.Scan(&docType, &docVer, &docSHA, &acceptedBy, &acceptedAt, &ipAddr, &userAgent); scanErr != nil {
					return scanErr
				}
				if acceptedBy != usr.UserID {
					t.Fatalf("accepted_by_user_id=%s, esperava %s", acceptedBy, usr.UserID)
				}
				if acceptedAt.IsZero() || ipAddr == "" || userAgent != "OdontoBit-Manager-Test/1.0" {
					t.Fatalf("metadados de aceite incompletos: accepted_at=%s ip=%q ua=%q", acceptedAt, ipAddr, userAgent)
				}
				if (docType == platformauth.LegalDocTermsOfUse && docSHA != testTermsSHA256) ||
					(docType == platformauth.LegalDocDPA && docSHA != testDPASHA256) {
					t.Fatalf("sha256 gravado divergente para %s: %q", docType, docSHA)
				}
				count++
			}
			if rowsErr := rows.Err(); rowsErr != nil {
				return rowsErr
			}
			if count != 2 {
				t.Fatalf("esperava 2 registros em tenant_legal_acceptances, obteve %d", count)
			}

			var auditCount int
			if qErr := tx.QueryRow(txCtx, `
				SELECT count(*) FROM audit_logs
				WHERE tenant_id = $1 AND actor_user_id = $2 AND action_type = 'LEGAL_ACCEPTED'
			`, ten.TenantID, usr.UserID).Scan(&auditCount); qErr != nil {
				return qErr
			}
			if auditCount < 1 {
				t.Fatalf("esperava evento LEGAL_ACCEPTED em audit_logs, obteve %d", auditCount)
			}
			return nil
		})
		if err != nil {
			t.Fatalf("erro ao verificar banco em CA-13: %v", err)
		}

		// Garante imutabilidade append-only na tabela tenant_legal_acceptances.
		mutErr := db.WithTenantTx(context.Background(), h.appPool, ten.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
			_, execErr := tx.Exec(txCtx, `UPDATE tenant_legal_acceptances SET document_version = 'v9.9' WHERE tenant_id = $1`, ten.TenantID)
			return execErr
		})
		if mutErr == nil {
			t.Fatal("esperava falha ao tentar UPDATE em tenant_legal_acceptances (append-only)")
		}
	})

	// =========================================================================
	// CA-14 — POST /api/v1/clinic/legal-acceptances rejeita versão ou SHA-256 divergentes
	// =========================================================================
	t.Run("CA-14_post_legal_acceptances_rejeita_versao_ou_sha256_divergentes", func(t *testing.T) {
		srv := h.buildServer(serverBuildOpts{})
		cases := []struct {
			name    string
			version string
			sha256  string
		}{
			{
				name:    "versao_antiga_v0_9",
				version: "v0.9",
				sha256:  "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
			},
			{
				name:    "sha256_divergente",
				version: testTermsVersion,
				sha256:  "0000000000000000000000000000000000000000000000000000000000000000",
			},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				ten := h.seedTenant(seedTenantOptions{})
				now := time.Now().UTC()
				usr := h.seedUser(seedUserOptions{
					TenantID:          ten.TenantID,
					UnitID:            ten.DefaultUnitID,
					RoleID:            ten.AdminRoleID,
					Status:            platformauth.UserStatusActive,
					ActivatedAt:       &now,
					PasswordChangedAt: &now,
					EmailVerified:     true,
					LinkUnit:          true,
				})
				sessID := h.seedSession(ten.TenantID, usr.UserID, ten.DefaultUnitID, now, now.Add(12*time.Hour), nil)

				reqBody := fmt.Sprintf(`{"documents":[{"document_type":"TERMS_OF_USE","document_version":%q,"document_sha256":%q}]}`, tc.version, tc.sha256)
				rec := doJSONRequest(srv, http.MethodPost, "/api/v1/clinic/legal-acceptances", usr.Token, sessID.String(), "", reqBody, nil)
				assertProblemCode(t, rec, http.StatusUnprocessableEntity, "VALIDATION_ERROR")

				var inserted int
				if err := db.WithTenantTx(context.Background(), h.appPool, ten.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
					return tx.QueryRow(txCtx, `SELECT count(*) FROM tenant_legal_acceptances WHERE tenant_id = $1`, ten.TenantID).Scan(&inserted)
				}); err != nil {
					t.Fatalf("erro ao consultar tenant_legal_acceptances: %v", err)
				}
				if inserted != 0 {
					t.Fatalf("nenhum aceite deveria ter sido inserido, obteve %d", inserted)
				}
			})
		}
	})

	// =========================================================================
	// CA-15 — Zero Trust rejeita X-Unit-Id não vinculado em user_units ou de outro tenant
	// =========================================================================
	t.Run("CA-15_zero_trust_rejeita_X_Unit_Id_nao_vinculado_ou_de_outro_tenant", func(t *testing.T) {
		srv := h.buildServer(serverBuildOpts{})
		tenA := h.seedTenant(seedTenantOptions{})
		tenB := h.seedTenant(seedTenantOptions{})
		unlinkedUnitA := h.seedExtraUnit(tenA.TenantID, "Filial A2 Sem Vínculo")

		now := time.Now().UTC()
		usrA := h.seedUser(seedUserOptions{
			TenantID:          tenA.TenantID,
			UnitID:            tenA.DefaultUnitID,
			RoleID:            tenA.AdminRoleID,
			Status:            platformauth.UserStatusActive,
			ActivatedAt:       &now,
			PasswordChangedAt: &now,
			EmailVerified:     true,
			LinkUnit:          true,
		})
		h.seedAcceptedLegalDocs(tenA.TenantID, usrA.UserID)
		sessA := h.seedSession(tenA.TenantID, usrA.UserID, tenA.DefaultUnitID, now, now.Add(12*time.Hour), nil)

		cases := []struct {
			name   string
			unitID uuid.UUID
		}{
			{name: "unidade_nao_vinculada_do_tenant_A", unitID: unlinkedUnitA},
			{name: "unidade_pertencente_ao_tenant_B", unitID: tenB.DefaultUnitID},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				rec := doJSONRequest(srv, http.MethodGet, "/api/v1/auth/me", usrA.Token, sessA.String(), tc.unitID.String(), "", nil)
				assertProblemCode(t, rec, http.StatusForbidden, "PERMISSION_DENIED")
			})
		}
	})

	// =========================================================================
	// CA-16 — ratelimit.Limiter bloqueia rajadas em auth/sessions e auth/password com 429
	// =========================================================================
	t.Run("CA-16_ratelimit_bloqueia_rajadas_em_auth_sessions_e_auth_password_com_429", func(t *testing.T) {
		cases := []struct {
			name   string
			method string
			path   string
		}{
			{name: "POST_auth_sessions", method: http.MethodPost, path: "/api/v1/auth/sessions"},
			{name: "PUT_auth_password", method: http.MethodPut, path: "/api/v1/auth/password"},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				srv := h.buildServer(serverBuildOpts{
					RateLimiter:           ratelimit.NewMemoryLimiter(nil),
					AuthSessionsRateLimit: platformhttp.RateLimitConfig{Limit: 2, Window: time.Minute},
					AuthPasswordRateLimit: platformhttp.RateLimitConfig{Limit: 2, Window: time.Minute},
				})
				ten := h.seedTenant(seedTenantOptions{})
				now := time.Now().UTC()
				usr := h.seedUser(seedUserOptions{
					TenantID:          ten.TenantID,
					UnitID:            ten.DefaultUnitID,
					RoleID:            ten.AdminRoleID,
					Status:            platformauth.UserStatusActive,
					ActivatedAt:       &now,
					PasswordChangedAt: &now,
					EmailVerified:     true,
					LinkUnit:          true,
				})
				h.seedAcceptedLegalDocs(ten.TenantID, usr.UserID)
				sessID := h.seedSession(ten.TenantID, usr.UserID, ten.DefaultUnitID, now, now.Add(12*time.Hour), nil)

				body := ""
				if tc.method == http.MethodPut {
					body = fmt.Sprintf(`{"new_password":%q}`, testDefaultPassword)
				}

				// 2 requisições dentro do limite seguidas pela 3ª excedente.
				_ = doJSONRequest(srv, tc.method, tc.path, usr.Token, sessID.String(), "", body, nil)
				_ = doJSONRequest(srv, tc.method, tc.path, usr.Token, sessID.String(), "", body, nil)
				rec := doJSONRequest(srv, tc.method, tc.path, usr.Token, sessID.String(), "", body, nil)

				assertProblemCode(t, rec, http.StatusTooManyRequests, "RATE_LIMIT_EXCEEDED")
				retryAfter := strings.TrimSpace(rec.Header().Get("Retry-After"))
				secs, convErr := strconv.Atoi(retryAfter)
				if convErr != nil || secs < 1 {
					t.Fatalf("esperava cabeçalho Retry-After >= 1, obteve %q", retryAfter)
				}
			})
		}
	})

	// =========================================================================
	// CA-17 — POST /internal/v1/audit/auth-events exige OIDC e audita LOGIN_FAILED sem enumeração
	// =========================================================================
	t.Run("CA-17_post_internal_audit_auth_events_exige_oidc_e_audita_sem_enumeracao", func(t *testing.T) {
		srv := h.buildServer(serverBuildOpts{})
		ten := h.seedTenant(seedTenantOptions{})
		now := time.Now().UTC()
		targetEmail := fmt.Sprintf("dra.ana.%s@clinica.local", ten.TenantID.String())
		_ = h.seedUser(seedUserOptions{
			TenantID:          ten.TenantID,
			UnitID:            ten.DefaultUnitID,
			RoleID:            ten.AdminRoleID,
			Email:             targetEmail,
			Status:            platformauth.UserStatusActive,
			ActivatedAt:       &now,
			PasswordChangedAt: &now,
			EmailVerified:     true,
			LinkUnit:          true,
		})

		countLoginFailed := func() int {
			var count int
			err := h.provisionerPool.QueryRow(context.Background(), `
				SELECT count(*) FROM audit_logs WHERE tenant_id = $1 AND action_type = 'LOGIN_FAILED'
			`, ten.TenantID).Scan(&count)
			if err != nil {
				t.Fatalf("falha ao consultar audit_logs de LOGIN_FAILED: %v", err)
			}
			return count
		}

		cases := []struct {
			name               string
			token              string
			email              string
			expectedHTTP       int
			expectedAuditDelta int
		}{
			{
				name:               "oidc_sa_autorizada_email_cadastrado",
				token:              testTokenAllowedSA,
				email:              targetEmail,
				expectedHTTP:       http.StatusAccepted,
				expectedAuditDelta: 1,
			},
			{
				name:               "oidc_sa_autorizada_email_inexistente_anti_enumeracao",
				token:              testTokenAllowedSA,
				email:              "inexistente@externo.local",
				expectedHTTP:       http.StatusAccepted,
				expectedAuditDelta: 0,
			},
			{
				name:               "sem_token_oidc",
				token:              "",
				email:              targetEmail,
				expectedHTTP:       http.StatusUnauthorized,
				expectedAuditDelta: 0,
			},
			{
				name:               "service_account_nao_autorizada",
				token:              testTokenDeniedSA,
				email:              targetEmail,
				expectedHTTP:       http.StatusForbidden,
				expectedAuditDelta: 0,
			},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				before := countLoginFailed()
				payload := fmt.Sprintf(`{"event_type":"LOGIN_FAILED","email":%q,"reason":"INVALID_PASSWORD","ip_address":"203.0.113.55","user_agent":"FlutterWeb/1.0"}`, tc.email)
				rec := doJSONRequest(srv, http.MethodPost, "/internal/v1/audit/auth-events", tc.token, "", "", payload, nil)
				if rec.Code != tc.expectedHTTP {
					t.Fatalf("esperava status %d, obteve %d (body: %s)", tc.expectedHTTP, rec.Code, rec.Body.String())
				}
				after := countLoginFailed()
				if delta := after - before; delta != tc.expectedAuditDelta {
					t.Fatalf("esperava delta=%d em audit_logs LOGIN_FAILED, obteve %d (before=%d after=%d)",
						tc.expectedAuditDelta, delta, before, after)
				}
			})
		}
	})

	// =========================================================================
	// CA-18 — Matriz ADR-0007 (1/6): 401 sem token, token inválido ou sessão revogada
	// =========================================================================
	t.Run("CA-18_matriz_adr0007_401_sem_token_token_invalido_ou_sessao_revogada", func(t *testing.T) {
		srv := h.buildServer(serverBuildOpts{})
		ten := h.seedTenant(seedTenantOptions{})
		now := time.Now().UTC()
		usr := h.seedUser(seedUserOptions{
			TenantID:          ten.TenantID,
			UnitID:            ten.DefaultUnitID,
			RoleID:            ten.AdminRoleID,
			Status:            platformauth.UserStatusActive,
			ActivatedAt:       &now,
			PasswordChangedAt: &now,
			EmailVerified:     true,
			LinkUnit:          true,
		})
		h.seedAcceptedLegalDocs(ten.TenantID, usr.UserID)
		revAt := now.Add(-1 * time.Minute)
		revokedSess := h.seedSession(ten.TenantID, usr.UserID, ten.DefaultUnitID, now, now.Add(12*time.Hour), &revAt)

		cases := []struct {
			name         string
			method       string
			path         string
			token        string
			sessionID    string
			body         string
			expectedCode string
		}{
			{name: "sessions_sem_authorization", method: http.MethodPost, path: "/api/v1/auth/sessions", expectedCode: "AUTH_TOKEN_INVALID"},
			{name: "sessions_token_invalido", method: http.MethodPost, path: "/api/v1/auth/sessions", token: "expired-or-invalid", expectedCode: "AUTH_TOKEN_INVALID"},
			{name: "me_sem_authorization", method: http.MethodGet, path: "/api/v1/auth/me", expectedCode: "AUTH_TOKEN_INVALID"},
			{name: "me_token_invalido", method: http.MethodGet, path: "/api/v1/auth/me", token: "expired-or-invalid", expectedCode: "AUTH_TOKEN_INVALID"},
			{name: "me_sem_x_session_id", method: http.MethodGet, path: "/api/v1/auth/me", token: usr.Token, expectedCode: "SESSION_REVOKED"},
			{name: "me_sessao_revogada", method: http.MethodGet, path: "/api/v1/auth/me", token: usr.Token, sessionID: revokedSess.String(), expectedCode: "SESSION_REVOKED"},
			{name: "password_sem_authorization", method: http.MethodPut, path: "/api/v1/auth/password", body: fmt.Sprintf(`{"new_password":%q}`, testStrongPassword), expectedCode: "AUTH_TOKEN_INVALID"},
			{name: "password_sessao_revogada", method: http.MethodPut, path: "/api/v1/auth/password", token: usr.Token, sessionID: revokedSess.String(), body: fmt.Sprintf(`{"new_password":%q}`, testStrongPassword), expectedCode: "SESSION_REVOKED"},
			{name: "logout_sem_authorization", method: http.MethodDelete, path: "/api/v1/auth/sessions/current", expectedCode: "AUTH_TOKEN_INVALID"},
			{name: "logout_sessao_revogada", method: http.MethodDelete, path: "/api/v1/auth/sessions/current", token: usr.Token, sessionID: revokedSess.String(), expectedCode: "SESSION_REVOKED"},
			{name: "legal_get_sem_authorization", method: http.MethodGet, path: "/api/v1/clinic/legal-acceptances", expectedCode: "AUTH_TOKEN_INVALID"},
			{name: "legal_get_sessao_revogada", method: http.MethodGet, path: "/api/v1/clinic/legal-acceptances", token: usr.Token, sessionID: revokedSess.String(), expectedCode: "SESSION_REVOKED"},
			{name: "legal_post_sem_authorization", method: http.MethodPost, path: "/api/v1/clinic/legal-acceptances", body: `{"documents":[]}`, expectedCode: "AUTH_TOKEN_INVALID"},
			{name: "legal_post_sessao_revogada", method: http.MethodPost, path: "/api/v1/clinic/legal-acceptances", token: usr.Token, sessionID: revokedSess.String(), body: fmt.Sprintf(`{"documents":[{"document_type":"TERMS_OF_USE","document_version":%q,"document_sha256":%q}]}`, testTermsVersion, testTermsSHA256), expectedCode: "SESSION_REVOKED"},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				rec := doJSONRequest(srv, tc.method, tc.path, tc.token, tc.sessionID, "", tc.body, nil)
				assertProblemCode(t, rec, http.StatusUnauthorized, tc.expectedCode)
			})
		}
	})

	// =========================================================================
	// CA-19 — Matriz ADR-0007 (2/6): RequireModule bloqueia rota com 403 MODULE_DISABLED
	// =========================================================================
	t.Run("CA-19_matriz_adr0007_RequireModule_bloqueia_MOD_FIN_desativado", func(t *testing.T) {
		srv := h.buildServer(serverBuildOpts{MountTestRoutes: true})
		ten := h.seedTenant(seedTenantOptions{
			Modules: map[string]bool{
				"MOD-CORE":   true,
				"MOD-PAC":    true,
				"MOD-AGE":    true,
				"MOD-LOC-BR": true,
				"MOD-FIN":    false,
			},
		})
		now := time.Now().UTC()
		usr := h.seedUser(seedUserOptions{
			TenantID:          ten.TenantID,
			UnitID:            ten.DefaultUnitID,
			RoleID:            ten.AdminRoleID,
			Status:            platformauth.UserStatusActive,
			ActivatedAt:       &now,
			PasswordChangedAt: &now,
			EmailVerified:     true,
			LinkUnit:          true,
		})
		h.seedAcceptedLegalDocs(ten.TenantID, usr.UserID)
		sessID := h.seedSession(ten.TenantID, usr.UserID, ten.DefaultUnitID, now, now.Add(12*time.Hour), nil)

		rec := doJSONRequest(srv, http.MethodGet, "/api/v1/_test/mod-fin-probe", usr.Token, sessID.String(), "", "", nil)
		payload := assertProblemCode(t, rec, http.StatusForbidden, "MODULE_DISABLED")
		if gotModule, _ := payload["module"].(string); gotModule != "MOD-FIN" {
			t.Fatalf("esperava module=MOD-FIN no RFC 9457, obteve %q (body: %s)", gotModule, rec.Body.String())
		}
	})

	// =========================================================================
	// CA-20 — Matriz ADR-0007 (3/6): RbacGuard deny-by-default (efeito imediato) e gate de Termos
	// =========================================================================
	t.Run("CA-20_matriz_adr0007_RbacGuard_efeito_imediato_e_gate_termos", func(t *testing.T) {
		srv := h.buildServer(serverBuildOpts{MountTestRoutes: true})
		now := time.Now().UTC()

		t.Run("usuario_status_INACTIVE", func(t *testing.T) {
			ten := h.seedTenant(seedTenantOptions{})
			usr := h.seedUser(seedUserOptions{
				TenantID:          ten.TenantID,
				UnitID:            ten.DefaultUnitID,
				RoleID:            ten.AdminRoleID,
				Status:            platformauth.UserStatusInactive,
				ActivatedAt:       &now,
				PasswordChangedAt: &now,
				EmailVerified:     true,
				LinkUnit:          true,
			})
			h.seedAcceptedLegalDocs(ten.TenantID, usr.UserID)
			sessID := h.seedSession(ten.TenantID, usr.UserID, ten.DefaultUnitID, now, now.Add(12*time.Hour), nil)

			rec := doJSONRequest(srv, http.MethodGet, "/api/v1/auth/me", usr.Token, sessID.String(), "", "", nil)
			assertProblemCode(t, rec, http.StatusForbidden, "PERMISSION_DENIED")
		})

		t.Run("usuario_status_SUSPENDED", func(t *testing.T) {
			ten := h.seedTenant(seedTenantOptions{})
			usr := h.seedUser(seedUserOptions{
				TenantID:          ten.TenantID,
				UnitID:            ten.DefaultUnitID,
				RoleID:            ten.AdminRoleID,
				Status:            platformauth.UserStatusSuspended,
				ActivatedAt:       &now,
				PasswordChangedAt: &now,
				EmailVerified:     true,
				LinkUnit:          true,
			})
			rec := doJSONRequest(srv, http.MethodPost, "/api/v1/auth/sessions", usr.Token, "", "", "", nil)
			assertProblemCode(t, rec, http.StatusForbidden, "PERMISSION_DENIED")
		})

		t.Run("recepcionista_sem_core_clinic_configure", func(t *testing.T) {
			ten := h.seedTenant(seedTenantOptions{})
			usr := h.seedUser(seedUserOptions{
				TenantID:          ten.TenantID,
				UnitID:            ten.DefaultUnitID,
				RoleID:            ten.ReceptionRoleID,
				Status:            platformauth.UserStatusActive,
				ActivatedAt:       &now,
				PasswordChangedAt: &now,
				EmailVerified:     true,
				LinkUnit:          true,
			})
			sessID := h.seedSession(ten.TenantID, usr.UserID, ten.DefaultUnitID, now, now.Add(12*time.Hour), nil)

			body := fmt.Sprintf(`{"documents":[{"document_type":"TERMS_OF_USE","document_version":%q,"document_sha256":%q}]}`, testTermsVersion, testTermsSHA256)
			rec := doJSONRequest(srv, http.MethodPost, "/api/v1/clinic/legal-acceptances", usr.Token, sessID.String(), "", body, nil)
			assertProblemCode(t, rec, http.StatusForbidden, "PERMISSION_DENIED")
		})

		t.Run("permissao_removida_imediatamente_em_role_permissions", func(t *testing.T) {
			ten := h.seedTenant(seedTenantOptions{})
			usr := h.seedUser(seedUserOptions{
				TenantID:          ten.TenantID,
				UnitID:            ten.DefaultUnitID,
				RoleID:            ten.ReceptionRoleID,
				Status:            platformauth.UserStatusActive,
				ActivatedAt:       &now,
				PasswordChangedAt: &now,
				EmailVerified:     true,
				LinkUnit:          true,
			})
			h.seedAcceptedLegalDocs(ten.TenantID, usr.UserID)
			sessID := h.seedSession(ten.TenantID, usr.UserID, ten.DefaultUnitID, now, now.Add(12*time.Hour), nil)

			// Antes da remoção: 200 OK.
			beforeRec := doJSONRequest(srv, http.MethodGet, "/api/v1/clinic/legal-acceptances", usr.Token, sessID.String(), "", "", nil)
			if beforeRec.Code != http.StatusOK {
				t.Fatalf("esperava 200 antes da remoção de permissão, obteve %d (body: %s)", beforeRec.Code, beforeRec.Body.String())
			}

			// Remove imediatamente core:clinic:view no PostgreSQL.
			_, err := h.provisionerPool.Exec(context.Background(), `
				DELETE FROM role_permissions
				WHERE tenant_id = $1 AND role_id = $2 AND module_code = 'MOD-CORE' AND resource = 'clinic' AND action = 'view'
			`, ten.TenantID, ten.ReceptionRoleID)
			if err != nil {
				t.Fatalf("falha ao remover permissão em role_permissions: %v", err)
			}

			// Próxima requisição na mesma sessão e instância deve falhar imediatamente com 403 PERMISSION_DENIED.
			afterRec := doJSONRequest(srv, http.MethodGet, "/api/v1/clinic/legal-acceptances", usr.Token, sessID.String(), "", "", nil)
			assertProblemCode(t, afterRec, http.StatusForbidden, "PERMISSION_DENIED")
		})

		t.Run("termos_dpa_pendentes_em_rota_de_negocio", func(t *testing.T) {
			ten := h.seedTenant(seedTenantOptions{})
			usr := h.seedUser(seedUserOptions{
				TenantID:          ten.TenantID,
				UnitID:            ten.DefaultUnitID,
				RoleID:            ten.AdminRoleID,
				Status:            platformauth.UserStatusActive,
				ActivatedAt:       &now,
				PasswordChangedAt: &now,
				EmailVerified:     true,
				LinkUnit:          true,
			})
			sessID := h.seedSession(ten.TenantID, usr.UserID, ten.DefaultUnitID, now, now.Add(12*time.Hour), nil)

			rec := doJSONRequest(srv, http.MethodPost, "/api/v1/_test/operational-mutation", usr.Token, sessID.String(), "", "", nil)
			assertProblemCode(t, rec, http.StatusForbidden, "LEGAL_ACCEPTANCE_REQUIRED")
		})
	})

	// =========================================================================
	// CA-21 — Matriz ADR-0007 (4/6): TENANT_SUSPENDED e TENANT_READ_ONLY com AllowInReadOnly
	// =========================================================================
	t.Run("CA-21_matriz_adr0007_TENANT_SUSPENDED_e_TENANT_READ_ONLY_AllowInReadOnly", func(t *testing.T) {
		srv := h.buildServer(serverBuildOpts{MountTestRoutes: true})
		validLegalBody := fmt.Sprintf(`{"documents":[{"document_type":"TERMS_OF_USE","document_version":%q,"document_sha256":%q}]}`, testTermsVersion, testTermsSHA256)
		validPwdBody := fmt.Sprintf(`{"new_password":%q}`, testStrongPassword)

		cases := []struct {
			name         string
			tenantStatus string
			method       string
			path         string
			body         string
			needSession  bool
			expectedHTTP int
			expectedCode string
		}{
			{name: "PENDING_PAYMENT_sessions", tenantStatus: platformauth.TenantStatusPendingPayment, method: http.MethodPost, path: "/api/v1/auth/sessions", expectedHTTP: http.StatusForbidden, expectedCode: "TENANT_SUSPENDED"},
			{name: "SUSPENDED_me", tenantStatus: platformauth.TenantStatusSuspended, method: http.MethodGet, path: "/api/v1/auth/me", needSession: true, expectedHTTP: http.StatusForbidden, expectedCode: "TENANT_SUSPENDED"},
			{name: "READ_ONLY_operational_mutation", tenantStatus: platformauth.TenantStatusReadOnly, method: http.MethodPost, path: "/api/v1/_test/operational-mutation", needSession: true, expectedHTTP: http.StatusForbidden, expectedCode: "TENANT_READ_ONLY"},
			{name: "READ_ONLY_sessions_allowlist", tenantStatus: platformauth.TenantStatusReadOnly, method: http.MethodPost, path: "/api/v1/auth/sessions", expectedHTTP: http.StatusCreated},
			{name: "READ_ONLY_me_get", tenantStatus: platformauth.TenantStatusReadOnly, method: http.MethodGet, path: "/api/v1/auth/me", needSession: true, expectedHTTP: http.StatusOK},
			{name: "READ_ONLY_logout_allowlist", tenantStatus: platformauth.TenantStatusReadOnly, method: http.MethodDelete, path: "/api/v1/auth/sessions/current", needSession: true, expectedHTTP: http.StatusNoContent},
			{name: "READ_ONLY_password_allowlist", tenantStatus: platformauth.TenantStatusReadOnly, method: http.MethodPut, path: "/api/v1/auth/password", body: validPwdBody, needSession: true, expectedHTTP: http.StatusNoContent},
			{name: "READ_ONLY_legal_post_allowlist", tenantStatus: platformauth.TenantStatusReadOnly, method: http.MethodPost, path: "/api/v1/clinic/legal-acceptances", body: validLegalBody, needSession: true, expectedHTTP: http.StatusCreated},
			{name: "READ_ONLY_legal_export_allowlist", tenantStatus: platformauth.TenantStatusReadOnly, method: http.MethodPost, path: "/api/v1/_test/legal-export-allowlist", needSession: true, expectedHTTP: http.StatusOK},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				ten := h.seedTenant(seedTenantOptions{Status: tc.tenantStatus})
				now := time.Now().UTC()
				usr := h.seedUser(seedUserOptions{
					TenantID:          ten.TenantID,
					UnitID:            ten.DefaultUnitID,
					RoleID:            ten.AdminRoleID,
					Status:            platformauth.UserStatusActive,
					ActivatedAt:       &now,
					PasswordChangedAt: &now,
					EmailVerified:     true,
					LinkUnit:          true,
				})
				h.seedAcceptedLegalDocs(ten.TenantID, usr.UserID)

				sessHeader := ""
				if tc.needSession {
					sessID := h.seedSession(ten.TenantID, usr.UserID, ten.DefaultUnitID, now, now.Add(12*time.Hour), nil)
					sessHeader = sessID.String()
				}

				rec := doJSONRequest(srv, tc.method, tc.path, usr.Token, sessHeader, "", tc.body, nil)
				if tc.expectedCode != "" {
					assertProblemCode(t, rec, tc.expectedHTTP, tc.expectedCode)
					return
				}
				if rec.Code != tc.expectedHTTP {
					t.Fatalf("esperava %d, obteve %d (body: %s)", tc.expectedHTTP, rec.Code, rec.Body.String())
				}
			})
		}
	})

	// =========================================================================
	// CA-22 — Matriz ADR-0007 (5/6 — sessão): isolamento multi-tenant bloqueia X-Session-Id de outro tenant
	// =========================================================================
	t.Run("CA-22_matriz_adr0007_isolamento_multi_tenant_bloqueia_sessao_de_outro_tenant", func(t *testing.T) {
		srv := h.buildServer(serverBuildOpts{})
		tenA := h.seedTenant(seedTenantOptions{ClinicTradeName: "Clínica Alfa"})
		tenB := h.seedTenant(seedTenantOptions{ClinicTradeName: "Clínica Beta Secreta"})
		now := time.Now().UTC()

		usrA := h.seedUser(seedUserOptions{
			TenantID:          tenA.TenantID,
			UnitID:            tenA.DefaultUnitID,
			RoleID:            tenA.AdminRoleID,
			Status:            platformauth.UserStatusActive,
			ActivatedAt:       &now,
			PasswordChangedAt: &now,
			EmailVerified:     true,
			LinkUnit:          true,
		})
		usrB := h.seedUser(seedUserOptions{
			TenantID:          tenB.TenantID,
			UnitID:            tenB.DefaultUnitID,
			RoleID:            tenB.AdminRoleID,
			Status:            platformauth.UserStatusActive,
			ActivatedAt:       &now,
			PasswordChangedAt: &now,
			EmailVerified:     true,
			LinkUnit:          true,
		})
		h.seedAcceptedLegalDocs(tenA.TenantID, usrA.UserID)
		h.seedAcceptedLegalDocs(tenB.TenantID, usrB.UserID)
		sessB := h.seedSession(tenB.TenantID, usrB.UserID, tenB.DefaultUnitID, now, now.Add(12*time.Hour), nil)

		rec := doJSONRequest(srv, http.MethodGet, "/api/v1/auth/me", usrA.Token, sessB.String(), "", "", nil)
		assertProblemCode(t, rec, http.StatusUnauthorized, "SESSION_REVOKED")
		if strings.Contains(rec.Body.String(), "Clínica Beta") || strings.Contains(rec.Body.String(), tenB.TenantID.String()) {
			t.Fatalf("resposta vazou metadados do Tenant B: %s", rec.Body.String())
		}
	})

	// =========================================================================
	// CA-23 — Matriz ADR-0007 (5/6 — dados): GET /api/v1/clinic/legal-acceptances isola via RLS
	// =========================================================================
	t.Run("CA-23_matriz_adr0007_legal_acceptances_isola_tenants_via_RLS", func(t *testing.T) {
		srv := h.buildServer(serverBuildOpts{})
		tenA := h.seedTenant(seedTenantOptions{})
		tenB := h.seedTenant(seedTenantOptions{})
		now := time.Now().UTC()

		usrA := h.seedUser(seedUserOptions{
			TenantID:          tenA.TenantID,
			UnitID:            tenA.DefaultUnitID,
			RoleID:            tenA.AdminRoleID,
			Status:            platformauth.UserStatusActive,
			ActivatedAt:       &now,
			PasswordChangedAt: &now,
			EmailVerified:     true,
			LinkUnit:          true,
		})
		usrB := h.seedUser(seedUserOptions{
			TenantID:          tenB.TenantID,
			UnitID:            tenB.DefaultUnitID,
			RoleID:            tenB.AdminRoleID,
			Status:            platformauth.UserStatusActive,
			ActivatedAt:       &now,
			PasswordChangedAt: &now,
			EmailVerified:     true,
			LinkUnit:          true,
		})
		h.seedAcceptedLegalDocs(tenA.TenantID, usrA.UserID)
		h.seedAcceptedLegalDocs(tenB.TenantID, usrB.UserID)
		sessA := h.seedSession(tenA.TenantID, usrA.UserID, tenA.DefaultUnitID, now, now.Add(12*time.Hour), nil)

		rec := doJSONRequest(srv, http.MethodGet, "/api/v1/clinic/legal-acceptances", usrA.Token, sessA.String(), "", "", nil)
		if rec.Code != http.StatusOK {
			t.Fatalf("esperava 200 OK, obteve %d (body: %s)", rec.Code, rec.Body.String())
		}

		var body platformauth.LegalAcceptancesView
		if err := json.Unmarshal(rec.Body.Bytes(), &body); err != nil {
			t.Fatalf("JSON inválido: %v", err)
		}
		if len(body.History) != 2 {
			t.Fatalf("esperava exatamente 2 registros do Tenant A no histórico, obteve %d: %+v", len(body.History), body.History)
		}
		for _, item := range body.History {
			if item.AcceptedByUserID != usrA.UserID {
				t.Fatalf("vazamento cross-tenant detectado: registro aceito por %s (esperava %s)", item.AcceptedByUserID, usrA.UserID)
			}
		}
	})

	// =========================================================================
	// CA-24 — Matriz ADR-0007 (6/6): contrato OpenAPI 3.1 sem drift e 422 em payload inválido
	// =========================================================================
	t.Run("CA-24_matriz_adr0007_openapi_sem_drift_e_validacao_422_payload_invalido", func(t *testing.T) {
		srv := h.buildServer(serverBuildOpts{})
		ten := h.seedTenant(seedTenantOptions{})
		now := time.Now().UTC()
		usr := h.seedUser(seedUserOptions{
			TenantID:          ten.TenantID,
			UnitID:            ten.DefaultUnitID,
			RoleID:            ten.AdminRoleID,
			Status:            platformauth.UserStatusActive,
			ActivatedAt:       &now,
			PasswordChangedAt: &now,
			EmailVerified:     true,
			LinkUnit:          true,
		})
		sessID := h.seedSession(ten.TenantID, usr.UserID, ten.DefaultUnitID, now, now.Add(12*time.Hour), nil)

		// 1. Payload inválido (campos obrigatórios ausentes) -> 422 VALIDATION_ERROR.
		rec := doJSONRequest(srv, http.MethodPost, "/api/v1/clinic/legal-acceptances", usr.Token, sessID.String(), "", `{}`, nil)
		assertProblemCode(t, rec, http.StatusUnprocessableEntity, "VALIDATION_ERROR")

		// 2. Contrato OpenAPI 3.1 sem drift via cmd/openapi-gen --check.
		root := authRepoRoot(t)
		apiDir := filepath.Join(root, "services", "api")
		cmd := exec.CommandContext(context.Background(), "go", "run", "./cmd/openapi-gen", "--check")
		cmd.Dir = apiDir
		if out, cmdErr := cmd.CombinedOutput(); cmdErr != nil {
			t.Fatalf("go run ./cmd/openapi-gen --check falhou: %v\nsaída: %s", cmdErr, string(out))
		}

		// 3. Verifica rotas esperadas e ausência de rotas internas/_test em docs/api/openapi.yaml.
		specBytes, err := os.ReadFile(filepath.Join(root, "docs", "api", "openapi.yaml"))
		if err != nil {
			t.Fatalf("falha ao ler docs/api/openapi.yaml: %v", err)
		}
		spec := string(specBytes)
		for _, mustExist := range []string{
			"/api/v1/auth/sessions:",
			"/api/v1/auth/sessions/current:",
			"/api/v1/auth/me:",
			"/api/v1/auth/password:",
			"/api/v1/clinic/legal-acceptances:",
			"ClientLocalizationMetadata",
			"module:",
		} {
			if !strings.Contains(spec, mustExist) {
				t.Fatalf("esperava %q presente em docs/api/openapi.yaml", mustExist)
			}
		}
		for _, mustNotExist := range []string{
			"/internal/v1/audit/auth-events",
			"/api/v1/_test/",
		} {
			if strings.Contains(spec, mustNotExist) {
				t.Fatalf("rota proibida %q vazou para docs/api/openapi.yaml", mustNotExist)
			}
		}
	})
}
