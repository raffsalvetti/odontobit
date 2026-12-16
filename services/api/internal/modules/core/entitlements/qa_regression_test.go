package entitlements_test

import (
	"context"
	"encoding/json"
	"errors"
	"net/http"
	"net/http/httptest"
	"slices"
	"testing"

	"github.com/google/uuid"

	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/entitlements"
	"github.com/raffsalvetti/odontobit/services/api/internal/modules/loc/br"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
)

func TestQARegressionGraphContradictoryBatch(t *testing.T) {
	reg := localization.NewRegistry()
	reg.Register(br.NewPack())
	catalog := entitlements.NewCatalog(reg)

	current := map[string]bool{
		entitlements.ModuleCore: true,
		entitlements.ModulePac:  true,
		entitlements.ModuleAge:  true,
		entitlements.ModuleFin:  true,
	}

	_, err := catalog.ResolveChanges(current, map[string]bool{
		entitlements.ModuleFin:  false,
		entitlements.ModuleFisc: true,
	}, entitlements.ResolveOptions{
		CascadeDisable: true,
	})
	if !errors.Is(err, entitlements.ErrModuleDependencyConflict) {
		t.Fatalf("esperava ErrModuleDependencyConflict em lote contraditório, obteve: %v", err)
	}
	var depErr *entitlements.DependencyConflictError
	if !errors.As(err, &depErr) {
		t.Fatalf("esperava *DependencyConflictError, obteve %T: %v", err, err)
	}
	if depErr.ModuleCode != entitlements.ModuleFisc || !slices.Contains(depErr.MissingDependencies, entitlements.ModuleFin) {
		t.Fatalf("detalhe de conflito inesperado: %+v", depErr)
	}
}

