package provisioning_test

import (
	"bytes"
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"fmt"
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

	"github.com/google/uuid"
	_ "github.com/jackc/pgx/v5/stdlib"
	"github.com/pressly/goose/v3"
	"github.com/testcontainers/testcontainers-go"
	tcpostgres "github.com/testcontainers/testcontainers-go/modules/postgres"
	"github.com/testcontainers/testcontainers-go/wait"

	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/provisioning"
	"github.com/raffsalvetti/odontobit/services/api/internal/modules/loc/br"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/db"
	platformhttp "github.com/raffsalvetti/odontobit/services/api/internal/platform/http"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/idp"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/logging"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/mailer"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/tasks/inline"
)

type fakeIDPClient struct {
	mu               sync.Mutex
	usersByEmail     map[string]idp.UserRecord
	claimsByUID      map[string]idp.CustomClaims
	resetLinks       map[string]string
	failSetClaimsErr error
}

func newFakeIDPClient() *fakeIDPClient {
	return &fakeIDPClient{
		usersByEmail: make(map[string]idp.UserRecord),
		claimsByUID:  make(map[string]idp.CustomClaims),
		resetLinks:   make(map[string]string),
	}
}

func (f *fakeIDPClient) EnsureUser(_ context.Context, input idp.EnsureUserInput) (idp.UserRecord, error) {
	f.mu.Lock()
	defer f.mu.Unlock()

	if rec, ok := f.usersByEmail[strings.ToLower(input.Email)]; ok {
		return rec, nil
	}
	uid := strings.TrimSpace(input.FirebaseUID)
	if uid == "" {
		uid = "fb_" + uuid.Must(uuid.NewV7()).String()
	}
	rec := idp.UserRecord{
		UID:           uid,
		Email:         input.Email,
		EmailVerified: false,
	}
	f.usersByEmail[strings.ToLower(input.Email)] = rec
	return rec, nil
}

func (f *fakeIDPClient) SetCustomClaims(_ context.Context, firebaseUID string, claims idp.CustomClaims) error {
	f.mu.Lock()
	defer f.mu.Unlock()

	if f.failSetClaimsErr != nil {
		return f.failSetClaimsErr
	}
	f.claimsByUID[firebaseUID] = claims
	return nil
}

func (f *fakeIDPClient) GeneratePasswordResetLink(_ context.Context, email string) (string, error) {
	f.mu.Lock()
	defer f.mu.Unlock()

	link := fmt.Sprintf("https://auth.odontobit.local/set-password?oobCode=invite-%s", url.QueryEscape(email))
	f.resetLinks[strings.ToLower(email)] = link
	return link, nil
}

func (f *fakeIDPClient) setFailClaims(err error) {
	f.mu.Lock()
	defer f.mu.Unlock()
	f.failSetClaimsErr = err
}

func (f *fakeIDPClient) getClaims(firebaseUID string) (idp.CustomClaims, bool) {
	f.mu.Lock()
	defer f.mu.Unlock()
	c, ok := f.claimsByUID[firebaseUID]
	return c, ok
}

func (f *fakeIDPClient) getResetLink(email string) string {
	f.mu.Lock()
	defer f.mu.Unlock()
	return f.resetLinks[strings.ToLower(email)]
}

type fakeMailer struct {
	mu       sync.Mutex
	messages []mailer.Message
}

func (m *fakeMailer) Send(_ context.Context, msg mailer.Message) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	m.messages = append(m.messages, msg)
	return nil
}

func (m *fakeMailer) snapshot() []mailer.Message {
	m.mu.Lock()
	defer m.mu.Unlock()
	out := make([]mailer.Message, len(m.messages))
	copy(out, m.messages)
	return out
}

func (m *fakeMailer) reset() {
	m.mu.Lock()
	defer m.mu.Unlock()
	m.messages = nil
}

func provisioningRepoRoot(t *testing.T) string {
	t.Helper()
	_, filename, _, ok := runtime.Caller(0)
	if !ok {
		t.Fatal("falha ao resolver caminho do teste")
	}
	// .../services/api/internal/modules/core/provisioning/provisioning_integration_test.go -> raiz do monorepo
	return filepath.Clean(filepath.Join(filepath.Dir(filename), "..", "..", "..", "..", "..", ".."))
}

func startMigratedPostgresForProvisioning(t *testing.T) (provisionerDSN, appDSN string) {
	t.Helper()
	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Minute)
	defer cancel()

	root := provisioningRepoRoot(t)
	initScript := filepath.Join(root, "docker", "postgres", "initdb", "01-init-roles-and-extensions.sql")

	pgContainer, err := tcpostgres.Run(
		ctx,
		"postgres:16-alpine",
		tcpostgres.WithDatabase("odontobit_prov_test"),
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
	provisionerDSN = replaceCreds("odontobit_provisioner", "provisioner_dev_only")
	appDSN = replaceCreds("odontobit_app", "app_dev_only")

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

	return provisionerDSN, appDSN
}

