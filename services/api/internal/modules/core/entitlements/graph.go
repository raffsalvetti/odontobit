package entitlements

import (
	"fmt"
	"slices"
	"strings"

	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
)

var universalModuleOrder = []string{
	ModuleCore,
	ModulePac,
	ModuleAge,
	ModuleClin,
	ModuleServ,
	ModuleConv,
	ModuleCRM,
	ModuleFin,
	ModuleFisc,
	ModuleEst,
	ModuleProt,
	ModulePer,
	ModuleAud,
	ModuleRel,
	ModuleMulti,
	ModuleIA,
}

var universalDefinitions = map[string]ModuleDefinition{
	ModuleCore: {
		Code:   ModuleCore,
		IsBase: true,
	},
	ModulePac: {
		Code:         ModulePac,
		IsBase:       true,
		Dependencies: []string{ModuleCore},
	},
	ModuleAge: {
		Code:         ModuleAge,
		IsBase:       true,
		Dependencies: []string{ModuleCore, ModulePac},
	},
	ModuleClin: {
		Code:         ModuleClin,
		Dependencies: []string{ModulePac},
	},
	ModuleServ: {
		Code:         ModuleServ,
		Dependencies: []string{ModuleCore},
	},
	ModuleConv: {
		Code:         ModuleConv,
		Dependencies: []string{ModuleServ},
	},
	ModuleCRM: {
		Code:         ModuleCRM,
		Dependencies: []string{ModulePac, ModuleAge},
	},
	ModuleFin: {
		Code:         ModuleFin,
		Dependencies: []string{ModuleCore},
	},
	ModuleFisc: {
		Code:         ModuleFisc,
		Dependencies: []string{ModuleFin},
	},
	ModuleEst: {
		Code:         ModuleEst,
		Dependencies: []string{ModuleCore},
	},
	ModuleProt: {
		Code:         ModuleProt,
		Dependencies: []string{ModuleClin},
	},
	ModulePer: {
		Code:         ModulePer,
		Dependencies: []string{ModulePac},
	},
	ModuleAud: {
		Code:         ModuleAud,
		Dependencies: []string{ModuleCore},
	},
	ModuleRel: {
		Code:         ModuleRel,
		Dependencies: []string{ModuleCore},
	},
	ModuleMulti: {
		Code:         ModuleMulti,
		Dependencies: []string{ModuleCore},
	},
	ModuleIA: {
		Code:         ModuleIA,
		Dependencies: []string{ModuleCore},
	},
}

// Catalog encapsula o catálogo canônico dos 16 módulos universais mais pacotes MOD-LOC-<ISO>
// compostos dinamicamente a partir do localization.Registry (RF-MOD-002, ADR-0008).
type Catalog struct {
	registry *localization.Registry
}

// NewCatalog constrói o catálogo de módulos e grafo de dependências.
func NewCatalog(registry *localization.Registry) *Catalog {
	return &Catalog{registry: registry}
}

func (c *Catalog) allDefinitionsMap() (map[string]ModuleDefinition, []string) {
	defs := make(map[string]ModuleDefinition, len(universalDefinitions)+4)
	order := make([]string, 0, len(universalDefinitions)+4)

	for _, code := range universalModuleOrder {
		d := universalDefinitions[code]
		defs[code] = ModuleDefinition{
			Code:           d.Code,
			IsBase:         d.IsBase,
			IsLocalization: d.IsLocalization,
			Dependencies:   slices.Clone(d.Dependencies),
		}
		order = append(order, code)
	}

	if c != nil && c.registry != nil {
		locCodes := make([]string, 0)
		for _, pack := range c.registry.List() {
			if pack == nil {
				continue
			}
			modCode := strings.ToUpper(strings.TrimSpace(pack.ModuleCode()))
			if modCode == "" {
				continue
			}
			if _, exists := defs[modCode]; exists {
				continue
			}
			defs[modCode] = ModuleDefinition{
				Code:           modCode,
				IsBase:         false,
				IsLocalization: true,
				Dependencies:   []string{ModuleCore},
			}
			locCodes = append(locCodes, modCode)
		}
		slices.Sort(locCodes)
		order = append(order, locCodes...)
	}

	return defs, order
}

// Definition retorna a definição de um módulo conhecido no catálogo.
func (c *Catalog) Definition(code string) (ModuleDefinition, bool) {
	norm := strings.ToUpper(strings.TrimSpace(code))
	if norm == "" {
		return ModuleDefinition{}, false
	}
	defs, _ := c.allDefinitionsMap()
	def, ok := defs[norm]
	if !ok {
		return ModuleDefinition{}, false
	}
	def.Dependencies = slices.Clone(def.Dependencies)
	return def, true
}

// ListDefinitions retorna todas as definições de módulos conhecidas em ordem determinística.
func (c *Catalog) ListDefinitions() []ModuleDefinition {
	defs, order := c.allDefinitionsMap()
	result := make([]ModuleDefinition, 0, len(order))
	for _, code := range order {
		d := defs[code]
		d.Dependencies = slices.Clone(d.Dependencies)
		result = append(result, d)
	}
	return result
}

