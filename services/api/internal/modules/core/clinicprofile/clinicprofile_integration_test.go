package clinicprofile_test

import (
	"bytes"
	"context"
	"database/sql"
	"encoding/binary"
	"encoding/json"
	"fmt"
	"hash/crc32"
	"image/jpeg"
	"image/png"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"net/url"
	"os"
	"path/filepath"
	"runtime"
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
	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/clinicprofile"
	"github.com/raffsalvetti/odontobit/services/api/internal/modules/loc/br"
	platformauth "github.com/raffsalvetti/odontobit/services/api/internal/platform/auth"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/config"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/db"
	platformhttp "github.com/raffsalvetti/odontobit/services/api/internal/platform/http"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/idp"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/logging"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/ratelimit"
	localstorage "github.com/raffsalvetti/odontobit/services/api/internal/platform/storage/local"
)

const (
	profileTestTermsVersion = "v1.0"
	profileTestTermsSHA256  = config.DefaultLegalTermsSHA256
	profileTestDPAVersion   = "v1.0"
	profileTestDPASHA256    = config.DefaultLegalDPASHA256
)

type fakeProfileIDP struct {
	mu     sync.Mutex
	tokens map[string]idp.VerifiedIDToken
}

var _ idp.AuthClient = (*fakeProfileIDP)(nil)

func newFakeProfileIDP() *fakeProfileIDP {
	return &fakeProfileIDP{tokens: make(map[string]idp.VerifiedIDToken)}
}

func (f *fakeProfileIDP) registerToken(rawToken string, verified idp.VerifiedIDToken) {
	f.mu.Lock()
	defer f.mu.Unlock()
	f.tokens[rawToken] = verified
}

func (f *fakeProfileIDP) VerifyIDToken(_ context.Context, rawIDToken string) (idp.VerifiedIDToken, error) {
	f.mu.Lock()
	defer f.mu.Unlock()
	verified, ok := f.tokens[strings.TrimSpace(rawIDToken)]
	if !ok {
		return idp.VerifiedIDToken{}, idp.ErrInvalidIDToken
	}
	return verified, nil
}

func (f *fakeProfileIDP) UpdatePassword(_ context.Context, _, _ string) error { return nil }
func (f *fakeProfileIDP) RevokeRefreshTokens(_ context.Context, _ string) error {
	return nil
}

type profileTestHarness struct {
	t               *testing.T
	appPool         *pgxpool.Pool
	provisionerPool *pgxpool.Pool
	idp             *fakeProfileIDP
	locRegistry     *localization.Registry
	storageClient   *localstorage.Client
	storageDir      string
	legalCfg        platformauth.LegalDocumentsConfig
	server          *platformhttp.Server
}

type moduleSeed struct {
	Contracted  bool
	Operational bool
}

type seedClinicTenantParams struct {
	Status                 string
	EntityType             string
	CountryCode            string
	DefaultLocale          string
	CurrencyCode           string
	UnitTimezone           string
	MaxStorageBytes        int64
	StorageUsedBytes       int64
	ProfileVersion         int
	LegalName              string
	TradeName              string
	TaxIDType              *string
	TaxID                  *string
	HealthFacilityReg      *string
	SanitaryLicenseNum     *string
	SanitaryLicenseExpires *string
	AddressJSON            string
	CountryMetadataJSON    string
	ContactsJSON           string
	LogoGCSPath            *string
	LogoSizeBytes          int64
	LogoMonoGCSPath        *string
	LogoMonoSizeBytes      int64
	PrimaryColor           *string
	FooterText             *string
	PasswordExpirationDays *int
	Modules                map[string]moduleSeed
	AcceptLegalDocs        bool
}

type seededClinicTenant struct {
	TenantID         uuid.UUID
	DefaultUnitID    uuid.UUID
	AdminRoleID      uuid.UUID
	ViewerRoleID     uuid.UUID // Apenas core:clinic:view
	RestrictedRoleID uuid.UUID // Sem core:clinic:view
}

type seedClinicUserParams struct {
	TenantID          uuid.UUID
	UnitID            uuid.UUID
	RoleID            uuid.UUID
	Email             string
	FullName          string
	IsDentist         bool
	Status            string
	PasswordChangedAt *time.Time
	RevokeSession     bool
	LicenseAuthority  string
	LicenseRegion     string
	LicenseNumber     string
	LicenseFormatted  string
	CreateDentistRow  bool
}

type seededClinicUser struct {
	UserID      uuid.UUID
	TenantID    uuid.UUID
	UnitID      uuid.UUID
	RoleID      uuid.UUID
	FirebaseUID string
	Token       string
	SessionID   uuid.UUID
}

type problemDetailResp struct {
	Type         string            `json:"type"`
	Title        string            `json:"title"`
	Status       int               `json:"status"`
	Detail       string            `json:"detail"`
	Code         string            `json:"code"`
	Module       string            `json:"module"`
	LimitKey     string            `json:"limit_key"`
	CurrentUsage *int64            `json:"current_usage"`
	MaxAllowed   *int64            `json:"max_allowed"`
	Field        string            `json:"field"`
	ReasonCode   string            `json:"reason_code"`
	Params       map[string]string `json:"params"`
	RequestID    string            `json:"request_id"`
}

func profileRepoRoot(t *testing.T) string {
	t.Helper()
	_, filename, _, ok := runtime.Caller(0)
	if !ok {
		t.Fatal("falha ao resolver caminho do arquivo de teste")
	}
	return filepath.Clean(filepath.Join(filepath.Dir(filename), "..", "..", "..", "..", "..", ".."))
}

func startProfileMigratedPostgres(t *testing.T) (appDSN, provisionerDSN string) {
	t.Helper()
	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Minute)
	defer cancel()

	root := profileRepoRoot(t)
	initScript := filepath.Join(root, "docker", "postgres", "initdb", "01-init-roles-and-extensions.sql")

	pgContainer, err := tcpostgres.Run(
		ctx,
		"postgres:16-alpine",
		tcpostgres.WithDatabase("odontobit_clinicprofile_test"),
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

func newProfileTestHarness(t *testing.T) *profileTestHarness {
	t.Helper()
	ctx := context.Background()
	appDSN, provDSN := startProfileMigratedPostgres(t)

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
		TermsVersion: profileTestTermsVersion,
		TermsSHA256:  profileTestTermsSHA256,
		DPAVersion:   profileTestDPAVersion,
		DPASHA256:    profileTestDPASHA256,
	}

	storageDir := t.TempDir()
	storageClient, err := localstorage.NewClient(storageDir, "http://example.local", "clinicprofile-test-signing-key")
	if err != nil {
		t.Fatalf("falha ao criar localstorage.Client: %v", err)
	}

	var discard bytes.Buffer
	logger := logging.NewLogger(&discard, slog.LevelInfo)
	fakeIDP := newFakeProfileIDP()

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
	profileSvc := clinicprofile.NewService(clinicprofile.ServiceDeps{
		AppPool:              appPool,
		LocalizationRegistry: reg,
		StorageClient:        storageClient,
		Logger:               logger,
	})

	srv := platformhttp.NewServer(platformhttp.ServerOptions{
		AppEnv:                 config.EnvLocal,
		Logger:                 logger,
		Pinger:                 appPool,
		DevStorageHandler:      storageClient.Handler(),
		LocalizationRegistry:   reg,
		RateLimiter:            ratelimit.NewMemoryLimiter(nil),
		IDPVerifier:            fakeIDP,
		AccessContextStore:     accessStore,
		AuthService:            authSvc,
		UserPreferencesService: authSvc,
		LegalService:           authSvc,
		InternalAuthAudit:      authSvc,
		ClinicProfileService:   profileSvc,
		SessionThrottleWindow:  180 * time.Second,
		LegalDocuments:         legalCfg,
	})

	return &profileTestHarness{
		t:               t,
		appPool:         appPool,
		provisionerPool: provPool,
		idp:             fakeIDP,
		locRegistry:     reg,
		storageClient:   storageClient,
		storageDir:      storageDir,
		legalCfg:        legalCfg,
		server:          srv,
	}
}

