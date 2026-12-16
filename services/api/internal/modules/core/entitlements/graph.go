package entitlements

import (
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
)

// Catalog encapsula o catálogo canônico dos 16 módulos universais mais pacotes MOD-LOC-<ISO>
// compostos dinamicamente a partir do localization.Registry (RF-MOD-002, ADR-0008).
type Catalog struct {
	registry *localization.Registry
}

// NewCatalog constrói o catálogo de módulos e grafo de dependências.
func NewCatalog(registry *localization.Registry) *Catalog {
	return &Catalog{registry: registry}
}

// Definition retorna a definição de um módulo conhecido no catálogo.
func (c *Catalog) Definition(_ string) (ModuleDefinition, bool) {
	return ModuleDefinition{}, false
}

// ListDefinitions retorna todas as definições de módulos conhecidas em ordem determinística.
func (c *Catalog) ListDefinitions() []ModuleDefinition {
	return nil
}

// IsBaseModule informa se o módulo faz parte da base obrigatória imutável (MOD-CORE, MOD-PAC, MOD-AGE).
func (c *Catalog) IsBaseModule(_ string) bool {
	return false
}

// IsEligibleForPlan avalia elegibilidade comercial de um módulo para o plano informado (RN-LOC-004).
func (c *Catalog) IsEligibleForPlan(_, _ string) (bool, []string, error) {
	return false, nil, ErrNotImplemented
}

// ResolveEnable valida e resolve a ativação de um módulo sobre o conjunto atual (CA-01, CA-02).
func (c *Catalog) ResolveEnable(_ map[string]bool, _ string, _ ResolveOptions) (ResolutionResult, error) {
	return ResolutionResult{}, ErrNotImplemented
}

// ResolveDisable valida e resolve a desativação de um módulo sobre o conjunto atual (CA-03, CA-04).
func (c *Catalog) ResolveDisable(_ map[string]bool, _ string, _ ResolveOptions) (ResolutionResult, error) {
	return ResolutionResult{}, ErrNotImplemented
}

// ValidateModuleSet valida a integridade completa de dependências de um conjunto de módulos (CA-24).
func (c *Catalog) ValidateModuleSet(_ map[string]bool) error {
	return ErrNotImplemented
}

// ResolveChanges aplica alterações em lote sobre o conjunto atual respeitando opts (RF-MOD-002).
func (c *Catalog) ResolveChanges(_, _ map[string]bool, _ ResolveOptions) (ResolutionResult, error) {
	return ResolutionResult{}, ErrNotImplemented
}