func TestQARegressionEntitlementsPersistenceAndAudit(t *testing.T) {
	h := newEntTestHarness(t)
	srv := h.buildServer(false)

	t.Run("Achado1_rejeita_lote_contraditorio_e_persiste_cascata_fielmente", func(t *testing.T) {
		ten := h.seedTenant(entSeedTenantOpts{
			Modules: map[string]entModuleSeed{
				entitlements.ModuleCore: {Contracted: true, Operational: true},
				entitlements.ModulePac:  {Contracted: true, Operational: true},
				entitlements.ModuleAge:  {Contracted: true, Operational: true},
				entitlements.ModuleFin:  {Contracted: true, Operational: true},
				entitlements.ModuleFisc: {Contracted: true, Operational: true},
			},
		})

		path := "/internal/v1/tenants/" + ten.TenantID.String() + "/entitlements"
		contradictoryBody := `{
			"modules": [
				{"code": "MOD-FIN", "contracted_enabled": false},
				{"code": "MOD-FISC", "contracted_enabled": true}
			],
			"cascade_disable": true,
			"reason": "teste lote contraditorio"
		}`
		rec := doEntRequest(srv, http.MethodPut, path, entTestValidToken, "", contradictoryBody, map[string]string{
			"Idempotency-Key": "qa-reg-contradictory-01",
		})
		prob := assertEntProblem(t, rec, http.StatusConflict, "MODULE_DEPENDENCY_CONFLICT")
		if !slices.Contains(prob.MissingDependencies, entitlements.ModuleFin) {
			t.Fatalf("esperava missing_dependencies contendo MOD-FIN, obteve %v", prob.MissingDependencies)
		}

		// Garante que ambos permanecem ativos no PostgreSQL após rejeição.
		var finOn, fiscOn bool
		if err := h.provisionerPool.QueryRow(context.Background(), `
			SELECT
				bool_or(module_code = 'MOD-FIN' AND contracted_enabled),
				bool_or(module_code = 'MOD-FISC' AND contracted_enabled)
			FROM tenant_entitlements WHERE tenant_id = $1
		`, ten.TenantID).Scan(&finOn, &fiscOn); err != nil {
			t.Fatalf("falha ao consultar tenant_entitlements: %v", err)
		}
		if !finOn || !fiscOn {
			t.Fatalf("esperava MOD-FIN e MOD-FISC inalterados (true/true), obteve fin=%v fisc=%v", finOn, fiscOn)
		}

		// Desativação em cascata legítima desativa MOD-FIN e MOD-FISC no banco e audita ambos em before_state_json.
		cascadeBody := `{
			"modules": [
				{"code": "MOD-FIN", "contracted_enabled": false}
			],
			"cascade_disable": true,
			"reason": "desativar financeiro em cascata"
		}`
		recCascade := doEntRequest(srv, http.MethodPut, path, entTestValidToken, "", cascadeBody, map[string]string{
			"Idempotency-Key": "qa-reg-cascade-01",
		})
		if recCascade.Code != http.StatusOK {
			t.Fatalf("esperava HTTP 200 na cascata válida, obteve %d (body: %s)", recCascade.Code, recCascade.Body.String())
		}
		if err := h.provisionerPool.QueryRow(context.Background(), `
			SELECT
				bool_or(module_code = 'MOD-FIN' AND contracted_enabled),
				bool_or(module_code = 'MOD-FISC' AND contracted_enabled)
			FROM tenant_entitlements WHERE tenant_id = $1
		`, ten.TenantID).Scan(&finOn, &fiscOn); err != nil {
			t.Fatalf("falha ao reconsultar tenant_entitlements: %v", err)
		}
		if finOn || fiscOn {
			t.Fatalf("esperava MOD-FIN=false e MOD-FISC=false após cascata, obteve fin=%v fisc=%v", finOn, fiscOn)
		}

		// Achado 3: before_state_json deve conter tanto MOD-FIN quanto MOD-FISC (alterado em cascata).
		var beforeRaw []byte
		if err := h.provisionerPool.QueryRow(context.Background(), `
			SELECT before_state_json
			FROM audit_logs
			WHERE tenant_id = $1 AND action_type = 'MODULE_TOGGLE'
			ORDER BY timestamp_utc DESC, id DESC
			LIMIT 1
		`, ten.TenantID).Scan(&beforeRaw); err != nil {
			t.Fatalf("falha ao consultar audit_logs MODULE_TOGGLE: %v", err)
		}
		var beforeState struct {
			Modules map[string]bool `json:"modules"`
		}
		if err := json.Unmarshal(beforeRaw, &beforeState); err != nil {
			t.Fatalf("before_state_json inválido: %v (raw=%s)", err, string(beforeRaw))
		}
		if val, ok := beforeState.Modules[entitlements.ModuleFin]; !ok || !val {
			t.Fatalf("before_state_json deveria registrar MOD-FIN=true, obteve %+v", beforeState.Modules)
		}
		if val, ok := beforeState.Modules[entitlements.ModuleFisc]; !ok || !val {
			t.Fatalf("before_state_json deveria registrar MOD-FISC=true (cascata), obteve %+v", beforeState.Modules)
		}
	})

	t.Run("Achado2_merge_seletivo_preserva_cotas_e_aceita_null_explicito", func(t *testing.T) {
		ten := h.seedTenant(entSeedTenantOpts{
			PlanCode:       "ESSENCIAL",
			PlanLimitsJSON: `{"max_active_dentists":3,"max_active_users":10,"max_units":2,"max_storage_bytes":53687091200,"allow_quota_expansion":true}`,
		})

		path := "/internal/v1/tenants/" + ten.TenantID.String() + "/entitlements"

		// 1. Atualiza apenas max_active_dentists=5 via plan_limits_fields preservando demais cotas.
		partialBody := `{
			"plan_limits": {"max_active_dentists": 5},
			"plan_limits_fields": ["max_active_dentists"],
			"reason": "ajuste parcial de profissionais"
		}`
		rec1 := doEntRequest(srv, http.MethodPut, path, entTestValidToken, "", partialBody, map[string]string{
			"Idempotency-Key": "qa-reg-partial-01",
		})
		if rec1.Code != http.StatusOK {
			t.Fatalf("esperava HTTP 200 em ajuste parcial, obteve %d (body: %s)", rec1.Code, rec1.Body.String())
		}

		var gotLimitsRaw []byte
		if err := h.provisionerPool.QueryRow(context.Background(), `SELECT plan_limits_json FROM tenants WHERE id = $1`, ten.TenantID).Scan(&gotLimitsRaw); err != nil {
			t.Fatalf("falha ao consultar tenants.plan_limits_json: %v", err)
		}
		var gotLimits entitlements.PlanLimits
		if err := json.Unmarshal(gotLimitsRaw, &gotLimits); err != nil {
			t.Fatalf("JSON inválido em plan_limits_json: %v", err)
		}
		if gotLimits.MaxActiveDentists == nil || *gotLimits.MaxActiveDentists != 5 {
			t.Fatalf("max_active_dentists deveria ser 5, obteve %v", gotLimits.MaxActiveDentists)
		}
		if gotLimits.MaxActiveUsers == nil || *gotLimits.MaxActiveUsers != 10 {
			t.Fatalf("max_active_users deveria ter sido preservado em 10, obteve %v", gotLimits.MaxActiveUsers)
		}
		if gotLimits.MaxUnits == nil || *gotLimits.MaxUnits != 2 {
			t.Fatalf("max_units deveria ter sido preservado em 2, obteve %v", gotLimits.MaxUnits)
		}
		if gotLimits.MaxStorageBytes == nil || *gotLimits.MaxStorageBytes != 53687091200 {
			t.Fatalf("max_storage_bytes deveria ter sido preservado em 53687091200, obteve %v", gotLimits.MaxStorageBytes)
		}
		if gotLimits.AllowQuotaExpansion == nil || !*gotLimits.AllowQuotaExpansion {
			t.Fatalf("allow_quota_expansion deveria ter sido preservado em true, obteve %v", gotLimits.AllowQuotaExpansion)
		}

		// 2. Torna apenas max_active_users ilimitado (null explícito) mantendo max_active_dentists=5.
		nullBody := `{
			"plan_limits": {"max_active_users": null},
			"plan_limits_fields": ["max_active_users"],
			"reason": "liberar usuarios ilimitados"
		}`
		rec2 := doEntRequest(srv, http.MethodPut, path, entTestValidToken, "", nullBody, map[string]string{
			"Idempotency-Key": "qa-reg-partial-02",
		})
		if rec2.Code != http.StatusOK {
			t.Fatalf("esperava HTTP 200 ao zerar cota específica para null, obteve %d (body: %s)", rec2.Code, rec2.Body.String())
		}
		if err := h.provisionerPool.QueryRow(context.Background(), `SELECT plan_limits_json FROM tenants WHERE id = $1`, ten.TenantID).Scan(&gotLimitsRaw); err != nil {
			t.Fatalf("falha ao reconsultar tenants.plan_limits_json: %v", err)
		}
		gotLimits = entitlements.PlanLimits{}
		if err := json.Unmarshal(gotLimitsRaw, &gotLimits); err != nil {
			t.Fatalf("JSON inválido em plan_limits_json: %v", err)
		}
		if gotLimits.MaxActiveUsers != nil {
			t.Fatalf("max_active_users deveria ser nil (ilimitado), obteve %v", *gotLimits.MaxActiveUsers)
		}
		if gotLimits.MaxActiveDentists == nil || *gotLimits.MaxActiveDentists != 5 {
			t.Fatalf("max_active_dentists deveria permanecer 5, obteve %v", gotLimits.MaxActiveDentists)
		}

		// 3. Chave desconhecida em plan_limits_fields -> 422 VALIDATION_ERROR.
		badFieldBody := `{
			"plan_limits": {"max_active_dentists": 5},
			"plan_limits_fields": ["campo_invalido"],
			"reason": "teste campo invalido"
		}`
		rec3 := doEntRequest(srv, http.MethodPut, path, entTestValidToken, "", badFieldBody, map[string]string{
			"Idempotency-Key": "qa-reg-partial-03",
		})
		assertEntProblem(t, rec3, http.StatusUnprocessableEntity, "VALIDATION_ERROR")
	})

	t.Run("Achado3_before_state_json_inclui_modulos_auto_habilitados_em_cadeia", func(t *testing.T) {
		ten := h.seedTenant(entSeedTenantOpts{
			Modules: map[string]entModuleSeed{
				entitlements.ModuleCore: {Contracted: true, Operational: true},
				entitlements.ModulePac:  {Contracted: true, Operational: true},
				entitlements.ModuleAge:  {Contracted: true, Operational: true},
				entitlements.ModuleFin:  {Contracted: false, Operational: true},
			},
		})

		path := "/internal/v1/tenants/" + ten.TenantID.String() + "/entitlements"
		autoEnableBody := `{
			"modules": [
				{"code": "MOD-FISC", "contracted_enabled": true}
			],
			"auto_enable_dependencies": true,
			"reason": "ativar fiscal com dependencia automatica"
		}`
		rec := doEntRequest(srv, http.MethodPut, path, entTestValidToken, "", autoEnableBody, map[string]string{
			"Idempotency-Key": "qa-reg-autoenable-01",
		})
		if rec.Code != http.StatusOK {
			t.Fatalf("esperava HTTP 200 com auto_enable_dependencies=true, obteve %d (body: %s)", rec.Code, rec.Body.String())
		}

		var beforeRaw []byte
		if err := h.provisionerPool.QueryRow(context.Background(), `
			SELECT before_state_json
			FROM audit_logs
			WHERE tenant_id = $1 AND action_type = 'MODULE_TOGGLE'
			ORDER BY timestamp_utc DESC, id DESC
			LIMIT 1
		`, ten.TenantID).Scan(&beforeRaw); err != nil {
			t.Fatalf("falha ao consultar audit_logs MODULE_TOGGLE: %v", err)
		}
		var beforeState struct {
			Modules map[string]bool `json:"modules"`
		}
		if err := json.Unmarshal(beforeRaw, &beforeState); err != nil {
			t.Fatalf("before_state_json inválido: %v", err)
		}
		if val, ok := beforeState.Modules[entitlements.ModuleFin]; !ok || val {
			t.Fatalf("before_state_json deveria registrar MOD-FIN=false (auto_enable_dependencies), obteve %+v", beforeState.Modules)
		}
		if val, ok := beforeState.Modules[entitlements.ModuleFisc]; !ok || val {
			t.Fatalf("before_state_json deveria registrar MOD-FISC=false, obteve %+v", beforeState.Modules)
		}
		_ = uuid.Nil
		_ = httptest.ResponseRecorder{}
	})
}
