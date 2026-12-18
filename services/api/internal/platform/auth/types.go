package auth

import (
	"context"
	"errors"
	"strings"
	"time"

	"github.com/google/uuid"

	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
)

const (
	TenantStatusPendingPayment = "PENDING_PAYMENT"
	TenantStatusActive         = "ACTIVE"
	TenantStatusGracePeriod    = "GRACE_PERIOD"
	TenantStatusReadOnly       = "READ_ONLY"
	TenantStatusSuspended      = "SUSPENDED"

	UserStatusInvited   = "INVITED"
	UserStatusActive    = "ACTIVE"
	UserStatusSuspended = "SUSPENDED"
	UserStatusInactive  = "INACTIVE"

	LegalDocTermsOfUse = "TERMS_OF_USE"
	LegalDocDPA        = "DPA"

	DefaultSessionThrottleWindow = 180 * time.Second
)

// EffectiveSessionThrottleWindow limita a janela de write-throttling a no máximo 1/4 do timeout de inatividade,
// evitando 401 SESSION_REVOKED falso em clínicas com timeout curto (ex.: 5 min — ADR-0003).
func EffectiveSessionThrottleWindow(inactivityTimeoutMin int, baseWindow time.Duration) time.Duration {
	if baseWindow <= 0 {
		baseWindow = DefaultSessionThrottleWindow
	}
	if inactivityTimeoutMin <= 0 {
		return baseWindow
	}
	quarter := (time.Duration(inactivityTimeoutMin) * time.Minute) / 4
	if quarter > 0 && quarter < baseWindow {
		return quarter
	}
	return baseWindow
}

var (
	// ErrNotImplemented indica contrato ainda não implementado (stub da fase Red).
	ErrNotImplemented = errors.New("auth: operação não implementada")
	// ErrAuthTokenInvalid indica ausência, malformação ou expiração de ID Token (401 AUTH_TOKEN_INVALID).
	ErrAuthTokenInvalid = errors.New("auth: token de autenticação inválido ou expirado")
	// ErrEmailNotVerified indica tentativa de bootstrap sem email_verified = true no ID Token (403 EMAIL_NOT_VERIFIED).
	ErrEmailNotVerified = errors.New("auth: e-mail ainda não verificado no provedor de identidade")
	// ErrSessionRevoked indica sessão ausente, revogada, expirada por inatividade ou expirada por expires_at (401 SESSION_REVOKED).
	ErrSessionRevoked = errors.New("auth: sessão inválida, revogada ou expirada")
	// ErrTenantSuspended indica tenant em PENDING_PAYMENT ou SUSPENDED (403 TENANT_SUSPENDED).
	ErrTenantSuspended = errors.New("auth: assinatura da clínica suspensa ou pendente de ativação")
	// ErrTenantReadOnly indica operação de escrita bloqueada em tenant READ_ONLY (403 TENANT_READ_ONLY).
	ErrTenantReadOnly = errors.New("auth: assinatura em modo somente leitura")
	// ErrPasswordExpired indica senha vencida segundo a política opcional do tenant (403 PASSWORD_EXPIRED).
	ErrPasswordExpired = errors.New("auth: senha expirada")
	// ErrLegalAcceptanceRequired indica aceite pendente de Termos de Uso e/ou DPA (403 LEGAL_ACCEPTANCE_REQUIRED).
	ErrLegalAcceptanceRequired = errors.New("auth: aceite de Termos de Uso e DPA pendente")
	// ErrPermissionDenied indica usuário inativo ou bloqueado, unidade não autorizada ou ausência de permissão RBAC (403 PERMISSION_DENIED).
	ErrPermissionDenied = errors.New("auth: permissão negada")
	// ErrModuleDisabled indica tentativa de acesso a rota de módulo desativado no tenant (403 MODULE_DISABLED).
	ErrModuleDisabled = errors.New("auth: módulo desativado para esta clínica")
	// ErrValidation indica violação de validação de domínio (422 VALIDATION_ERROR).
	ErrValidation = errors.New("auth: erro de validação")
)

