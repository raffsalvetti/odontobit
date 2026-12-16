package entitlements_test

import (
	"errors"
	"slices"
	"testing"

	"github.com/raffsalvetti/odontobit/services/api/internal/modules/core/entitlements"
	"github.com/raffsalvetti/odontobit/services/api/internal/modules/loc/br"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
)

func baseEnabledModules() map[string]bool {
	return map[string]bool{
		entitlements.ModuleCore: true,
		entitlements.ModulePac:  true,
		entitlements.ModuleAge:  true,
	}
}

func newTestCatalogWithBR() *entitlements.Catalog {
	reg := localization.NewRegistry()
	reg.Register(br.NewPack())
	return entitlements.NewCatalog(reg)
}

func TestEntitlementsDependencyGraph(t *testing.T) {
	catalog := newTestCatalogWithBR()

	// =========================================================================
	// CA-01 — Ativação de módulo com dependência obrigatória desligada retorna MODULE_DEPENDENCY_CONFLICT
	// =========================================================================
	t.Run("CA-01_ativacao_sem_dependencia_obrigatoria_retorna_MODULE_DEPENDENCY_CONFLICT", func(t *testing.T) {
		cases := []struct {
			name       string
			target     string
			missingDep string
		}{
			{name: "MOD-CONV_exige_MOD-SERV", target: entitlements.ModuleConv, missingDep: entitlements.ModuleServ},
			{name: "MOD-FISC_exige_MOD-FIN", target: entitlements.ModuleFisc, missingDep: entitlements.ModuleFin},
			{name: "MOD-PROT_exige_MOD-CLIN", target: entitlements.ModuleProt, missingDep: entitlements.ModuleClin},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				_, err := catalog.ResolveEnable(baseEnabledModules(), tc.target, entitlements.ResolveOptions{
					AutoEnableDependencies: false,
				})
				if err == nil {
					t.Fatalf("esperava erro MODULE_DEPENDENCY_CONFLICT ao ativar %s sem %s, obteve nil", tc.target, tc.missingDep)
				}
				if !errors.Is(err, entitlements.ErrModuleDependencyConflict) {
					t.Fatalf("esperava errors.Is(err, ErrModuleDependencyConflict), obteve: %v", err)
				}
				var depErr *entitlements.DependencyConflictError
				if !errors.As(err, &depErr) {
					t.Fatalf("esperava *DependencyConflictError, obteve %T: %v", err, err)
				}
				if !slices.Contains(depErr.MissingDependencies, tc.missingDep) {
					t.Fatalf("missing_dependencies=%v deveria conter %q", depErr.MissingDependencies, tc.missingDep)
				}
			})
		}
	})

	// =========================================================================
	// CA-02 — Ativação com auto_enable_dependencies habilita módulo alvo e cadeia obrigatória em conjunto
	// =========================================================================
	t.Run("CA-02_ativacao_com_auto_enable_dependencies_habilita_cadeia_obrigatoria", func(t *testing.T) {
		cases := []struct {
			name         string
			target       string
			activatedDep string
		}{
			{name: "MOD-CONV_auto_ativa_MOD-SERV", target: entitlements.ModuleConv, activatedDep: entitlements.ModuleServ},
			{name: "MOD-FISC_auto_ativa_MOD-FIN", target: entitlements.ModuleFisc, activatedDep: entitlements.ModuleFin},
			{name: "MOD-PROT_auto_ativa_MOD-CLIN", target: entitlements.ModuleProt, activatedDep: entitlements.ModuleClin},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				res, err := catalog.ResolveEnable(baseEnabledModules(), tc.target, entitlements.ResolveOptions{
					AutoEnableDependencies: true,
				})
				if err != nil {
					t.Fatalf("esperava resolução aprovada com auto_enable_dependencies=true para %s, obteve erro: %v", tc.target, err)
				}
				if !slices.Contains(res.ResultingEnabled, tc.activatedDep) {
					t.Fatalf("ResultingEnabled=%v deveria incluir dependência ativada %q", res.ResultingEnabled, tc.activatedDep)
				}
				if !slices.Contains(res.ResultingEnabled, tc.target) {
					t.Fatalf("ResultingEnabled=%v deveria incluir módulo alvo %q", res.ResultingEnabled, tc.target)
				}
				if !slices.Contains(res.Enabled, tc.activatedDep) || !slices.Contains(res.Enabled, tc.target) {
					t.Fatalf("Enabled=%v deveria listar ambos %q e %q", res.Enabled, tc.activatedDep, tc.target)
				}
			})
		}
	})

	// =========================================================================
	// CA-03 — Desativação de módulo com dependentes ativos bloqueia ou executa cascata explícita
	// =========================================================================
	t.Run("CA-03_desativacao_com_dependentes_ativos_bloqueia_ou_executa_cascata", func(t *testing.T) {
		cases := []struct {
			name      string
			parent    string
			dependent string
			cascade   bool
			wantBlock bool
		}{
			{name: "MOD-FIN_com_MOD-FISC_sem_cascata_bloqueia", parent: entitlements.ModuleFin, dependent: entitlements.ModuleFisc, cascade: false, wantBlock: true},
			{name: "MOD-FIN_com_MOD-FISC_com_cascata_aprova", parent: entitlements.ModuleFin, dependent: entitlements.ModuleFisc, cascade: true, wantBlock: false},
			{name: "MOD-SERV_com_MOD-CONV_sem_cascata_bloqueia", parent: entitlements.ModuleServ, dependent: entitlements.ModuleConv, cascade: false, wantBlock: true},
			{name: "MOD-SERV_com_MOD-CONV_com_cascata_aprova", parent: entitlements.ModuleServ, dependent: entitlements.ModuleConv, cascade: true, wantBlock: false},
			{name: "MOD-CLIN_com_MOD-PROT_sem_cascata_bloqueia", parent: entitlements.ModuleClin, dependent: entitlements.ModuleProt, cascade: false, wantBlock: true},
			{name: "MOD-CLIN_com_MOD-PROT_com_cascata_aprova", parent: entitlements.ModuleClin, dependent: entitlements.ModuleProt, cascade: true, wantBlock: false},
		}

		for _, tc := range cases {
			t.Run(tc.name, func(t *testing.T) {
				current := baseEnabledModules()
				current[tc.parent] = true
				current[tc.dependent] = true

				res, err := catalog.ResolveDisable(current, tc.parent, entitlements.ResolveOptions{
					CascadeDisable: tc.cascade,
				})
				if tc.wantBlock {
					if err == nil {
						t.Fatalf("esperava bloqueio MODULE_DEPENDENCY_CONFLICT ao desativar %s com %s ativo", tc.parent, tc.dependent)
					}
					if !errors.Is(err, entitlements.ErrModuleDependencyConflict) {
						t.Fatalf("esperava ErrModuleDependencyConflict, obteve: %v", err)
					}
					var depErr *entitlements.DependencyConflictError
					if !errors.As(err, &depErr) {
						t.Fatalf("esperava *DependencyConflictError, obteve %T: %v", err, err)
					}
					if !slices.Contains(depErr.ActiveDependents, tc.dependent) {
						t.Fatalf("active_dependents=%v deveria conter %q", depErr.ActiveDependents, tc.dependent)
					}
					return
				}

				if err != nil {
					t.Fatalf("esperava desativação em cascata aprovada para %s+%s, obteve erro: %v", tc.parent, tc.dependent, err)
				}
				if !slices.Contains(res.Disabled, tc.parent) || !slices.Contains(res.Disabled, tc.dependent) {
					t.Fatalf("Disabled=%v deveria conter ambos %q e %q", res.Disabled, tc.parent, tc.dependent)
				}
				if slices.Contains(res.ResultingEnabled, tc.parent) || slices.Contains(res.ResultingEnabled, tc.dependent) {
					t.Fatalf("ResultingEnabled=%v não deveria conter %q nem %q após cascata", res.ResultingEnabled, tc.parent, tc.dependent)
				}
			})
		}
	})

	// =========================================================================
	// CA-04 — Módulos base obrigatórios são imutáveis e nunca podem ser desativados
	// =========================================================================
	t.Run("CA-04_modulos_base_obrigatorios_sao_imutaveis", func(t *testing.T) {
		for _, baseMod := range []string{entitlements.ModuleCore, entitlements.ModulePac, entitlements.ModuleAge} {
			t.Run("bloqueia_desativacao_"+baseMod, func(t *testing.T) {
				if !catalog.IsBaseModule(baseMod) {
					t.Fatalf("esperava IsBaseModule(%q) = true", baseMod)
				}
				def, ok := catalog.Definition(baseMod)
				if !ok || !def.IsBase {
					t.Fatalf("esperava definição de %q com IsBase=true, obteve ok=%v def=%+v", baseMod, ok, def)
				}

				current := baseEnabledModules()
				_, err := catalog.ResolveDisable(current, baseMod, entitlements.ResolveOptions{
					CascadeDisable: true,
				})
				if !errors.Is(err, entitlements.ErrModuleDependencyConflict) {
					t.Fatalf("esperava ErrModuleDependencyConflict ao tentar desativar módulo base %s mesmo com cascade_disable=true, obteve: %v", baseMod, err)
				}
				if !current[baseMod] {
					t.Fatalf("módulo base %s não deveria ter sido removido do mapa de ativos", baseMod)
				}
			})
		}
	})

	// =========================================================================
	// CA-05 — Pacote de localização MOD-LOC-BR é incluso automaticamente em todos os planos
	// =========================================================================
	t.Run("CA-05_mod_loc_br_incluso_automaticamente_em_todos_os_planos", func(t *testing.T) {
		const locBRModule = "MOD-LOC-BR"
		for _, plan := range []string{"INDIVIDUAL", "ESSENCIAL", "CLINICA", "CORPORATIVO"} {
			t.Run("plano_"+plan, func(t *testing.T) {
				eligible, deps, err := catalog.IsEligibleForPlan(locBRModule, plan)
				if err != nil {
					t.Fatalf("esperava aprovação sem erro de %s no plano %s, obteve: %v", locBRModule, plan, err)
				}
				if !eligible {
					t.Fatalf("esperava %s elegível sem bloqueio comercial no plano %s", locBRModule, plan)
				}
				if !slices.Contains(deps, entitlements.ModuleCore) {
					t.Fatalf("esperava dependência obrigatória %q para %s, obteve deps=%v", entitlements.ModuleCore, locBRModule, deps)
				}

				res, enableErr := catalog.ResolveEnable(baseEnabledModules(), locBRModule, entitlements.ResolveOptions{})
				if enableErr != nil {
					t.Fatalf("esperava ativação de %s aprovada sobre módulos base no plano %s, obteve: %v", locBRModule, plan, enableErr)
				}
				if !slices.Contains(res.ResultingEnabled, locBRModule) {
					t.Fatalf("ResultingEnabled=%v deveria conter %s", res.ResultingEnabled, locBRModule)
				}
			})
		}
	})
}
