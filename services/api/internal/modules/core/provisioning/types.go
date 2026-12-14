package provisioning

import (
	"context"
	"errors"
	"time"

	"github.com/google/uuid"
)

const (
	// TaskNameSendEmail é o nome canônico da tarefa assíncrona de envio de e-mail transacional.
	TaskNameSendEmail = "send-email"
)

var (
	ErrNotImplemented               = errors.New("provisioning: not implemented")
	ErrIdempotencyKeyConflict       = errors.New("provisioning: idempotency key conflict")
	ErrEmailAlreadyInUseOtherTenant = errors.New("provisioning: email or firebase_uid already linked to another tenant")
	ErrTenantNotFound               = errors.New("provisioning: tenant not found")
	ErrProvisioningRequestNotFound  = errors.New("provisioning: provisioning request not found")
	ErrValidation                   = errors.New("provisioning: validation error")
)

// ValidationError detalha um erro de validação de campo de entrada.
type ValidationError struct {
	Field   string
	Message string
}

// Error implementa a interface error.
func (e *ValidationError) Error() string {
	return e.Field + ": " + e.Message
}

// Unwrap permite comparação via errors.Is com ErrValidation.
func (e *ValidationError) Unwrap() error {
	return ErrValidation
}

// ClinicInput representa os dados institucionais iniciais da clínica no provisionamento.
type ClinicInput struct {
	LegalName string `json:"legal_name,omitempty"`
	TradeName string `json:"trade_name,omitempty"`
	TaxIDType string `json:"tax_id_type,omitempty"`
	TaxID     string `json:"tax_id,omitempty"`
}

// MasterUserInput representa os dados do usuário Administrador inicial no provisionamento.
type MasterUserInput struct {
	FirebaseUID      string `json:"firebase_uid,omitempty"`
	FullName         string `json:"full_name,omitempty"`
	Email            string `json:"email"`
	NationalIDType   string `json:"national_id_type,omitempty"`
	NationalID       string `json:"national_id,omitempty"`
	IsDentist        bool   `json:"is_dentist,omitempty"`
	LicenseAuthority string `json:"license_authority,omitempty"`
	LicenseRegion    string `json:"license_region,omitempty"`
	LicenseNumber    string `json:"license_number,omitempty"`
}

// LegalAcceptanceDocumentInput descreve um documento legal aceito no onboarding.
type LegalAcceptanceDocumentInput struct {
	DocumentType    string `json:"document_type"`
	DocumentVersion string `json:"document_version"`
	DocumentSHA256  string `json:"document_sha256"`
}

// LegalAcceptanceInput agrupa os aceites legais opcionais recebidos no provisionamento.
type LegalAcceptanceInput struct {
	Documents []LegalAcceptanceDocumentInput `json:"documents"`
	IPAddress string                         `json:"ip_address,omitempty"`
	UserAgent string                         `json:"user_agent,omitempty"`
}

// ProvisionTenantRequest representa o payload de POST /internal/v1/tenants/provision.
type ProvisionTenantRequest struct {
	OnboardingID          string                `json:"onboarding_id,omitempty"`
	BillingProvider       string                `json:"billing_provider,omitempty"`
	BillingSubscriptionID string                `json:"billing_subscription_id,omitempty"`
	PlanCode              string                `json:"plan_code"`
	AddonModules          []string              `json:"addon_modules,omitempty"`
	CountryCode           string                `json:"country_code"`
	DefaultLocale         string                `json:"default_locale"`
	CurrencyCode          string                `json:"currency_code"`
	Timezone              string                `json:"timezone"`
	DataRegion            string                `json:"data_region,omitempty"`
	EntityType            string                `json:"entity_type,omitempty"`
	SendInvite            bool                  `json:"send_invite,omitempty"`
	Reason                string                `json:"reason,omitempty"`
	Clinic                *ClinicInput          `json:"clinic,omitempty"`
	MasterUser            MasterUserInput       `json:"master_user"`
	LegalAcceptance       *LegalAcceptanceInput `json:"legal_acceptance,omitempty"`
}

// ProvisionTenantResult representa a resposta de POST /internal/v1/tenants/provision.
type ProvisionTenantResult struct {
	TenantID       uuid.UUID `json:"tenant_id"`
	UnitID         uuid.UUID `json:"unit_id"`
	MasterUserID   uuid.UUID `json:"master_user_id"`
	EnabledModules []string  `json:"enabled_modules"`
	Created        bool      `json:"-"`
}

// PlanLimits representa os tetos comerciais do plano (tenants.plan_limits_json).
type PlanLimits struct {
	MaxActiveDentists *int   `json:"max_active_dentists"`
	MaxActiveUsers    *int   `json:"max_active_users"`
	MaxUnits          *int   `json:"max_units"`
	MaxStorageBytes   *int64 `json:"max_storage_bytes"`
}