// ValidationError detalha uma falha de validação de campo de domínio sem vazar valores sensíveis.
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

// ModuleDisabledError associa o código do módulo desativado ao erro sentinela ErrModuleDisabled.
type ModuleDisabledError struct {
	ModuleCode string
}

// Error implementa a interface error.
func (e *ModuleDisabledError) Error() string {
	return "módulo " + e.ModuleCode + " desativado para esta clínica"
}

// Unwrap permite comparação via errors.Is com ErrModuleDisabled.
func (e *ModuleDisabledError) Unwrap() error {
	return ErrModuleDisabled
}

// Claims representa a identidade extraída exclusivamente do ID Token validado (ADR-0003).
type Claims struct {
	FirebaseUID   string
	Email         string
	EmailVerified bool
	TenantID      uuid.UUID
	UserID        uuid.UUID
	AuthTime      time.Time
}

// RequestMeta agrupa metadados de origem da requisição HTTP para sessão e auditoria.
type RequestMeta struct {
	IPAddress string
	UserAgent string
}

// PasswordPolicy modela tenants.password_policy_json (complementar ao baseline NIST SP 800-63B).
type PasswordPolicy struct {
	MinLength        int  `json:"min_length"`
	RequireUppercase bool `json:"require_uppercase"`
	RequireLowercase bool `json:"require_lowercase"`
	RequireDigit     bool `json:"require_digit"`
	RequireSpecial   bool `json:"require_special"`
}

// BootstrapPlanLimits modela tenants.plan_limits_json no bootstrap de sessão.
type BootstrapPlanLimits struct {
	MaxActiveDentists   *int   `json:"max_active_dentists" doc:"Limite máximo de profissionais ativos (null = ilimitado)."`
	MaxActiveUsers      *int   `json:"max_active_users" doc:"Limite máximo de usuários ativos/convidados (null = ilimitado)."`
	MaxUnits            *int   `json:"max_units" doc:"Limite máximo de unidades/filiais (null = ilimitado)."`
	MaxStorageBytes     *int64 `json:"max_storage_bytes" doc:"Limite máximo de armazenamento em bytes (null = ilimitado)."`
	MaxPatients         *int   `json:"max_patients,omitempty" nullable:"true" doc:"Limite opcional de pacientes ativos (null = ilimitado)."`
	MaxFiles            *int   `json:"max_files,omitempty" nullable:"true" doc:"Limite opcional de arquivos armazenados (null = ilimitado)."`
	AllowQuotaExpansion *bool  `json:"allow_quota_expansion,omitempty" nullable:"true" doc:"Indica se o plano aceita expansão de cota."`
}

// LegalDocumentSpec descreve um documento legal vigente exigido pela plataforma.
type LegalDocumentSpec struct {
	DocumentType    string `json:"document_type" doc:"Tipo do documento legal (TERMS_OF_USE ou DPA)."`
	DocumentVersion string `json:"document_version" doc:"Versão oficial vigente configurada na plataforma."`
	DocumentSHA256  string `json:"document_sha256" doc:"Hash SHA-256 hexadecimal oficial do documento vigente."`
	ContentURL      string `json:"content_url,omitempty" doc:"Endpoint público para consulta do texto oficial versionado do documento legal."`
}

// LegalDocumentsConfig mantém as versões e hashes vigentes de Termos de Uso e DPA.
type LegalDocumentsConfig struct {
	TermsVersion string
	TermsSHA256  string
	DPAVersion   string
	DPASHA256    string
}

