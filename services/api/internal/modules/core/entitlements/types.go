package entitlements

import (
	"context"
	"time"

	"github.com/google/uuid"
)

const (
	// Catálogo canônico dos 16 módulos universais (01-visao-geral-e-arquitetura-modular.md §4.1).
	// Pacotes regionais MOD-LOC-<ISO> são compostos dinamicamente via localization.Registry (ADR-0008).
	ModuleCore  = "MOD-CORE"
	ModulePac   = "MOD-PAC"
	ModuleAge   = "MOD-AGE"
	ModuleClin  = "MOD-CLIN"
	ModuleServ  = "MOD-SERV"
	ModuleConv  = "MOD-CONV"
	ModuleCRM   = "MOD-CRM"
	ModuleFin   = "MOD-FIN"
	ModuleFisc  = "MOD-FISC"
	ModuleEst   = "MOD-EST"
	ModuleProt  = "MOD-PROT"
	ModulePer   = "MOD-PER"
	ModuleAud   = "MOD-AUD"
	ModuleRel   = "MOD-REL"
	ModuleMulti = "MOD-MULTI"
	ModuleIA    = "MOD-IA"
)

// LimitKey identifica uma chave de limite quantitativo em tenants.plan_limits_json (RN-MOD-005).
type LimitKey string

const (
	LimitKeyMaxActiveDentists LimitKey = "max_active_dentists"
	LimitKeyMaxActiveUsers    LimitKey = "max_active_users"
	LimitKeyMaxUnits          LimitKey = "max_units"
	LimitKeyMaxStorageBytes   LimitKey = "max_storage_bytes"
	LimitKeyMaxPatients       LimitKey = "max_patients"
	LimitKeyMaxFiles          LimitKey = "max_files"
)

// StorageCategory classifica o tipo de artefato para aplicação da exceção médico-legal (RN-MOD-005, RNF-LEG-001).
type StorageCategory string

const (
	StorageCategoryPatientAttachment       StorageCategory = "PATIENT_ATTACHMENT"
	StorageCategoryClinicLogo              StorageCategory = "CLINIC_LOGO"
	StorageCategoryClinicalLegalPDF        StorageCategory = "CLINICAL_LEGAL_PDF"
	StorageCategoryClinicalPrescriptionPDF StorageCategory = "CLINICAL_PRESCRIPTION_PDF"
)

// PlanLimits representa as 7 chaves canônicas de tenants.plan_limits_json (null = ilimitado).
type PlanLimits struct {
	MaxActiveDentists   *int   `json:"max_active_dentists" required:"false"`
	MaxActiveUsers      *int   `json:"max_active_users" required:"false"`
	MaxUnits            *int   `json:"max_units" required:"false"`
	MaxStorageBytes     *int64 `json:"max_storage_bytes" required:"false"`
	MaxPatients         *int   `json:"max_patients,omitempty"`
	MaxFiles            *int   `json:"max_files,omitempty"`
	AllowQuotaExpansion *bool  `json:"allow_quota_expansion,omitempty"`
}

// TenantUsage agrega o consumo atual real do tenant para exibição e checagem de limites.
type TenantUsage struct {
	ActiveDentists   int64 `json:"active_dentists"`
	ActiveUsers      int64 `json:"active_users"`
	ActiveUnits      int64 `json:"active_units"`
	StorageUsedBytes int64 `json:"storage_used_bytes"`
}

// ModuleDefinition descreve um módulo conhecido no catálogo canônico.
type ModuleDefinition struct {
	Code           string
	IsBase         bool
	IsLocalization bool
	Dependencies   []string
}

// ResolveOptions controla ativação transitiva e desativação em cascata no grafo RF-MOD-002.
type ResolveOptions struct {
	AutoEnableDependencies bool
	CascadeDisable         bool
}

// ResolutionResult representa o plano de alteração resultante após avaliação do grafo RF-MOD-002.
type ResolutionResult struct {
	ResultingEnabled []string
	Enabled          []string
	Disabled         []string
}

