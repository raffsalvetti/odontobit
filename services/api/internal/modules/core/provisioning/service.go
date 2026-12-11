package provisioning

import (
	"context"
	"log/slog"
	"time"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5/pgxpool"

	"github.com/raffsalvetti/odontobit/services/api/internal/platform/idp"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/mailer"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/tasks"
)

// ServiceDeps agrupa as dependências explícitas do serviço de provisionamento e operação interna.
type ServiceDeps struct {
	ProvisionerPool      *pgxpool.Pool
	LocalizationRegistry *localization.Registry
	IDPClient            idp.AdminClient
	TaskEnqueuer         tasks.Enqueuer
	Mailer               mailer.Mailer
	Logger               *slog.Logger
	Now                  func() time.Time
}

// Service implementa o provisionamento idempotente de tenants, consultas administrativas e worker send-email.
type Service struct {
	deps ServiceDeps
}

var _ UseCase = (*Service)(nil)

// NewService constrói o serviço de gestão sobre o pool isolado odontobit_provisioner.
func NewService(deps ServiceDeps) *Service {
	if deps.Now == nil {
		deps.Now = time.Now
	}
	if deps.Logger == nil {
		deps.Logger = slog.Default()
	}
	return &Service{deps: deps}
}

// ProvisionTenant executa o provisionamento idempotente PENDING -> DB_PROVISIONED -> COMPLETED (ADR-0001).
func (s *Service) ProvisionTenant(_ context.Context, _ OperatorContext, _ string, _ ProvisionTenantRequest) (ProvisionTenantResult, error) {
	return ProvisionTenantResult{}, ErrNotImplemented
}

// ListTenants retorna a listagem paginada de metadados administrativos dos tenants com auditoria append-only.
func (s *Service) ListTenants(_ context.Context, _ OperatorContext, _, _ int) (ListTenantsResult, error) {
	return ListTenantsResult{}, ErrNotImplemented
}

// GetTenant retorna metadados administrativos de um tenant específico com auditoria append-only.
func (s *Service) GetTenant(_ context.Context, _ OperatorContext, _ uuid.UUID) (TenantAdminSummary, error) {
	return TenantAdminSummary{}, ErrNotImplemented
}

// SendEmail executa envio idempotente de e-mail transacional via internal_idempotency_keys e Mailer (ADR-0009).
func (s *Service) SendEmail(_ context.Context, _ OperatorContext, _ string, _ SendEmailRequest) (SendEmailResult, error) {
	return SendEmailResult{}, ErrNotImplemented
}

// HandleSendEmailTask adapta tasks.Task para o worker idempotente SendEmail (usado com tasks/inline em APP_ENV=local).
func (s *Service) HandleSendEmailTask(_ context.Context, _ tasks.Task) error {
	return ErrNotImplemented
}