// CurrentDocuments retorna a lista ordenada dos documentos legais vigentes (TERMS_OF_USE e DPA).
func (c LegalDocumentsConfig) CurrentDocuments() []LegalDocumentSpec {
	return []LegalDocumentSpec{
		{
			DocumentType:    LegalDocTermsOfUse,
			DocumentVersion: c.TermsVersion,
			DocumentSHA256:  strings.ToLower(strings.TrimSpace(c.TermsSHA256)),
			ContentURL:      "/public/v1/legal/documents/" + LegalDocTermsOfUse + "/" + strings.TrimSpace(c.TermsVersion),
		},
		{
			DocumentType:    LegalDocDPA,
			DocumentVersion: c.DPAVersion,
			DocumentSHA256:  strings.ToLower(strings.TrimSpace(c.DPASHA256)),
			ContentURL:      "/public/v1/legal/documents/" + LegalDocDPA + "/" + strings.TrimSpace(c.DPAVersion),
		},
	}
}

// BootstrapUser descreve o usuário autenticado e seu perfil RBAC efetivo no bootstrap.
type BootstrapUser struct {
	ID                  uuid.UUID `json:"id" doc:"UUID interno do usuário."`
	FullName            string    `json:"full_name" doc:"Nome completo do usuário."`
	DisplayName         string    `json:"display_name" doc:"Nome de exibição do usuário."`
	Email               string    `json:"email" doc:"E-mail do usuário."`
	RoleCode            string    `json:"role_code" doc:"Código do perfil RBAC efetivo lido do PostgreSQL."`
	RoleName            string    `json:"role_name" doc:"Nome legível do perfil RBAC efetivo."`
	DataScope           string    `json:"data_scope" doc:"Escopo de visibilidade RBAC (OWN, UNIT ou TENANT)."`
	CanViewClinicalData bool      `json:"can_view_clinical_data" doc:"Indica se o perfil possui permissão de sigilo clínico (RF-PER-005)."`
	IsDentist           bool      `json:"is_dentist" doc:"Indica se o usuário é cirurgião-dentista."`
	Status              string    `json:"status" doc:"Status atual da conta do usuário."`
}

// BootstrapUnit descreve a unidade de atendimento ativa na sessão.
type BootstrapUnit struct {
	ID                   uuid.UUID `json:"id" doc:"UUID da unidade de atendimento ativa."`
	Name                 string    `json:"name" doc:"Nome da unidade de atendimento."`
	ClinicName           string    `json:"clinic_name" doc:"Nome fantasia ou razão social da clínica nesta unidade."`
	InactivityTimeoutMin int       `json:"inactivity_timeout_min" doc:"Timeout de inatividade da unidade em minutos (RF-CLI-007)."`
}

