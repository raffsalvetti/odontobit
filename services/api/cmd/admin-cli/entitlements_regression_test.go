package main

import (
	"bytes"
	"context"
	"net/http/httptest"
	"slices"
	"testing"

	"github.com/google/uuid"

	platformhttp "github.com/raffsalvetti/odontobit/services/api/internal/platform/http"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/logging"
)

func TestAdminCLIEntitlementsPartialLimitsRegression(t *testing.T) {
	const secretToken = "segredo-cli-reg-123"
	targetTenantID := uuid.Must(uuid.NewV7())

	spy := &spyAdminEntitlementsService{}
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

	var stdout, stderr bytes.Buffer
	code := Run(context.Background(), []string{
		"tenants", "entitlements",
		"--max-active-dentists", "4",
		"--max-active-users", "null",
		"--reason", "ajuste seletivo de cotas",
		"--idempotency-key", "cli-partial-01",
		targetTenantID.String(),
	}, RunOptions{
		LookupEnv:  lookupEnv,
		HTTPClient: ts.Client(),
		Stdout:     &stdout,
		Stderr:     &stderr,
	})
	if code != 0 {
		t.Fatalf("esperava código 0, obteve %d (stdout=%q stderr=%q)", code, stdout.String(), stderr.String())
	}

	if spy.lastReq.PlanLimits == nil {
		t.Fatalf("esperava PlanLimits preenchido")
	}
	if spy.lastReq.PlanLimits.MaxActiveDentists == nil || *spy.lastReq.PlanLimits.MaxActiveDentists != 4 {
		t.Fatalf("esperava max_active_dentists=4, obteve %v", spy.lastReq.PlanLimits.MaxActiveDentists)
	}
	if spy.lastReq.PlanLimits.MaxActiveUsers != nil {
		t.Fatalf("esperava max_active_users=nil, obteve %v", *spy.lastReq.PlanLimits.MaxActiveUsers)
	}
	wantFields := []string{"max_active_dentists", "max_active_users"}
	if !slices.Equal(spy.lastReq.PlanLimitsFields, wantFields) {
		t.Fatalf("plan_limits_fields=%v, esperava %v", spy.lastReq.PlanLimitsFields, wantFields)
	}
}
