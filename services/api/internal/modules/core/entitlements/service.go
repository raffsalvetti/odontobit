package entitlements

import (
	"context"
	"log/slog"
	"time"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5/pgxpool"

	"github.com/raffsalvetti/odontobit/services/api/internal/platform/localization"
)

// ServiceDeps agrupa as dependências explícitas do serviço de entitlements (leitura Manager + gestão SaaS).
type ServiceDeps struct {
	AppPool              *pgxpool.Pool
	ProvisionerPool      *pgxpool.Pool
	LocalizationRegistry *localization.Registry
	Logger               *slog.Logger
	Now                  func() time.Time
}

// Service implementa leitura de módulos do tenant (odontobit_app + RLS) e administração SaaS (odontobit_provisioner).
type Service struct {
	deps    ServiceDeps
	catalog *Catalog
	limits  *PostgresLimitChecker
}

var (
	_ ModulesReader = (*Service)(nil)
	_ AdminService  = (*Service)(nil)
	_ LimitChecker  = (*Service)(nil)
)

// NewService constrói o serviço de entitlements.
func NewService(deps ServiceDeps) *Service {
	if deps.Logger == nil {
		deps.Logger = slog.Default()
	}
	if deps.Now == nil {
		deps.Now = time.Now
	}
	return &Service{
		deps:    deps,
		catalog: NewCatalog(deps.LocalizationRegistry),
		limits:  NewPostgresLimitChecker(deps.AppPool),
	}
}

// Catalog retorna o catálogo de módulos configurado no serviço.
func (s *Service) Catalog() *Catalog {
	return s.catalog
}

// GetTenantModules retorna os módulos, limites e contadores de uso do tenant sob WithTenantTx.
func (s *Service) GetTenantModules(_ context.Context, _ uuid.UUID) (TenantModulesView, error) {
	return TenantModulesView{}, ErrNotImplemented
}

// UpdateTenantEntitlements atualiza plano, limites, status e módulos via odontobit_provisioner com idempotência e trilha dupla.
func (s *Service) UpdateTenantEntitlements(
	_ context.Context,
	_ OperatorContext,
	_ uuid.UUID,
	_ string,
	_ UpdateTenantEntitlementsRequest,
) (UpdateTenantEntitlementsResult, error) {
	return UpdateTenantEntitlementsResult{}, ErrNotImplemented
}

// CheckActiveDentists delega a verificação de profissionais ativos ao LimitChecker.
func (s *Service) CheckActiveDentists(ctx context.Context, tenantID uuid.UUID, delta int64) error {
	return s.limits.CheckActiveDentists(ctx, tenantID, delta)
}

// CheckActiveUsers delega a verificação de usuários ativos/convidados ao LimitChecker.
func (s *Service) CheckActiveUsers(ctx context.Context, tenantID uuid.UUID, delta int64) error {
	return s.limits.CheckActiveUsers(ctx, tenantID, delta)
}

// CheckUnits delega a verificação de unidades ativas ao LimitChecker.
func (s *Service) CheckUnits(ctx context.Context, tenantID uuid.UUID, delta int64) error {
	return s.limits.CheckUnits(ctx, tenantID, delta)
}

// CheckStorage delega a verificação de cota de armazenamento ao LimitChecker.
func (s *Service) CheckStorage(ctx context.Context, tenantID uuid.UUID, deltaBytes int64, category StorageCategory) error {
	return s.limits.CheckStorage(ctx, tenantID, deltaBytes, category)
}

// GetUsage delega a consulta de contadores agregados ao LimitChecker.
func (s *Service) GetUsage(ctx context.Context, tenantID uuid.UUID) (TenantUsage, error) {
	return s.limits.GetUsage(ctx, tenantID)
}