func (h *profileTestHarness) seedTenant(p seedClinicTenantParams) seededClinicTenant {
	h.t.Helper()
	ctx := context.Background()

	if p.Status == "" {
		p.Status = platformauth.TenantStatusActive
	}
	if p.EntityType == "" {
		p.EntityType = localization.EntityTypeOrganization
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
	if p.UnitTimezone == "" {
		p.UnitTimezone = "America/Sao_Paulo"
	}
	if p.MaxStorageBytes <= 0 {
		p.MaxStorageBytes = 10 * 1024 * 1024
	}
	if p.ProfileVersion <= 0 {
		p.ProfileVersion = 1
	}
	if p.LegalName == "" {
		p.LegalName = "Clínica OdontoBit Ltda"
	}
	if p.TradeName == "" {
		p.TradeName = "OdontoBit Matriz"
	}
	if p.AddressJSON == "" {
		p.AddressJSON = "{}"
	}
	if p.CountryMetadataJSON == "" {
		p.CountryMetadataJSON = "{}"
	}
	if p.ContactsJSON == "" {
		p.ContactsJSON = "{}"
	}
	if p.Modules == nil {
		p.Modules = map[string]moduleSeed{
			"MOD-CORE":   {Contracted: true, Operational: true},
			"MOD-PAC":    {Contracted: true, Operational: true},
			"MOD-AGE":    {Contracted: true, Operational: true},
			"MOD-LOC-BR": {Contracted: true, Operational: true},
		}
	}

	tenantID := uuid.Must(uuid.NewV7())
	unitID := uuid.Must(uuid.NewV7())
	adminRoleID := uuid.Must(uuid.NewV7())
	viewerRoleID := uuid.Must(uuid.NewV7())
	restrictedRoleID := uuid.Must(uuid.NewV7())

	planLimitsJSON := fmt.Sprintf(`{"max_active_dentists":5,"max_active_users":10,"max_units":3,"max_storage_bytes":%d}`, p.MaxStorageBytes)

	tx, err := h.provisionerPool.Begin(ctx)
	if err != nil {
		h.t.Fatalf("seedTenant: begin provisioner: %v", err)
	}
	defer func() { _ = tx.Rollback(ctx) }()

	if _, err := tx.Exec(ctx, `
		INSERT INTO tenants (
			id, slug, plan_code, plan_limits_json, storage_used_bytes, status, entity_type,
			country_code, default_locale, currency_code, data_region,
			password_policy_json, password_expiration_days, version
		) VALUES (
			$1, $2, 'CLINIC', $3::jsonb, $4, $5, $6,
			$7, $8, $9, 'southamerica-east1',
			'{}'::jsonb, $10, 1
		)
	`, tenantID, "cli-"+tenantID.String(), planLimitsJSON, p.StorageUsedBytes, p.Status, p.EntityType,
		p.CountryCode, p.DefaultLocale, p.CurrencyCode, p.PasswordExpirationDays); err != nil {
		h.t.Fatalf("seedTenant: insert tenant: %v", err)
	}

	if _, err := tx.Exec(ctx, `
		INSERT INTO units (tenant_id, id, name, is_default, timezone, status, version)
		VALUES ($1, $2, 'Matriz', true, $3, 'ACTIVE', 1)
	`, tenantID, unitID, p.UnitTimezone); err != nil {
		h.t.Fatalf("seedTenant: insert unit: %v", err)
	}

	if _, err := tx.Exec(ctx, `
		INSERT INTO clinic_profiles (
			tenant_id, unit_id, legal_name, trade_name, tax_id, tax_id_type,
			health_facility_reg, sanitary_license_num, sanitary_license_expires_at,
			address_json, country_metadata_json, contacts_json,
			logo_gcs_path, logo_size_bytes, logo_mono_gcs_path, logo_mono_size_bytes,
			primary_color, footer_text, version
		) VALUES (
			$1, $2, $3, $4, $5, $6,
			$7, $8, $9::date,
			$10::jsonb, $11::jsonb, $12::jsonb,
			$13, $14, $15, $16,
			$17, $18, $19
		)
	`, tenantID, unitID, p.LegalName, p.TradeName, p.TaxID, p.TaxIDType,
		p.HealthFacilityReg, p.SanitaryLicenseNum, p.SanitaryLicenseExpires,
		p.AddressJSON, p.CountryMetadataJSON, p.ContactsJSON,
		p.LogoGCSPath, p.LogoSizeBytes, p.LogoMonoGCSPath, p.LogoMonoSizeBytes,
		p.PrimaryColor, p.FooterText, p.ProfileVersion); err != nil {
		h.t.Fatalf("seedTenant: insert clinic_profiles: %v", err)
	}

	roles := []struct {
		id    uuid.UUID
		code  string
		name  string
		perms [][3]string
	}{
		{
			id:   adminRoleID,
			code: "ADMIN",
			name: "Administrador",
			perms: [][3]string{
				{"MOD-CORE", "clinic", "view"},
				{"MOD-CORE", "clinic", "edit"},
				{"MOD-CORE", "clinic", "configure"},
			},
		},
		{
			id:   viewerRoleID,
			code: "CLINIC_VIEWER",
			name: "Visualizador da Clínica",
			perms: [][3]string{
				{"MOD-CORE", "clinic", "view"},
			},
		},
		{
			id:   restrictedRoleID,
			code: "NO_CLINIC_VIEW",
			name: "Perfil Sem Clinic View",
			perms: [][3]string{
				{"MOD-CORE", "rooms", "view"},
			},
		},
	}

	for _, role := range roles {
		if _, err := tx.Exec(ctx, `
			INSERT INTO roles (tenant_id, id, code, name, is_system, data_scope, can_view_clinical_data)
			VALUES ($1, $2, $3, $4, false, 'TENANT', true)
		`, tenantID, role.id, role.code, role.name); err != nil {
			h.t.Fatalf("seedTenant: insert role %s: %v", role.code, err)
		}
		for _, perm := range role.perms {
			if _, err := tx.Exec(ctx, `
				INSERT INTO role_permissions (tenant_id, role_id, module_code, resource, action)
				VALUES ($1, $2, $3, $4, $5)
			`, tenantID, role.id, perm[0], perm[1], perm[2]); err != nil {
				h.t.Fatalf("seedTenant: insert role_permission %v: %v", perm, err)
			}
		}
	}

	for modCode, ent := range p.Modules {
		if _, err := tx.Exec(ctx, `
			INSERT INTO tenant_entitlements (tenant_id, module_code, contracted_enabled, operational_enabled)
			VALUES ($1, $2, $3, $4)
		`, tenantID, modCode, ent.Contracted, ent.Operational); err != nil {
			h.t.Fatalf("seedTenant: insert entitlement %s: %v", modCode, err)
		}
	}

	if err := tx.Commit(ctx); err != nil {
		h.t.Fatalf("seedTenant: commit provisioner: %v", err)
	}

	if p.AcceptLegalDocs {
		h.seedLegalAcceptances(tenantID, unitID, adminRoleID)
	}

	return seededClinicTenant{
		TenantID:         tenantID,
		DefaultUnitID:    unitID,
		AdminRoleID:      adminRoleID,
		ViewerRoleID:     viewerRoleID,
		RestrictedRoleID: restrictedRoleID,
	}
}

func (h *profileTestHarness) seedLegalAcceptances(tenantID, unitID, adminRoleID uuid.UUID) {
	h.t.Helper()
	ctx := context.Background()
	acceptorID := uuid.Must(uuid.NewV7())
	now := time.Now().UTC()

	tx, err := h.provisionerPool.Begin(ctx)
	if err != nil {
		h.t.Fatalf("seedLegalAcceptances: begin: %v", err)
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
		h.t.Fatalf("seedLegalAcceptances: insert user: %v", err)
	}
	if _, err := tx.Exec(ctx, `
		INSERT INTO user_units (tenant_id, user_id, unit_id) VALUES ($1, $2, $3)
	`, tenantID, acceptorID, unitID); err != nil {
		h.t.Fatalf("seedLegalAcceptances: insert user_units: %v", err)
	}
	if err := tx.Commit(ctx); err != nil {
		h.t.Fatalf("seedLegalAcceptances: commit: %v", err)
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
		h.t.Fatalf("seedLegalAcceptances: insert acceptances: %v", err)
	}
}

func (h *profileTestHarness) seedUser(p seedClinicUserParams) seededClinicUser {
	h.t.Helper()
	ctx := context.Background()

	userID := uuid.Must(uuid.NewV7())
	sessionID := uuid.Must(uuid.NewV7())
	fbUID := "fb-" + userID.String()
	token := "tok-" + userID.String()
	now := time.Now().UTC()

	if p.Status == "" {
		p.Status = platformauth.UserStatusActive
	}
	if p.Email == "" {
		p.Email = "user-" + userID.String() + "@clinica.test"
	}
	if p.FullName == "" {
		p.FullName = "Usuário Teste"
	}
	pwdChanged := now
	if p.PasswordChangedAt != nil {
		pwdChanged = *p.PasswordChangedAt
	}

	tx, err := h.provisionerPool.Begin(ctx)
	if err != nil {
		h.t.Fatalf("seedUser: begin provisioner: %v", err)
	}
	defer func() { _ = tx.Rollback(ctx) }()

	if _, err := tx.Exec(ctx, `
		INSERT INTO users (
			tenant_id, id, firebase_uid, role_id, default_unit_id, full_name, display_name,
			email, is_dentist, status, activated_at, password_changed_at
		) VALUES (
			$1, $2, $3, $4, $5, $6, $6, $7, $8, $9, $10, $11
		)
	`, p.TenantID, userID, fbUID, p.RoleID, p.UnitID, p.FullName, p.Email, p.IsDentist, p.Status, now, pwdChanged); err != nil {
		h.t.Fatalf("seedUser: insert user: %v", err)
	}

	if _, err := tx.Exec(ctx, `
		INSERT INTO user_units (tenant_id, user_id, unit_id) VALUES ($1, $2, $3)
	`, p.TenantID, userID, p.UnitID); err != nil {
		h.t.Fatalf("seedUser: insert user_units: %v", err)
	}

	if p.CreateDentistRow {
		if _, err := tx.Exec(ctx, `
			INSERT INTO dentist_profiles (
				tenant_id, user_id, license_authority, license_region, license_number, license_formatted
			) VALUES ($1, $2, $3, $4, $5, $6)
		`, p.TenantID, userID, p.LicenseAuthority, p.LicenseRegion, p.LicenseNumber, p.LicenseFormatted); err != nil {
			h.t.Fatalf("seedUser: insert dentist_profiles: %v", err)
		}
	}

	if err := tx.Commit(ctx); err != nil {
		h.t.Fatalf("seedUser: commit provisioner: %v", err)
	}

	if err := db.WithTenantTx(ctx, h.appPool, p.TenantID, func(txCtx context.Context, appTx pgx.Tx) error {
		var revokedAt *time.Time
		if p.RevokeSession {
			revokedAt = &now
		}
		_, execErr := appTx.Exec(txCtx, `
			INSERT INTO user_sessions (
				tenant_id, id, user_id, unit_id, created_at, last_seen_at, expires_at, revoked_at
			) VALUES ($1, $2, $3, $4, $5, $5, $6, $7)
		`, p.TenantID, sessionID, userID, p.UnitID, now, now.Add(24*time.Hour), revokedAt)
		return execErr
	}); err != nil {
		h.t.Fatalf("seedUser: insert user_sessions: %v", err)
	}

	h.idp.registerToken(token, idp.VerifiedIDToken{
		FirebaseUID:   fbUID,
		Email:         p.Email,
		EmailVerified: true,
		TenantID:      p.TenantID.String(),
		UserID:        userID.String(),
		AuthTime:      now,
	})

	return seededClinicUser{
		UserID:      userID,
		TenantID:    p.TenantID,
		UnitID:      p.UnitID,
		RoleID:      p.RoleID,
		FirebaseUID: fbUID,
		Token:       token,
		SessionID:   sessionID,
	}
}

func (h *profileTestHarness) doJSON(method, target string, user *seededClinicUser, headers map[string]string, body any) *httptest.ResponseRecorder {
	h.t.Helper()
	var bodyReader *bytes.Reader
	if body != nil {
		raw, err := json.Marshal(body)
		if err != nil {
			h.t.Fatalf("falha ao serializar JSON: %v", err)
		}
		bodyReader = bytes.NewReader(raw)
	} else {
		bodyReader = bytes.NewReader(nil)
	}

	req := httptest.NewRequestWithContext(context.Background(), method, target, bodyReader)
	if body != nil {
		req.Header.Set("Content-Type", "application/json")
	}
	if user != nil {
		req.Header.Set("Authorization", "Bearer "+user.Token)
		req.Header.Set("X-Session-Id", user.SessionID.String())
	}
	for k, v := range headers {
		req.Header.Set(k, v)
	}

	rec := httptest.NewRecorder()
	h.server.Router.ServeHTTP(rec, req)
	return rec
}

func (h *profileTestHarness) writeRawStorageObject(objectKey string, content []byte) string {
	h.t.Helper()
	fullPath := filepath.Join(h.storageDir, filepath.FromSlash(objectKey))
	if err := os.MkdirAll(filepath.Dir(fullPath), 0o750); err != nil {
		h.t.Fatalf("writeRawStorageObject mkdir %s: %v", objectKey, err)
	}
	if err := os.WriteFile(fullPath, content, 0o600); err != nil {
		h.t.Fatalf("writeRawStorageObject write %s: %v", objectKey, err)
	}
	return fullPath
}

func (h *profileTestHarness) storageFileExists(objectKey string) bool {
	h.t.Helper()
	fullPath := filepath.Join(h.storageDir, filepath.FromSlash(objectKey))
	_, err := os.Stat(fullPath)
	return err == nil
}

func (h *profileTestHarness) queryTenantStorageUsed(tenantID uuid.UUID) int64 {
	h.t.Helper()
	var used int64
	err := db.WithTenantTx(context.Background(), h.appPool, tenantID, func(txCtx context.Context, tx pgx.Tx) error {
		return tx.QueryRow(txCtx, `SELECT storage_used_bytes FROM tenants WHERE id = $1`, tenantID).Scan(&used)
	})
	if err != nil {
		h.t.Fatalf("queryTenantStorageUsed: %v", err)
	}
	return used
}

func assertProblemDetail(t *testing.T, rec *httptest.ResponseRecorder, expectedStatus int, expectedCode string) problemDetailResp {
	t.Helper()
	if rec.Code != expectedStatus {
		t.Fatalf("esperava status %d, obteve %d (body: %s)", expectedStatus, rec.Code, rec.Body.String())
	}
	ct := rec.Header().Get("Content-Type")
	if !strings.HasPrefix(ct, "application/problem+json") {
		t.Fatalf("esperava Content-Type application/problem+json, obteve %q (body: %s)", ct, rec.Body.String())
	}
	var prob problemDetailResp
	if err := json.Unmarshal(rec.Body.Bytes(), &prob); err != nil {
		t.Fatalf("falha ao decodificar RFC 9457: %v (body: %s)", err, rec.Body.String())
	}
	if expectedCode != "" && prob.Code != expectedCode {
		t.Fatalf("esperava code=%q, obteve %q (body: %s)", expectedCode, prob.Code, rec.Body.String())
	}
	return prob
}

func strPtr(s string) *string { return &s }

// buildExactSizePNG gera um PNG válido decodificável pela stdlib Go com exatamente targetBytes bytes.
func buildExactSizePNG(t *testing.T, targetBytes int) []byte {
	t.Helper()
	base := buildValidPNG(t, 16, 16)
	const iendLen = 12
	if len(base) < iendLen+8 {
		t.Fatalf("PNG base inesperado (%d bytes)", len(base))
	}
	// Overhead do chunk tEXt: 4 (len) + 4 ("tEXt") + 8 ("Comment\x00") + 4 (CRC) = 20 bytes
	const textChunkOverhead = 20
	if targetBytes < len(base)+textChunkOverhead {
		t.Fatalf("targetBytes (%d) menor que mínimo suportado (%d)", targetBytes, len(base)+textChunkOverhead)
	}

	padLen := targetBytes - len(base) - textChunkOverhead
	var chunkData bytes.Buffer
	chunkData.WriteString("tEXtComment\x00")
	chunkData.Write(bytes.Repeat([]byte("a"), padLen))

	var out bytes.Buffer
	out.Write(base[:len(base)-iendLen])
	_ = binary.Write(&out, binary.BigEndian, uint32(8+padLen))
	out.Write(chunkData.Bytes())
	_ = binary.Write(&out, binary.BigEndian, crc32.ChecksumIEEE(chunkData.Bytes()))
	out.Write(base[len(base)-iendLen:])

	result := out.Bytes()
	if len(result) != targetBytes {
		t.Fatalf("buildExactSizePNG: esperava %d bytes, obteve %d", targetBytes, len(result))
	}
	if _, err := png.Decode(bytes.NewReader(result)); err != nil {
		t.Fatalf("buildExactSizePNG produziu PNG inválido: %v", err)
	}
	return result
}

// buildExactSizeJPEG gera um JPEG válido decodificável pela stdlib Go com exatamente targetBytes bytes.
func buildExactSizeJPEG(t *testing.T, targetBytes int) []byte {
	t.Helper()
	base := buildValidJPEG(t, 16, 16)
	if len(base) < 4 || base[0] != 0xFF || base[1] != 0xD8 {
		t.Fatalf("JPEG base inesperado (%d bytes)", len(base))
	}
	rem := targetBytes - len(base)
	if rem < 4 {
		t.Fatalf("targetBytes (%d) menor que mínimo suportado (%d)", targetBytes, len(base)+4)
	}

	var out bytes.Buffer
	out.Write(base[:2]) // SOI (FF D8)

	// Insere segmentos COM (FF FE) de até 65533 bytes de payload até completar rem bytes exatos.
	for rem > 0 {
		segPayload := rem - 4
		if segPayload > 60000 {
			// Garante que o restante ainda tenha >= 4 bytes para um próximo segmento COM.
			if rem-(60000+4) < 4 {
				segPayload = rem - 8
			} else {
				segPayload = 60000
			}
		}
		out.Write([]byte{0xFF, 0xFE})
		_ = binary.Write(&out, binary.BigEndian, uint16(segPayload+2))
		out.Write(bytes.Repeat([]byte("b"), segPayload))
		rem -= segPayload + 4
	}
	out.Write(base[2:])

	result := out.Bytes()
	if len(result) != targetBytes {
		t.Fatalf("buildExactSizeJPEG: esperava %d bytes, obteve %d", targetBytes, len(result))
	}
	if _, err := jpeg.Decode(bytes.NewReader(result)); err != nil {
		t.Fatalf("buildExactSizeJPEG produziu JPEG inválido: %v", err)
	}
	return result
}

func TestClinicProfileIntegration(t *testing.T) {
	h := newProfileTestHarness(t)

	t.Run("CA-01_GET_clinic_profile_retorna_perfil_completo_ETag_e_Signed_URLs", func(t *testing.T) {
		logoPNG := buildExactSizePNG(t, 4096)
		tenant := h.seedTenant(seedClinicTenantParams{
			CountryCode:            "BR",
			ProfileVersion:         2,
			LegalName:              "Clínica Sorriso Real Ltda",
			TradeName:              "Sorriso Real",
			TaxIDType:              strPtr("CNPJ"),
			TaxID:                  strPtr("11222333000181"),
			HealthFacilityReg:      strPtr("CNES-1234567"),
			SanitaryLicenseNum:     strPtr("ALV-2026-01"),
			SanitaryLicenseExpires: strPtr("2027-12-31"),
			AddressJSON:            `{"street":"Av. Paulista","number":"1000","district":"Bela Vista","city":"São Paulo","state":"SP","postal_code":"01310100","country":"BR"}`,
			CountryMetadataJSON:    `{"cnes":"1234567","tax_regime":"SIMPLES_NACIONAL"}`,
			ContactsJSON:           `{"phone":"+5511999998888","whatsapp":"+5511988887777","email":"contato@sorriso.test","website":"https://sorriso.test"}`,
			PrimaryColor:           strPtr("#1E40AF"),
			FooterText:             strPtr("Clínica Sorriso Real — CRO-SP-CL-999"),
			AcceptLegalDocs:        true,
		})

		logoKey := fmt.Sprintf("tenants/%s/branding/primary.png", tenant.TenantID)
		h.writeRawStorageObject(logoKey, logoPNG)
		if _, err := h.provisionerPool.Exec(context.Background(), `
			UPDATE clinic_profiles SET logo_gcs_path = $1, logo_size_bytes = $2 WHERE tenant_id = $3 AND unit_id = $4
		`, logoKey, int64(len(logoPNG)), tenant.TenantID, tenant.DefaultUnitID); err != nil {
			t.Fatalf("falha ao atualizar logo_gcs_path: %v", err)
		}

		dentist := h.seedUser(seedClinicUserParams{
			TenantID:         tenant.TenantID,
			UnitID:           tenant.DefaultUnitID,
			RoleID:           tenant.ViewerRoleID,
			FullName:         "Dra. Marina Silva",
			IsDentist:        true,
			CreateDentistRow: true,
			LicenseAuthority: "CRO",
			LicenseRegion:    "SP",
			LicenseNumber:    "12345",
			LicenseFormatted: "CRO-SP 12345",
		})
		if _, err := h.provisionerPool.Exec(context.Background(), `
			UPDATE clinic_profiles SET technical_director_user_id = $1 WHERE tenant_id = $2 AND unit_id = $3
		`, dentist.UserID, tenant.TenantID, tenant.DefaultUnitID); err != nil {
			t.Fatalf("falha ao associar technical_director_user_id: %v", err)
		}

		rec := h.doJSON(http.MethodGet, "/api/v1/clinic/profile", &dentist, nil, nil)
		if rec.Code != http.StatusOK {
			t.Fatalf("esperava 200 OK, obteve %d (body: %s)", rec.Code, rec.Body.String())
		}
		if gotETag := rec.Header().Get("ETag"); gotETag != `"v2"` {
			t.Fatalf("esperava ETag \"v2\", obteve %q", gotETag)
		}

		var body map[string]any
		if err := json.Unmarshal(rec.Body.Bytes(), &body); err != nil {
			t.Fatalf("JSON inválido: %v", err)
		}
		requiredFields := []string{
			"entity_type", "legal_name", "trade_name", "tax_id_type", "tax_id_normalized", "tax_id_formatted",
			"health_facility_reg", "sanitary_license_num", "sanitary_license_expires_at",
			"technical_director_user_id", "eligible_technical_directors",
			"address", "country_metadata", "contacts", "primary_color", "footer_text",
			"clinical_docs_ready", "version", "logo_url",
		}
		for _, field := range requiredFields {
			if _, ok := body[field]; !ok {
				t.Fatalf("campo obrigatório %q ausente na resposta: %s", field, rec.Body.String())
			}
		}
		if body["version"] != float64(2) {
			t.Fatalf("esperava version=2, obteve %v", body["version"])
		}
		if body["tax_id_normalized"] != "11222333000181" || body["tax_id_formatted"] != "11.222.333/0001-81" {
			t.Fatalf("tax_id incorreto: norm=%v fmt=%v", body["tax_id_normalized"], body["tax_id_formatted"])
		}
		if body["clinical_docs_ready"] != true {
			t.Fatalf("esperava clinical_docs_ready=true, obteve %v", body["clinical_docs_ready"])
		}
		directors, ok := body["eligible_technical_directors"].([]any)
		if !ok || len(directors) != 1 {
			t.Fatalf("esperava 1 diretor técnico elegível, obteve %v", body["eligible_technical_directors"])
		}

		logoURL, _ := body["logo_url"].(string)
		if strings.TrimSpace(logoURL) == "" || !strings.Contains(logoURL, "/dev/storage/download") {
			t.Fatalf("esperava logo_url como Signed URL temporária válida, obteve %q", logoURL)
		}
		if strings.Contains(logoURL, "signing-key") || strings.Contains(logoURL, "Authorization") {
			t.Fatalf("logo_url vazou credenciais de storage: %q", logoURL)
		}

		// Confirma que a Signed URL devolvida funciona para download seguro dos bytes originais.
		dlReq := httptest.NewRequestWithContext(context.Background(), http.MethodGet, logoURL, http.NoBody)
		dlRec := httptest.NewRecorder()
		h.server.Router.ServeHTTP(dlRec, dlReq)
		if dlRec.Code != http.StatusOK || !bytes.Equal(dlRec.Body.Bytes(), logoPNG) {
			t.Fatalf("falha ao baixar logo pela Signed URL retornada: status=%d len=%d", dlRec.Code, dlRec.Body.Len())
		}
	})

	t.Run("CA-02_PUT_clinic_profile_valida_e_persiste_por_CountryPack", func(t *testing.T) {
		cases := []struct {
			name        string
			pais        string
			brEnabled   bool
			entidade    string
			docTipo     string
			docValor    string
			postal      string
			regiao      string
			meta        map[string]any
			wantDocNorm string
			wantDocFmt  string
		}{
			{
				name:      "BR_ORGANIZATION_CNPJ",
				pais:      "BR",
				brEnabled: true,
				entidade:  "ORGANIZATION",
				docTipo:   "CNPJ",
				docValor:  "11.222.333/0001-81",
				postal:    "01310-100",
				regiao:    "SP",
				meta: map[string]any{
					"cnes":           "1234567",
					"cro_cl":         "CRO-SP-CL-999",
					"municipal_reg":  "12345",
					"state_reg":      "ISENTO",
					"tax_regime":     "SIMPLES_NACIONAL",
					"ibge_city_code": "3550308",
				},
				wantDocNorm: "11222333000181",
				wantDocFmt:  "11.222.333/0001-81",
			},
			{
				name:      "BR_INDIVIDUAL_CPF",
				pais:      "BR",
				brEnabled: true,
				entidade:  "INDIVIDUAL",
				docTipo:   "CPF",
				docValor:  "529.982.247-25",
				postal:    "01310100",
				regiao:    "SP",
				meta: map[string]any{
					"tax_regime":     "AUTONOMO_PF",
					"ibge_city_code": "3550308",
				},
				wantDocNorm: "52998224725",
				wantDocFmt:  "529.982.247-25",
			},
			{
				name:        "BO_GENERIC_ORGANIZATION_TAX_ID",
				pais:        "BO",
				brEnabled:   false,
				entidade:    "ORGANIZATION",
				docTipo:     "TAX_ID",
				docValor:    "NIT-1020304050",
				postal:      "0000",
				regiao:      "LP",
				meta:        map[string]any{},
				wantDocNorm: "NIT1020304050",
				wantDocFmt:  "NIT1020304050",
			},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				modules := map[string]moduleSeed{
					"MOD-CORE": {Contracted: true, Operational: true},
				}
				if tc.brEnabled {
					modules["MOD-LOC-BR"] = moduleSeed{Contracted: true, Operational: true}
				}
				tenant := h.seedTenant(seedClinicTenantParams{
					CountryCode:     tc.pais,
					ProfileVersion:  1,
					Modules:         modules,
					AcceptLegalDocs: true,
				})
				admin := h.seedUser(seedClinicUserParams{
					TenantID: tenant.TenantID,
					UnitID:   tenant.DefaultUnitID,
					RoleID:   tenant.AdminRoleID,
				})

				payload := map[string]any{
					"entity_type": tc.entidade,
					"legal_name":  "Clínica " + tc.name,
					"trade_name":  "Fantasia " + tc.name,
					"tax_id_type": tc.docTipo,
					"tax_id":      tc.docValor,
					"address": map[string]any{
						"street":      "Rua Principal",
						"number":      "100",
						"city":        "Cidade Teste",
						"state":       tc.regiao,
						"postal_code": tc.postal,
						"country":     tc.pais,
					},
					"country_metadata": tc.meta,
					"contacts": map[string]any{
						"phone": "+5511999998888",
						"email": "contato@clinica.test",
					},
					"primary_color": "#0F766E",
					"footer_text":   "Rodapé " + tc.name,
				}

				rec := h.doJSON(http.MethodPut, "/api/v1/clinic/profile", &admin, map[string]string{
					"If-Match": `"v1"`,
				}, payload)
				if rec.Code != http.StatusOK {
					t.Fatalf("esperava 200 OK, obteve %d (body: %s)", rec.Code, rec.Body.String())
				}
				if gotETag := rec.Header().Get("ETag"); gotETag != `"v2"` {
					t.Fatalf("esperava ETag \"v2\", obteve %q", gotETag)
				}

				var body map[string]any
				if err := json.Unmarshal(rec.Body.Bytes(), &body); err != nil {
					t.Fatalf("JSON inválido: %v", err)
				}
				if body["entity_type"] != tc.entidade {
					t.Fatalf("entity_type: esperava %q, obteve %v", tc.entidade, body["entity_type"])
				}
				if body["tax_id_normalized"] != tc.wantDocNorm {
					t.Fatalf("tax_id_normalized: esperava %q, obteve %v", tc.wantDocNorm, body["tax_id_normalized"])
				}
				if body["tax_id_formatted"] != tc.wantDocFmt {
					t.Fatalf("tax_id_formatted: esperava %q, obteve %v", tc.wantDocFmt, body["tax_id_formatted"])
				}
				if body["version"] != float64(2) {
					t.Fatalf("version: esperava 2, obteve %v", body["version"])
				}
			})
		}
	})

	t.Run("CA-03_PUT_clinic_profile_rejeita_documento_endereco_ou_metadados_invalidos_MOD_LOC_BR", func(t *testing.T) {
		cases := []struct {
			name       string
			entidade   string
			docTipo    string
			docValor   string
			postal     string
			regiao     string
			meta       map[string]any
			wantReason string
		}{
			{
				name:       "INDIVIDUAL_com_CNPJ",
				entidade:   "INDIVIDUAL",
				docTipo:    "CNPJ",
				docValor:   "11.222.333/0001-81",
				postal:     "01310-100",
				regiao:     "SP",
				meta:       map[string]any{},
				wantReason: "UNSUPPORTED_DOC_TYPE",
			},
			{
				name:       "ORGANIZATION_com_CPF",
				entidade:   "ORGANIZATION",
				docTipo:    "CPF",
				docValor:   "529.982.247-25",
				postal:     "01310-100",
				regiao:     "SP",
				meta:       map[string]any{},
				wantReason: "UNSUPPORTED_DOC_TYPE",
			},
			{
				name:       "CNPJ_digito_verificador_invalido",
				entidade:   "ORGANIZATION",
				docTipo:    "CNPJ",
				docValor:   "11.111.111/1111-11",
				postal:     "01310-100",
				regiao:     "SP",
				meta:       map[string]any{},
				wantReason: "INVALID_CHECK_DIGIT",
			},
			{
				name:       "CEP_invalido",
				entidade:   "ORGANIZATION",
				docTipo:    "CNPJ",
				docValor:   "11.222.333/0001-81",
				postal:     "1234",
				regiao:     "SP",
				meta:       map[string]any{},
				wantReason: "INVALID_POSTAL_CODE",
			},
			{
				name:       "chave_desconhecida_em_country_metadata",
				entidade:   "ORGANIZATION",
				docTipo:    "CNPJ",
				docValor:   "11.222.333/0001-81",
				postal:     "01310-100",
				regiao:     "SP",
				meta:       map[string]any{"campo_desconhecido": "x"},
				wantReason: "UNKNOWN_METADATA_KEY",
			},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				tenant := h.seedTenant(seedClinicTenantParams{
					CountryCode:     "BR",
					ProfileVersion:  1,
					AcceptLegalDocs: true,
				})
				admin := h.seedUser(seedClinicUserParams{
					TenantID: tenant.TenantID,
					UnitID:   tenant.DefaultUnitID,
					RoleID:   tenant.AdminRoleID,
				})

				payload := map[string]any{
					"entity_type": tc.entidade,
					"legal_name":  "Clínica Validação",
					"trade_name":  "Validação",
					"tax_id_type": tc.docTipo,
					"tax_id":      tc.docValor,
					"address": map[string]any{
						"postal_code": tc.postal,
						"state":       tc.regiao,
						"country":     "BR",
					},
					"country_metadata": tc.meta,
					"contacts":         map[string]any{},
				}

				rec := h.doJSON(http.MethodPut, "/api/v1/clinic/profile", &admin, map[string]string{
					"If-Match": `"v1"`,
				}, payload)
				prob := assertProblemDetail(t, rec, http.StatusUnprocessableEntity, "INVALID_COUNTRY_DOCUMENT")
				if prob.ReasonCode != tc.wantReason {
					t.Fatalf("esperava reason_code=%q, obteve %q (body: %s)", tc.wantReason, prob.ReasonCode, rec.Body.String())
				}
			})
		}
	})

	t.Run("CA-04_preservacao_pos_troca_regional_RN_LOC_004", func(t *testing.T) {
		cases := []struct {
			name        string
			paisDestino string
			brEnabled   bool
			docTipo     string
			docValor    string
			postal      string
			regiao      string
			metaJSON    string
			metaMap     map[string]any
		}{
			{
				name:        "BO_para_BR_preserva_TAX_ID_e_endereco_boliviano",
				paisDestino: "BR",
				brEnabled:   true,
				docTipo:     "TAX_ID",
				docValor:    "NIT-1020304050",
				postal:      "0000",
				regiao:      "LP",
				metaJSON:    `{}`,
				metaMap:     map[string]any{},
			},
			{
				name:        "BR_para_BO_preserva_CNPJ_CEP_e_cnes_brasileiros",
				paisDestino: "BO",
				brEnabled:   false,
				docTipo:     "CNPJ",
				docValor:    "11.222.333/0001-81",
				postal:      "01310-100",
				regiao:      "SP",
				metaJSON:    `{"cnes":"1234567"}`,
				metaMap:     map[string]any{"cnes": "1234567"},
			},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				modules := map[string]moduleSeed{
					"MOD-CORE": {Contracted: true, Operational: true},
				}
				if tc.brEnabled {
					modules["MOD-LOC-BR"] = moduleSeed{Contracted: true, Operational: true}
				}
				addrJSON := fmt.Sprintf(`{"postal_code":%q,"state":%q}`, tc.postal, tc.regiao)
				tenant := h.seedTenant(seedClinicTenantParams{
					CountryCode:         tc.paisDestino,
					EntityType:          "ORGANIZATION",
					ProfileVersion:      3,
					TaxIDType:           strPtr(tc.docTipo),
					TaxID:               strPtr(tc.docValor),
					AddressJSON:         addrJSON,
					CountryMetadataJSON: tc.metaJSON,
					Modules:             modules,
					AcceptLegalDocs:     true,
				})
				admin := h.seedUser(seedClinicUserParams{
					TenantID: tenant.TenantID,
					UnitID:   tenant.DefaultUnitID,
					RoleID:   tenant.AdminRoleID,
				})

				payload := map[string]any{
					"entity_type": "ORGANIZATION",
					"legal_name":  "Clínica OdontoBit Ltda",
					"trade_name":  "Novo Nome Fantasia",
					"tax_id_type": tc.docTipo,
					"tax_id":      tc.docValor,
					"address": map[string]any{
						"postal_code": tc.postal,
						"state":       tc.regiao,
					},
					"country_metadata": tc.metaMap,
					"contacts":         map[string]any{},
					"primary_color":    "#1E40AF",
					"footer_text":      "Novo rodapé institucional",
				}

				rec := h.doJSON(http.MethodPut, "/api/v1/clinic/profile", &admin, map[string]string{
					"If-Match": `"v3"`,
				}, payload)
				if rec.Code != http.StatusOK {
					t.Fatalf("esperava 200 OK preservando blocos legados (RN-LOC-004), obteve %d (body: %s)", rec.Code, rec.Body.String())
				}

				var body map[string]any
				if err := json.Unmarshal(rec.Body.Bytes(), &body); err != nil {
					t.Fatalf("JSON inválido: %v", err)
				}
				if body["version"] != float64(4) {
					t.Fatalf("esperava version=4, obteve %v", body["version"])
				}
				if body["trade_name"] != "Novo Nome Fantasia" || body["primary_color"] != "#1E40AF" || body["footer_text"] != "Novo rodapé institucional" {
					t.Fatalf("campos secundários não foram persistidos: %s", rec.Body.String())
				}
			})
		}
	})

	t.Run("CA-05_validacao_Responsavel_Tecnico_e_clinical_docs_ready_RN_CLI_003", func(t *testing.T) {
		tenant := h.seedTenant(seedClinicTenantParams{
			CountryCode:     "BR",
			ProfileVersion:  1,
			AcceptLegalDocs: true,
		})
		admin := h.seedUser(seedClinicUserParams{
			TenantID: tenant.TenantID,
			UnitID:   tenant.DefaultUnitID,
			RoleID:   tenant.AdminRoleID,
		})
		validDentist := h.seedUser(seedClinicUserParams{
			TenantID:         tenant.TenantID,
			UnitID:           tenant.DefaultUnitID,
			RoleID:           tenant.ViewerRoleID,
			FullName:         "Dr. Carlos Ativo",
			IsDentist:        true,
			Status:           platformauth.UserStatusActive,
			CreateDentistRow: true,
			LicenseAuthority: "CRO",
			LicenseRegion:    "SP",
			LicenseNumber:    "12345",
			LicenseFormatted: "CRO-SP 12345",
		})
		receptionist := h.seedUser(seedClinicUserParams{
			TenantID:  tenant.TenantID,
			UnitID:    tenant.DefaultUnitID,
			RoleID:    tenant.ViewerRoleID,
			FullName:  "Recepcionista Ativa",
			IsDentist: false,
			Status:    platformauth.UserStatusActive,
		})
		dentistWithoutLicense := h.seedUser(seedClinicUserParams{
			TenantID:         tenant.TenantID,
			UnitID:           tenant.DefaultUnitID,
			RoleID:           tenant.ViewerRoleID,
			FullName:         "Dentista Sem Licença",
			IsDentist:        true,
			Status:           platformauth.UserStatusActive,
			CreateDentistRow: true,
			LicenseAuthority: "CRO",
			LicenseRegion:    "XX", // UF inválida
			LicenseNumber:    "",
			LicenseFormatted: "",
		})
		inactiveDentist := h.seedUser(seedClinicUserParams{
			TenantID:         tenant.TenantID,
			UnitID:           tenant.DefaultUnitID,
			RoleID:           tenant.ViewerRoleID,
			FullName:         "Dentista Inativo",
			IsDentist:        true,
			Status:           "INACTIVE",
			CreateDentistRow: true,
			LicenseAuthority: "CRO",
			LicenseRegion:    "SP",
			LicenseNumber:    "99999",
			LicenseFormatted: "CRO-SP 99999",
		})

		cases := []struct {
			name       string
			targetID   *uuid.UUID
			wantStatus int
			wantReady  bool
		}{
			{
				name:       "dentista_ativo_com_cro_sp_12345",
				targetID:   &validDentist.UserID,
				wantStatus: http.StatusOK,
				wantReady:  true,
			},
			{
				name:       "nulo",
				targetID:   nil,
				wantStatus: http.StatusOK,
				wantReady:  false,
			},
			{
				name:       "recepcionista_ativo_nao_dentista",
				targetID:   &receptionist.UserID,
				wantStatus: http.StatusUnprocessableEntity,
			},
			{
				name:       "dentista_ativo_sem_licenca_valida",
				targetID:   &dentistWithoutLicense.UserID,
				wantStatus: http.StatusUnprocessableEntity,
			},
			{
				name:       "dentista_inativo_com_cro_sp_99999",
				targetID:   &inactiveDentist.UserID,
				wantStatus: http.StatusUnprocessableEntity,
			},
		}

		currentVersion := 1
		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				payload := map[string]any{
					"entity_type":                "ORGANIZATION",
					"legal_name":                 "Clínica RT Ltda",
					"trade_name":                 "Clínica RT",
					"technical_director_user_id": tc.targetID,
					"address":                    map[string]any{},
					"country_metadata":           map[string]any{},
					"contacts":                   map[string]any{},
				}
				rec := h.doJSON(http.MethodPut, "/api/v1/clinic/profile", &admin, map[string]string{
					"If-Match": fmt.Sprintf(`"v%d"`, currentVersion),
				}, payload)

				if tc.wantStatus == http.StatusOK {
					if rec.Code != http.StatusOK {
						t.Fatalf("esperava 200 OK, obteve %d (body: %s)", rec.Code, rec.Body.String())
					}
					var body map[string]any
					_ = json.Unmarshal(rec.Body.Bytes(), &body)
					if body["clinical_docs_ready"] != tc.wantReady {
						t.Fatalf("clinical_docs_ready: esperava %v, obteve %v", tc.wantReady, body["clinical_docs_ready"])
					}
					currentVersion++
					return
				}

				assertProblemDetail(t, rec, http.StatusUnprocessableEntity, "VALIDATION_ERROR")
			})
		}
	})

	t.Run("CA-06_concorrencia_otimista_PUT_clinic_profile_exige_If_Match_atual", func(t *testing.T) {
		for _, ifMatch := range []string{`"v1"`, ""} {
			label := "stale_v1"
			if ifMatch == "" {
				label = "ausente"
			}
			t.Run(label, func(t *testing.T) {
				tenant := h.seedTenant(seedClinicTenantParams{
					CountryCode:     "BR",
					ProfileVersion:  2,
					TradeName:       "Nome Original",
					AcceptLegalDocs: true,
				})
				admin := h.seedUser(seedClinicUserParams{
					TenantID: tenant.TenantID,
					UnitID:   tenant.DefaultUnitID,
					RoleID:   tenant.AdminRoleID,
				})

				headers := map[string]string{}
				if ifMatch != "" {
					headers["If-Match"] = ifMatch
				}
				rec := h.doJSON(http.MethodPut, "/api/v1/clinic/profile", &admin, headers, map[string]any{
					"entity_type":      "ORGANIZATION",
					"legal_name":       "Clínica OdontoBit Ltda",
					"trade_name":       "Nome Concorrente",
					"address":          map[string]any{},
					"country_metadata": map[string]any{},
					"contacts":         map[string]any{},
				})
				assertProblemDetail(t, rec, http.StatusPreconditionFailed, "CONCURRENT_MODIFICATION")

				var version int
				var tradeName string
				err := db.WithTenantTx(context.Background(), h.appPool, tenant.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
					return tx.QueryRow(txCtx, `SELECT version, trade_name FROM clinic_profiles WHERE tenant_id = $1 AND unit_id = $2`,
						tenant.TenantID, tenant.DefaultUnitID).Scan(&version, &tradeName)
				})
				if err != nil {
					t.Fatalf("falha ao consultar clinic_profiles: %v", err)
				}
				if version != 2 || tradeName != "Nome Original" {
					t.Fatalf("esperava registro intacto na v2/Nome Original, obteve v%d/%q", version, tradeName)
				}
			})
		}
	})

	t.Run("CA-07_atualizacao_perfil_audita_append_only_e_preserva_document_verifications_RN_CLI_001", func(t *testing.T) {
		tenant := h.seedTenant(seedClinicTenantParams{
			CountryCode:     "BR",
			ProfileVersion:  1,
			LegalName:       "Clínica Histórica Original Ltda",
			TradeName:       "Clínica Histórica",
			FooterText:      strPtr("Rodapé Original"),
			AcceptLegalDocs: true,
		})
		admin := h.seedUser(seedClinicUserParams{
			TenantID: tenant.TenantID,
			UnitID:   tenant.DefaultUnitID,
			RoleID:   tenant.AdminRoleID,
		})

		verCode := "DOC-" + uuid.Must(uuid.NewV7()).String()
		if err := db.WithTenantTx(context.Background(), h.appPool, tenant.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
			_, execErr := tx.Exec(txCtx, `
				INSERT INTO document_verifications (
					verification_code, tenant_id, doc_category, clinic_name, issuer_name, issuer_license, issued_at, sha256_hash
				) VALUES ($1, $2, 'CLINICAL', 'Clínica Histórica Original Ltda', 'Dra. Ana', 'CRO-SP 12345', now(), $3)
			`, verCode, tenant.TenantID, strings.Repeat("a", 64))
			return execErr
		}); err != nil {
			t.Fatalf("falha ao inserir snapshot histórico em document_verifications: %v", err)
		}

		rec := h.doJSON(http.MethodPut, "/api/v1/clinic/profile", &admin, map[string]string{
			"If-Match": `"v1"`,
		}, map[string]any{
			"entity_type": "ORGANIZATION",
			"legal_name":  "Clínica Razão Nova S.A.",
			"trade_name":  "Clínica Nova",
			"address": map[string]any{
				"street":      "Rua Nova",
				"number":      "500",
				"city":        "São Paulo",
				"state":       "SP",
				"postal_code": "01310-100",
				"country":     "BR",
			},
			"country_metadata": map[string]any{},
			"contacts":         map[string]any{},
			"footer_text":      "Rodapé Novo 2026",
		})
		if rec.Code != http.StatusOK {
			t.Fatalf("esperava 200 OK, obteve %d (body: %s)", rec.Code, rec.Body.String())
		}

		var (
			auditAction string
			auditEntity string
			beforeRaw   []byte
			afterRaw    []byte
			histClinic  string
		)
		if err := db.WithTenantTx(context.Background(), h.appPool, tenant.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
			if qErr := tx.QueryRow(txCtx, `
				SELECT action_type, entity_type, before_state_json, after_state_json
				FROM audit_logs
				WHERE tenant_id = $1 AND entity_type = 'ClinicProfile'
				ORDER BY timestamp_utc DESC
				LIMIT 1
			`, tenant.TenantID).Scan(&auditAction, &auditEntity, &beforeRaw, &afterRaw); qErr != nil {
				return fmt.Errorf("audit_logs: %w", qErr)
			}
			if qErr := tx.QueryRow(txCtx, `
				SELECT clinic_name FROM document_verifications WHERE verification_code = $1
			`, verCode).Scan(&histClinic); qErr != nil {
				return fmt.Errorf("document_verifications: %w", qErr)
			}
			return nil
		}); err != nil {
			t.Fatalf("falha ao verificar auditoria e document_verifications: %v", err)
		}

		if auditAction != "UPDATE" || auditEntity != "ClinicProfile" {
			t.Fatalf("esperava audit UPDATE/ClinicProfile, obteve %s/%s", auditAction, auditEntity)
		}
		if !strings.Contains(string(beforeRaw), "Clínica Histórica Original Ltda") {
			t.Fatalf("before_state_json não contém razão social anterior: %s", string(beforeRaw))
		}
		if !strings.Contains(string(afterRaw), "Clínica Razão Nova S.A.") || !strings.Contains(string(afterRaw), "Rodapé Novo 2026") {
			t.Fatalf("after_state_json não reflete alterações: %s", string(afterRaw))
		}
		if histClinic != "Clínica Histórica Original Ltda" {
			t.Fatalf("snapshot histórico em document_verifications foi alterado indevidamente: %q", histClinic)
		}
	})

	t.Run("CA-08_fluxo_completo_2_fases_logomarca_PNG_4096_bytes", func(t *testing.T) {
		tenant := h.seedTenant(seedClinicTenantParams{
			CountryCode:      "BR",
			MaxStorageBytes:  10485760,
			StorageUsedBytes: 0,
			ProfileVersion:   1,
			AcceptLegalDocs:  true,
		})
		admin := h.seedUser(seedClinicUserParams{
			TenantID: tenant.TenantID,
			UnitID:   tenant.DefaultUnitID,
			RoleID:   tenant.AdminRoleID,
		})

		png4096 := buildExactSizePNG(t, 4096)

		// Fase 1: solicitar upload-url
		upRec := h.doJSON(http.MethodPost, "/api/v1/clinic/logo/upload-url", &admin, nil, map[string]any{
			"variant":      "PRIMARY",
			"content_type": "image/png",
			"size_bytes":   len(png4096),
		})
		if upRec.Code != http.StatusOK {
			t.Fatalf("upload-url: esperava 200 OK, obteve %d (body: %s)", upRec.Code, upRec.Body.String())
		}
		var upResp struct {
			UploadID        string            `json:"upload_id"`
			UploadURL       string            `json:"upload_url"`
			Method          string            `json:"method"`
			RequiredHeaders map[string]string `json:"required_headers"`
		}
		if err := json.Unmarshal(upRec.Body.Bytes(), &upResp); err != nil {
			t.Fatalf("upload-url JSON inválido: %v", err)
		}
		if upResp.UploadID == "" || upResp.UploadURL == "" || upResp.Method != http.MethodPut {
			t.Fatalf("upload-url incompleto: %+v", upResp)
		}
		if upResp.RequiredHeaders["Content-Type"] != "image/png" || upResp.RequiredHeaders["x-goog-content-length-range"] == "" {
			t.Fatalf("required_headers incompletos: %+v", upResp.RequiredHeaders)
		}

		// Upload direto para Signed URL em staging (sem Authorization nem X-Session-Id)
		putReq := httptest.NewRequestWithContext(context.Background(), http.MethodPut, upResp.UploadURL, bytes.NewReader(png4096))
		for k, v := range upResp.RequiredHeaders {
			putReq.Header.Set(k, v)
		}
		putRec := httptest.NewRecorder()
		h.server.Router.ServeHTTP(putRec, putReq)
		if putRec.Code != http.StatusOK {
			t.Fatalf("PUT na Signed URL falhou: status=%d body=%s", putRec.Code, putRec.Body.String())
		}

		// Fase 2: confirmar upload
		confRec := h.doJSON(http.MethodPost, "/api/v1/clinic/logo/confirm", &admin, map[string]string{
			"If-Match": `"v1"`,
		}, map[string]any{
			"upload_id": upResp.UploadID,
			"variant":   "PRIMARY",
		})
		if confRec.Code != http.StatusOK {
			t.Fatalf("confirm: esperava 200 OK, obteve %d (body: %s)", confRec.Code, confRec.Body.String())
		}
		if gotETag := confRec.Header().Get("ETag"); gotETag != `"v2"` {
			t.Fatalf("confirm: esperava ETag \"v2\", obteve %q", gotETag)
		}
		var confResp struct {
			Version   int     `json:"version"`
			Variant   string  `json:"variant"`
			LogoURL   *string `json:"logo_url"`
			SizeBytes int64   `json:"size_bytes"`
		}
		if err := json.Unmarshal(confRec.Body.Bytes(), &confResp); err != nil {
			t.Fatalf("confirm JSON inválido: %v", err)
		}
		if confResp.Version != 2 || confResp.LogoURL == nil || *confResp.LogoURL == "" {
			t.Fatalf("confirm payload inesperado: %+v", confResp)
		}

		// Verifica banco, promoção de objeto, limpeza de staging e auditoria.
		var (
			logoPath      string
			logoSizeBytes int64
			auditCount    int
		)
		if err := db.WithTenantTx(context.Background(), h.appPool, tenant.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
			if qErr := tx.QueryRow(txCtx, `
				SELECT COALESCE(logo_gcs_path, ''), logo_size_bytes FROM clinic_profiles WHERE tenant_id = $1 AND unit_id = $2
			`, tenant.TenantID, tenant.DefaultUnitID).Scan(&logoPath, &logoSizeBytes); qErr != nil {
				return qErr
			}
			return tx.QueryRow(txCtx, `
				SELECT count(*) FROM audit_logs WHERE tenant_id = $1 AND action_type = 'UPDATE' AND entity_type = 'ClinicProfile'
			`, tenant.TenantID).Scan(&auditCount)
		}); err != nil {
			t.Fatalf("falha ao consultar estado pós-confirm: %v", err)
		}

		expectedPrefix := fmt.Sprintf("tenants/%s/branding/", tenant.TenantID)
		if !strings.HasPrefix(logoPath, expectedPrefix) {
			t.Fatalf("logo_gcs_path esperava prefixo %q, obteve %q", expectedPrefix, logoPath)
		}
		if !h.storageFileExists(logoPath) {
			t.Fatalf("objeto promovido não encontrado no storage em %q", logoPath)
		}
		stagingKey := fmt.Sprintf("staging/%s/%s", tenant.TenantID, upResp.UploadID)
		if h.storageFileExists(stagingKey) {
			t.Fatalf("objeto em staging %q deveria ter sido removido após commit", stagingKey)
		}
		if logoSizeBytes != 4096 {
			t.Fatalf("clinic_profiles.logo_size_bytes: esperava 4096, obteve %d", logoSizeBytes)
		}
		if gotUsed := h.queryTenantStorageUsed(tenant.TenantID); gotUsed != 4096 {
			t.Fatalf("tenants.storage_used_bytes: esperava 4096, obteve %d", gotUsed)
		}
		if auditCount < 1 {
			t.Fatalf("esperava ao menos 1 evento UPDATE em audit_logs, encontrou %d", auditCount)
		}
	})

	t.Run("CA-10_rejeicao_MIME_invalido_SVG_acima_2MiB_ou_staging_ausente", func(t *testing.T) {
		tenant := h.seedTenant(seedClinicTenantParams{
			CountryCode:      "BR",
			MaxStorageBytes:  10485760,
			StorageUsedBytes: 1000,
			ProfileVersion:   1,
			AcceptLegalDocs:  true,
		})
		admin := h.seedUser(seedClinicUserParams{
			TenantID: tenant.TenantID,
			UnitID:   tenant.DefaultUnitID,
			RoleID:   tenant.AdminRoleID,
		})

		t.Run("upload_url_application_pdf", func(t *testing.T) {
			rec := h.doJSON(http.MethodPost, "/api/v1/clinic/logo/upload-url", &admin, nil, map[string]any{
				"variant":      "PRIMARY",
				"content_type": "application/pdf",
				"size_bytes":   1024,
			})
			assertProblemDetail(t, rec, http.StatusUnprocessableEntity, "VALIDATION_ERROR")
			if got := h.queryTenantStorageUsed(tenant.TenantID); got != 1000 {
				t.Fatalf("storage_used_bytes alterado indevidamente: %d", got)
			}
		})

		t.Run("upload_url_image_svg_xml", func(t *testing.T) {
			rec := h.doJSON(http.MethodPost, "/api/v1/clinic/logo/upload-url", &admin, nil, map[string]any{
				"variant":      "PRIMARY",
				"content_type": "image/svg+xml",
				"size_bytes":   1024,
			})
			assertProblemDetail(t, rec, http.StatusUnprocessableEntity, "VALIDATION_ERROR")
			if got := h.queryTenantStorageUsed(tenant.TenantID); got != 1000 {
				t.Fatalf("storage_used_bytes alterado indevidamente: %d", got)
			}
		})

		t.Run("upload_url_acima_2MiB", func(t *testing.T) {
			rec := h.doJSON(http.MethodPost, "/api/v1/clinic/logo/upload-url", &admin, nil, map[string]any{
				"variant":      "PRIMARY",
				"content_type": "image/png",
				"size_bytes":   3145728,
			})
			assertProblemDetail(t, rec, http.StatusUnprocessableEntity, "VALIDATION_ERROR")
			if got := h.queryTenantStorageUsed(tenant.TenantID); got != 1000 {
				t.Fatalf("storage_used_bytes alterado indevidamente: %d", got)
			}
		})

		t.Run("confirm_upload_id_inexistente", func(t *testing.T) {
			missingID := uuid.Must(uuid.NewV7())
			rec := h.doJSON(http.MethodPost, "/api/v1/clinic/logo/confirm", &admin, map[string]string{
				"If-Match": `"v1"`,
			}, map[string]any{
				"upload_id": missingID.String(),
				"variant":   "PRIMARY",
			})
			assertProblemDetail(t, rec, http.StatusNotFound, "NOT_FOUND")
			if got := h.queryTenantStorageUsed(tenant.TenantID); got != 1000 {
				t.Fatalf("storage_used_bytes alterado indevidamente: %d", got)
			}
		})

		confirmInvalidStagingCases := []struct {
			name    string
			content []byte
		}{
			{
				name:    "confirm_svg_disfarcado_de_png",
				content: []byte(`<svg xmlns="http://www.w3.org/2000/svg"><script>alert(1)</script></svg>`),
			},
			{
				name:    "confirm_tamanho_real_acima_2MiB",
				content: bytes.Repeat([]byte("A"), int(clinicprofile.MaxLogoSizeBytes)+1024),
			},
			{
				name:    "confirm_image_bomb_acima_4096x4096",
				content: buildPNGImageBombHeader(5000, 5000),
			},
		}

		for _, tc := range confirmInvalidStagingCases {
			t.Run(tc.name, func(t *testing.T) {
				uploadID := uuid.Must(uuid.NewV7())
				stagingKey := fmt.Sprintf("staging/%s/%s", tenant.TenantID, uploadID)
				h.writeRawStorageObject(stagingKey, tc.content)

				rec := h.doJSON(http.MethodPost, "/api/v1/clinic/logo/confirm", &admin, map[string]string{
					"If-Match": `"v1"`,
				}, map[string]any{
					"upload_id": uploadID.String(),
					"variant":   "PRIMARY",
				})
				assertProblemDetail(t, rec, http.StatusUnprocessableEntity, "VALIDATION_ERROR")
				if h.storageFileExists(stagingKey) {
					t.Fatalf("staging %q deveria ter sido removido após rejeição em confirm", stagingKey)
				}
				if got := h.queryTenantStorageUsed(tenant.TenantID); got != 1000 {
					t.Fatalf("storage_used_bytes alterado indevidamente: %d", got)
				}
			})
		}
	})

	t.Run("CA-11_upload_bloqueado_403_PLAN_LIMIT_EXCEEDED_em_upload_url_e_confirm", func(t *testing.T) {
		png20k := buildExactSizePNG(t, 20000)

		for _, endpoint := range []string{"/api/v1/clinic/logo/upload-url", "/api/v1/clinic/logo/confirm"} {
			t.Run(endpoint, func(t *testing.T) {
				tenant := h.seedTenant(seedClinicTenantParams{
					CountryCode:      "BR",
					MaxStorageBytes:  100000,
					StorageUsedBytes: 95000,
					LogoSizeBytes:    0,
					ProfileVersion:   1,
					AcceptLegalDocs:  true,
				})
				admin := h.seedUser(seedClinicUserParams{
					TenantID: tenant.TenantID,
					UnitID:   tenant.DefaultUnitID,
					RoleID:   tenant.AdminRoleID,
				})

				var rec *httptest.ResponseRecorder
				if endpoint == "/api/v1/clinic/logo/upload-url" {
					rec = h.doJSON(http.MethodPost, endpoint, &admin, nil, map[string]any{
						"variant":      "PRIMARY",
						"content_type": "image/png",
						"size_bytes":   20000,
					})
				} else {
					uploadID := uuid.Must(uuid.NewV7())
					stagingKey := fmt.Sprintf("staging/%s/%s", tenant.TenantID, uploadID)
					h.writeRawStorageObject(stagingKey, png20k)

					rec = h.doJSON(http.MethodPost, endpoint, &admin, map[string]string{
						"If-Match": `"v1"`,
					}, map[string]any{
						"upload_id": uploadID.String(),
						"variant":   "PRIMARY",
					})
				}

				prob := assertProblemDetail(t, rec, http.StatusForbidden, "PLAN_LIMIT_EXCEEDED")
				if prob.LimitKey != "max_storage_bytes" {
					t.Fatalf("esperava limit_key=max_storage_bytes, obteve %q", prob.LimitKey)
				}
				if prob.CurrentUsage == nil || *prob.CurrentUsage != 95000 {
					t.Fatalf("esperava current_usage=95000, obteve %v", prob.CurrentUsage)
				}
				if prob.MaxAllowed == nil || *prob.MaxAllowed != 100000 {
					t.Fatalf("esperava max_allowed=100000, obteve %v", prob.MaxAllowed)
				}
				if got := h.queryTenantStorageUsed(tenant.TenantID); got != 95000 {
					t.Fatalf("tenants.storage_used_bytes deveria permanecer 95000, obteve %d", got)
				}
			})
		}
	})

	t.Run("CA-12_substituicao_PRIMARY_e_adicao_MONOCHROME_ajustam_delta_liquido", func(t *testing.T) {
		tenant := h.seedTenant(seedClinicTenantParams{
			CountryCode:      "BR",
			MaxStorageBytes:  140000,
			StorageUsedBytes: 120000,
			LogoSizeBytes:    120000,
			ProfileVersion:   1,
			AcceptLegalDocs:  true,
		})
		oldPrimaryKey := fmt.Sprintf("tenants/%s/branding/old-primary.png", tenant.TenantID)
		h.writeRawStorageObject(oldPrimaryKey, bytes.Repeat([]byte("P"), 120000))
		if _, err := h.provisionerPool.Exec(context.Background(), `
			UPDATE clinic_profiles SET logo_gcs_path = $1, logo_size_bytes = 120000 WHERE tenant_id = $2 AND unit_id = $3
		`, oldPrimaryKey, tenant.TenantID, tenant.DefaultUnitID); err != nil {
			t.Fatalf("falha ao configurar logo anterior: %v", err)
		}

		admin := h.seedUser(seedClinicUserParams{
			TenantID: tenant.TenantID,
			UnitID:   tenant.DefaultUnitID,
			RoleID:   tenant.AdminRoleID,
		})

		uploadAndConfirm := func(variant, contentType string, data []byte, expectedVersion int) {
			t.Helper()
			upRec := h.doJSON(http.MethodPost, "/api/v1/clinic/logo/upload-url", &admin, nil, map[string]any{
				"variant":      variant,
				"content_type": contentType,
				"size_bytes":   len(data),
			})
			if upRec.Code != http.StatusOK {
				t.Fatalf("%s upload-url: esperava 200, obteve %d (body: %s)", variant, upRec.Code, upRec.Body.String())
			}
			var upResp struct {
				UploadID        string            `json:"upload_id"`
				UploadURL       string            `json:"upload_url"`
				RequiredHeaders map[string]string `json:"required_headers"`
			}
			_ = json.Unmarshal(upRec.Body.Bytes(), &upResp)

			putReq := httptest.NewRequestWithContext(context.Background(), http.MethodPut, upResp.UploadURL, bytes.NewReader(data))
			for k, v := range upResp.RequiredHeaders {
				putReq.Header.Set(k, v)
			}
			putRec := httptest.NewRecorder()
			h.server.Router.ServeHTTP(putRec, putReq)
			if putRec.Code != http.StatusOK {
				t.Fatalf("%s PUT Signed URL falhou: %d (%s)", variant, putRec.Code, putRec.Body.String())
			}

			confRec := h.doJSON(http.MethodPost, "/api/v1/clinic/logo/confirm", &admin, map[string]string{
				"If-Match": fmt.Sprintf(`"v%d"`, expectedVersion),
			}, map[string]any{
				"upload_id": upResp.UploadID,
				"variant":   variant,
			})
			if confRec.Code != http.StatusOK {
				t.Fatalf("%s confirm: esperava 200, obteve %d (body: %s)", variant, confRec.Code, confRec.Body.String())
			}
		}

		jpeg80k := buildExactSizeJPEG(t, 80000)
		png50k := buildExactSizePNG(t, 50000)

		uploadAndConfirm("PRIMARY", "image/jpeg", jpeg80k, 1)
		uploadAndConfirm("MONOCHROME", "image/png", png50k, 2)

		var (
			logoPath     string
			logoSize     int64
			logoMonoPath string
			logoMonoSize int64
		)
		if err := db.WithTenantTx(context.Background(), h.appPool, tenant.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
			return tx.QueryRow(txCtx, `
				SELECT COALESCE(logo_gcs_path, ''), logo_size_bytes, COALESCE(logo_mono_gcs_path, ''), logo_mono_size_bytes
				FROM clinic_profiles WHERE tenant_id = $1 AND unit_id = $2
			`, tenant.TenantID, tenant.DefaultUnitID).Scan(&logoPath, &logoSize, &logoMonoPath, &logoMonoSize)
		}); err != nil {
			t.Fatalf("falha ao ler clinic_profiles: %v", err)
		}

		prefix := fmt.Sprintf("tenants/%s/branding/", tenant.TenantID)
		if !strings.HasPrefix(logoPath, prefix) || logoPath == oldPrimaryKey {
			t.Fatalf("logo_gcs_path inesperado: %q", logoPath)
		}
		if !strings.HasPrefix(logoMonoPath, prefix) {
			t.Fatalf("logo_mono_gcs_path inesperado: %q", logoMonoPath)
		}
		if logoSize != 80000 || logoMonoSize != 50000 {
			t.Fatalf("esperava logo_size_bytes=80000 e logo_mono_size_bytes=50000, obteve %d e %d", logoSize, logoMonoSize)
		}
		if gotUsed := h.queryTenantStorageUsed(tenant.TenantID); gotUsed != 130000 {
			t.Fatalf("tenants.storage_used_bytes: esperava 130000, obteve %d", gotUsed)
		}
		if h.storageFileExists(oldPrimaryKey) {
			t.Fatalf("ativo anterior substituído %q deveria ter sido removido do storage", oldPrimaryKey)
		}
	})

	t.Run("CA-13_matriz_401_sem_token_ou_sessao_revogada", func(t *testing.T) {
		tenant := h.seedTenant(seedClinicTenantParams{AcceptLegalDocs: true})
		revokedAdmin := h.seedUser(seedClinicUserParams{
			TenantID:      tenant.TenantID,
			UnitID:        tenant.DefaultUnitID,
			RoleID:        tenant.AdminRoleID,
			RevokeSession: true,
		})

		cases := []struct {
			method   string
			path     string
			useUser  *seededClinicUser
			wantCode string
			body     any
		}{
			{method: http.MethodGet, path: "/api/v1/clinic/profile", useUser: nil, wantCode: "AUTH_TOKEN_INVALID"},
			{
				method:   http.MethodPut,
				path:     "/api/v1/clinic/profile",
				useUser:  &revokedAdmin,
				wantCode: "SESSION_REVOKED",
				body:     map[string]any{"entity_type": "ORGANIZATION", "legal_name": "A", "trade_name": "B"},
			},
			{
				method:   http.MethodPost,
				path:     "/api/v1/clinic/logo/upload-url",
				useUser:  &revokedAdmin,
				wantCode: "SESSION_REVOKED",
				body:     map[string]any{"variant": "PRIMARY", "content_type": "image/png", "size_bytes": 1024},
			},
			{
				method:   http.MethodPost,
				path:     "/api/v1/clinic/logo/confirm",
				useUser:  nil,
				wantCode: "AUTH_TOKEN_INVALID",
				body:     map[string]any{"upload_id": uuid.Must(uuid.NewV7()).String(), "variant": "PRIMARY"},
			},
		}

		for _, tc := range cases {
			t.Run(tc.method+"_"+tc.path, func(t *testing.T) {
				rec := h.doJSON(tc.method, tc.path, tc.useUser, nil, tc.body)
				assertProblemDetail(t, rec, http.StatusUnauthorized, tc.wantCode)
			})
		}
	})

	t.Run("CA-14_ModuleGuard_403_MODULE_DISABLED_quando_MOD_CORE_desabilitado", func(t *testing.T) {
		tenant := h.seedTenant(seedClinicTenantParams{
			Modules: map[string]moduleSeed{
				"MOD-CORE": {Contracted: true, Operational: false},
			},
			AcceptLegalDocs: true,
		})
		admin := h.seedUser(seedClinicUserParams{
			TenantID: tenant.TenantID,
			UnitID:   tenant.DefaultUnitID,
			RoleID:   tenant.AdminRoleID,
		})

		routes := []struct {
			method string
			path   string
			body   any
		}{
			{http.MethodGet, "/api/v1/clinic/profile", nil},
			{http.MethodPut, "/api/v1/clinic/profile", map[string]any{"entity_type": "ORGANIZATION", "legal_name": "A", "trade_name": "B"}},
			{http.MethodPost, "/api/v1/clinic/logo/upload-url", map[string]any{"variant": "PRIMARY", "content_type": "image/png", "size_bytes": 1024}},
			{http.MethodPost, "/api/v1/clinic/logo/confirm", map[string]any{"upload_id": uuid.Must(uuid.NewV7()).String(), "variant": "PRIMARY"}},
		}

		for _, rt := range routes {
			t.Run(rt.method+"_"+rt.path, func(t *testing.T) {
				rec := h.doJSON(rt.method, rt.path, &admin, nil, rt.body)
				prob := assertProblemDetail(t, rec, http.StatusForbidden, "MODULE_DISABLED")
				if prob.Module != "MOD-CORE" {
					t.Fatalf("esperava module=MOD-CORE, obteve %q", prob.Module)
				}
			})
		}
	})

	t.Run("CA-15_gates_RBAC_PASSWORD_EXPIRED_e_LEGAL_ACCEPTANCE_REQUIRED", func(t *testing.T) {
		expDays := 30
		tenant := h.seedTenant(seedClinicTenantParams{
			PasswordExpirationDays: &expDays,
			AcceptLegalDocs:        true,
		})
		noViewUser := h.seedUser(seedClinicUserParams{
			TenantID: tenant.TenantID,
			UnitID:   tenant.DefaultUnitID,
			RoleID:   tenant.RestrictedRoleID,
		})
		viewOnlyUser := h.seedUser(seedClinicUserParams{
			TenantID: tenant.TenantID,
			UnitID:   tenant.DefaultUnitID,
			RoleID:   tenant.ViewerRoleID,
		})
		expiredAt := time.Now().UTC().AddDate(0, 0, -60)
		expiredPwdUser := h.seedUser(seedClinicUserParams{
			TenantID:          tenant.TenantID,
			UnitID:            tenant.DefaultUnitID,
			RoleID:            tenant.AdminRoleID,
			PasswordChangedAt: &expiredAt,
		})

		tenantPendingLegal := h.seedTenant(seedClinicTenantParams{
			AcceptLegalDocs: false,
		})
		pendingLegalAdmin := h.seedUser(seedClinicUserParams{
			TenantID: tenantPendingLegal.TenantID,
			UnitID:   tenantPendingLegal.DefaultUnitID,
			RoleID:   tenantPendingLegal.AdminRoleID,
		})

		cases := []struct {
			name     string
			user     *seededClinicUser
			method   string
			path     string
			body     any
			wantCode string
		}{
			{
				name:     "perfil_sem_core_clinic_view",
				user:     &noViewUser,
				method:   http.MethodGet,
				path:     "/api/v1/clinic/profile",
				wantCode: "PERMISSION_DENIED",
			},
			{
				name:     "perfil_apenas_core_clinic_view_PUT_profile",
				user:     &viewOnlyUser,
				method:   http.MethodPut,
				path:     "/api/v1/clinic/profile",
				body:     map[string]any{"entity_type": "ORGANIZATION", "legal_name": "A", "trade_name": "B"},
				wantCode: "PERMISSION_DENIED",
			},
			{
				name:     "perfil_apenas_core_clinic_view_POST_upload_url",
				user:     &viewOnlyUser,
				method:   http.MethodPost,
				path:     "/api/v1/clinic/logo/upload-url",
				body:     map[string]any{"variant": "PRIMARY", "content_type": "image/png", "size_bytes": 1024},
				wantCode: "PERMISSION_DENIED",
			},
			{
				name:     "perfil_apenas_core_clinic_view_POST_confirm",
				user:     &viewOnlyUser,
				method:   http.MethodPost,
				path:     "/api/v1/clinic/logo/confirm",
				body:     map[string]any{"upload_id": uuid.Must(uuid.NewV7()).String(), "variant": "PRIMARY"},
				wantCode: "PERMISSION_DENIED",
			},
			{
				name:     "usuario_com_senha_expirada",
				user:     &expiredPwdUser,
				method:   http.MethodGet,
				path:     "/api/v1/clinic/profile",
				wantCode: "PASSWORD_EXPIRED",
			},
			{
				name:     "tenant_com_termos_dpa_pendentes",
				user:     &pendingLegalAdmin,
				method:   http.MethodPut,
				path:     "/api/v1/clinic/profile",
				body:     map[string]any{"entity_type": "ORGANIZATION", "legal_name": "A", "trade_name": "B"},
				wantCode: "LEGAL_ACCEPTANCE_REQUIRED",
			},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				rec := h.doJSON(tc.method, tc.path, tc.user, nil, tc.body)
				assertProblemDetail(t, rec, http.StatusForbidden, tc.wantCode)
			})
		}
	})

	t.Run("CA-16_ciclo_assinatura_READ_ONLY_SUSPENDED_e_PENDING_PAYMENT", func(t *testing.T) {
		cases := []struct {
			tenantStatus string
			method       string
			path         string
			body         any
			wantStatus   int
			wantCode     string
		}{
			{platformauth.TenantStatusReadOnly, http.MethodGet, "/api/v1/clinic/profile", nil, http.StatusOK, ""},
			{platformauth.TenantStatusReadOnly, http.MethodPut, "/api/v1/clinic/profile", map[string]any{"entity_type": "ORGANIZATION", "legal_name": "A", "trade_name": "B"}, http.StatusForbidden, "TENANT_READ_ONLY"},
			{platformauth.TenantStatusReadOnly, http.MethodPost, "/api/v1/clinic/logo/upload-url", map[string]any{"variant": "PRIMARY", "content_type": "image/png", "size_bytes": 1024}, http.StatusForbidden, "TENANT_READ_ONLY"},
			{platformauth.TenantStatusReadOnly, http.MethodPost, "/api/v1/clinic/logo/confirm", map[string]any{"upload_id": uuid.Must(uuid.NewV7()).String(), "variant": "PRIMARY"}, http.StatusForbidden, "TENANT_READ_ONLY"},
			{platformauth.TenantStatusSuspended, http.MethodGet, "/api/v1/clinic/profile", nil, http.StatusForbidden, "TENANT_SUSPENDED"},
			{platformauth.TenantStatusPendingPayment, http.MethodGet, "/api/v1/clinic/profile", nil, http.StatusForbidden, "TENANT_SUSPENDED"},
		}

		for _, tc := range cases {
			t.Run(tc.tenantStatus+"_"+tc.method+"_"+tc.path, func(t *testing.T) {
				tenant := h.seedTenant(seedClinicTenantParams{
					Status:          tc.tenantStatus,
					AcceptLegalDocs: true,
				})
				admin := h.seedUser(seedClinicUserParams{
					TenantID: tenant.TenantID,
					UnitID:   tenant.DefaultUnitID,
					RoleID:   tenant.AdminRoleID,
				})

				rec := h.doJSON(tc.method, tc.path, &admin, nil, tc.body)
				if tc.wantStatus == http.StatusOK {
					if rec.Code != http.StatusOK {
						t.Fatalf("esperava 200 OK em READ_ONLY GET, obteve %d (body: %s)", rec.Code, rec.Body.String())
					}
					return
				}
				assertProblemDetail(t, rec, tc.wantStatus, tc.wantCode)
			})
		}
	})

	t.Run("CA-17_isolamento_multi_tenant_TenantA_vs_TenantB", func(t *testing.T) {
		tenantA := h.seedTenant(seedClinicTenantParams{AcceptLegalDocs: true})
		adminA := h.seedUser(seedClinicUserParams{
			TenantID: tenantA.TenantID,
			UnitID:   tenantA.DefaultUnitID,
			RoleID:   tenantA.AdminRoleID,
		})

		tenantB := h.seedTenant(seedClinicTenantParams{
			LegalName:       "Clínica Secreta Tenant B Ltda",
			AcceptLegalDocs: true,
		})
		dentistB := h.seedUser(seedClinicUserParams{
			TenantID:         tenantB.TenantID,
			UnitID:           tenantB.DefaultUnitID,
			RoleID:           tenantB.ViewerRoleID,
			FullName:         "Dr. Tenant B",
			IsDentist:        true,
			CreateDentistRow: true,
			LicenseAuthority: "CRO",
			LicenseRegion:    "SP",
			LicenseNumber:    "55555",
			LicenseFormatted: "CRO-SP 55555",
		})

		t.Run("GET_profile_com_X_Unit_Id_do_TenantB", func(t *testing.T) {
			rec := h.doJSON(http.MethodGet, "/api/v1/clinic/profile", &adminA, map[string]string{
				"X-Unit-Id": tenantB.DefaultUnitID.String(),
			}, nil)
			assertProblemDetail(t, rec, http.StatusForbidden, "PERMISSION_DENIED")
			if strings.Contains(rec.Body.String(), "Clínica Secreta Tenant B") {
				t.Fatalf("resposta vazou metadados do Tenant B: %s", rec.Body.String())
			}
		})

		t.Run("POST_logo_confirm_com_upload_id_em_staging_do_TenantB", func(t *testing.T) {
			uploadIDB := uuid.Must(uuid.NewV7())
			stagingKeyB := fmt.Sprintf("staging/%s/%s", tenantB.TenantID, uploadIDB)
			h.writeRawStorageObject(stagingKeyB, buildExactSizePNG(t, 4096))

			rec := h.doJSON(http.MethodPost, "/api/v1/clinic/logo/confirm", &adminA, map[string]string{
				"If-Match": `"v1"`,
			}, map[string]any{
				"upload_id": uploadIDB.String(),
				"variant":   "PRIMARY",
			})
			assertProblemDetail(t, rec, http.StatusNotFound, "NOT_FOUND")
			if !h.storageFileExists(stagingKeyB) {
				t.Fatalf("staging do Tenant B não deveria ter sido removido pelo Tenant A")
			}
		})

		t.Run("PUT_profile_com_technical_director_user_id_do_TenantB", func(t *testing.T) {
			rec := h.doJSON(http.MethodPut, "/api/v1/clinic/profile", &adminA, map[string]string{
				"If-Match": `"v1"`,
			}, map[string]any{
				"entity_type":                "ORGANIZATION",
				"legal_name":                 "Clínica A",
				"trade_name":                 "Clínica A",
				"technical_director_user_id": dentistB.UserID.String(),
				"address":                    map[string]any{},
				"country_metadata":           map[string]any{},
				"contacts":                   map[string]any{},
			})
			assertProblemDetail(t, rec, http.StatusUnprocessableEntity, "VALIDATION_ERROR")
		})
	})

	t.Run("CA-18_concorrencia_otimista_POST_logo_confirm_rejeita_If_Match_divergente_ou_ausente", func(t *testing.T) {
		png4096 := buildExactSizePNG(t, 4096)

		for _, ifMatch := range []string{`"v2"`, ""} {
			label := "stale_v2"
			if ifMatch == "" {
				label = "ausente"
			}
			t.Run(label, func(t *testing.T) {
				tenant := h.seedTenant(seedClinicTenantParams{
					ProfileVersion:   3,
					StorageUsedBytes: 500,
					AcceptLegalDocs:  true,
				})
				admin := h.seedUser(seedClinicUserParams{
					TenantID: tenant.TenantID,
					UnitID:   tenant.DefaultUnitID,
					RoleID:   tenant.AdminRoleID,
				})

				uploadID := uuid.Must(uuid.NewV7())
				stagingKey := fmt.Sprintf("staging/%s/%s", tenant.TenantID, uploadID)
				h.writeRawStorageObject(stagingKey, png4096)

				headers := map[string]string{}
				if ifMatch != "" {
					headers["If-Match"] = ifMatch
				}
				rec := h.doJSON(http.MethodPost, "/api/v1/clinic/logo/confirm", &admin, headers, map[string]any{
					"upload_id": uploadID.String(),
					"variant":   "PRIMARY",
				})
				assertProblemDetail(t, rec, http.StatusPreconditionFailed, "CONCURRENT_MODIFICATION")

				var logoPath *string
				if err := db.WithTenantTx(context.Background(), h.appPool, tenant.TenantID, func(txCtx context.Context, tx pgx.Tx) error {
					return tx.QueryRow(txCtx, `SELECT logo_gcs_path FROM clinic_profiles WHERE tenant_id = $1 AND unit_id = $2`,
						tenant.TenantID, tenant.DefaultUnitID).Scan(&logoPath)
				}); err != nil {
					t.Fatalf("falha ao consultar logo_gcs_path: %v", err)
				}
				if logoPath != nil {
					t.Fatalf("logo_gcs_path não deveria ter sido alterado, obteve %q", *logoPath)
				}
				if got := h.queryTenantStorageUsed(tenant.TenantID); got != 500 {
					t.Fatalf("storage_used_bytes deveria permanecer 500, obteve %d", got)
				}
			})
		}
	})
}