// IsBaseModule informa se o módulo faz parte da base obrigatória imutável (MOD-CORE, MOD-PAC, MOD-AGE).
func (c *Catalog) IsBaseModule(code string) bool {
	def, ok := c.Definition(code)
	return ok && def.IsBase
}

// IsEligibleForPlan avalia elegibilidade comercial de um módulo para o plano informado (RN-LOC-004).
func (c *Catalog) IsEligibleForPlan(moduleCode, planCode string) (bool, []string, error) {
	def, ok := c.Definition(moduleCode)
	if !ok {
		return false, nil, &ValidationError{
			Field:   "module_code",
			Message: fmt.Sprintf("módulo desconhecido: %s", moduleCode),
		}
	}

	normPlan := strings.ToUpper(strings.TrimSpace(planCode))
	switch normPlan {
	case "INDIVIDUAL", "ESSENCIAL", "CLINICA", "CORPORATIVO":
	default:
		return false, nil, &ValidationError{
			Field:   "plan_code",
			Message: fmt.Sprintf("plano comercial inválido: %s", planCode),
		}
	}

	// Pacotes de localização MOD-LOC-<ISO> são inclusos automaticamente em todos os planos (RN-LOC-004).
	return true, slices.Clone(def.Dependencies), nil
}

// ResolveEnable valida e resolve a ativação de um módulo sobre o conjunto atual (CA-01, CA-02).
func (c *Catalog) ResolveEnable(current map[string]bool, target string, opts ResolveOptions) (ResolutionResult, error) {
	norm := strings.ToUpper(strings.TrimSpace(target))
	if _, ok := c.Definition(norm); !ok {
		return ResolutionResult{}, &ValidationError{
			Field:   "module_code",
			Message: fmt.Sprintf("módulo desconhecido: %s", target),
		}
	}
	return c.ResolveChanges(current, map[string]bool{norm: true}, opts)
}

// ResolveDisable valida e resolve a desativação de um módulo sobre o conjunto atual (CA-03, CA-04).
func (c *Catalog) ResolveDisable(current map[string]bool, target string, opts ResolveOptions) (ResolutionResult, error) {
	norm := strings.ToUpper(strings.TrimSpace(target))
	if _, ok := c.Definition(norm); !ok {
		return ResolutionResult{}, &ValidationError{
			Field:   "module_code",
			Message: fmt.Sprintf("módulo desconhecido: %s", target),
		}
	}
	return c.ResolveChanges(current, map[string]bool{norm: false}, opts)
}

// ValidateModuleSet valida a integridade completa de dependências de um conjunto de módulos (CA-24).
func (c *Catalog) ValidateModuleSet(modules map[string]bool) error {
	defs, order := c.allDefinitionsMap()
	enabled := make(map[string]bool, len(modules))

	for rawCode, active := range modules {
		norm := strings.ToUpper(strings.TrimSpace(rawCode))
		if norm == "" {
			continue
		}
		if _, ok := defs[norm]; !ok {
			return &ValidationError{
				Field:   "addon_modules",
				Message: fmt.Sprintf("módulo desconhecido: %s", rawCode),
			}
		}
		if active {
			enabled[norm] = true
		}
	}

	for _, code := range order {
		if !enabled[code] {
			continue
		}
		def := defs[code]
		var missing []string
		for _, dep := range def.Dependencies {
			if !enabled[dep] {
				missing = append(missing, dep)
			}
		}
		if len(missing) > 0 {
			return &DependencyConflictError{
				ModuleCode:          code,
				MissingDependencies: missing,
			}
		}
	}

	return nil
}

