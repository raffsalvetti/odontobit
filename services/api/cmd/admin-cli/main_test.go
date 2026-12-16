package main

import (
	"bytes"
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"sync/atomic"
	"testing"

	"github.com/google/uuid"

	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/entitlements"
	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/provisioning"
	platformhttp "github.com/raffsalvetti/odontobit/services/api/internal/platform/http"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/logging"
)

type spyProvisioningUseCase struct {
	lastOp      provisioning.OperatorContext
	lastIdemKey string
	lastReq     provisioning.ProvisionTenantRequest
	result      provisioning.ProvisionTenantResult
}

func (s *spyProvisioningUseCase) ProvisionTenant(_ context.Context, op provisioning.OperatorContext, idempotencyKey string, req provisioning.ProvisionTenantRequest) (provisioning.ProvisionTenantResult, error) {
	s.lastOp = op
	s.lastIdemKey = idempotencyKey
	s.lastReq = req
	return s.result, nil
}

func (s *spyProvisioningUseCase) ListTenants(_ context.Context, _ provisioning.OperatorContext, _, _ int) (provisioning.ListTenantsResult, error) {
	return provisioning.ListTenantsResult{}, nil
}

func (s *spyProvisioningUseCase) GetTenant(_ context.Context, _ provisioning.OperatorContext, _ uuid.UUID) (provisioning.TenantAdminSummary, error) {
	return provisioning.TenantAdminSummary{}, nil
}

func (s *spyProvisioningUseCase) SendEmail(_ context.Context, _ provisioning.OperatorContext, _ string, _ provisioning.SendEmailRequest) (provisioning.SendEmailResult, error) {
	return provisioning.SendEmailResult{}, nil
}

func (s *spyProvisioningUseCase) ListProvisioningRequests(_ context.Context, _ provisioning.OperatorContext, _ string, _, _ int) (provisioning.ListProvisioningRequestsResult, error) {
	return provisioning.ListProvisioningRequestsResult{}, nil
}

func (s *spyProvisioningUseCase) ReconcileProvisioningRequest(_ context.Context, _ provisioning.OperatorContext, _, _ string) (provisioning.ProvisionTenantResult, error) {
	return s.result, nil
}

func (s *spyProvisioningUseCase) UpdateTenantStatus(_ context.Context, _ provisioning.OperatorContext, tenantID uuid.UUID, req provisioning.UpdateTenantStatusRequest) (provisioning.TenantAdminSummary, error) {
	return provisioning.TenantAdminSummary{TenantID: tenantID, Status: req.Status}, nil
}

type spyAdminEntitlementsService struct {
	calls       atomic.Int32
	lastOp      entitlements.OperatorContext
	lastTenant  uuid.UUID
	lastIdemKey string
	lastReq     entitlements.UpdateTenantEntitlementsRequest
	result      entitlements.UpdateTenantEntitlementsResult
}

func (s *spyAdminEntitlementsService) UpdateTenantEntitlements(
	_ context.Context,
	op entitlements.OperatorContext,
	tenantID uuid.UUID,
	idempotencyKey string,
	req entitlements.UpdateTenantEntitlementsRequest,
) (entitlements.UpdateTenantEntitlementsResult, error) {
	s.calls.Add(1)
	s.lastOp = op
	s.lastTenant = tenantID
	s.lastIdemKey = idempotencyKey
	s.lastReq = req
	return s.result, nil
}