// ModuleEntitlementView representa o estado de um módulo do tenant exposto em GET /api/v1/modules e no retorno interno.
type ModuleEntitlementView struct {
	Code               string         `json:"code"`
	IsBase             bool           `json:"is_base"`
	ContractedEnabled  bool           `json:"contracted_enabled"`
	OperationalEnabled bool           `json:"operational_enabled"`
	EffectiveEnabled   bool           `json:"effective_enabled"`
	Dependencies       []string       `json:"dependencies"`
	LimitsJSON         map[string]any `json:"limits_json,omitempty"`
	ValidUntil         *time.Time     `json:"valid_until,omitempty"`
}

// TenantModulesView representa o resumo consolidado de assinatura, limites, uso e módulos de GET /api/v1/modules.
type TenantModulesView struct {
	PlanCode     string                  `json:"plan_code"`
	TenantStatus string                  `json:"tenant_status"`
	PlanLimits   PlanLimits              `json:"plan_limits"`
	Usage        TenantUsage             `json:"usage"`
	Modules      []ModuleEntitlementView `json:"modules"`
}

// ModuleEntitlementPatch descreve a alteração comercial desejada para um módulo via administração SaaS.
type ModuleEntitlementPatch struct {
	Code              string         `json:"code"`
	ContractedEnabled bool           `json:"contracted_enabled"`
	LimitsJSON        map[string]any `json:"limits_json,omitempty"`
	ValidUntil        *time.Time     `json:"valid_until,omitempty"`
}

// UpdateTenantEntitlementsRequest representa o payload de PUT /internal/v1/tenants/{tenantId}/entitlements.
type UpdateTenantEntitlementsRequest struct {
	PlanCode               *string                  `json:"plan_code,omitempty"`
	PlanLimits             *PlanLimits              `json:"plan_limits,omitempty"`
	PlanLimitsFields       []string                 `json:"plan_limits_fields,omitempty"`
	Status                 *string                  `json:"status,omitempty"`
	Modules                []ModuleEntitlementPatch `json:"modules,omitempty"`
	AutoEnableDependencies bool                     `json:"auto_enable_dependencies,omitempty"`
	CascadeDisable         bool                     `json:"cascade_disable,omitempty"`
	Reason                 string                   `json:"reason"`
}

// UpdateTenantEntitlementsResult representa a resposta consolidada de PUT /internal/v1/tenants/{tenantId}/entitlements.
type UpdateTenantEntitlementsResult struct {
	TenantID     uuid.UUID               `json:"tenant_id"`
	PlanCode     string                  `json:"plan_code"`
	TenantStatus string                  `json:"tenant_status"`
	PlanLimits   PlanLimits              `json:"plan_limits"`
	Modules      []ModuleEntitlementView `json:"modules"`
	Deduplicated bool                    `json:"deduplicated"`
}

// OperatorContext identifica o operador OIDC/IAM e origem da requisição interna para trilha dupla.
type OperatorContext struct {
	Email     string
	IPAddress string
}

// ModulesReader expõe a leitura autenticada em escopo de tenant para GET /api/v1/modules.
type ModulesReader interface {
	GetTenantModules(ctx context.Context, tenantID uuid.UUID) (TenantModulesView, error)
}

// AdminService expõe a mutação administrativa SaaS auditada e idempotente via odontobit_provisioner.
type AdminService interface {
	UpdateTenantEntitlements(
		ctx context.Context,
		op OperatorContext,
		tenantID uuid.UUID,
		idempotencyKey string,
		req UpdateTenantEntitlementsRequest,
	) (UpdateTenantEntitlementsResult, error)
}

// LimitChecker valida cotas comerciais do plano contra o PostgreSQL real sob WithTenantTx (RN-MOD-005).
type LimitChecker interface {
	CheckActiveDentists(ctx context.Context, tenantID uuid.UUID, delta int64) error
	CheckActiveUsers(ctx context.Context, tenantID uuid.UUID, delta int64) error
	CheckUnits(ctx context.Context, tenantID uuid.UUID, delta int64) error
	CheckStorage(ctx context.Context, tenantID uuid.UUID, deltaBytes int64, category StorageCategory) error
	GetUsage(ctx context.Context, tenantID uuid.UUID) (TenantUsage, error)
}