// ResolveChanges aplica alterações em lote sobre o conjunto atual respeitando opts (RF-MOD-002).
func (c *Catalog) ResolveChanges(current, desiredChanges map[string]bool, opts ResolveOptions) (ResolutionResult, error) {
	defs, order := c.allDefinitionsMap()

	normCurrent := make(map[string]bool, len(current))
	for rawCode, active := range current {
		if !active {
			continue
		}
		norm := strings.ToUpper(strings.TrimSpace(rawCode))
		if norm != "" {
			normCurrent[norm] = true
		}
	}

	toEnable := make([]string, 0, len(desiredChanges))
	toDisable := make([]string, 0, len(desiredChanges))
	desiredMap := make(map[string]bool, len(desiredChanges))

	for rawCode, enable := range desiredChanges {
		norm := strings.ToUpper(strings.TrimSpace(rawCode))
		def, ok := defs[norm]
		if !ok {
			return ResolutionResult{}, &ValidationError{
				Field:   "modules.code",
				Message: fmt.Sprintf("módulo desconhecido: %s", rawCode),
			}
		}
		if !enable && def.IsBase {
			return ResolutionResult{}, &DependencyConflictError{
				ModuleCode: norm,
				Message:    fmt.Sprintf("módulo base %s é obrigatório e não pode ser desativado", norm),
			}
		}
		desiredMap[norm] = enable
	}

	for _, code := range order {
		enable, exists := desiredMap[code]
		if !exists {
			continue
		}
		if enable {
			toEnable = append(toEnable, code)
		} else {
			toDisable = append(toDisable, code)
		}
	}

	next := make(map[string]bool, len(normCurrent)+len(toEnable))
	for code := range normCurrent {
		next[code] = true
	}

	for _, code := range toEnable {
		next[code] = true
		if opts.AutoEnableDependencies {
			enableTransitiveDependencies(defs, next, code)
		}
	}

	for _, code := range toDisable {
		delete(next, code)
		if opts.CascadeDisable {
			disableTransitiveDependents(defs, order, next, code)
		}
	}

	// Rejeita pedidos contraditórios no mesmo lote (ex.: ativar MOD-FISC e desativar MOD-FIN com cascade_disable=true).
	for _, enabledCode := range toEnable {
		if next[enabledCode] {
			continue
		}
		def := defs[enabledCode]
		var missing []string
		for _, dep := range def.Dependencies {
			if !next[dep] {
				missing = append(missing, dep)
			}
		}
		return ResolutionResult{}, &DependencyConflictError{
			ModuleCode:          enabledCode,
			MissingDependencies: missing,
			Message:             fmt.Sprintf("conflito no lote: módulo %s foi solicitado para ativação, mas foi desativado por dependência no mesmo pedido", enabledCode),
		}
	}

	// Verifica se algum módulo desativado ainda possui dependentes ativos em next.
	for _, disabledCode := range toDisable {
		if next[disabledCode] {
			continue
		}
		activeDependents := collectDirectActiveDependents(defs, order, next, disabledCode)
		if len(activeDependents) > 0 {
			return ResolutionResult{}, &DependencyConflictError{
				ModuleCode:       disabledCode,
				ActiveDependents: activeDependents,
			}
		}
	}

	// Verifica dependências obrigatórias para todos os módulos ativos em next (priorizando recém-ativados).
	checkOrder := make([]string, 0, len(order))
	checkOrder = append(checkOrder, toEnable...)
	for _, code := range order {
		if !slices.Contains(toEnable, code) {
			checkOrder = append(checkOrder, code)
		}
	}
	for _, code := range checkOrder {
		if !next[code] {
			continue
		}
		def, ok := defs[code]
		if !ok {
			continue
		}
		var missing []string
		for _, dep := range def.Dependencies {
			if !next[dep] {
				missing = append(missing, dep)
			}
		}
		if len(missing) > 0 {
			return ResolutionResult{}, &DependencyConflictError{
				ModuleCode:          code,
				MissingDependencies: missing,
			}
		}
	}

	resulting := make([]string, 0, len(next))
	enabled := make([]string, 0)
	disabled := make([]string, 0)

	for _, code := range order {
		wasActive := normCurrent[code]
		isActive := next[code]
		if isActive {
			resulting = append(resulting, code)
			if !wasActive {
				enabled = append(enabled, code)
			}
		} else if wasActive {
			disabled = append(disabled, code)
		}
	}

	return ResolutionResult{
		ResultingEnabled: resulting,
		Enabled:          enabled,
		Disabled:         disabled,
	}, nil
}

func enableTransitiveDependencies(defs map[string]ModuleDefinition, next map[string]bool, root string) {
	visited := map[string]bool{root: true}
	queue := []string{root}

	for len(queue) > 0 {
		cur := queue[0]
		queue = queue[1:]
		def, ok := defs[cur]
		if !ok {
			continue
		}
		for _, dep := range def.Dependencies {
			next[dep] = true
			if !visited[dep] {
				visited[dep] = true
				queue = append(queue, dep)
			}
		}
	}
}

func disableTransitiveDependents(defs map[string]ModuleDefinition, order []string, next map[string]bool, root string) {
	queue := []string{root}
	visited := map[string]bool{root: true}

	for len(queue) > 0 {
		cur := queue[0]
		queue = queue[1:]

		for _, candidate := range order {
			if !next[candidate] || visited[candidate] {
				continue
			}
			def, ok := defs[candidate]
			if !ok || def.IsBase {
				continue
			}
			if slices.Contains(def.Dependencies, cur) {
				delete(next, candidate)
				visited[candidate] = true
				queue = append(queue, candidate)
			}
		}
	}
}

func collectDirectActiveDependents(defs map[string]ModuleDefinition, order []string, next map[string]bool, target string) []string {
	var dependents []string
	for _, candidate := range order {
		if !next[candidate] {
			continue
		}
		def, ok := defs[candidate]
		if !ok {
			continue
		}
		if slices.Contains(def.Dependencies, target) {
			dependents = append(dependents, candidate)
		}
	}
	return dependents
}