// SessionBootstrap representa o contrato de resposta unificado de POST /api/v1/auth/sessions e GET /api/v1/auth/me.
type SessionBootstrap struct {
	SessionID               uuid.UUID                               `json:"session_id" doc:"Identificador da sessão ativa (usado no cabeçalho X-Session-Id)."`
	TenantID                uuid.UUID                               `json:"tenant_id" doc:"UUID do tenant autenticado (extraído exclusivamente do ID Token)."`
	TenantStatus            string                                  `json:"tenant_status" doc:"Status da assinatura do tenant (PENDING_PAYMENT, ACTIVE, GRACE_PERIOD, READ_ONLY, SUSPENDED)."`
	PasswordExpired         bool                                    `json:"password_expired" doc:"Indica se a senha do usuário está expirada segundo a política opcional do tenant."`
	PendingLegalAcceptances []LegalDocumentSpec                     `json:"pending_legal_acceptances" nullable:"false" doc:"Documentos legais vigentes pendentes de aceite pelo Administrador da Clínica."`
	PlanLimits              BootstrapPlanLimits                     `json:"plan_limits" doc:"Tetos comerciais efetivos do plano do tenant."`
	CountryCode             string                                  `json:"country_code" doc:"Código ISO 3166-1 alpha-2 efetivo (coalesce unit/tenant)."`
	Locale                  string                                  `json:"locale" doc:"Locale BCP 47 efetivo da unidade/clínica (coalesce unit/tenant)."`
	UserPreferredLocale     *string                                 `json:"user_preferred_locale" doc:"Idioma BCP 47 preferido do usuário (null quando herda da unidade/clínica)."`
	EffectiveUILocale       string                                  `json:"effective_ui_locale" doc:"Idioma BCP 47 efetivo da interface (coalesce user/unit/tenant)."`
	CurrencyCode            string                                  `json:"currency_code" doc:"Código de moeda ISO 4217 efetivo (coalesce unit/tenant)."`
	Timezone                string                                  `json:"timezone" doc:"Fuso horário IANA efetivo da unidade."`
	Localization            localization.ClientLocalizationMetadata `json:"localization" doc:"Metadados tipados do CountryPack efetivo resolvido no idioma effective_ui_locale."`
	EnabledModules          []string                                `json:"enabled_modules" nullable:"false" doc:"Módulos efetivamente ativos (contracted_enabled AND operational_enabled) no tenant."`
	Permissions             []string                                `json:"permissions" nullable:"false" doc:"Permissões RBAC efetivas do usuário lidas do PostgreSQL."`
	User                    BootstrapUser                           `json:"user" doc:"Dados do usuário autenticado e perfil RBAC efetivo."`
	Unit                    BootstrapUnit                           `json:"unit" doc:"Unidade de atendimento ativa na sessão."`
}

// LegalAcceptanceRecord representa um registro append-only em tenant_legal_acceptances.
type LegalAcceptanceRecord struct {
	ID               uuid.UUID `json:"id" doc:"UUID do registro de aceite legal."`
	DocumentType     string    `json:"document_type" doc:"Tipo do documento legal aceito."`
	DocumentVersion  string    `json:"document_version" doc:"Versão do documento legal aceito."`
	DocumentSHA256   string    `json:"document_sha256" doc:"Hash SHA-256 do documento legal aceito."`
	AcceptedByUserID uuid.UUID `json:"accepted_by_user_id" doc:"UUID do Administrador que registrou o aceite."`
	AcceptedAt       time.Time `json:"accepted_at" doc:"Instante UTC em que o aceite foi registrado."`
	IPAddress        string    `json:"ip_address,omitempty" doc:"Endereço IP de origem registrado no aceite."`
	UserAgent        string    `json:"user_agent,omitempty" doc:"User-Agent do cliente registrado no aceite."`
}

// LegalAcceptancesView representa a resposta de GET /api/v1/clinic/legal-acceptances.
type LegalAcceptancesView struct {
	CurrentDocuments []LegalDocumentSpec     `json:"current_documents" nullable:"false" doc:"Documentos legais vigentes exigidos pela plataforma."`
	PendingDocuments []LegalDocumentSpec     `json:"pending_documents" nullable:"false" doc:"Documentos vigentes ainda pendentes de aceite pelo tenant."`
	History          []LegalAcceptanceRecord `json:"history" nullable:"false" doc:"Histórico append-only de aceites legais registrados pelo tenant."`
}

// AcceptLegalDocumentInput representa um documento legal enviado em POST /api/v1/clinic/legal-acceptances.
type AcceptLegalDocumentInput struct {
	DocumentType    string `json:"document_type" required:"true" enum:"TERMS_OF_USE,DPA" doc:"Tipo do documento legal aceito."`
	DocumentVersion string `json:"document_version" required:"true" minLength:"1" doc:"Versão oficial vigente do documento aceito."`
	DocumentSHA256  string `json:"document_sha256" required:"true" minLength:"64" maxLength:"64" doc:"Hash SHA-256 hexadecimal do documento aceito."`
}