func TestProvisioningInternalEndpointsIntegration(t *testing.T) {
	ctx := context.Background()
	provisionerDSN, _ := startMigratedPostgresForProvisioning(t)

	provisionerPool, err := db.NewProvisionerPool(ctx, provisionerDSN)
	if err != nil {
		t.Fatalf("falha ao criar NewProvisionerPool: %v", err)
	}
	defer provisionerPool.Close()

	var logBuf bytes.Buffer
	logger := logging.NewLogger(&logBuf, nil)

	locRegistry := localization.NewRegistry()
	locRegistry.Register(br.NewPack())

	fakeIDP := newFakeIDPClient()
	captureMailer := &fakeMailer{}
	inlineEnqueuer := inline.New(1, 0)

	svc := provisioning.NewService(provisioning.ServiceDeps{
		ProvisionerPool:      provisionerPool,
		LocalizationRegistry: locRegistry,
		IDPClient:            fakeIDP,
		TaskEnqueuer:         inlineEnqueuer,
		Mailer:               captureMailer,
		Logger:               logger,
	})
	inlineEnqueuer.Register(provisioning.TaskNameSendEmail, svc.HandleSendEmailTask)

	verifier := platformhttp.NewOIDCTokenVerifier(
		"https://api.odontobit.com",
		[]string{"ops@odontobit.com"},
		func(_ context.Context, rawToken, audience string) (platformhttp.OIDCClaims, error) {
			if rawToken == "ops-valid-token" {
				return platformhttp.OIDCClaims{
					Email:         "ops@odontobit.com",
					EmailVerified: true,
					Subject:       "sub-ops",
					Audience:      audience,
				}, nil
			}
			return platformhttp.OIDCClaims{}, errors.New("token inválido")
		},
	)

	srv := platformhttp.NewServer(platformhttp.ServerOptions{
		Logger:               logger,
		LocalizationRegistry: locRegistry,
	})
	provisioning.RegisterInternalRoutes(
		srv.API,
		platformhttp.InternalAuthMiddleware(srv.API, verifier, logger),
		svc,
	)

	doJSON := func(t *testing.T, method, path, idemKey string, body any) *httptest.ResponseRecorder {
		t.Helper()
		var bodyReader *bytes.Reader
		if body != nil {
			raw, marshalErr := json.Marshal(body)
			if marshalErr != nil {
				t.Fatalf("falha ao serializar JSON: %v", marshalErr)
			}
			bodyReader = bytes.NewReader(raw)
		} else {
			bodyReader = bytes.NewReader(nil)
		}
		req := httptest.NewRequestWithContext(ctx, method, path, bodyReader)
		req.Header.Set("Authorization", "Bearer ops-valid-token")
		if body != nil {
			req.Header.Set("Content-Type", "application/json")
		}
		if idemKey != "" {
			req.Header.Set("Idempotency-Key", idemKey)
		}
		rec := httptest.NewRecorder()
		srv.Router.ServeHTTP(rec, req)
		return rec
	}

	t.Run("CA-09_provision_checkout_br_completo_claims_e_auditoria", func(t *testing.T) {
		reqPayload := provisioning.ProvisionTenantRequest{
			OnboardingID:          "onb-br-001",
			BillingProvider:       "asaas",
			BillingSubscriptionID: "sub_br_001",
			PlanCode:              "ESSENCIAL",
			AddonModules:          []string{"MOD-FIN"},
			CountryCode:           "BR",
			DefaultLocale:         "pt-BR",
			CurrencyCode:          "BRL",
			Timezone:              "America/Sao_Paulo",
			DataRegion:            "southamerica-east1",
			EntityType:            "ORGANIZATION",
			SendInvite:            false,
			Reason:                "onboarding checkout",
			Clinic: &provisioning.ClinicInput{
				LegalName: "Clínica Sorriso Ltda",
				TradeName: "Sorriso Odontologia",
				TaxIDType: "CNPJ",
				TaxID:     "12345678000199",
			},
			MasterUser: provisioning.MasterUserInput{
				FirebaseUID:      "fb_uid_br_001",
				FullName:         "Dra. Ana Paula Silva",
				Email:            "ana.br@sorriso.local",
				NationalIDType:   "CPF",
				NationalID:       "12345678901",
				IsDentist:        true,
				LicenseAuthority: "CRO",
				LicenseRegion:    "SP",
				LicenseNumber:    "12345",
			},
		}

		rec := doJSON(t, http.MethodPost, "/internal/v1/tenants/provision", "onb-br-001", reqPayload)
		if rec.Code != http.StatusCreated {
			t.Fatalf("esperava 201 Created, obteve %d (body: %s)", rec.Code, rec.Body.String())
		}

		var res provisioning.ProvisionTenantResult
		if err := json.Unmarshal(rec.Body.Bytes(), &res); err != nil {
			t.Fatalf("falha ao decodificar resposta de provisionamento: %v", err)
		}
		if res.TenantID == uuid.Nil || res.UnitID == uuid.Nil || res.MasterUserID == uuid.Nil {
			t.Fatalf("IDs retornados inválidos: %+v", res)
		}
		for _, wantMod := range []string{"MOD-CORE", "MOD-PAC", "MOD-AGE", "MOD-FIN", "MOD-LOC-BR"} {
			if !slices.Contains(res.EnabledModules, wantMod) {
				t.Fatalf("enabled_modules %v deveria conter %q", res.EnabledModules, wantMod)
			}
		}

		// Verifica tenants (storage_used_bytes = 0 e plan_limits_json populado).
		var (
			storageUsed    int64
			planLimitsRaw  []byte
			country, loc   string
			currency, plan string
		)
		if err := provisionerPool.QueryRow(ctx, `
			SELECT storage_used_bytes, plan_limits_json, country_code, default_locale, currency_code, plan_code
			FROM tenants WHERE id = $1
		`, res.TenantID).Scan(&storageUsed, &planLimitsRaw, &country, &loc, &currency, &plan); err != nil {
			t.Fatalf("falha ao consultar tenant criado: %v", err)
		}
		if storageUsed != 0 || country != "BR" || loc != "pt-BR" || currency != "BRL" || plan != "ESSENCIAL" {
			t.Fatalf("tenant persistido inválido: storage=%d country=%q locale=%q currency=%q plan=%q", storageUsed, country, loc, currency, plan)
		}
		var planLimits map[string]any
		if err := json.Unmarshal(planLimitsRaw, &planLimits); err != nil || len(planLimits) == 0 {
			t.Fatalf("plan_limits_json inválido ou vazio: %s (err=%v)", string(planLimitsRaw), err)
		}

		// Verifica unidade padrão e clinic_profiles.
		var isDefault bool
		var unitTZ string
		if err := provisionerPool.QueryRow(ctx, `SELECT is_default, timezone FROM units WHERE tenant_id = $1 AND id = $2`, res.TenantID, res.UnitID).Scan(&isDefault, &unitTZ); err != nil {
			t.Fatalf("unidade padrão não encontrada: %v", err)
		}
		if !isDefault || unitTZ != "America/Sao_Paulo" {
			t.Fatalf("unidade padrão inválida: is_default=%v timezone=%q", isDefault, unitTZ)
		}
		var profileCount int
		if err := provisionerPool.QueryRow(ctx, `SELECT count(*) FROM clinic_profiles WHERE tenant_id = $1 AND unit_id = $2`, res.TenantID, res.UnitID).Scan(&profileCount); err != nil || profileCount != 1 {
			t.Fatalf("esperava 1 clinic_profiles, obteve count=%d err=%v", profileCount, err)
		}

		// Verifica os 5 perfis RBAC padrão e sigilo clínico.
		roleRows, roleErr := provisionerPool.Query(ctx, `SELECT code, can_view_clinical_data FROM roles WHERE tenant_id = $1`, res.TenantID)
		if roleErr != nil {
			t.Fatalf("falha ao consultar roles: %v", roleErr)
		}
		roleClinical := make(map[string]bool)
		for roleRows.Next() {
			var code string
			var canClinical bool
			if scanErr := roleRows.Scan(&code, &canClinical); scanErr != nil {
				roleRows.Close()
				t.Fatalf("falha ao ler role: %v", scanErr)
			}
			roleClinical[code] = canClinical
		}
		roleRows.Close()
		if err := roleRows.Err(); err != nil {
			t.Fatalf("erro ao iterar roles: %v", err)
		}
		for _, code := range []string{"ADMIN", "DENTIST", "RECEPTIONIST", "ASSISTANT", "FINANCIAL"} {
			if _, ok := roleClinical[code]; !ok {
				t.Fatalf("perfil RBAC padrão %q ausente (roles criadas: %v)", code, roleClinical)
			}
		}
		if roleClinical["RECEPTIONIST"] || roleClinical["FINANCIAL"] {
			t.Fatalf("sigilo clínico violado: RECEPTIONIST (%v) e FINANCIAL (%v) devem ter can_view_clinical_data=false", roleClinical["RECEPTIONIST"], roleClinical["FINANCIAL"])
		}

		// Verifica seed de role_permissions para ADMIN e zero MOD-CLIN para RECEPTIONIST e FINANCIAL.
		for _, wantPerm := range [][3]string{
			{"MOD-CORE", "clinic", "view"},
			{"MOD-CORE", "clinic", "edit"},
			{"MOD-CORE", "clinic", "configure"},
			{"MOD-CORE", "modules", "configure"},
		} {
			var permCount int
			if err := provisionerPool.QueryRow(ctx, `
				SELECT count(*)
				FROM role_permissions rp
				JOIN roles r ON r.tenant_id = rp.tenant_id AND r.id = rp.role_id
				WHERE rp.tenant_id = $1 AND r.code = 'ADMIN'
				  AND rp.module_code = $2 AND rp.resource = $3 AND rp.action = $4
			`, res.TenantID, wantPerm[0], wantPerm[1], wantPerm[2]).Scan(&permCount); err != nil {
				t.Fatalf("falha ao consultar role_permissions ADMIN %v: %v", wantPerm, err)
			}
			if permCount != 1 {
				t.Fatalf("ADMIN deveria nascer com permissão %v (count=%d)", wantPerm, permCount)
			}
		}
		var forbiddenClinPerms int
		if err := provisionerPool.QueryRow(ctx, `
			SELECT count(*)
			FROM role_permissions rp
			JOIN roles r ON r.tenant_id = rp.tenant_id AND r.id = rp.role_id
			WHERE rp.tenant_id = $1 AND r.code IN ('RECEPTIONIST', 'FINANCIAL') AND rp.module_code = 'MOD-CLIN'
		`, res.TenantID).Scan(&forbiddenClinPerms); err != nil {
			t.Fatalf("falha ao auditar permissões MOD-CLIN de RECEPTIONIST/FINANCIAL: %v", err)
		}
		if forbiddenClinPerms != 0 {
			t.Fatalf("RECEPTIONIST/FINANCIAL não podem receber permissões MOD-CLIN (encontradas: %d)", forbiddenClinPerms)
		}

		// Verifica usuário master ACTIVE, vínculo em user_units e dentist_profiles.
		var userStatus string
		if err := provisionerPool.QueryRow(ctx, `SELECT status FROM users WHERE tenant_id = $1 AND id = $2`, res.TenantID, res.MasterUserID).Scan(&userStatus); err != nil {
			t.Fatalf("usuário master não encontrado: %v", err)
		}
		if userStatus != "ACTIVE" {
			t.Fatalf("usuário master com send_invite=false deveria estar ACTIVE, obteve %q", userStatus)
		}
		var userUnitCount, dentistCount int
		if err := provisionerPool.QueryRow(ctx, `SELECT count(*) FROM user_units WHERE tenant_id = $1 AND user_id = $2 AND unit_id = $3`, res.TenantID, res.MasterUserID, res.UnitID).Scan(&userUnitCount); err != nil || userUnitCount != 1 {
			t.Fatalf("vínculo user_units esperado=1, obteve=%d err=%v", userUnitCount, err)
		}
		if err := provisionerPool.QueryRow(ctx, `SELECT count(*) FROM dentist_profiles WHERE tenant_id = $1 AND user_id = $2`, res.TenantID, res.MasterUserID).Scan(&dentistCount); err != nil || dentistCount != 1 {
			t.Fatalf("dentist_profiles esperado=1 (is_dentist=true), obteve=%d err=%v", dentistCount, err)
		}

		// Verifica Custom Claims enxutos {"tid","usr"} (< 200 bytes) no fake IdP.
		claims, ok := fakeIDP.getClaims("fb_uid_br_001")
		if !ok {
			t.Fatal("fake IdP não recebeu Custom Claims para fb_uid_br_001")
		}
		if claims.TenantID != res.TenantID.String() || claims.UserID != res.MasterUserID.String() {
			t.Fatalf("Custom Claims divergentes: %+v (esperava tid=%s uid=%s)", claims, res.TenantID, res.MasterUserID)
		}
		claimsJSON, err := json.Marshal(claims)
		if err != nil {
			t.Fatalf("falha ao serializar Custom Claims: %v", err)
		}
		if len(claimsJSON) >= 200 {
			t.Fatalf("Custom Claims excedem 200 bytes (%d bytes): %s", len(claimsJSON), string(claimsJSON))
		}
		var claimsMap map[string]any
		if err := json.Unmarshal(claimsJSON, &claimsMap); err != nil || len(claimsMap) != 2 {
			t.Fatalf("Custom Claims devem conter exclusivamente tid e usr, obteve: %s", string(claimsJSON))
		}

		// Verifica provisioning_requests = COMPLETED e platform_admin_audit_logs = TENANT_PROVISION.
		var provStatus string
		if err := provisionerPool.QueryRow(ctx, `SELECT status FROM provisioning_requests WHERE idempotency_key = 'onb-br-001'`).Scan(&provStatus); err != nil {
			t.Fatalf("provisioning_requests não encontrado para onb-br-001: %v", err)
		}
		if provStatus != "COMPLETED" {
			t.Fatalf("provisioning_requests.status=%q, esperava COMPLETED", provStatus)
		}

		var auditCount int
		if err := provisionerPool.QueryRow(ctx, `
			SELECT count(*) FROM platform_admin_audit_logs
			WHERE target_tenant_id = $1 AND action_type = 'TENANT_PROVISION' AND operator_email = 'ops@odontobit.com'
		`, res.TenantID).Scan(&auditCount); err != nil || auditCount < 1 {
			t.Fatalf("esperava evento TENANT_PROVISION em platform_admin_audit_logs, count=%d err=%v", auditCount, err)
		}
	})

	t.Run("CA-10_provision_pais_generic_sem_mod_loc_br_e_campos_incompletos", func(t *testing.T) {
		reqPayload := provisioning.ProvisionTenantRequest{
			OnboardingID:  "onb-bo-001",
			PlanCode:      "ESSENCIAL",
			CountryCode:   "BO",
			DefaultLocale: "es-BO",
			CurrencyCode:  "BOB",
			Timezone:      "America/La_Paz",
			SendInvite:    false,
			Reason:        "onboarding Bolivia",
			Clinic: &provisioning.ClinicInput{
				LegalName: "Clínica Andina",
				TradeName: "Andina Dental",
			},
			MasterUser: provisioning.MasterUserInput{
				FirebaseUID: "fb_uid_bo_001",
				FullName:    "Dr. Carlos Perez",
				Email:       "carlos@andina.bo",
				IsDentist:   false,
			},
		}

		rec := doJSON(t, http.MethodPost, "/internal/v1/tenants/provision", "onb-bo-001", reqPayload)
		if rec.Code != http.StatusCreated {
			t.Fatalf("esperava 201 Created para país GENERIC (BO), obteve %d (body: %s)", rec.Code, rec.Body.String())
		}

		var res provisioning.ProvisionTenantResult
		if err := json.Unmarshal(rec.Body.Bytes(), &res); err != nil {
			t.Fatalf("falha ao decodificar resposta: %v", err)
		}
		if slices.Contains(res.EnabledModules, "MOD-LOC-BR") {
			t.Fatalf("tenant da Bolívia (BO) não deve ativar MOD-LOC-BR: %v", res.EnabledModules)
		}

		var country, locale, currency string
		if err := provisionerPool.QueryRow(ctx, `
			SELECT country_code, default_locale, currency_code FROM tenants WHERE id = $1
		`, res.TenantID).Scan(&country, &locale, &currency); err != nil {
			t.Fatalf("falha ao consultar tenant BO: %v", err)
		}
		if country != "BO" || locale != "es-BO" || currency != "BOB" {
			t.Fatalf("parâmetros regionais BO inválidos: country=%q locale=%q currency=%q", country, locale, currency)
		}
	})

	t.Run("CA-11_provision_assistido_send_invite_e_aceite_legal", func(t *testing.T) {
		captureMailer.reset()
		shaTerms := "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
		shaDPA := "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"

		reqPayload := provisioning.ProvisionTenantRequest{
			OnboardingID:  "onb-invite-001",
			PlanCode:      "ESSENCIAL",
			CountryCode:   "BR",
			DefaultLocale: "pt-BR",
			CurrencyCode:  "BRL",
			Timezone:      "America/Sao_Paulo",
			SendInvite:    true,
			Reason:        "onboarding piloto assistido",
			Clinic: &provisioning.ClinicInput{
				LegalName: "Clínica Piloto Ltda",
				TradeName: "Piloto Odonto",
			},
			MasterUser: provisioning.MasterUserInput{
				FullName:  "Dra. Ana Piloto",
				Email:     "dra.ana@clinica.local",
				IsDentist: true,
			},
			LegalAcceptance: &provisioning.LegalAcceptanceInput{
				Documents: []provisioning.LegalAcceptanceDocumentInput{
					{DocumentType: "TERMS_OF_USE", DocumentVersion: "2026-12", DocumentSHA256: shaTerms},
					{DocumentType: "DPA", DocumentVersion: "2026-12", DocumentSHA256: shaDPA},
				},
				IPAddress: "203.0.113.11",
				UserAgent: "OdontoBit-Test/1.0",
			},
		}

		rec := doJSON(t, http.MethodPost, "/internal/v1/tenants/provision", "onb-invite-001", reqPayload)
		if rec.Code != http.StatusCreated {
			t.Fatalf("esperava 201 Created com send_invite=true, obteve %d (body: %s)", rec.Code, rec.Body.String())
		}

		var res provisioning.ProvisionTenantResult
		if err := json.Unmarshal(rec.Body.Bytes(), &res); err != nil {
			t.Fatalf("falha ao decodificar resposta: %v", err)
		}

		var userStatus string
		var inviteSentAt *time.Time
		if err := provisionerPool.QueryRow(ctx, `
			SELECT status, invite_sent_at FROM users WHERE tenant_id = $1 AND id = $2
		`, res.TenantID, res.MasterUserID).Scan(&userStatus, &inviteSentAt); err != nil {
			t.Fatalf("falha ao consultar usuário convidado: %v", err)
		}
		if userStatus != "INVITED" {
			t.Fatalf("usuário master com send_invite=true deveria nascer INVITED, obteve %q", userStatus)
		}
		if inviteSentAt == nil {
			t.Fatal("users.invite_sent_at deve ser preenchido quando send_invite=true")
		}

		// Verifica tenant_legal_acceptances.
		var legalCount int
		if err := provisionerPool.QueryRow(ctx, `
			SELECT count(*) FROM tenant_legal_acceptances
			WHERE tenant_id = $1 AND document_version = '2026-12' AND document_type IN ('TERMS_OF_USE', 'DPA')
		`, res.TenantID).Scan(&legalCount); err != nil {
			t.Fatalf("falha ao consultar tenant_legal_acceptances: %v", err)
		}
		if legalCount != 2 {
			t.Fatalf("esperava 2 registros imutáveis em tenant_legal_acceptances (TERMS_OF_USE e DPA), obteve %d", legalCount)
		}

		// Verifica exatamente 1 e-mail via Mailer contendo o link seguro gerado pelo IdP e nenhuma senha em texto claro.
		sent := captureMailer.snapshot()
		if len(sent) != 1 {
			t.Fatalf("Mailer deveria receber exatamente 1 e-mail de convite, recebeu %d", len(sent))
		}
		msg := sent[0]
		if msg.To != "dra.ana@clinica.local" {
			t.Fatalf("destinatário=%q, esperava dra.ana@clinica.local", msg.To)
		}
		expectedLink := fakeIDP.getResetLink("dra.ana@clinica.local")
		if expectedLink == "" || !strings.Contains(msg.Body, expectedLink) {
			t.Fatalf("corpo do e-mail deve conter o link seguro do IdP (%q); body=%q", expectedLink, msg.Body)
		}
		lowerBody := strings.ToLower(msg.Body)
		for _, forbidden := range []string{"senha temporária:", "temporary password:", "password:"} {
			if strings.Contains(lowerBody, forbidden) {
				t.Fatalf("e-mail de convite não pode conter senha em texto claro (%q): %q", forbidden, msg.Body)
			}
		}
	})

	t.Run("CA-12_provision_idempotency_key_replay_200_e_conflito_409", func(t *testing.T) {
		baseReq := provisioning.ProvisionTenantRequest{
			OnboardingID:  "onb-idem-001",
			PlanCode:      "ESSENCIAL",
			CountryCode:   "BR",
			DefaultLocale: "pt-BR",
			CurrencyCode:  "BRL",
			Timezone:      "America/Sao_Paulo",
			SendInvite:    false,
			Reason:        "teste idempotencia",
			Clinic: &provisioning.ClinicInput{
				LegalName: "Clínica Idem Ltda",
				TradeName: "Idem Odonto",
			},
			MasterUser: provisioning.MasterUserInput{
				FirebaseUID: "fb_uid_idem_001",
				FullName:    "Dr. Idem",
				Email:       "idem@clinica.local",
			},
		}

		firstRec := doJSON(t, http.MethodPost, "/internal/v1/tenants/provision", "onb-idem-001", baseReq)
		if firstRec.Code != http.StatusCreated {
			t.Fatalf("1ª chamada esperava 201, obteve %d (body: %s)", firstRec.Code, firstRec.Body.String())
		}
		var firstRes provisioning.ProvisionTenantResult
		if err := json.Unmarshal(firstRec.Body.Bytes(), &firstRes); err != nil {
			t.Fatalf("falha ao decodificar 1ª resposta: %v", err)
		}

		t.Run("identico", func(t *testing.T) {
			replayRec := doJSON(t, http.MethodPost, "/internal/v1/tenants/provision", "onb-idem-001", baseReq)
			if replayRec.Code != http.StatusOK {
				t.Fatalf("replay idêntico esperava 200 OK, obteve %d (body: %s)", replayRec.Code, replayRec.Body.String())
			}
			var replayRes provisioning.ProvisionTenantResult
			if err := json.Unmarshal(replayRec.Body.Bytes(), &replayRes); err != nil {
				t.Fatalf("falha ao decodificar replay: %v", err)
			}
			if replayRes.TenantID != firstRes.TenantID || replayRes.UnitID != firstRes.UnitID || replayRes.MasterUserID != firstRes.MasterUserID {
				t.Fatalf("replay retornou IDs diferentes: first=%+v replay=%+v", firstRes, replayRes)
			}

			var tenantsCnt, unitsCnt, usersCnt int
			if err := provisionerPool.QueryRow(ctx, `SELECT count(*) FROM tenants WHERE id = $1`, firstRes.TenantID).Scan(&tenantsCnt); err != nil {
				t.Fatalf("falha ao contar tenants: %v", err)
			}
			if err := provisionerPool.QueryRow(ctx, `SELECT count(*) FROM units WHERE tenant_id = $1`, firstRes.TenantID).Scan(&unitsCnt); err != nil {
				t.Fatalf("falha ao contar units: %v", err)
			}
			if err := provisionerPool.QueryRow(ctx, `SELECT count(*) FROM users WHERE tenant_id = $1`, firstRes.TenantID).Scan(&usersCnt); err != nil {
				t.Fatalf("falha ao contar users: %v", err)
			}
			if tenantsCnt != 1 || unitsCnt != 1 || usersCnt != 1 {
				t.Fatalf("replay duplicou registros: tenants=%d units=%d users=%d", tenantsCnt, unitsCnt, usersCnt)
			}
		})

		t.Run("divergente", func(t *testing.T) {
			divergentReq := baseReq
			divergentReq.PlanCode = "INDIVIDUAL"
			divergentReq.MasterUser.Email = "outro-email@clinica.local"

			conflictRec := doJSON(t, http.MethodPost, "/internal/v1/tenants/provision", "onb-idem-001", divergentReq)
			assertProblemDetail(t, conflictRec, http.StatusConflict, "IDEMPOTENCY_KEY_CONFLICT")
		})
	})

	t.Run("CA-13_provision_retry_recupera_falha_parcial_db_provisioned", func(t *testing.T) {
		partialReq := provisioning.ProvisionTenantRequest{
			OnboardingID:  "onb-partial-001",
			PlanCode:      "ESSENCIAL",
			CountryCode:   "BR",
			DefaultLocale: "pt-BR",
			CurrencyCode:  "BRL",
			Timezone:      "America/Sao_Paulo",
			SendInvite:    false,
			Reason:        "recuperacao falha parcial idp",
			Clinic: &provisioning.ClinicInput{
				LegalName: "Clínica Parcial Ltda",
				TradeName: "Parcial Odonto",
			},
			MasterUser: provisioning.MasterUserInput{
				FirebaseUID: "fb_uid_partial_001",
				FullName:    "Dr. Parcial",
				Email:       "parcial@clinica.local",
			},
		}

		// 1ª tentativa: simula falha do IdP ao gravar Custom Claims após commit do banco.
		fakeIDP.setFailClaims(errors.New("identity platform indisponível"))
		failRec := doJSON(t, http.MethodPost, "/internal/v1/tenants/provision", "onb-partial-001", partialReq)
		if failRec.Code < http.StatusInternalServerError {
			t.Fatalf("falha no IdP deveria retornar 5xx (sem retorno prematuro 2xx), obteve %d (body: %s)", failRec.Code, failRec.Body.String())
		}

		var midStatus string
		var partialTenantID uuid.UUID
		if err := provisionerPool.QueryRow(ctx, `
			SELECT status, tenant_id FROM provisioning_requests WHERE idempotency_key = 'onb-partial-001'
		`).Scan(&midStatus, &partialTenantID); err != nil {
			t.Fatalf("provisioning_requests ausente após commit parcial: %v", err)
		}
		if midStatus != "DB_PROVISIONED" || partialTenantID == uuid.Nil {
			t.Fatalf("esperava DB_PROVISIONED com tenant_id válido, obteve status=%q tenant_id=%s", midStatus, partialTenantID)
		}

		// 2ª tentativa (retry): IdP saudável -> recupera para COMPLETED e retorna 200 OK sem duplicar registros.
		fakeIDP.setFailClaims(nil)
		retryRec := doJSON(t, http.MethodPost, "/internal/v1/tenants/provision", "onb-partial-001", partialReq)
		if retryRec.Code != http.StatusOK {
			t.Fatalf("retry de recuperação DB_PROVISIONED esperava 200 OK, obteve %d (body: %s)", retryRec.Code, retryRec.Body.String())
		}

		var retryRes provisioning.ProvisionTenantResult
		if err := json.Unmarshal(retryRec.Body.Bytes(), &retryRes); err != nil {
			t.Fatalf("falha ao decodificar resposta de retry: %v", err)
		}
		if retryRes.TenantID != partialTenantID {
			t.Fatalf("retry criou novo tenant_id=%s em vez de reutilizar %s", retryRes.TenantID, partialTenantID)
		}

		claims, ok := fakeIDP.getClaims("fb_uid_partial_001")
		if !ok || claims.TenantID != partialTenantID.String() || claims.UserID != retryRes.MasterUserID.String() {
			t.Fatalf("Custom Claims não reconciliados no retry: ok=%v claims=%+v", ok, claims)
		}

		var finalStatus string
		if err := provisionerPool.QueryRow(ctx, `SELECT status FROM provisioning_requests WHERE idempotency_key = 'onb-partial-001'`).Scan(&finalStatus); err != nil {
			t.Fatalf("falha ao consultar status final: %v", err)
		}
		if finalStatus != "COMPLETED" {
			t.Fatalf("status final=%q, esperava COMPLETED", finalStatus)
		}

		var tenantCnt, userCnt int
		if err := provisionerPool.QueryRow(ctx, `SELECT count(*) FROM tenants WHERE id = $1`, partialTenantID).Scan(&tenantCnt); err != nil {
			t.Fatalf("falha ao contar tenants: %v", err)
		}
		if err := provisionerPool.QueryRow(ctx, `SELECT count(*) FROM users WHERE tenant_id = $1`, partialTenantID).Scan(&userCnt); err != nil {
			t.Fatalf("falha ao contar users: %v", err)
		}
		if tenantCnt != 1 || userCnt != 1 {
			t.Fatalf("retry duplicou entidades: tenants=%d users=%d", tenantCnt, userCnt)
		}
	})

	t.Run("CA-14_worker_send_email_idempotente_e_conflito_409", func(t *testing.T) {
		captureMailer.reset()
		const secretLink = "https://auth.odontobit.local/set-password?oobCode=super-secret-link-999"

		emailReq := provisioning.SendEmailRequest{
			To:       "dra.ana@clinica.local",
			Subject:  "Ative seu acesso ao OdontoBit",
			Body:     "Clique no link seguro: " + secretLink,
			Locale:   "pt-BR",
			Template: "master_user_invite",
		}

		rec1 := doJSON(t, http.MethodPost, "/internal/v1/tasks/send-email", "mail-invite-001", emailReq)
		if rec1.Code != http.StatusOK {
			t.Fatalf("1ª chamada send-email esperava 200, obteve %d (body: %s)", rec1.Code, rec1.Body.String())
		}

		rec2 := doJSON(t, http.MethodPost, "/internal/v1/tasks/send-email", "mail-invite-001", emailReq)
		if rec2.Code != http.StatusOK {
			t.Fatalf("2ª chamada idêntica send-email esperava 200, obteve %d (body: %s)", rec2.Code, rec2.Body.String())
		}

		// Apenas 1 registro COMPLETED em internal_idempotency_keys e sem o link sensível em response_body_json.
		var (
			idemCount    int
			idemStatus   string
			respBodyText string
		)
		if err := provisionerPool.QueryRow(ctx, `
			SELECT count(*), MAX(status), COALESCE(MAX(response_body_json::text), '')
			FROM internal_idempotency_keys
			WHERE idempotency_key = 'mail-invite-001'
		`).Scan(&idemCount, &idemStatus, &respBodyText); err != nil {
			t.Fatalf("falha ao consultar internal_idempotency_keys: %v", err)
		}
		if idemCount != 1 || idemStatus != "COMPLETED" {
			t.Fatalf("internal_idempotency_keys inválido: count=%d status=%q (esperava 1/COMPLETED)", idemCount, idemStatus)
		}
		if strings.Contains(respBodyText, secretLink) || strings.Contains(respBodyText, "super-secret-link-999") {
			t.Fatalf("response_body_json vazou o link temporário de senha: %s", respBodyText)
		}

		// Mailer deve ter enviado exatamente 1 e-mail.
		sent := captureMailer.snapshot()
		if len(sent) != 1 || sent[0].To != "dra.ana@clinica.local" {
			t.Fatalf("Mailer deveria registrar exatamente 1 envio para dra.ana@clinica.local, obteve %+v", sent)
		}

		// 3ª chamada com mesma Idempotency-Key e destinatário divergente -> 409 IDEMPOTENCY_KEY_CONFLICT.
		divergentEmailReq := emailReq
		divergentEmailReq.To = "outro@clinica.local"
		rec3 := doJSON(t, http.MethodPost, "/internal/v1/tasks/send-email", "mail-invite-001", divergentEmailReq)
		assertProblemDetail(t, rec3, http.StatusConflict, "IDEMPOTENCY_KEY_CONFLICT")

		if len(captureMailer.snapshot()) != 1 {
			t.Fatalf("conflito 409 não deveria disparar envio adicional no Mailer (total=%d)", len(captureMailer.snapshot()))
		}
	})

	t.Run("CA-17_consulta_admin_tenants_sem_vazamento_clinico_e_auditoria", func(t *testing.T) {
		shaTerms := "cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
		provRec := doJSON(t, http.MethodPost, "/internal/v1/tenants/provision", "onb-admin-get-001", provisioning.ProvisionTenantRequest{
			OnboardingID:  "onb-admin-get-001",
			PlanCode:      "ESSENCIAL",
			CountryCode:   "BR",
			DefaultLocale: "pt-BR",
			CurrencyCode:  "BRL",
			Timezone:      "America/Sao_Paulo",
			SendInvite:    false,
			Reason:        "seed para consulta administrativa",
			Clinic: &provisioning.ClinicInput{
				LegalName: "Clínica Consulta Admin Ltda",
				TradeName: "Consulta Admin",
			},
			MasterUser: provisioning.MasterUserInput{
				FirebaseUID: "fb_uid_admin_get_001",
				FullName:    "Dra. Consulta",
				Email:       "consulta@clinica.local",
			},
			LegalAcceptance: &provisioning.LegalAcceptanceInput{
				Documents: []provisioning.LegalAcceptanceDocumentInput{
					{DocumentType: "TERMS_OF_USE", DocumentVersion: "2026-12", DocumentSHA256: shaTerms},
				},
				IPAddress: "203.0.113.20",
				UserAgent: "OdontoBit-Test/1.0",
			},
		})
		if provRec.Code != http.StatusCreated {
			t.Fatalf("falha ao provisionar tenant para CA-17: %d (body: %s)", provRec.Code, provRec.Body.String())
		}
		var provRes provisioning.ProvisionTenantResult
		if err := json.Unmarshal(provRec.Body.Bytes(), &provRes); err != nil {
			t.Fatalf("falha ao decodificar provRes: %v", err)
		}

		var auditBefore int
		if err := provisionerPool.QueryRow(ctx, `
			SELECT count(*) FROM platform_admin_audit_logs WHERE operator_email = 'ops@odontobit.com'
		`).Scan(&auditBefore); err != nil {
			t.Fatalf("falha ao contar platform_admin_audit_logs antes das consultas: %v", err)
		}

		// 1. GET /internal/v1/tenants (listagem paginada)
		listRec := doJSON(t, http.MethodGet, "/internal/v1/tenants?limit=50&page=1", "", nil)
		if listRec.Code != http.StatusOK {
			t.Fatalf("GET /internal/v1/tenants esperava 200, obteve %d (body: %s)", listRec.Code, listRec.Body.String())
		}
		var listRes provisioning.ListTenantsResult
		if err := json.Unmarshal(listRec.Body.Bytes(), &listRes); err != nil {
			t.Fatalf("falha ao decodificar listagem de tenants: %v", err)
		}

		var found *provisioning.TenantAdminSummary
		for i := range listRes.Items {
			if listRes.Items[i].TenantID == provRes.TenantID {
				found = &listRes.Items[i]
				break
			}
		}
		if found == nil {
			t.Fatalf("tenant %s não apareceu em GET /internal/v1/tenants (total=%d)", provRes.TenantID, len(listRes.Items))
		}

		verifySummary := func(label string, s provisioning.TenantAdminSummary, rawBody string) {
			t.Helper()
			if s.PlanCode != "ESSENCIAL" || s.StorageUsedBytes != 0 || s.Status != "ACTIVE" {
				t.Fatalf("%s metadados inválidos: plan=%q storage=%d status=%q", label, s.PlanCode, s.StorageUsedBytes, s.Status)
			}
			if s.CountryCode != "BR" || s.DefaultLocale != "pt-BR" || s.CurrencyCode != "BRL" {
				t.Fatalf("%s localização inválida: country=%q locale=%q currency=%q", label, s.CountryCode, s.DefaultLocale, s.CurrencyCode)
			}
			if s.UnitsCount != 1 || s.UsersCount != 1 {
				t.Fatalf("%s contagens agregadas inválidas: units=%d users=%d (esperava 1/1)", label, s.UnitsCount, s.UsersCount)
			}
			if len(s.EnabledModules) < 3 {
				t.Fatalf("%s enabled_modules incompleto: %v", label, s.EnabledModules)
			}
			if len(s.LegalAcceptances) != 1 || s.LegalAcceptances[0].DocumentType != "TERMS_OF_USE" {
				t.Fatalf("%s legal_acceptances inválido: %+v", label, s.LegalAcceptances)
			}
			lowerRaw := strings.ToLower(rawBody)
			for _, forbiddenKey := range []string{"\"patients\"", "\"clinical_evolutions\"", "\"anamneses\"", "\"financial_entries\"", "\"odontogram\""} {
				if strings.Contains(lowerRaw, forbiddenKey) {
					t.Fatalf("%s vazou dados clínicos/financeiros (%s): %s", label, forbiddenKey, rawBody)
				}
			}
		}
		verifySummary("listagem", *found, listRec.Body.String())

		// 2. GET /internal/v1/tenants/{tenantId}
		getRec := doJSON(t, http.MethodGet, "/internal/v1/tenants/"+provRes.TenantID.String(), "", nil)
		if getRec.Code != http.StatusOK {
			t.Fatalf("GET /internal/v1/tenants/{tenantId} esperava 200, obteve %d (body: %s)", getRec.Code, getRec.Body.String())
		}
		var detailRes provisioning.TenantAdminSummary
		if err := json.Unmarshal(getRec.Body.Bytes(), &detailRes); err != nil {
			t.Fatalf("falha ao decodificar detalhe do tenant: %v", err)
		}
		verifySummary("detalhe", detailRes, getRec.Body.String())

		// Verifica trilha append-only em platform_admin_audit_logs para ambas as consultas.
		var auditAfter int
		if err := provisionerPool.QueryRow(ctx, `
			SELECT count(*) FROM platform_admin_audit_logs WHERE operator_email = 'ops@odontobit.com'
		`).Scan(&auditAfter); err != nil {
			t.Fatalf("falha ao contar platform_admin_audit_logs após consultas: %v", err)
		}
		if auditAfter-auditBefore < 2 {
			t.Fatalf("esperava ao menos 2 registros de auditoria para listagem e detalhe com operator_email=ops@odontobit.com (delta=%d)", auditAfter-auditBefore)
		}

		// 3. GET /internal/v1/tenants/{tenantId_inexistente} -> 404 NOT_FOUND
		missingID := uuid.Must(uuid.NewV7())
		notFoundRec := doJSON(t, http.MethodGet, "/internal/v1/tenants/"+missingID.String(), "", nil)
		assertProblemDetail(t, notFoundRec, http.StatusNotFound, "NOT_FOUND")
	})

	t.Run("Onda0_hardening_planos_billing_colisao_email_e_fallback_operacional", func(t *testing.T) {
		// 1. plan_code fora do catálogo canônico -> 422 VALIDATION_ERROR
		invalidPlanRec := doJSON(t, http.MethodPost, "/internal/v1/tenants/provision", "onb-invalid-plan-001", provisioning.ProvisionTenantRequest{
			PlanCode:      "PLANO_INEXISTENTE",
			CountryCode:   "BR",
			DefaultLocale: "pt-BR",
			CurrencyCode:  "BRL",
			Timezone:      "America/Sao_Paulo",
			Reason:        "teste plano invalido",
			MasterUser: provisioning.MasterUserInput{
				FullName: "Dr. Plano Inválido",
				Email:    "plano.invalido@clinica.local",
			},
		})
		assertProblemDetail(t, invalidPlanRec, http.StatusUnprocessableEntity, "VALIDATION_ERROR")

		// 2. Provisionamento com billing_provider/billing_subscription_id e send_invite=false -> persiste billing_* e password_changed_at != nil
		provRec := doJSON(t, http.MethodPost, "/internal/v1/tenants/provision", "onb-onda0-billing-001", provisioning.ProvisionTenantRequest{
			PlanCode:              "CLINICA",
			CountryCode:           "BR",
			DefaultLocale:         "pt-BR",
			CurrencyCode:          "BRL",
			Timezone:              "America/Sao_Paulo",
			BillingProvider:       "ASAAS",
			BillingSubscriptionID: "sub_asaas_998877",
			SendInvite:            false,
			Reason:                "onboarding clinica onda 0",
			Clinic: &provisioning.ClinicInput{
				LegalName: "Clínica Onda Zero Ltda",
				TradeName: "Onda Zero",
			},
			MasterUser: provisioning.MasterUserInput{
				FirebaseUID: "fb_uid_onda0_001",
				FullName:    "Dra. Onda Zero",
				Email:       "ondazero@clinica.local",
			},
		})
		if provRec.Code != http.StatusCreated {
			t.Fatalf("esperava 201 para CLINICA com billing, obteve %d (body: %s)", provRec.Code, provRec.Body.String())
		}
		var provRes provisioning.ProvisionTenantResult
		if err := json.Unmarshal(provRec.Body.Bytes(), &provRes); err != nil {
			t.Fatalf("falha ao decodificar provRes: %v", err)
		}

		// Verifica password_changed_at preenchido quando send_invite == false.
		var pwdChangedAt *time.Time
		if err := provisionerPool.QueryRow(ctx, `SELECT password_changed_at FROM users WHERE id = $1`, provRes.MasterUserID).Scan(&pwdChangedAt); err != nil {
			t.Fatalf("falha ao consultar password_changed_at: %v", err)
		}
		if pwdChangedAt == nil {
			t.Fatalf("password_changed_at deveria estar preenchido quando send_invite=false")
		}

		// Verifica billing_provider e billing_subscription_id retornados no GET /internal/v1/tenants/{id}.
		getRec := doJSON(t, http.MethodGet, "/internal/v1/tenants/"+provRes.TenantID.String(), "", nil)
		if getRec.Code != http.StatusOK {
			t.Fatalf("GET tenant esperava 200, obteve %d", getRec.Code)
		}
		var detail provisioning.TenantAdminSummary
		if err := json.Unmarshal(getRec.Body.Bytes(), &detail); err != nil {
			t.Fatalf("falha ao decodificar detail: %v", err)
		}
		if detail.BillingProvider != "ASAAS" || detail.BillingSubscriptionID != "sub_asaas_998877" {
			t.Fatalf("billing não persistido corretamente: provider=%q sub=%q", detail.BillingProvider, detail.BillingSubscriptionID)
		}

		// 3. Tentativa de provisionar outro tenant com o mesmo e-mail -> 409 EMAIL_ALREADY_IN_USE_OTHER_TENANT
		collisionRec := doJSON(t, http.MethodPost, "/internal/v1/tenants/provision", "onb-onda0-collision-001", provisioning.ProvisionTenantRequest{
			PlanCode:      "INDIVIDUAL",
			CountryCode:   "BR",
			DefaultLocale: "pt-BR",
			CurrencyCode:  "BRL",
			Timezone:      "America/Sao_Paulo",
			SendInvite:    true,
			Reason:        "teste colisao cross-tenant",
			MasterUser: provisioning.MasterUserInput{
				FullName: "Outro Tenant Mesmo Email",
				Email:    "ONDAZERO@clinica.local",
			},
		})
		assertProblemDetail(t, collisionRec, http.StatusConflict, "EMAIL_ALREADY_IN_USE_OTHER_TENANT")

		// 4. Fallback operacional: PATCH /internal/v1/tenants/{id}/status (ACTIVE -> READ_ONLY) + auditoria
		statusRec := doJSON(t, http.MethodPatch, "/internal/v1/tenants/"+provRes.TenantID.String()+"/status", "", provisioning.UpdateTenantStatusRequest{
			Status: "READ_ONLY",
			Reason: "fallback inadimplencia manual",
		})
		if statusRec.Code != http.StatusOK {
			t.Fatalf("PATCH status esperava 200, obteve %d (body: %s)", statusRec.Code, statusRec.Body.String())
		}
		var updatedSummary provisioning.TenantAdminSummary
		if err := json.Unmarshal(statusRec.Body.Bytes(), &updatedSummary); err != nil {
			t.Fatalf("falha ao decodificar updatedSummary: %v", err)
		}
		if updatedSummary.Status != "READ_ONLY" {
			t.Fatalf("status após PATCH=%q, esperava READ_ONLY", updatedSummary.Status)
		}

		// 5. GET /internal/v1/provisioning-requests e POST /internal/v1/provisioning-requests/{key}/reconcile
		listReqRec := doJSON(t, http.MethodGet, "/internal/v1/provisioning-requests?status=COMPLETED&limit=20&page=1", "", nil)
		if listReqRec.Code != http.StatusOK {
			t.Fatalf("GET provisioning-requests esperava 200, obteve %d (body: %s)", listReqRec.Code, listReqRec.Body.String())
		}
		reconcileRec := doJSON(t, http.MethodPost, "/internal/v1/provisioning-requests/onb-onda0-billing-001/reconcile", "", provisioning.ReconcileProvisioningRequestBody{
			Reason: "verificacao manual de idempotencia",
		})
		if reconcileRec.Code != http.StatusOK {
			t.Fatalf("POST reconcile esperava 200, obteve %d (body: %s)", reconcileRec.Code, reconcileRec.Body.String())
		}
	})
}