func TestAdminCLICommands(t *testing.T) {
	t.Run("CA-18_admin_cli_provision_local_dev_seed_sem_vazar_token", func(t *testing.T) {
		const secretToken = "segredo-local-123"
		wantTenantID := uuid.Must(uuid.NewV7())
		wantUnitID := uuid.Must(uuid.NewV7())
		wantMasterUserID := uuid.Must(uuid.NewV7())

		spy := &spyProvisioningUseCase{
			result: provisioning.ProvisionTenantResult{
				TenantID:       wantTenantID,
				UnitID:         wantUnitID,
				MasterUserID:   wantMasterUserID,
				EnabledModules: []string{"MOD-CORE", "MOD-PAC", "MOD-AGE", "MOD-LOC-BR"},
				Created:        true,
			},
		}

		var logBuf bytes.Buffer
		logger := logging.NewLogger(&logBuf, nil)
		srv := platformhttp.NewServer(platformhttp.ServerOptions{
			Logger: logger,
		})
		verifier := platformhttp.NewLocalStaticTokenVerifier(secretToken)
		provisioning.RegisterInternalRoutes(
			srv.API,
			platformhttp.InternalAuthMiddleware(srv.API, verifier, logger),
			spy,
		)

		ts := httptest.NewServer(srv.Router)
		defer ts.Close()

		env := map[string]string{
			"APP_ENV":              "local",
			"INTERNAL_AUTH_MODE":   "local-static-token",
			"LOCAL_INTERNAL_TOKEN": secretToken,
			"ADMIN_API_BASE_URL":   ts.URL,
		}
		lookupEnv := func(key string) (string, bool) {
			val, ok := env[key]
			return val, ok
		}

		var stdout, stderr bytes.Buffer
		exitCode := Run(context.Background(), []string{
			"tenants", "provision",
			"--country", "BR",
			"--locale", "pt-BR",
			"--currency", "BRL",
			"--timezone", "America/Sao_Paulo",
			"--plan", "ESSENCIAL",
			"--send-invite",
			"--email", "admin@clinica.local",
			"--reason", "dev-seed",
			"--idempotency-key", "dev-seed-local-01",
		}, RunOptions{
			LookupEnv:  lookupEnv,
			HTTPClient: ts.Client(),
			Stdout:     &stdout,
			Stderr:     &stderr,
		})

		if exitCode != 0 {
			t.Fatalf("esperava código de saída 0, obteve %d (stdout=%q stderr=%q)", exitCode, stdout.String(), stderr.String())
		}

		outStr := stdout.String()
		errStr := stderr.String()
		if strings.Contains(outStr, secretToken) || strings.Contains(errStr, secretToken) {
			t.Fatalf("token secreto %q vazou na saída da CLI (stdout=%q stderr=%q)", secretToken, outStr, errStr)
		}

		for _, expected := range []string{"tenant_id", "unit_id", "master_user_id", wantTenantID.String(), wantUnitID.String(), wantMasterUserID.String()} {
			if !strings.Contains(outStr, expected) {
				t.Fatalf("stdout deveria conter %q, obteve: %s", expected, outStr)
			}
		}

		var parsed map[string]any
		if err := json.Unmarshal(stdout.Bytes(), &parsed); err != nil {
			t.Fatalf("stdout da CLI deveria ser JSON válido contendo tenant_id/unit_id/master_user_id: %v (stdout=%q)", err, outStr)
		}

		if spy.lastIdemKey != "dev-seed-local-01" {
			t.Fatalf("Idempotency-Key enviada=%q, esperava dev-seed-local-01", spy.lastIdemKey)
		}
		if spy.lastReq.CountryCode != "BR" || spy.lastReq.DefaultLocale != "pt-BR" || spy.lastReq.CurrencyCode != "BRL" ||
			spy.lastReq.Timezone != "America/Sao_Paulo" || spy.lastReq.PlanCode != "ESSENCIAL" ||
			!spy.lastReq.SendInvite || spy.lastReq.MasterUser.Email != "admin@clinica.local" || spy.lastReq.Reason != "dev-seed" {
			t.Fatalf("payload enviado pela admin-cli divergente: %+v", spy.lastReq)
		}
		if spy.lastOp.Email != platformhttp.LocalDevOperatorEmail {
			t.Fatalf("operator_email em modo local=%q, esperava %q", spy.lastOp.Email, platformhttp.LocalDevOperatorEmail)
		}
	})

	t.Run("CA-19_admin_cli_recusa_provision_sem_reason_antes_da_rede", func(t *testing.T) {
		var requestsReceived atomic.Int32
		ts := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
			requestsReceived.Add(1)
			t.Errorf("servidor HTTP não deveria ter recebido requisição quando --reason está ausente")
			w.WriteHeader(http.StatusInternalServerError)
		}))
		defer ts.Close()

		env := map[string]string{
			"APP_ENV":              "local",
			"INTERNAL_AUTH_MODE":   "local-static-token",
			"LOCAL_INTERNAL_TOKEN": "segredo-local-123",
			"ADMIN_API_BASE_URL":   ts.URL,
		}
		lookupEnv := func(key string) (string, bool) {
			val, ok := env[key]
			return val, ok
		}

		var stdout, stderr bytes.Buffer
		exitCode := Run(context.Background(), []string{
			"tenants", "provision",
			"--country", "BR",
			"--locale", "pt-BR",
			"--currency", "BRL",
			"--email", "admin@clinica.local",
		}, RunOptions{
			LookupEnv:  lookupEnv,
			HTTPClient: ts.Client(),
			Stdout:     &stdout,
			Stderr:     &stderr,
		})

		if exitCode == 0 {
			t.Fatalf("esperava código de saída diferente de 0 sem --reason, obteve 0 (stdout=%q stderr=%q)", stdout.String(), stderr.String())
		}
		if !strings.Contains(stderr.String(), "--reason") {
			t.Fatalf("stderr deveria informar que --reason é obrigatório, obteve: %q", stderr.String())
		}
		if got := requestsReceived.Load(); got != 0 {
			t.Fatalf("nenhuma requisição HTTP deveria ser enviada sem --reason, mas recebeu %d", got)
		}
	})

	t.Run("Onda0_admin_cli_tenants_status_e_reconcile_exigem_reason_e_executam_fallback", func(t *testing.T) {
		const secretToken = "segredo-local-123"
		targetTenantID := uuid.Must(uuid.NewV7())
		spy := &spyProvisioningUseCase{
			result: provisioning.ProvisionTenantResult{
				TenantID:       targetTenantID,
				UnitID:         uuid.Must(uuid.NewV7()),
				MasterUserID:   uuid.Must(uuid.NewV7()),
				EnabledModules: []string{"MOD-CORE", "MOD-LOC-BR"},
				Created:        false,
			},
		}

		var logBuf bytes.Buffer
		logger := logging.NewLogger(&logBuf, nil)
		srv := platformhttp.NewServer(platformhttp.ServerOptions{Logger: logger})
		verifier := platformhttp.NewLocalStaticTokenVerifier(secretToken)
		provisioning.RegisterInternalRoutes(srv.API, platformhttp.InternalAuthMiddleware(srv.API, verifier, logger), spy)
		ts := httptest.NewServer(srv.Router)
		defer ts.Close()

		env := map[string]string{
			"APP_ENV":              "local",
			"INTERNAL_AUTH_MODE":   "local-static-token",
			"LOCAL_INTERNAL_TOKEN": secretToken,
			"ADMIN_API_BASE_URL":   ts.URL,
		}
		lookupEnv := func(key string) (string, bool) {
			val, ok := env[key]
			return val, ok
		}

		// 1. tenants status sem --reason falha localmente
		var stdout, stderr bytes.Buffer
		code := Run(context.Background(), []string{
			"tenants", "status",
			"--status", "READ_ONLY",
			targetTenantID.String(),
		}, RunOptions{LookupEnv: lookupEnv, HTTPClient: ts.Client(), Stdout: &stdout, Stderr: &stderr})
		if code == 0 || !strings.Contains(stderr.String(), "--reason") {
			t.Fatalf("tenants status sem --reason deveria falhar localmente: code=%d stderr=%q", code, stderr.String())
		}

		// 2. tenants status válido -> 200
		stdout.Reset()
		stderr.Reset()
		code = Run(context.Background(), []string{
			"tenants", "status",
			"--status", "READ_ONLY",
			"--reason", "inadimplencia-manual",
			targetTenantID.String(),
		}, RunOptions{LookupEnv: lookupEnv, HTTPClient: ts.Client(), Stdout: &stdout, Stderr: &stderr})
		if code != 0 || !strings.Contains(stdout.String(), "READ_ONLY") {
			t.Fatalf("tenants status válido falhou: code=%d stdout=%q stderr=%q", code, stdout.String(), stderr.String())
		}

		// 3. tenants reconcile válido -> 200
		stdout.Reset()
		stderr.Reset()
		code = Run(context.Background(), []string{
			"tenants", "reconcile",
			"--reason", "reconciliacao-manual",
			"onb-reconcile-01",
		}, RunOptions{LookupEnv: lookupEnv, HTTPClient: ts.Client(), Stdout: &stdout, Stderr: &stderr})
		if code != 0 || !strings.Contains(stdout.String(), targetTenantID.String()) {
			t.Fatalf("tenants reconcile válido falhou: code=%d stdout=%q stderr=%q", code, stdout.String(), stderr.String())
		}
	})

	t.Run("CA-23_admin_cli_tenants_entitlements_exige_reason_e_nao_vaza_token", func(t *testing.T) {
		const secretToken = "segredo-ent-123"
		targetTenantID := uuid.Must(uuid.NewV7())
		dentistsLimit := 3

		spy := &spyAdminEntitlementsService{
			result: entitlements.UpdateTenantEntitlementsResult{
				TenantID:     targetTenantID,
				PlanCode:     "ESSENCIAL",
				TenantStatus: "GRACE_PERIOD",
				PlanLimits: entitlements.PlanLimits{
					MaxActiveDentists: &dentistsLimit,
				},
				Modules: []entitlements.ModuleEntitlementView{
					{
						Code:               entitlements.ModuleFin,
						ContractedEnabled:  true,
						OperationalEnabled: true,
						EffectiveEnabled:   true,
						Dependencies:       []string{entitlements.ModuleCore},
					},
				},
			},
		}

		var logBuf bytes.Buffer
		logger := logging.NewLogger(&logBuf, nil)
		verifier := platformhttp.NewLocalStaticTokenVerifier(secretToken)
		srv := platformhttp.NewServer(platformhttp.ServerOptions{
			Logger:                   logger,
			InternalTokenVerifier:    verifier,
			AdminEntitlementsService: spy,
		})

		ts := httptest.NewServer(srv.Router)
		defer ts.Close()

		env := map[string]string{
			"APP_ENV":              "local",
			"INTERNAL_AUTH_MODE":   "local-static-token",
			"LOCAL_INTERNAL_TOKEN": secretToken,
			"ADMIN_API_BASE_URL":   ts.URL,
		}
		lookupEnv := func(key string) (string, bool) {
			val, ok := env[key]
			return val, ok
		}

		// 1. Sem --reason deve falhar localmente (exit != 0) informando --reason, sem chamar a API.
		var stdout, stderr bytes.Buffer
		codeNoReason := Run(context.Background(), []string{
			"tenants", "entitlements",
			"--plan", "ESSENCIAL",
			"--status", "GRACE_PERIOD",
			"--enable-modules", "MOD-FIN",
			targetTenantID.String(),
		}, RunOptions{
			LookupEnv:  lookupEnv,
			HTTPClient: ts.Client(),
			Stdout:     &stdout,
			Stderr:     &stderr,
		})
		if codeNoReason == 0 {
			t.Fatalf("esperava código de saída != 0 sem --reason, obteve 0 (stdout=%q stderr=%q)", stdout.String(), stderr.String())
		}
		if !strings.Contains(stderr.String(), "--reason") {
			t.Fatalf("stderr deveria indicar que --reason é obrigatório, obteve: %q", stderr.String())
		}
		if gotCalls := spy.calls.Load(); gotCalls != 0 {
			t.Fatalf("nenhuma chamada à API deveria ocorrer sem --reason, mas recebeu %d", gotCalls)
		}
		if strings.Contains(stdout.String(), secretToken) || strings.Contains(stderr.String(), secretToken) {
			t.Fatalf("token secreto vazou na saída de erro da CLI")
		}

		// 2. Com --reason válido e --idempotency-key deve concluir com código 0 sem vazar token.
		stdout.Reset()
		stderr.Reset()
		codeOK := Run(context.Background(), []string{
			"tenants", "entitlements",
			"--plan", "ESSENCIAL",
			"--status", "GRACE_PERIOD",
			"--enable-modules", "MOD-FIN",
			"--max-active-dentists", "3",
			"--reason", "Upgrade para Essencial com Financeiro",
			"--idempotency-key", "ent-cli-001",
			targetTenantID.String(),
		}, RunOptions{
			LookupEnv:  lookupEnv,
			HTTPClient: ts.Client(),
			Stdout:     &stdout,
			Stderr:     &stderr,
		})
		if codeOK != 0 {
			t.Fatalf("esperava código de saída 0 com --reason válido, obteve %d (stdout=%q stderr=%q)", codeOK, stdout.String(), stderr.String())
		}

		outStr := stdout.String()
		errStr := stderr.String()
		if strings.Contains(outStr, secretToken) || strings.Contains(errStr, secretToken) {
			t.Fatalf("token secreto %q vazou em stdout/stderr (stdout=%q stderr=%q)", secretToken, outStr, errStr)
		}

		var parsed map[string]any
		if err := json.Unmarshal(stdout.Bytes(), &parsed); err != nil {
			t.Fatalf("stdout da CLI deveria ser JSON válido: %v (stdout=%q)", err, outStr)
		}
		if spy.calls.Load() != 1 {
			t.Fatalf("esperava 1 chamada à API interna, obteve %d", spy.calls.Load())
		}
		if spy.lastTenant != targetTenantID {
			t.Fatalf("tenantId enviado=%s, esperava %s", spy.lastTenant, targetTenantID)
		}
		if spy.lastIdemKey != "ent-cli-001" {
			t.Fatalf("Idempotency-Key enviada=%q, esperava ent-cli-001", spy.lastIdemKey)
		}
		if spy.lastReq.Reason != "Upgrade para Essencial com Financeiro" {
			t.Fatalf("reason enviado=%q, esperava Upgrade para Essencial com Financeiro", spy.lastReq.Reason)
		}
		if spy.lastReq.PlanCode == nil || *spy.lastReq.PlanCode != "ESSENCIAL" {
			t.Fatalf("plan_code enviado=%v, esperava ESSENCIAL", spy.lastReq.PlanCode)
		}
		if spy.lastReq.Status == nil || *spy.lastReq.Status != "GRACE_PERIOD" {
			t.Fatalf("status enviado=%v, esperava GRACE_PERIOD", spy.lastReq.Status)
		}
		if spy.lastReq.PlanLimits == nil || spy.lastReq.PlanLimits.MaxActiveDentists == nil || *spy.lastReq.PlanLimits.MaxActiveDentists != 3 {
			t.Fatalf("plan_limits.max_active_dentists enviado=%+v, esperava 3", spy.lastReq.PlanLimits)
		}
		foundFin := false
		for _, m := range spy.lastReq.Modules {
			if m.Code == entitlements.ModuleFin && m.ContractedEnabled {
				foundFin = true
			}
		}
		if !foundFin {
			t.Fatalf("esperava MOD-FIN com contracted_enabled=true no payload, obteve %+v", spy.lastReq.Modules)
		}
	})
}