// RecordLegalAcceptancesResult representa a resposta 201 Created de POST /api/v1/clinic/legal-acceptances.
type RecordLegalAcceptancesResult struct {
	Accepted         []LegalAcceptanceRecord `json:"accepted" nullable:"false" doc:"Registros append-only gravados nesta solicitação."`
	PendingDocuments []LegalDocumentSpec     `json:"pending_documents" nullable:"false" doc:"Documentos legais ainda pendentes após esta operação."`
}

// InternalAuthEventInput representa o payload recebido em POST /internal/v1/audit/auth-events.
type InternalAuthEventInput struct {
	EventType  string `json:"event_type" required:"true" enum:"LOGIN_FAILED,BRUTE_FORCE_LOCKOUT" doc:"Tipo do evento de autenticação encaminhado pelo Cloud Audit Logs."`
	Email      string `json:"email" required:"true" minLength:"1" doc:"E-mail alvo da tentativa de autenticação."`
	Reason     string `json:"reason" required:"true" minLength:"1" doc:"Motivo do evento reportado pelo Identity Platform."`
	IPAddress  string `json:"ip_address,omitempty" doc:"IP de origem reportado pelo evento."`
	UserAgent  string `json:"user_agent,omitempty" doc:"User-Agent reportado pelo evento."`
	OccurredAt string `json:"occurred_at,omitempty" doc:"Instante RFC3339 do evento original."`
}

// AccessContext representa o contexto efetivo de sessão, tenant, unidade, módulos e RBAC carregado do PostgreSQL (ADR-0003).
type AccessContext struct {
	TenantID                uuid.UUID
	TenantStatus            string
	UserID                  uuid.UUID
	FirebaseUID             string
	UserStatus              string
	UserFullName            string
	UserDisplayName         string
	UserEmail               string
	UserPreferredLocale     *string
	IsDentist               bool
	RoleID                  uuid.UUID
	RoleCode                string
	RoleName                string
	DataScope               string
	CanViewClinicalData     bool
	SessionID               uuid.UUID
	SessionValid            bool
	UnitID                  uuid.UUID
	UnitName                string
	ClinicName              string
	InactivityTimeoutMin    int
	CountryCode             string
	Locale                  string
	CurrencyCode            string
	Timezone                string
	PlanLimits              BootstrapPlanLimits
	PasswordPolicy          PasswordPolicy
	PasswordExpired         bool
	PendingLegalAcceptances []LegalDocumentSpec
	EnabledModules          map[string]bool
	Permissions             map[string]bool
	AuthTime                time.Time
	RequestMeta             RequestMeta
}

// HasModule verifica se o módulo informado está efetivamente ativo no tenant.
func (a AccessContext) HasModule(moduleCode string) bool {
	if a.EnabledModules == nil {
		return false
	}
	return a.EnabledModules[moduleCode]
}

// HasPermission verifica se o perfil efetivo possui a permissão RBAC informada (deny-by-default).
func (a AccessContext) HasPermission(permission string) bool {
	if a.Permissions == nil {
		return false
	}
	return a.Permissions[permission]
}

// LoadAccessContextInput define os parâmetros confiáveis para carga do AccessContext no store.
type LoadAccessContextInput struct {
	Claims          Claims
	SessionID       *uuid.UUID
	RequestedUnitID *uuid.UUID
	ThrottleWindow  time.Duration
	LegalConfig     LegalDocumentsConfig
	RequestMeta     RequestMeta
}

// AccessContextStore abstrai o carregamento imediato de sessão, entitlements e RBAC (ADR-0003).
// No MVP lê diretamente do PostgreSQL sob WithTenantTx; futuramente pode ser decorado com Memorystore.
type AccessContextStore interface {
	LoadAccessContext(ctx context.Context, input LoadAccessContextInput) (AccessContext, error)
}

// AuthService define os casos de uso de ciclo de vida de sessão e troca de senha.
type AuthService interface {
	CreateSession(ctx context.Context, claims Claims, meta RequestMeta, requestedUnitID *uuid.UUID) (SessionBootstrap, error)
	GetMe(ctx context.Context, access AccessContext) (SessionBootstrap, error)
	LogoutCurrentSession(ctx context.Context, access AccessContext) error
	UpdatePassword(ctx context.Context, access AccessContext, newPassword string) error
}

