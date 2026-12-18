package clinicloc_test

import (
	"bytes"
	"context"
	"database/sql"
	"encoding/json"
	"fmt"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"net/url"
	"path/filepath"
	"runtime"
	"slices"
	"strings"
	"sync"
	"testing"
	"time"
	_ "time/tzdata"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	_ "github.com/jackc/pgx/v5/stdlib"
	"github.com/pressly/goose/v3"
	"github.com/testcontainers/testcontainers-go"
	tcpostgres "github.com/testcontainers/testcontainers-go/modules/postgres"
	"github.com/testcontainers/testcontainers-go/wait"

	coreauth "github.com/raffsalvetti/odontobit/services/api/internal/modules/core/auth"
	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/clinicloc"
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
	locTestTermsVersion = "v1.0"
	locTestTermsSHA256  = config.DefaultLegalTermsSHA256
	locTestDPAVersion   = "v1.0"
	locTestDPASHA256    = config.DefaultLegalDPASHA256
)

type fakeLocIDP struct {
	mu     sync.Mutex
	tokens map[string]idp.VerifiedIDToken
}

var _ idp.AuthClient = (*fakeLocIDP)(nil)

func newFakeLocIDP() *fakeLocIDP {
	return &fakeLocIDP{tokens: make(map[string]idp.VerifiedIDToken)}
}

func (f *fakeLocIDP) registerToken(rawToken string, verified idp.VerifiedIDToken) {
	f.mu.Lock()
	defer f.mu.Unlock()
	f.tokens[rawToken] = verified
}

func (f *fakeLocIDP) VerifyIDToken(_ context.Context, rawIDToken string) (idp.VerifiedIDToken, error) {
	f.mu.Lock()
	defer f.mu.Unlock()
	verified, ok := f.tokens[strings.TrimSpace(rawIDToken)]
	if !ok {
		return idp.VerifiedIDToken{}, idp.ErrInvalidIDToken
	}
	return verified, nil
}

func (f *fakeLocIDP) UpdatePassword(_ context.Context, _, _ string) error { return nil }

func (f *fakeLocIDP) RevokeRefreshTokens(_ context.Context, _ string) error { return nil }

type locTestHarness struct {
	t               *testing.T
	appPool         *pgxpool.Pool
	provisionerPool *pgxpool.Pool
	idp             *fakeLocIDP
	locRegistry     *localization.Registry
	legalCfg        platformauth.LegalDocumentsConfig
	server          *platformhttp.Server
}

type seedTenantParams struct {
	PlanCode               string
	Status                 string
	CountryCode            string
	DefaultLocale          string
	CurrencyCode           string
	DataRegion             string
	UnitTimezone           string
	UnitVersion            int
	UnitCountryOverride    *string
	UnitLocaleOverride     *string
	UnitCurrencyOverride   *string
	PasswordExpirationDays *int
	Modules                map[string]moduleEntitlementSeed
	AcceptLegalDocs        bool
	ClinicTaxID            *string
	ClinicTaxIDType        *string
	ClinicCountryMetaJSON  string
}

type moduleEntitlementSeed struct {
	Contracted  bool
	Operational bool
}

type seededTenant struct {
	TenantID           uuid.UUID
	DefaultUnitID      uuid.UUID
	AdminRoleID        uuid.UUID
	DentistRoleID      uuid.UUID
	ReceptionistRoleID uuid.UUID
	RestrictedRoleID   uuid.UUID // Fixture RBAC explícita SEM core:clinic:view (CA-12)
}

type seedUserParams struct {
	TenantID             uuid.UUID
	UnitID               uuid.UUID
	RoleID               uuid.UUID
	Email                string
	FullName             string
	IsDentist            bool
	PreferredLocale      *string
	NationalID           *string
	NationalIDType       *string
	NationalIDNormalized *string
	PasswordChangedAt    *time.Time
	RevokeSession        bool
}

type seededUser struct {
	UserID      uuid.UUID
	TenantID    uuid.UUID
	UnitID      uuid.UUID
	RoleID      uuid.UUID
	FirebaseUID string
	Token       string
	SessionID   uuid.UUID
}

type problemResponse struct {
	Type      string `json:"type"`
	Title     string `json:"title"`
	Status    int    `json:"status"`
	Detail    string `json:"detail"`
	Code      string `json:"code"`
	Module    string `json:"module"`
	Field     string `json:"field"`
	RequestID string `json:"request_id"`
	Errors    []struct {
		Location string `json:"location"`
		Message  string `json:"message"`
	} `json:"errors"`
}

func locRepoRoot(t *testing.T) string {
	t.Helper()
	_, filename, _, ok := runtime.Caller(0)
	if !ok {
		t.Fatal("falha ao resolver caminho do arquivo de teste")
	}
	return filepath.Clean(filepath.Join(filepath.Dir(filename), "..", "..", "..", "..", "..", ".."))
}