// LegalAcceptanceStatus representa um aceite legal registrado para o tenant.
type LegalAcceptanceStatus struct {
	DocumentType    string    `json:"document_type"`
	DocumentVersion string    `json:"document_version"`
	AcceptedAt      time.Time `json:"accepted_at"`
}

// TenantAdminSummary representa exclusivamente metadados administrativos de um tenant (sem dados clínicos/financeiros).
type TenantAdminSummary struct {
	TenantID              uuid.UUID               `json:"tenant_id"`
	Slug                  string                  `json:"slug"`
	Status                string                  `json:"status"`
	EntityType            string                  `json:"entity_type"`
	PlanCode              string                  `json:"plan_code"`
	PlanLimits            PlanLimits              `json:"plan_limits"`
	BillingProvider       string                  `json:"billing_provider,omitempty"`
	BillingSubscriptionID string                  `json:"billing_subscription_id,omitempty"`
	StorageUsedBytes      int64                   `json:"storage_used_bytes"`
	CountryCode           string                  `json:"country_code"`
	DefaultLocale         string                  `json:"default_locale"`
	CurrencyCode          string                  `json:"currency_code"`
	DataRegion            string                  `json:"data_region"`
	EnabledModules        []string                `json:"enabled_modules"`
	UnitsCount            int                     `json:"units_count"`
	UsersCount            int                     `json:"users_count"`
	LegalAcceptances      []LegalAcceptanceStatus `json:"legal_acceptances"`
	CreatedAt             time.Time               `json:"created_at"`
}

// ProvisioningRequestSummary representa metadados operacionais de uma solicitação em provisioning_requests (fallback humano).
type ProvisioningRequestSummary struct {
	IdempotencyKey string     `json:"idempotency_key"`
	OnboardingID   string     `json:"onboarding_id"`
	TenantID       *uuid.UUID `json:"tenant_id,omitempty"`
	Status         string     `json:"status"`
	CreatedAt      time.Time  `json:"created_at"`
	UpdatedAt      time.Time  `json:"updated_at"`
}

// ListProvisioningRequestsResult representa a listagem administrativa de provisioning_requests.
type ListProvisioningRequestsResult struct {
	Items []ProvisioningRequestSummary `json:"items"`
}

// UpdateTenantStatusRequest representa a intervenção humana auditada de status do tenant (fallback operacional).
type UpdateTenantStatusRequest struct {
	Status string `json:"status"`
	Reason string `json:"reason"`
}

// ReconcileProvisioningRequestBody representa a justificativa obrigatória para reconciliação humana de provisionamento.
type ReconcileProvisioningRequestBody struct {
	Reason string `json:"reason"`
}

// ListTenantsMeta descreve metadados de paginação de GET /internal/v1/tenants.
type ListTenantsMeta struct {
	Limit int `json:"limit"`
	Page  int `json:"page"`
	Total int `json:"total"`
}

// ListTenantsResult representa o envelope paginado de GET /internal/v1/tenants.
type ListTenantsResult struct {
	Items []TenantAdminSummary `json:"items"`
	Meta  ListTenantsMeta      `json:"meta"`
}

// SendEmailRequest representa o payload de POST /internal/v1/tasks/send-email.
type SendEmailRequest struct {
	To       string `json:"to"`
	Subject  string `json:"subject"`
	Body     string `json:"body"`
	Locale   string `json:"locale,omitempty"`
	Template string `json:"template,omitempty"`
}

// SendEmailResult representa a resposta segura (sem links sensíveis) de POST /internal/v1/tasks/send-email.
type SendEmailResult struct {
	Status         string `json:"status"`
	IdempotencyKey string `json:"idempotency_key"`
	Deduplicated   bool   `json:"deduplicated"`
}

// OperatorContext identifica o operador autenticado e metadados da chamada interna para auditoria.
type OperatorContext struct {
	Email     string
	IPAddress string
}

// UseCase define os casos de uso administrativos internos expostos sob /internal/v1/*.
type UseCase interface {
	ProvisionTenant(ctx context.Context, op OperatorContext, idempotencyKey string, req ProvisionTenantRequest) (ProvisionTenantResult, error)
	ListTenants(ctx context.Context, op OperatorContext, limit, page int) (ListTenantsResult, error)
	GetTenant(ctx context.Context, op OperatorContext, tenantID uuid.UUID) (TenantAdminSummary, error)
	SendEmail(ctx context.Context, op OperatorContext, idempotencyKey string, req SendEmailRequest) (SendEmailResult, error)
	ListProvisioningRequests(ctx context.Context, op OperatorContext, status string, limit, page int) (ListProvisioningRequestsResult, error)
	ReconcileProvisioningRequest(ctx context.Context, op OperatorContext, idempotencyKey, reason string) (ProvisionTenantResult, error)
	UpdateTenantStatus(ctx context.Context, op OperatorContext, tenantID uuid.UUID, req UpdateTenantStatusRequest) (TenantAdminSummary, error)
}