// UserPreferencesService define os casos de uso self-service de preferências do usuário autenticado (PATCH /api/v1/auth/me).
type UserPreferencesService interface {
	UpdatePreferredLocale(ctx context.Context, access AccessContext, preferredLocale *string) (SessionBootstrap, error)
}

// LegalService define os casos de uso de consulta e aceite append-only de Termos de Uso e DPA.
type LegalService interface {
	GetLegalAcceptances(ctx context.Context, access AccessContext) (LegalAcceptancesView, error)
	RecordLegalAcceptances(ctx context.Context, access AccessContext, docs []AcceptLegalDocumentInput) (RecordLegalAcceptancesResult, error)
}

// InternalAuthAuditService persiste eventos assíncronos de falha de login sem vazar enumeração.
type InternalAuthAuditService interface {
	RecordAuthEvent(ctx context.Context, input InternalAuthEventInput) error
}

type (
	claimsCtxKey        struct{}
	accessContextCtxKey struct{}
)

// WithClaims associa os claims validados do ID Token ao contexto da requisição.
func WithClaims(ctx context.Context, claims Claims) context.Context {
	return context.WithValue(ctx, claimsCtxKey{}, claims)
}

// ClaimsFromContext recupera os claims validados do ID Token a partir do contexto.
func ClaimsFromContext(ctx context.Context) (Claims, bool) {
	if ctx == nil {
		return Claims{}, false
	}
	claims, ok := ctx.Value(claimsCtxKey{}).(Claims)
	return claims, ok
}

// WithAccessContext associa o AccessContext validado ao contexto da requisição.
func WithAccessContext(ctx context.Context, access AccessContext) context.Context {
	return context.WithValue(ctx, accessContextCtxKey{}, access)
}

// AccessContextFromContext recupera o AccessContext validado a partir do contexto.
func AccessContextFromContext(ctx context.Context) (AccessContext, bool) {
	if ctx == nil {
		return AccessContext{}, false
	}
	access, ok := ctx.Value(accessContextCtxKey{}).(AccessContext)
	return access, ok
}

// FormatPermissionKey converte (module_code, resource, action) de role_permissions
// na chave RBAC canônica "<namespace>:<resource>:<action>" (ex.: MOD-CORE + clinic + view -> core:clinic:view).
func FormatPermissionKey(moduleCode, resource, action string) string {
	namespace := moduleNamespace(moduleCode)
	return namespace + ":" + strings.ToLower(strings.TrimSpace(resource)) + ":" + strings.ToLower(strings.TrimSpace(action))
}

func moduleNamespace(moduleCode string) string {
	switch strings.ToUpper(strings.TrimSpace(moduleCode)) {
	case "MOD-CORE":
		return "core"
	case "MOD-PAC":
		return "patients"
	case "MOD-AGE":
		return "agenda"
	case "MOD-SERV":
		return "services"
	case "MOD-CLIN":
		return "clinical"
	case "MOD-FIN":
		return "financial"
	case "MOD-REL":
		return "reports"
	case "MOD-CONV":
		return "insurance"
	case "MOD-CRM":
		return "crm"
	case "MOD-FISC":
		return "fiscal"
	case "MOD-EST":
		return "inventory"
	case "MOD-PROT":
		return "prosthetics"
	case "MOD-PER":
		return "imaging"
	case "MOD-AUD":
		return "audit"
	case "MOD-MULTI":
		return "multiunit"
	case "MOD-IA":
		return "ai"
	default:
		trimmed := strings.TrimPrefix(strings.ToUpper(strings.TrimSpace(moduleCode)), "MOD-")
		return strings.ToLower(trimmed)
	}
}