func startMigratedPostgres(t *testing.T) (appDSN, provisionerDSN string) {
	t.Helper()
	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Minute)
	defer cancel()

	root := locRepoRoot(t)
	initScript := filepath.Join(root, "docker", "postgres", "initdb", "01-init-roles-and-extensions.sql")

	pgContainer, err := tcpostgres.Run(
		ctx,
		"postgres:16-alpine",
		tcpostgres.WithDatabase("odontobit_clinicloc_test"),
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

func newLocTestHarness(t *testing.T) *locTestHarness {
	t.Helper()
	ctx := context.Background()
	appDSN, provDSN := startMigratedPostgres(t)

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

	legalCfg := platformauth.LegalDocumentsConfig{
		TermsVersion: locTestTermsVersion,
		TermsSHA256:  locTestTermsSHA256,
		DPAVersion:   locTestDPAVersion,
		DPASHA256:    locTestDPASHA256,
	}

	var discard bytes.Buffer
	logger := logging.NewLogger(&discard, slog.LevelInfo)
	fakeIDP := newFakeLocIDP()

	authSvc := coreauth.NewService(coreauth.ServiceDeps{
		AppPool:              appPool,
		ProvisionerPool:      provPool,
		IDPClient:            fakeIDP,
		LocalizationRegistry: reg,
		LegalDocuments:       legalCfg,
		SessionTTL:           24 * time.Hour,
		Logger:               logger,
	})
	accessStore := coreauth.NewPostgresAccessContextStore(appPool, nil)
	clinicLocSvc := clinicloc.NewService(clinicloc.ServiceDeps{
		AppPool:              appPool,
		LocalizationRegistry: reg,
		Logger:               logger,
	})

	srv := platformhttp.NewServer(platformhttp.ServerOptions{
		AppEnv:                    config.EnvLocal,
		Logger:                    logger,
		Pinger:                    appPool,
		LocalizationRegistry:      reg,
		RateLimiter:               ratelimit.NewMemoryLimiter(nil),
		IDPVerifier:               fakeIDP,
		AccessContextStore:        accessStore,
		AuthService:               authSvc,
		UserPreferencesService:    authSvc,
		LegalService:              authSvc,
		InternalAuthAudit:         authSvc,
		ClinicLocalizationService: clinicLocSvc,
		SessionThrottleWindow:     180 * time.Second,
		LegalDocuments:            legalCfg,
	})

	return &locTestHarness{
		t:               t,
		appPool:         appPool,
		provisionerPool: provPool,
		idp:             fakeIDP,
		locRegistry:     reg,
		legalCfg:        legalCfg,
		server:          srv,
	}
}

func (h *locTestHarness) seedTenant(p seedTenantParams) seededTenant {
	h.t.Helper()
	ctx := context.Background()

	if p.PlanCode == "" {
		p.PlanCode = "CLINIC"
	}
	if p.Status == "" {
		p.Status = platformauth.TenantStatusActive
	}
	if p.CountryCode == "" {
		p.CountryCode = "BR"
	}
	if p.DefaultLocale == "" {
		p.DefaultLocale = "pt-BR"
	}
	if p.CurrencyCode == "" {
		p.CurrencyCode = "BRL"
	}
	if p.DataRegion == "" {
		p.DataRegion = "southamerica-east1"
	}
	if p.UnitTimezone == "" {
		p.UnitTimezone = "America/Sao_Paulo"
	}
	if p.UnitVersion <= 0 {
		p.UnitVersion = 1
	}
	if p.ClinicCountryMetaJSON == "" {
		p.ClinicCountryMetaJSON = "{}"
	}
	if p.Modules == nil {
		p.Modules = map[string]moduleEntitlementSeed{
			"MOD-CORE":   {Contracted: true, Operational: true},
			"MOD-PAC":    {Contracted: true, Operational: true},
			"MOD-AGE":    {Contracted: true, Operational: true},
			"MOD-LOC-BR": {Contracted: true, Operational: true},
		}
	}

	tenantID := uuid.Must(uuid.NewV7())
	unitID := uuid.Must(uuid.NewV7())
	adminRoleID := uuid.Must(uuid.NewV7())
	dentistRoleID := uuid.Must(uuid.NewV7())
	receptionistRoleID := uuid.Must(uuid.NewV7())
	restrictedRoleID := uuid.Must(uuid.NewV7())
	slug := "cli-" + tenantID.String()

	tx, err := h.provisionerPool.Begin(ctx)
	if err != nil {
		h.t.Fatalf("seedTenant: falha ao iniciar tx provisioner: %v", err)
	}
	defer func() { _ = tx.Rollback(ctx) }()

	if _, err := tx.Exec(ctx, `
		INSERT INTO tenants (
			id, slug, plan_code, plan_limits_json, status, entity_type,
			country_code, default_locale, currency_code, data_region,
			password_policy_json, password_expiration_days, version
		) VALUES (
			$1, $2, $3, '{"max_active_dentists":5,"max_active_users":10,"max_units":3,"max_storage_bytes":1073741824}'::jsonb,
			$4, 'ORGANIZATION', $5, $6, $7, $8, '{}'::jsonb, $9, $10
		)
	`, tenantID, slug, p.PlanCode, p.Status, p.CountryCode, p.DefaultLocale, p.CurrencyCode, p.DataRegion, p.PasswordExpirationDays, p.UnitVersion); err != nil {
		h.t.Fatalf("seedTenant: falha ao inserir tenant: %v", err)
	}

	if _, err := tx.Exec(ctx, `
		INSERT INTO units (
			tenant_id, id, name, is_default, country_code, locale, currency_code,
			timezone, status, version
		) VALUES (
			$1, $2, 'Matriz', true, $3, $4, $5, $6, 'ACTIVE', $7
		)
	`, tenantID, unitID, p.UnitCountryOverride, p.UnitLocaleOverride, p.UnitCurrencyOverride, p.UnitTimezone, p.UnitVersion); err != nil {
		h.t.Fatalf("seedTenant: falha ao inserir unit default: %v", err)
	}

	if _, err := tx.Exec(ctx, `
		INSERT INTO clinic_profiles (
			tenant_id, unit_id, legal_name, trade_name, tax_id, tax_id_type, country_metadata_json
		) VALUES (
			$1, $2, 'Clínica Teste Ltda', 'Clínica Teste', $3, $4, $5::jsonb
		)
	`, tenantID, unitID, p.ClinicTaxID, p.ClinicTaxIDType, p.ClinicCountryMetaJSON); err != nil {
		h.t.Fatalf("seedTenant: falha ao inserir clinic_profiles: %v", err)
	}

	roles := []struct {
		id          uuid.UUID
		code        string
		name        string
		canClinical bool
		perms       [][3]string
	}{
		{
			id:          adminRoleID,
			code:        "ADMIN",
			name:        "Administrador",
			canClinical: true,
			perms: [][3]string{
				{"MOD-CORE", "clinic", "view"},
				{"MOD-CORE", "clinic", "edit"},
				{"MOD-CORE", "clinic", "configure"},
			},
		},
		{
			id:          dentistRoleID,
			code:        "DENTIST",
			name:        "Dentista",
			canClinical: true,
			perms: [][3]string{
				{"MOD-CORE", "clinic", "view"},
			},
		},
		{
			id:          receptionistRoleID,
			code:        "RECEPTIONIST",
			name:        "Recepcionista",
			canClinical: false,
			perms: [][3]string{
				{"MOD-CORE", "clinic", "view"},
			},
		},
		{
			id:          restrictedRoleID,
			code:        "AUXILIAR_SEM_CLINIC_VIEW",
			name:        "Auxiliar Restrito",
			canClinical: true,
			perms: [][3]string{
				{"MOD-CORE", "rooms", "view"},
			},
		},
	}

	for _, role := range roles {
		if _, err := tx.Exec(ctx, `
			INSERT INTO roles (tenant_id, id, code, name, is_system, data_scope, can_view_clinical_data)
			VALUES ($1, $2, $3, $4, false, 'TENANT', $5)
		`, tenantID, role.id, role.code, role.name, role.canClinical); err != nil {
			h.t.Fatalf("seedTenant: falha ao inserir role %s: %v", role.code, err)
		}
		for _, perm := range role.perms {
			if _, err := tx.Exec(ctx, `
				INSERT INTO role_permissions (tenant_id, role_id, module_code, resource, action)
				VALUES ($1, $2, $3, $4, $5)
			`, tenantID, role.id, perm[0], perm[1], perm[2]); err != nil {
				h.t.Fatalf("seedTenant: falha ao inserir role_permission %v: %v", perm, err)
			}
		}
	}

	for modCode, ent := range p.Modules {
		if _, err := tx.Exec(ctx, `
			INSERT INTO tenant_entitlements (tenant_id, module_code, contracted_enabled, operational_enabled)
			VALUES ($1, $2, $3, $4)
		`, tenantID, modCode, ent.Contracted, ent.Operational); err != nil {
			h.t.Fatalf("seedTenant: falha ao inserir entitlement %s: %v", modCode, err)
		}
	}

	if err := tx.Commit(ctx); err != nil {
		h.t.Fatalf("seedTenant: falha no commit provisioner: %v", err)
	}

	seeded := seededTenant{
		TenantID:           tenantID,
		DefaultUnitID:      unitID,
		AdminRoleID:        adminRoleID,
		DentistRoleID:      dentistRoleID,
		ReceptionistRoleID: receptionistRoleID,
		RestrictedRoleID:   restrictedRoleID,
	}

	if p.AcceptLegalDocs {
		h.seedLegalAcceptanceStubUserAndDocs(tenantID, unitID, adminRoleID)
	}

	return seeded
}

func (h *locTestHarness) seedLegalAcceptanceStubUserAndDocs(tenantID, unitID, adminRoleID uuid.UUID) {
	h.t.Helper()
	ctx := context.Background()
	acceptorID := uuid.Must(uuid.NewV7())
	now := time.Now().UTC()

	tx, err := h.provisionerPool.Begin(ctx)
	if err != nil {
		h.t.Fatalf("seedLegal: begin provisioner: %v", err)
	}
	defer func() { _ = tx.Rollback(ctx) }()

	if _, err := tx.Exec(ctx, `
		INSERT INTO users (
			tenant_id, id, firebase_uid, role_id, default_unit_id, full_name, display_name,
			email, is_dentist, status, activated_at, password_changed_at
		) VALUES (
			$1, $2, $3, $4, $5, 'Legal Acceptor', 'Acceptor', $6, false, 'ACTIVE', $7, $7
		)
	`, tenantID, acceptorID, "fb-legal-"+acceptorID.String(), adminRoleID, unitID,
		"legal-"+acceptorID.String()+"@test.local", now); err != nil {
		h.t.Fatalf("seedLegal: insert acceptor user: %v", err)
	}
	if _, err := tx.Exec(ctx, `
		INSERT INTO user_units (tenant_id, user_id, unit_id) VALUES ($1, $2, $3)
	`, tenantID, acceptorID, unitID); err != nil {
		h.t.Fatalf("seedLegal: insert user_units: %v", err)
	}
	if err := tx.Commit(ctx); err != nil {
		h.t.Fatalf("seedLegal: commit provisioner: %v", err)
	}

	if err := db.WithTenantTx(ctx, h.appPool, tenantID, func(txCtx context.Context, appTx pgx.Tx) error {
		for _, doc := range h.legalCfg.CurrentDocuments() {
			if _, execErr := appTx.Exec(txCtx, `
				INSERT INTO tenant_legal_acceptances (
					tenant_id, id, document_type, document_version, document_sha256,
					accepted_by_user_id, accepted_at
				) VALUES ($1, $2, $3, $4, $5, $6, $7)
			`, tenantID, uuid.Must(uuid.NewV7()), doc.DocumentType, doc.DocumentVersion, doc.DocumentSHA256, acceptorID, now); execErr != nil {
				return execErr
			}
		}
		return nil
	}); err != nil {
		h.t.Fatalf("seedLegal: falha ao gravar tenant_legal_acceptances: %v", err)
	}
}

func (h *locTestHarness) addUnit(tenantID uuid.UUID, name string, countryCode, locale, currencyCode *string, timezone string, version int) uuid.UUID {
	h.t.Helper()
	ctx := context.Background()
	unitID := uuid.Must(uuid.NewV7())

	tx, err := h.provisionerPool.Begin(ctx)
	if err != nil {
		h.t.Fatalf("addUnit: begin provisioner: %v", err)
	}
	defer func() { _ = tx.Rollback(ctx) }()

	if _, err := tx.Exec(ctx, `
		INSERT INTO units (
			tenant_id, id, name, is_default, country_code, locale, currency_code,
			timezone, status, version
		) VALUES ($1, $2, $3, false, $4, $5, $6, $7, 'ACTIVE', $8)
	`, tenantID, unitID, name, countryCode, locale, currencyCode, timezone, version); err != nil {
		h.t.Fatalf("addUnit: insert unit: %v", err)
	}
	if _, err := tx.Exec(ctx, `
		INSERT INTO clinic_profiles (tenant_id, unit_id, legal_name, trade_name)
		VALUES ($1, $2, $3, $3)
	`, tenantID, unitID, name); err != nil {
		h.t.Fatalf("addUnit: insert clinic_profiles: %v", err)
	}
	if err := tx.Commit(ctx); err != nil {
		h.t.Fatalf("addUnit: commit: %v", err)
	}
	return unitID
}

func (h *locTestHarness) linkUserUnit(tenantID, userID, unitID uuid.UUID) {
	h.t.Helper()
	ctx := context.Background()
	tx, err := h.provisionerPool.Begin(ctx)
	if err != nil {
		h.t.Fatalf("linkUserUnit: begin: %v", err)
	}
	defer func() { _ = tx.Rollback(ctx) }()
	if _, err := tx.Exec(ctx, `
		INSERT INTO user_units (tenant_id, user_id, unit_id) VALUES ($1, $2, $3)
	`, tenantID, userID, unitID); err != nil {
		h.t.Fatalf("linkUserUnit: insert: %v", err)
	}
	if err := tx.Commit(ctx); err != nil {
		h.t.Fatalf("linkUserUnit: commit: %v", err)
	}
}

func (h *locTestHarness) seedUserWithSession(p seedUserParams) seededUser {
	h.t.Helper()
	ctx := context.Background()

	userID := uuid.Must(uuid.NewV7())
	firebaseUID := "fb-" + userID.String()
	if p.Email == "" {
		p.Email = "user-" + userID.String() + "@clinica.test"
	}
	if p.FullName == "" {
		p.FullName = "Usuário Teste"
	}
	now := time.Now().UTC()
	pwdChanged := now
	if p.PasswordChangedAt != nil {
		pwdChanged = *p.PasswordChangedAt
	}

	tx, err := h.provisionerPool.Begin(ctx)
	if err != nil {
		h.t.Fatalf("seedUser: begin: %v", err)
	}
	defer func() { _ = tx.Rollback(ctx) }()

	if _, err := tx.Exec(ctx, `
		INSERT INTO users (
			tenant_id, id, firebase_uid, role_id, default_unit_id, full_name, display_name,
			national_id_type, national_id, national_id_normalized,
			email, preferred_locale, is_dentist, status, activated_at, password_changed_at
		) VALUES (
			$1, $2, $3, $4, $5, $6, $6,
			$7, $8, $9,
			$10, $11, $12, 'ACTIVE', $13, $14
		)
	`, p.TenantID, userID, firebaseUID, p.RoleID, p.UnitID, p.FullName,
		p.NationalIDType, p.NationalID, p.NationalIDNormalized,
		p.Email, p.PreferredLocale, p.IsDentist, now, pwdChanged); err != nil {
		h.t.Fatalf("seedUser: insert users: %v", err)
	}
	if _, err := tx.Exec(ctx, `
		INSERT INTO user_units (tenant_id, user_id, unit_id) VALUES ($1, $2, $3)
	`, p.TenantID, userID, p.UnitID); err != nil {
		h.t.Fatalf("seedUser: insert user_units: %v", err)
	}
	if err := tx.Commit(ctx); err != nil {
		h.t.Fatalf("seedUser: commit: %v", err)
	}

	sessionID := uuid.Must(uuid.NewV7())
	var revokedAt *time.Time
	if p.RevokeSession {
		revokedAt = &now
	}
	if err := db.WithTenantTx(ctx, h.appPool, p.TenantID, func(txCtx context.Context, appTx pgx.Tx) error {
		_, execErr := appTx.Exec(txCtx, `
			INSERT INTO user_sessions (
				tenant_id, id, user_id, unit_id, created_at, last_seen_at, expires_at, revoked_at
			) VALUES ($1, $2, $3, $4, $5, $5, $6, $7)
		`, p.TenantID, sessionID, userID, p.UnitID, now, now.Add(24*time.Hour), revokedAt)
		return execErr
	}); err != nil {
		h.t.Fatalf("seedUser: insert user_sessions: %v", err)
	}

	rawToken := "jwt-" + userID.String()
	h.idp.registerToken(rawToken, idp.VerifiedIDToken{
		FirebaseUID:   firebaseUID,
		Email:         p.Email,
		EmailVerified: true,
		TenantID:      p.TenantID.String(),
		UserID:        userID.String(),
		AuthTime:      now,
	})

	return seededUser{
		UserID:      userID,
		TenantID:    p.TenantID,
		UnitID:      p.UnitID,
		RoleID:      p.RoleID,
		FirebaseUID: firebaseUID,
		Token:       rawToken,
		SessionID:   sessionID,
	}
}

func (h *locTestHarness) doRequest(method, path string, body any, headers map[string]string) *httptest.ResponseRecorder {
	h.t.Helper()
	var reqBody *bytes.Reader
	if body != nil {
		raw, err := json.Marshal(body)
		if err != nil {
			h.t.Fatalf("doRequest: marshal body: %v", err)
		}
		reqBody = bytes.NewReader(raw)
	} else {
		reqBody = bytes.NewReader(nil)
	}

	req := httptest.NewRequestWithContext(context.Background(), method, path, reqBody)
	if body != nil {
		req.Header.Set("Content-Type", "application/json")
	}
	for k, v := range headers {
		req.Header.Set(k, v)
	}
	rec := httptest.NewRecorder()
	h.server.Router.ServeHTTP(rec, req)
	return rec
}

func authHeaders(u seededUser, extra map[string]string) map[string]string {
	hdrs := map[string]string{
		"Authorization": "Bearer " + u.Token,
		"X-Session-Id":  u.SessionID.String(),
	}
	for k, v := range extra {
		hdrs[k] = v
	}
	return hdrs
}

func decodeProblem(t *testing.T, rec *httptest.ResponseRecorder) problemResponse {
	t.Helper()
	ct := rec.Header().Get("Content-Type")
	if !strings.HasPrefix(ct, "application/problem+json") {
		t.Fatalf("esperava Content-Type application/problem+json, obteve %q (status=%d, body=%s)", ct, rec.Code, rec.Body.String())
	}
	var prob problemResponse
	if err := json.Unmarshal(rec.Body.Bytes(), &prob); err != nil {
		t.Fatalf("RFC 9457 JSON inválido: %v (body=%s)", err, rec.Body.String())
	}
	return prob
}

func problemReferencesField(prob problemResponse, field string) bool {
	if strings.EqualFold(prob.Field, field) {
		return true
	}
	for _, e := range prob.Errors {
		loc := strings.TrimSpace(e.Location)
		if strings.EqualFold(loc, field) || strings.HasSuffix(strings.ToLower(loc), "."+strings.ToLower(field)) {
			return true
		}
	}
	return false
}

func strPtr(s string) *string { return &s }

func intPtr(v int) *int { return &v }

func TestClinicLocalizationIntegration(t *testing.T) {
	h := newLocTestHarness(t)

	// =========================================================================
	// CA-01 — GET /api/v1/clinic/localization retorna parâmetros efetivos, pacote ativo, pacotes inclusos e ETag
	// =========================================================================
	t.Run("CA-01_get_clinic_localization_retorna_dados_efetivos_pacote_ativo_disponiveis_e_etag", func(t *testing.T) {
		tenant := h.seedTenant(seedTenantParams{
			CountryCode:     "BR",
			DefaultLocale:   "pt-BR",
			CurrencyCode:    "BRL",
			DataRegion:      "southamerica-east1",
			UnitTimezone:    "America/Sao_Paulo",
			UnitVersion:     1,
			AcceptLegalDocs: true,
		})
		admin := h.seedUserWithSession(seedUserParams{
			TenantID: tenant.TenantID,
			UnitID:   tenant.DefaultUnitID,
			RoleID:   tenant.AdminRoleID,
		})

		rec := h.doRequest(http.MethodGet, "/api/v1/clinic/localization", nil, authHeaders(admin, nil))
		if rec.Code != http.StatusOK {
			t.Fatalf("esperava HTTP 200, obteve %d (body=%s)", rec.Code, rec.Body.String())
		}
		if gotETag := rec.Header().Get("ETag"); gotETag != `"v1"` {
			t.Fatalf("esperava ETag \"v1\", obteve %q", gotETag)
		}

		var dto platformhttp.ClinicLocalizationDTO
		if err := json.Unmarshal(rec.Body.Bytes(), &dto); err != nil {
			t.Fatalf("JSON inválido em GET /api/v1/clinic/localization: %v (body=%s)", err, rec.Body.String())
		}

		if dto.Version != 1 || dto.CountryCode != "BR" || dto.Locale != "pt-BR" ||
			dto.CurrencyCode != "BRL" || dto.Timezone != "America/Sao_Paulo" || dto.DataRegion != "southamerica-east1" {
			t.Fatalf("parâmetros efetivos divergentes: %+v", dto)
		}
		if dto.UserPreferredLocale != nil || dto.EffectiveUILocale != "pt-BR" {
			t.Fatalf("esperava user_preferred_locale=nil e effective_ui_locale=pt-BR, obteve %v / %q", dto.UserPreferredLocale, dto.EffectiveUILocale)
		}
		if dto.ActivePack.CountryCode != "BR" || dto.ActivePack.ModuleCode != "MOD-LOC-BR" || dto.ActivePack.IsGenericFallback {
			t.Fatalf("active_pack divergente: %+v", dto.ActivePack)
		}

		var foundBR, foundGeneric bool
		for _, pkg := range dto.AvailablePackages {
			if pkg.CountryCode == "BR" && pkg.ModuleCode == "MOD-LOC-BR" && pkg.IncludedInPlan && !pkg.IsGenericFallback {
				foundBR = true
			}
			if pkg.CountryCode == "GENERIC" && pkg.IsGenericFallback && pkg.IncludedInPlan {
				foundGeneric = true
			}
		}
		if !foundBR || !foundGeneric {
			t.Fatalf("available_packages deveria listar BR (MOD-LOC-BR, included_in_plan) e GENERIC; obteve %+v", dto.AvailablePackages)
		}
		if dto.Localization.CountryCode != "BR" || dto.Localization.ModuleCode != "MOD-LOC-BR" || dto.Localization.Locale != "pt-BR" {
			t.Fatalf("ClientLocalizationMetadata divergente: %+v", dto.Localization)
		}
	})

	// =========================================================================
	// CA-02 — Resolução coalesce(unit, tenant) prioriza override da unidade via X-Unit-Id e preserva MOD-LOC-BR
	// =========================================================================
	t.Run("CA-02_override_unidade_via_x_unit_id_preserva_mod_loc_br_quando_outra_unidade_permanece_br", func(t *testing.T) {
		tenant := h.seedTenant(seedTenantParams{
			CountryCode:     "BR",
			DefaultLocale:   "pt-BR",
			CurrencyCode:    "BRL",
			UnitTimezone:    "America/Sao_Paulo",
			UnitVersion:     1,
			AcceptLegalDocs: true,
		})
		secondUnitID := h.addUnit(tenant.TenantID, "Filial La Paz", strPtr("BR"), strPtr("pt-BR"), strPtr("BRL"), "America/Sao_Paulo", 1)
		admin := h.seedUserWithSession(seedUserParams{
			TenantID: tenant.TenantID,
			UnitID:   tenant.DefaultUnitID,
			RoleID:   tenant.AdminRoleID,
		})
		h.linkUserUnit(tenant.TenantID, admin.UserID, secondUnitID)

		putRec := h.doRequest(http.MethodPut, "/api/v1/clinic/localization", map[string]any{
			"country_code":   "BO",
			"locale":         "es-BO",
			"currency_code":  "BOB",
			"timezone":       "America/La_Paz",
			"confirm_impact": true,
		}, authHeaders(admin, map[string]string{
			"X-Unit-Id": secondUnitID.String(),
			"If-Match":  `"v1"`,
		}))
		if putRec.Code != http.StatusOK {
			t.Fatalf("esperava HTTP 200 ao alterar segunda unidade, obteve %d (body=%s)", putRec.Code, putRec.Body.String())
		}
		if gotETag := putRec.Header().Get("ETag"); gotETag != `"v2"` {
			t.Fatalf("esperava ETag \"v2\" na segunda unidade, obteve %q", gotETag)
		}

		// GET na segunda unidade -> BO/es-BO/BOB/America/La_Paz/GENERIC
		getSecond := h.doRequest(http.MethodGet, "/api/v1/clinic/localization", nil, authHeaders(admin, map[string]string{
			"X-Unit-Id": secondUnitID.String(),
		}))
		if getSecond.Code != http.StatusOK {
			t.Fatalf("esperava HTTP 200 no GET da segunda unidade, obteve %d (body=%s)", getSecond.Code, getSecond.Body.String())
		}
		var secondDTO platformhttp.ClinicLocalizationDTO
		if err := json.Unmarshal(getSecond.Body.Bytes(), &secondDTO); err != nil {
			t.Fatalf("JSON inválido: %v", err)
		}
		if secondDTO.CountryCode != "BO" || secondDTO.Locale != "es-BO" || secondDTO.CurrencyCode != "BOB" ||
			secondDTO.Timezone != "America/La_Paz" || !secondDTO.ActivePack.IsGenericFallback || secondDTO.ActivePack.CountryCode != "GENERIC" {
			t.Fatalf("segunda unidade não resolveu corretamente para BO/GENERIC: %+v", secondDTO)
		}

		// GET na unidade padrão -> permanece BR/MOD-LOC-BR
		getDefault := h.doRequest(http.MethodGet, "/api/v1/clinic/localization", nil, authHeaders(admin, map[string]string{
			"X-Unit-Id": tenant.DefaultUnitID.String(),
		}))
		if getDefault.Code != http.StatusOK {
			t.Fatalf("esperava HTTP 200 no GET da unidade padrão, obteve %d (body=%s)", getDefault.Code, getDefault.Body.String())
		}
		var defaultDTO platformhttp.ClinicLocalizationDTO
		if err := json.Unmarshal(getDefault.Body.Bytes(), &defaultDTO); err != nil {
			t.Fatalf("JSON inválido: %v", err)
		}
		if defaultDTO.CountryCode != "BR" || defaultDTO.ActivePack.ModuleCode != "MOD-LOC-BR" || defaultDTO.ActivePack.IsGenericFallback {
			t.Fatalf("unidade padrão deveria permanecer BR/MOD-LOC-BR: %+v", defaultDTO)
		}

		// PostgreSQL: MOD-LOC-BR deve permanecer ativo em tenant_entitlements
		var contracted, operational bool
		if err := db.WithTenantTx(context.Background(), h.appPool, tenant.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
			return tx.QueryRow(txCtx, `
				SELECT contracted_enabled, operational_enabled
				FROM tenant_entitlements
				WHERE tenant_id = $1 AND module_code = 'MOD-LOC-BR'
			`, tenant.TenantID).Scan(&contracted, &operational)
		}); err != nil {
			t.Fatalf("falha ao consultar tenant_entitlements de MOD-LOC-BR: %v", err)
		}
		if !contracted || !operational {
			t.Fatalf("esperava MOD-LOC-BR ativo (contracted=true, operational=true), obteve contracted=%v operational=%v", contracted, operational)
		}
	})

	// =========================================================================
	// CA-03 — PUT /api/v1/clinic/localization alterna BR para BO (GENERIC) preservando histórico, data_region e auditando diff
	// =========================================================================
	t.Run("CA-03_put_alterna_br_para_bo_preservando_historico_data_region_e_auditando_diff", func(t *testing.T) {
		tenant := h.seedTenant(seedTenantParams{
			CountryCode:           "BR",
			DefaultLocale:         "pt-BR",
			CurrencyCode:          "BRL",
			DataRegion:            "southamerica-east1",
			UnitTimezone:          "America/Sao_Paulo",
			UnitVersion:           1,
			AcceptLegalDocs:       true,
			ClinicTaxID:           strPtr("11222333000181"),
			ClinicTaxIDType:       strPtr("CNPJ"),
			ClinicCountryMetaJSON: `{"cnes":"1234567","cro_cl":"SP-999"}`,
		})
		admin := h.seedUserWithSession(seedUserParams{
			TenantID:             tenant.TenantID,
			UnitID:               tenant.DefaultUnitID,
			RoleID:               tenant.AdminRoleID,
			NationalID:           strPtr("52998224725"),
			NationalIDType:       strPtr("CPF"),
			NationalIDNormalized: strPtr("52998224725"),
		})

		rec := h.doRequest(http.MethodPut, "/api/v1/clinic/localization", map[string]any{
			"country_code":   "BO",
			"locale":         "es-BO",
			"currency_code":  "BOB",
			"timezone":       "America/La_Paz",
			"confirm_impact": true,
		}, authHeaders(admin, map[string]string{
			"If-Match": `"v1"`,
		}))
		if rec.Code != http.StatusOK {
			t.Fatalf("esperava HTTP 200, obteve %d (body=%s)", rec.Code, rec.Body.String())
		}
		if gotETag := rec.Header().Get("ETag"); gotETag != `"v2"` {
			t.Fatalf("esperava ETag \"v2\", obteve %q", gotETag)
		}

		var dto platformhttp.ClinicLocalizationDTO
		if err := json.Unmarshal(rec.Body.Bytes(), &dto); err != nil {
			t.Fatalf("JSON inválido: %v", err)
		}
		if dto.Version != 2 || dto.CountryCode != "BO" || dto.CurrencyCode != "BOB" || !dto.ActivePack.IsGenericFallback {
			t.Fatalf("resposta PUT BR->BO divergente: %+v", dto)
		}

		// Verificação real no PostgreSQL sob RLS
		var (
			taxID, dataRegion, userNationalID string
			countryMetaRaw                    []byte
			contracted, operational           bool
			auditBefore, auditAfter           []byte
		)
		if err := db.WithTenantTx(context.Background(), h.appPool, tenant.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
			if err := tx.QueryRow(txCtx, `
				SELECT tax_id, country_metadata_json
				FROM clinic_profiles
				WHERE tenant_id = $1 AND unit_id = $2
			`, tenant.TenantID, tenant.DefaultUnitID).Scan(&taxID, &countryMetaRaw); err != nil {
				return fmt.Errorf("clinic_profiles: %w", err)
			}
			if err := tx.QueryRow(txCtx, `
				SELECT national_id FROM users WHERE tenant_id = $1 AND id = $2
			`, tenant.TenantID, admin.UserID).Scan(&userNationalID); err != nil {
				return fmt.Errorf("users: %w", err)
			}
			if err := tx.QueryRow(txCtx, `
				SELECT data_region FROM tenants WHERE id = $1
			`, tenant.TenantID).Scan(&dataRegion); err != nil {
				return fmt.Errorf("tenants: %w", err)
			}
			if err := tx.QueryRow(txCtx, `
				SELECT contracted_enabled, operational_enabled
				FROM tenant_entitlements
				WHERE tenant_id = $1 AND module_code = 'MOD-LOC-BR'
			`, tenant.TenantID).Scan(&contracted, &operational); err != nil {
				return fmt.Errorf("tenant_entitlements: %w", err)
			}
			if err := tx.QueryRow(txCtx, `
				SELECT before_state_json, after_state_json
				FROM audit_logs
				WHERE tenant_id = $1 AND before_state_json IS NOT NULL AND after_state_json IS NOT NULL
				ORDER BY timestamp_utc DESC
				LIMIT 1
			`, tenant.TenantID).Scan(&auditBefore, &auditAfter); err != nil {
				return fmt.Errorf("audit_logs: %w", err)
			}
			return nil
		}); err != nil {
			t.Fatalf("falha ao auditar estado no PostgreSQL: %v", err)
		}

		if taxID != "11222333000181" {
			t.Fatalf("clinic_profiles.tax_id foi alterado: %q", taxID)
		}
		var meta map[string]string
		if err := json.Unmarshal(countryMetaRaw, &meta); err != nil || meta["cnes"] != "1234567" || meta["cro_cl"] != "SP-999" {
			t.Fatalf("clinic_profiles.country_metadata_json não preservado: %s", string(countryMetaRaw))
		}
		if userNationalID != "52998224725" {
			t.Fatalf("users.national_id foi alterado: %q", userNationalID)
		}
		if dataRegion != "southamerica-east1" {
			t.Fatalf("tenants.data_region foi alterado: %q", dataRegion)
		}
		if !contracted || operational {
			t.Fatalf("esperava MOD-LOC-BR com contracted_enabled=true e operational_enabled=false, obteve contracted=%v operational=%v", contracted, operational)
		}

		beforeStr := string(auditBefore)
		afterStr := string(auditAfter)
		for _, want := range []string{"BR", "BRL", "MOD-LOC-BR"} {
			if !strings.Contains(beforeStr, want) {
				t.Fatalf("audit_logs.before_state_json deveria conter %q; obteve: %s", want, beforeStr)
			}
		}
		for _, want := range []string{"BO", "BOB", "GENERIC"} {
			if !strings.Contains(afterStr, want) {
				t.Fatalf("audit_logs.after_state_json deveria conter %q; obteve: %s", want, afterStr)
			}
		}
	})

	// =========================================================================
	// CA-04 — PUT /api/v1/clinic/localization alterna BO (GENERIC) para BR inserindo/ativando MOD-LOC-BR via UPSERT
	// =========================================================================
	t.Run("CA-04_put_alterna_bo_para_br_ativando_mod_loc_br_via_upsert_em_qualquer_plano", func(t *testing.T) {
		tenant := h.seedTenant(seedTenantParams{
			PlanCode:        "INDIVIDUAL",
			CountryCode:     "BO",
			DefaultLocale:   "es-BO",
			CurrencyCode:    "BOB",
			UnitTimezone:    "America/La_Paz",
			UnitVersion:     2,
			AcceptLegalDocs: true,
			Modules: map[string]moduleEntitlementSeed{
				"MOD-CORE": {Contracted: true, Operational: true},
				"MOD-PAC":  {Contracted: true, Operational: true},
				"MOD-AGE":  {Contracted: true, Operational: true},
				// Propositalmente SEM linha prévia de MOD-LOC-BR!
			},
		})
		admin := h.seedUserWithSession(seedUserParams{
			TenantID: tenant.TenantID,
			UnitID:   tenant.DefaultUnitID,
			RoleID:   tenant.AdminRoleID,
		})

		rec := h.doRequest(http.MethodPut, "/api/v1/clinic/localization", map[string]any{
			"country_code":   "BR",
			"locale":         "pt-BR",
			"currency_code":  "BRL",
			"timezone":       "America/Sao_Paulo",
			"confirm_impact": true,
		}, authHeaders(admin, map[string]string{
			"If-Match": `"v2"`,
		}))
		if rec.Code != http.StatusOK {
			t.Fatalf("esperava HTTP 200, obteve %d (body=%s)", rec.Code, rec.Body.String())
		}
		if gotETag := rec.Header().Get("ETag"); gotETag != `"v3"` {
			t.Fatalf("esperava ETag \"v3\", obteve %q", gotETag)
		}

		var dto platformhttp.ClinicLocalizationDTO
		if err := json.Unmarshal(rec.Body.Bytes(), &dto); err != nil {
			t.Fatalf("JSON inválido: %v", err)
		}
		if dto.Version != 3 || dto.ActivePack.ModuleCode != "MOD-LOC-BR" || dto.ActivePack.IsGenericFallback {
			t.Fatalf("active_pack/version divergente: %+v", dto)
		}

		hasPersonCPF := slices.ContainsFunc(dto.Localization.PersonDocumentTypes, func(s localization.PersonDocumentTypeSpec) bool {
			return s.Code == "CPF"
		})
		hasClinicCNPJ := slices.ContainsFunc(dto.Localization.ClinicTaxIDTypes, func(s localization.ClinicTaxIDTypeSpec) bool {
			return s.Code == "CNPJ"
		})
		hasPix := slices.ContainsFunc(dto.Localization.PaymentMethods, func(s localization.PaymentMethodSpec) bool {
			return s.Code == "PIX"
		})
		if !hasPersonCPF || !hasClinicCNPJ || dto.Localization.LicenseSchema.AuthorityDefault != "CRO" || !hasPix {
			t.Fatalf("ClientLocalizationMetadata de MOD-LOC-BR incompleto: CPF=%v CNPJ=%v license=%q PIX=%v",
				hasPersonCPF, hasClinicCNPJ, dto.Localization.LicenseSchema.AuthorityDefault, hasPix)
		}

		var (
			planCode                string
			contracted, operational bool
			auditBefore, auditAfter []byte
		)
		if err := db.WithTenantTx(context.Background(), h.appPool, tenant.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
			if err := tx.QueryRow(txCtx, `SELECT plan_code FROM tenants WHERE id = $1`, tenant.TenantID).Scan(&planCode); err != nil {
				return err
			}
			if err := tx.QueryRow(txCtx, `
				SELECT contracted_enabled, operational_enabled
				FROM tenant_entitlements
				WHERE tenant_id = $1 AND module_code = 'MOD-LOC-BR'
			`, tenant.TenantID).Scan(&contracted, &operational); err != nil {
				return err
			}
			return tx.QueryRow(txCtx, `
				SELECT before_state_json, after_state_json
				FROM audit_logs
				WHERE tenant_id = $1 AND before_state_json IS NOT NULL AND after_state_json IS NOT NULL
				ORDER BY timestamp_utc DESC
				LIMIT 1
			`, tenant.TenantID).Scan(&auditBefore, &auditAfter)
		}); err != nil {
			t.Fatalf("falha ao verificar UPSERT e audit_logs no PostgreSQL: %v", err)
		}
		if planCode != "INDIVIDUAL" || !contracted || !operational {
			t.Fatalf("esperava plano INDIVIDUAL com MOD-LOC-BR ativo; obteve plan=%q contracted=%v operational=%v", planCode, contracted, operational)
		}
		if !strings.Contains(string(auditBefore), "BO") || !strings.Contains(string(auditAfter), "BR") {
			t.Fatalf("audit_logs deveria registrar transição BO->BR; before=%s after=%s", string(auditBefore), string(auditAfter))
		}
	})

	// =========================================================================
	// CA-06 — PUT /api/v1/clinic/localization rejeita códigos regionais inválidos ou ausência de confirmação explícita
	// =========================================================================
	t.Run("CA-06_put_rejeita_codigos_invalidos_ou_confirm_impact_false_com_422_VALIDATION_ERROR", func(t *testing.T) {
		tenant := h.seedTenant(seedTenantParams{AcceptLegalDocs: true})
		admin := h.seedUserWithSession(seedUserParams{
			TenantID: tenant.TenantID,
			UnitID:   tenant.DefaultUnitID,
			RoleID:   tenant.AdminRoleID,
		})

		cases := []struct {
			name       string
			country    string
			locale     string
			currency   string
			timezone   string
			confirm    bool
			expectAttr string
		}{
			{"country_code_invalido", "99", "pt-BR", "BRL", "America/Sao_Paulo", true, "country_code"},
			{"locale_invalido", "BR", "pt_INVALIDO_999", "BRL", "America/Sao_Paulo", true, "locale"},
			{"currency_code_invalido", "BR", "pt-BR", "ZZZ", "America/Sao_Paulo", true, "currency_code"},
			{"timezone_invalido", "BR", "pt-BR", "BRL", "Mars/Phobos", true, "timezone"},
			{"confirm_impact_false", "BO", "es-BO", "BOB", "America/La_Paz", false, "confirm_impact"},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				rec := h.doRequest(http.MethodPut, "/api/v1/clinic/localization", map[string]any{
					"country_code":   tc.country,
					"locale":         tc.locale,
					"currency_code":  tc.currency,
					"timezone":       tc.timezone,
					"confirm_impact": tc.confirm,
				}, authHeaders(admin, map[string]string{"If-Match": `"v1"`}))

				if rec.Code != http.StatusUnprocessableEntity {
					t.Fatalf("esperava HTTP 422, obteve %d (body=%s)", rec.Code, rec.Body.String())
				}
				prob := decodeProblem(t, rec)
				if prob.Code != "VALIDATION_ERROR" {
					t.Fatalf("esperava code=VALIDATION_ERROR, obteve %q (body=%s)", prob.Code, rec.Body.String())
				}
				if !problemReferencesField(prob, tc.expectAttr) {
					t.Fatalf("esperava referência ao campo %q em RFC 9457, obteve field=%q errors=%+v", tc.expectAttr, prob.Field, prob.Errors)
				}
			})
		}
	})

	// =========================================================================
	// CA-07 — Usuário não-administrador altera seu preferred_locale sem modificar o CountryPack nem outros usuários
	// =========================================================================
	t.Run("CA-07_dentista_altera_preferred_locale_sem_modificar_country_pack_nem_outros_usuarios", func(t *testing.T) {
		tenant := h.seedTenant(seedTenantParams{AcceptLegalDocs: true})
		admin := h.seedUserWithSession(seedUserParams{
			TenantID: tenant.TenantID,
			UnitID:   tenant.DefaultUnitID,
			RoleID:   tenant.AdminRoleID,
		})
		dentist := h.seedUserWithSession(seedUserParams{
			TenantID:  tenant.TenantID,
			UnitID:    tenant.DefaultUnitID,
			RoleID:    tenant.DentistRoleID,
			IsDentist: true,
		})

		rec := h.doRequest(http.MethodPatch, "/api/v1/auth/me", map[string]any{
			"preferred_locale": "en-US",
		}, authHeaders(dentist, nil))
		if rec.Code != http.StatusOK {
			t.Fatalf("esperava HTTP 200, obteve %d (body=%s)", rec.Code, rec.Body.String())
		}

		var bootstrap platformauth.SessionBootstrap
		if err := json.Unmarshal(rec.Body.Bytes(), &bootstrap); err != nil {
			t.Fatalf("JSON inválido em PATCH /api/v1/auth/me: %v", err)
		}
		if bootstrap.UserPreferredLocale == nil || *bootstrap.UserPreferredLocale != "en-US" {
			t.Fatalf("esperava user_preferred_locale=en-US, obteve %v", bootstrap.UserPreferredLocale)
		}
		if bootstrap.EffectiveUILocale != "en-US" {
			t.Fatalf("esperava effective_ui_locale=en-US, obteve %q", bootstrap.EffectiveUILocale)
		}
		if bootstrap.CountryCode != "BR" || bootstrap.CurrencyCode != "BRL" || bootstrap.Localization.ModuleCode != "MOD-LOC-BR" {
			t.Fatalf("CountryPack/parâmetros da clínica não deveriam mudar: %+v", bootstrap)
		}

		// Banco confirma preferred_locale do dentista
		var dbPref *string
		if err := db.WithTenantTx(context.Background(), h.appPool, tenant.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
			return tx.QueryRow(txCtx, `SELECT preferred_locale FROM users WHERE tenant_id = $1 AND id = $2`, tenant.TenantID, dentist.UserID).Scan(&dbPref)
		}); err != nil {
			t.Fatalf("falha ao ler preferred_locale do banco: %v", err)
		}
		if dbPref == nil || *dbPref != "en-US" {
			t.Fatalf("esperava preferred_locale='en-US' no PostgreSQL, obteve %v", dbPref)
		}

		// Contexto do Administrador permanece em pt-BR
		adminMe := h.doRequest(http.MethodGet, "/api/v1/auth/me", nil, authHeaders(admin, nil))
		if adminMe.Code != http.StatusOK {
			t.Fatalf("esperava HTTP 200 em GET /api/v1/auth/me do admin, obteve %d", adminMe.Code)
		}
		var adminBootstrap platformauth.SessionBootstrap
		if err := json.Unmarshal(adminMe.Body.Bytes(), &adminBootstrap); err != nil {
			t.Fatalf("JSON inválido: %v", err)
		}
		if adminBootstrap.UserPreferredLocale != nil || adminBootstrap.EffectiveUILocale != "pt-BR" {
			t.Fatalf("contexto do Admin foi afetado: pref=%v effective=%q", adminBootstrap.UserPreferredLocale, adminBootstrap.EffectiveUILocale)
		}
	})

	// =========================================================================
	// CA-08 — Definir preferred_locale como null restaura a herança do locale da unidade/clínica
	// =========================================================================
	t.Run("CA-08_preferred_locale_null_restaura_heranca_da_clinica", func(t *testing.T) {
		tenant := h.seedTenant(seedTenantParams{
			DefaultLocale:   "pt-BR",
			AcceptLegalDocs: true,
		})
		user := h.seedUserWithSession(seedUserParams{
			TenantID:        tenant.TenantID,
			UnitID:          tenant.DefaultUnitID,
			RoleID:          tenant.DentistRoleID,
			PreferredLocale: strPtr("en-US"),
		})

		rec := h.doRequest(http.MethodPatch, "/api/v1/auth/me", map[string]any{
			"preferred_locale": nil,
		}, authHeaders(user, nil))
		if rec.Code != http.StatusOK {
			t.Fatalf("esperava HTTP 200, obteve %d (body=%s)", rec.Code, rec.Body.String())
		}

		var bootstrap platformauth.SessionBootstrap
		if err := json.Unmarshal(rec.Body.Bytes(), &bootstrap); err != nil {
			t.Fatalf("JSON inválido: %v", err)
		}
		if bootstrap.UserPreferredLocale != nil || bootstrap.EffectiveUILocale != "pt-BR" {
			t.Fatalf("esperava user_preferred_locale=nil e effective_ui_locale=pt-BR, obteve %v / %q", bootstrap.UserPreferredLocale, bootstrap.EffectiveUILocale)
		}

		var dbPref *string
		if err := db.WithTenantTx(context.Background(), h.appPool, tenant.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
			return tx.QueryRow(txCtx, `SELECT preferred_locale FROM users WHERE tenant_id = $1 AND id = $2`, tenant.TenantID, user.UserID).Scan(&dbPref)
		}); err != nil {
			t.Fatalf("falha ao ler preferred_locale do banco: %v", err)
		}
		if dbPref != nil {
			t.Fatalf("esperava preferred_locale NULL no banco, obteve %q", *dbPref)
		}
	})

	// =========================================================================
	// CA-09 — PATCH /api/v1/auth/me rejeita tag BCP 47 inválida
	// =========================================================================
	t.Run("CA-09_patch_auth_me_rejeita_tag_bcp47_invalida", func(t *testing.T) {
		tenant := h.seedTenant(seedTenantParams{AcceptLegalDocs: true})
		user := h.seedUserWithSession(seedUserParams{
			TenantID: tenant.TenantID,
			UnitID:   tenant.DefaultUnitID,
			RoleID:   tenant.DentistRoleID,
		})

		invalidLocales := []struct {
			name string
			val  string
		}{
			{"numerico", "123-456"},
			{"underscore_invalido", "pt_BR_INVALID"},
			{"string_vazia", ""},
		}

		for _, tc := range invalidLocales {
			t.Run(tc.name, func(t *testing.T) {
				rec := h.doRequest(http.MethodPatch, "/api/v1/auth/me", map[string]any{
					"preferred_locale": tc.val,
				}, authHeaders(user, nil))
				if rec.Code != http.StatusUnprocessableEntity {
					t.Fatalf("esperava HTTP 422 para %q, obteve %d (body=%s)", tc.val, rec.Code, rec.Body.String())
				}
				prob := decodeProblem(t, rec)
				if prob.Code != "VALIDATION_ERROR" {
					t.Fatalf("esperava code=VALIDATION_ERROR, obteve %q", prob.Code)
				}
				if !problemReferencesField(prob, "preferred_locale") {
					t.Fatalf("esperava referência ao campo preferred_locale, obteve field=%q errors=%+v", prob.Field, prob.Errors)
				}
			})
		}
	})

	// =========================================================================
	// CA-10 — Requisições sem token ou com sessão revogada retornam 401
	// =========================================================================
	t.Run("CA-10_sem_token_ou_sessao_revogada_retornam_401", func(t *testing.T) {
		tenant := h.seedTenant(seedTenantParams{AcceptLegalDocs: true})
		revokedUser := h.seedUserWithSession(seedUserParams{
			TenantID:      tenant.TenantID,
			UnitID:        tenant.DefaultUnitID,
			RoleID:        tenant.AdminRoleID,
			RevokeSession: true,
		})

		validPutBody := map[string]any{
			"country_code":   "BO",
			"locale":         "es-BO",
			"currency_code":  "BOB",
			"timezone":       "America/La_Paz",
			"confirm_impact": true,
		}
		validPatchBody := map[string]any{"preferred_locale": "en-US"}

		cases := []struct {
			name       string
			method     string
			path       string
			body       any
			revoked    bool
			expectCode string
		}{
			{"get_sem_token", http.MethodGet, "/api/v1/clinic/localization", nil, false, "AUTH_TOKEN_INVALID"},
			{"put_sem_token", http.MethodPut, "/api/v1/clinic/localization", validPutBody, false, "AUTH_TOKEN_INVALID"},
			{"patch_sem_token", http.MethodPatch, "/api/v1/auth/me", validPatchBody, false, "AUTH_TOKEN_INVALID"},
			{"get_sessao_revogada", http.MethodGet, "/api/v1/clinic/localization", nil, true, "SESSION_REVOKED"},
			{"put_sessao_revogada", http.MethodPut, "/api/v1/clinic/localization", validPutBody, true, "SESSION_REVOKED"},
			{"patch_sessao_revogada", http.MethodPatch, "/api/v1/auth/me", validPatchBody, true, "SESSION_REVOKED"},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				var hdrs map[string]string
				if tc.revoked {
					hdrs = authHeaders(revokedUser, map[string]string{"If-Match": `"v1"`})
				}
				rec := h.doRequest(tc.method, tc.path, tc.body, hdrs)
				if rec.Code != http.StatusUnauthorized {
					t.Fatalf("esperava HTTP 401, obteve %d (body=%s)", rec.Code, rec.Body.String())
				}
				prob := decodeProblem(t, rec)
				if prob.Code != tc.expectCode {
					t.Fatalf("esperava code=%s, obteve %q", tc.expectCode, prob.Code)
				}
			})
		}
	})

	// =========================================================================
	// CA-11 — ModuleGuard bloqueia rotas com 403 MODULE_DISABLED quando MOD-CORE está inativo
	// =========================================================================
	t.Run("CA-11_module_guard_bloqueia_com_403_MODULE_DISABLED_quando_mod_core_inativo", func(t *testing.T) {
		tenant := h.seedTenant(seedTenantParams{
			AcceptLegalDocs: true,
			Modules: map[string]moduleEntitlementSeed{
				"MOD-CORE": {Contracted: true, Operational: false},
			},
		})
		admin := h.seedUserWithSession(seedUserParams{
			TenantID: tenant.TenantID,
			UnitID:   tenant.DefaultUnitID,
			RoleID:   tenant.AdminRoleID,
		})

		cases := []struct {
			name   string
			method string
			path   string
			body   any
		}{
			{"get_localization", http.MethodGet, "/api/v1/clinic/localization", nil},
			{"put_localization", http.MethodPut, "/api/v1/clinic/localization", map[string]any{
				"country_code": "BO", "locale": "es-BO", "currency_code": "BOB", "timezone": "America/La_Paz", "confirm_impact": true,
			}},
			{"patch_auth_me", http.MethodPatch, "/api/v1/auth/me", map[string]any{"preferred_locale": "en-US"}},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				rec := h.doRequest(tc.method, tc.path, tc.body, authHeaders(admin, map[string]string{"If-Match": `"v1"`}))
				if rec.Code != http.StatusForbidden {
					t.Fatalf("esperava HTTP 403, obteve %d (body=%s)", rec.Code, rec.Body.String())
				}
				prob := decodeProblem(t, rec)
				if prob.Code != "MODULE_DISABLED" || prob.Module != "MOD-CORE" {
					t.Fatalf("esperava code=MODULE_DISABLED e module=MOD-CORE, obteve code=%q module=%q", prob.Code, prob.Module)
				}
			})
		}
	})

	// =========================================================================
	// CA-12 — Autorização RBAC, senha expirada e Termos/DPA pendentes retornam 403
	// =========================================================================
	t.Run("CA-12_rbac_senha_expirada_e_termos_dpa_pendentes_retornam_403", func(t *testing.T) {
		activeTenant := h.seedTenant(seedTenantParams{AcceptLegalDocs: true})
		receptionist := h.seedUserWithSession(seedUserParams{
			TenantID: activeTenant.TenantID,
			UnitID:   activeTenant.DefaultUnitID,
			RoleID:   activeTenant.ReceptionistRoleID,
		})
		// Fixture RBAC explícita SEM core:clinic:view (role padrão ASSISTANT possui core:clinic:view).
		restrictedAssistant := h.seedUserWithSession(seedUserParams{
			TenantID: activeTenant.TenantID,
			UnitID:   activeTenant.DefaultUnitID,
			RoleID:   activeTenant.RestrictedRoleID,
		})

		expTenant := h.seedTenant(seedTenantParams{
			AcceptLegalDocs:        true,
			PasswordExpirationDays: intPtr(30),
		})
		expiredAt := time.Now().UTC().Add(-45 * 24 * time.Hour)
		expiredAdmin := h.seedUserWithSession(seedUserParams{
			TenantID:          expTenant.TenantID,
			UnitID:            expTenant.DefaultUnitID,
			RoleID:            expTenant.AdminRoleID,
			PasswordChangedAt: &expiredAt,
		})
		expiredUser := h.seedUserWithSession(seedUserParams{
			TenantID:          expTenant.TenantID,
			UnitID:            expTenant.DefaultUnitID,
			RoleID:            expTenant.DentistRoleID,
			PasswordChangedAt: &expiredAt,
		})

		pendingLegalTenant := h.seedTenant(seedTenantParams{AcceptLegalDocs: false})
		pendingAdmin := h.seedUserWithSession(seedUserParams{
			TenantID: pendingLegalTenant.TenantID,
			UnitID:   pendingLegalTenant.DefaultUnitID,
			RoleID:   pendingLegalTenant.AdminRoleID,
		})
		pendingUser := h.seedUserWithSession(seedUserParams{
			TenantID: pendingLegalTenant.TenantID,
			UnitID:   pendingLegalTenant.DefaultUnitID,
			RoleID:   pendingLegalTenant.DentistRoleID,
		})

		validPut := map[string]any{
			"country_code": "BO", "locale": "es-BO", "currency_code": "BOB", "timezone": "America/La_Paz", "confirm_impact": true,
		}
		validPatch := map[string]any{"preferred_locale": "en-US"}

		cases := []struct {
			name       string
			user       seededUser
			method     string
			path       string
			body       any
			expectCode string
		}{
			{"recepcionista_sem_core_clinic_configure", receptionist, http.MethodPut, "/api/v1/clinic/localization", validPut, "PERMISSION_DENIED"},
			{"auxiliar_sem_core_clinic_view", restrictedAssistant, http.MethodGet, "/api/v1/clinic/localization", nil, "PERMISSION_DENIED"},
			{"admin_com_senha_expirada", expiredAdmin, http.MethodPut, "/api/v1/clinic/localization", validPut, "PASSWORD_EXPIRED"},
			{"admin_com_termos_dpa_pendentes", pendingAdmin, http.MethodPut, "/api/v1/clinic/localization", validPut, "LEGAL_ACCEPTANCE_REQUIRED"},
			{"usuario_com_senha_expirada", expiredUser, http.MethodPatch, "/api/v1/auth/me", validPatch, "PASSWORD_EXPIRED"},
			{"usuario_com_termos_dpa_pendentes", pendingUser, http.MethodPatch, "/api/v1/auth/me", validPatch, "LEGAL_ACCEPTANCE_REQUIRED"},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				rec := h.doRequest(tc.method, tc.path, tc.body, authHeaders(tc.user, map[string]string{"If-Match": `"v1"`}))
				if rec.Code != http.StatusForbidden {
					t.Fatalf("esperava HTTP 403, obteve %d (body=%s)", rec.Code, rec.Body.String())
				}
				prob := decodeProblem(t, rec)
				if prob.Code != tc.expectCode {
					t.Fatalf("esperava code=%s, obteve %q", tc.expectCode, prob.Code)
				}
			})
		}
	})

	// =========================================================================
	// CA-13 — Ciclo de assinatura aplica TENANT_READ_ONLY (liberando GET) e TENANT_SUSPENDED
	// =========================================================================
	t.Run("CA-13_ciclo_assinatura_read_only_libera_get_e_bloqueia_mutacoes_e_suspended_bloqueia_tudo", func(t *testing.T) {
		readOnlyTenant := h.seedTenant(seedTenantParams{Status: platformauth.TenantStatusReadOnly, AcceptLegalDocs: true})
		readOnlyAdmin := h.seedUserWithSession(seedUserParams{
			TenantID: readOnlyTenant.TenantID,
			UnitID:   readOnlyTenant.DefaultUnitID,
			RoleID:   readOnlyTenant.AdminRoleID,
		})

		suspendedTenant := h.seedTenant(seedTenantParams{Status: platformauth.TenantStatusSuspended, AcceptLegalDocs: true})
		suspendedAdmin := h.seedUserWithSession(seedUserParams{
			TenantID: suspendedTenant.TenantID,
			UnitID:   suspendedTenant.DefaultUnitID,
			RoleID:   suspendedTenant.AdminRoleID,
		})

		pendingTenant := h.seedTenant(seedTenantParams{Status: platformauth.TenantStatusPendingPayment, AcceptLegalDocs: true})
		pendingAdmin := h.seedUserWithSession(seedUserParams{
			TenantID: pendingTenant.TenantID,
			UnitID:   pendingTenant.DefaultUnitID,
			RoleID:   pendingTenant.AdminRoleID,
		})

		validPut := map[string]any{
			"country_code": "BO", "locale": "es-BO", "currency_code": "BOB", "timezone": "America/La_Paz", "confirm_impact": true,
		}
		validPatch := map[string]any{"preferred_locale": "en-US"}

		cases := []struct {
			name         string
			user         seededUser
			method       string
			path         string
			body         any
			expectStatus int
			expectCode   string
		}{
			{"read_only_get_localization", readOnlyAdmin, http.MethodGet, "/api/v1/clinic/localization", nil, http.StatusOK, ""},
			{"read_only_put_localization", readOnlyAdmin, http.MethodPut, "/api/v1/clinic/localization", validPut, http.StatusForbidden, "TENANT_READ_ONLY"},
			{"read_only_patch_auth_me", readOnlyAdmin, http.MethodPatch, "/api/v1/auth/me", validPatch, http.StatusForbidden, "TENANT_READ_ONLY"},
			{"suspended_get_localization", suspendedAdmin, http.MethodGet, "/api/v1/clinic/localization", nil, http.StatusForbidden, "TENANT_SUSPENDED"},
			{"suspended_patch_auth_me", suspendedAdmin, http.MethodPatch, "/api/v1/auth/me", validPatch, http.StatusForbidden, "TENANT_SUSPENDED"},
			{"pending_payment_put_localization", pendingAdmin, http.MethodPut, "/api/v1/clinic/localization", validPut, http.StatusForbidden, "TENANT_SUSPENDED"},
			{"pending_payment_patch_auth_me", pendingAdmin, http.MethodPatch, "/api/v1/auth/me", validPatch, http.StatusForbidden, "TENANT_SUSPENDED"},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				rec := h.doRequest(tc.method, tc.path, tc.body, authHeaders(tc.user, map[string]string{"If-Match": `"v1"`}))
				if rec.Code != tc.expectStatus {
					t.Fatalf("esperava HTTP %d, obteve %d (body=%s)", tc.expectStatus, rec.Code, rec.Body.String())
				}
				if tc.expectStatus == http.StatusForbidden {
					prob := decodeProblem(t, rec)
					if prob.Code != tc.expectCode {
						t.Fatalf("esperava code=%s, obteve %q", tc.expectCode, prob.Code)
					}
				}
			})
		}
	})

	// =========================================================================
	// CA-14 — Isolamento multi-tenant impede Tenant A de acessar ou alterar localização de unidade do Tenant B
	// =========================================================================
	t.Run("CA-14_isolamento_multi_tenant_bloqueia_x_unit_id_de_outro_tenant", func(t *testing.T) {
		tenantA := h.seedTenant(seedTenantParams{
			CountryCode:     "BR",
			DefaultLocale:   "pt-BR",
			CurrencyCode:    "BRL",
			AcceptLegalDocs: true,
		})
		adminA := h.seedUserWithSession(seedUserParams{
			TenantID: tenantA.TenantID,
			UnitID:   tenantA.DefaultUnitID,
			RoleID:   tenantA.AdminRoleID,
		})

		tenantB := h.seedTenant(seedTenantParams{
			CountryCode:          "BO",
			DefaultLocale:        "es-BO",
			CurrencyCode:         "BOB",
			UnitTimezone:         "America/La_Paz",
			UnitCountryOverride:  strPtr("BO"),
			UnitCurrencyOverride: strPtr("BOB"),
			AcceptLegalDocs:      true,
		})

		getRec := h.doRequest(http.MethodGet, "/api/v1/clinic/localization", nil, authHeaders(adminA, map[string]string{
			"X-Unit-Id": tenantB.DefaultUnitID.String(),
		}))
		if getRec.Code != http.StatusForbidden && getRec.Code != http.StatusNotFound {
			t.Fatalf("GET cross-tenant esperava 403 ou 404, obteve %d (body=%s)", getRec.Code, getRec.Body.String())
		}
		_ = decodeProblem(t, getRec)
		if strings.Contains(getRec.Body.String(), "BOB") || strings.Contains(getRec.Body.String(), "La_Paz") {
			t.Fatalf("vazamento de metadados do Tenant B no GET: %s", getRec.Body.String())
		}

		putRec := h.doRequest(http.MethodPut, "/api/v1/clinic/localization", map[string]any{
			"country_code":   "BR",
			"locale":         "pt-BR",
			"currency_code":  "BRL",
			"timezone":       "America/Sao_Paulo",
			"confirm_impact": true,
		}, authHeaders(adminA, map[string]string{
			"X-Unit-Id": tenantB.DefaultUnitID.String(),
			"If-Match":  `"v1"`,
		}))
		if putRec.Code != http.StatusForbidden && putRec.Code != http.StatusNotFound {
			t.Fatalf("PUT cross-tenant esperava 403 ou 404, obteve %d (body=%s)", putRec.Code, putRec.Body.String())
		}
		_ = decodeProblem(t, putRec)

		// Tenant B permanece intacto em BO/BOB no PostgreSQL
		var countryB, currencyB string
		if err := db.WithTenantTx(context.Background(), h.appPool, tenantB.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
			return tx.QueryRow(txCtx, `
				SELECT coalesce(nullif(u.country_code, ''), t.country_code),
				       coalesce(nullif(u.currency_code, ''), t.currency_code)
				FROM units u
				JOIN tenants t ON t.id = u.tenant_id
				WHERE u.tenant_id = $1 AND u.id = $2
			`, tenantB.TenantID, tenantB.DefaultUnitID).Scan(&countryB, &currencyB)
		}); err != nil {
			t.Fatalf("falha ao consultar unidade do Tenant B: %v", err)
		}
		if countryB != "BO" || currencyB != "BOB" {
			t.Fatalf("unidade do Tenant B foi corrompida: country=%q currency=%q", countryB, currencyB)
		}
	})

	// =========================================================================
	// CA-15 — Concorrência otimista rejeita If-Match divergente ou ausente com 412 CONCURRENT_MODIFICATION
	// =========================================================================
	t.Run("CA-15_concorrencia_otimista_rejeita_if_match_divergente_ou_ausente_com_412", func(t *testing.T) {
		tenant := h.seedTenant(seedTenantParams{
			UnitVersion:     2,
			AcceptLegalDocs: true,
		})
		admin := h.seedUserWithSession(seedUserParams{
			TenantID: tenant.TenantID,
			UnitID:   tenant.DefaultUnitID,
			RoleID:   tenant.AdminRoleID,
		})

		cases := []struct {
			name    string
			ifMatch string
		}{
			{"if_match_divergente", `"v1"`},
			{"if_match_ausente", ""},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				extra := map[string]string{}
				if tc.ifMatch != "" {
					extra["If-Match"] = tc.ifMatch
				}
				rec := h.doRequest(http.MethodPut, "/api/v1/clinic/localization", map[string]any{
					"country_code":   "BO",
					"locale":         "es-BO",
					"currency_code":  "BOB",
					"timezone":       "America/La_Paz",
					"confirm_impact": true,
				}, authHeaders(admin, extra))

				if rec.Code != http.StatusPreconditionFailed {
					t.Fatalf("esperava HTTP 412, obteve %d (body=%s)", rec.Code, rec.Body.String())
				}
				prob := decodeProblem(t, rec)
				if prob.Code != "CONCURRENT_MODIFICATION" {
					t.Fatalf("esperava code=CONCURRENT_MODIFICATION, obteve %q", prob.Code)
				}

				var currentVersion int
				if err := db.WithTenantTx(context.Background(), h.appPool, tenant.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
					return tx.QueryRow(txCtx, `SELECT version FROM units WHERE tenant_id = $1 AND id = $2`, tenant.TenantID, tenant.DefaultUnitID).Scan(&currentVersion)
				}); err != nil {
					t.Fatalf("falha ao consultar units.version: %v", err)
				}
				if currentVersion != 2 {
					t.Fatalf("esperava units.version preservada em 2, obteve %d", currentVersion)
				}
			})
		}
	})
}
