package entitlements

import (
	"context"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5/pgxpool"
)

// EvaluateLimit valida puremente se currentUsage + delta excede maxAllowed (nil = ilimitado).
func EvaluateLimit(_ LimitKey, _ *int64, _, _ int64) error {
	return ErrNotImplemented
}

// EvaluateStorageQuota valida cota de armazenamento aplicando a isenção para PDFs médico-legais obrigatórios (RN-MOD-005).
func EvaluateStorageQuota(_ *int64, _, _ int64, _ StorageCategory) error {
	return ErrNotImplemented
}

// PostgresLimitChecker implementa LimitChecker consultando o PostgreSQL real via odontobit_app + WithTenantTx.
type PostgresLimitChecker struct {
	appPool *pgxpool.Pool
}

var _ LimitChecker = (*PostgresLimitChecker)(nil)

// NewPostgresLimitChecker constrói o verificador de limites comerciais sobre o pool odontobit_app.
func NewPostgresLimitChecker(appPool *pgxpool.Pool) *PostgresLimitChecker {
	return &PostgresLimitChecker{appPool: appPool}
}

// CheckActiveDentists valida a cota max_active_dentists contra o uso real no PostgreSQL.
func (c *PostgresLimitChecker) CheckActiveDentists(_ context.Context, _ uuid.UUID, _ int64) error {
	return ErrNotImplemented
}

// CheckActiveUsers valida a cota max_active_users contabilizando apenas usuários ACTIVE e INVITED (RN-MOD-005).
func (c *PostgresLimitChecker) CheckActiveUsers(_ context.Context, _ uuid.UUID, _ int64) error {
	return ErrNotImplemented
}

// CheckUnits valida a cota max_units contra unidades ativas no PostgreSQL.
func (c *PostgresLimitChecker) CheckUnits(_ context.Context, _ uuid.UUID, _ int64) error {
	return ErrNotImplemented
}

// CheckStorage valida a cota max_storage_bytes via leitura O(1) de tenants.storage_used_bytes.
func (c *PostgresLimitChecker) CheckStorage(_ context.Context, _ uuid.UUID, _ int64, _ StorageCategory) error {
	return ErrNotImplemented
}

// GetUsage retorna os contadores agregados reais do tenant sob WithTenantTx.
func (c *PostgresLimitChecker) GetUsage(_ context.Context, _ uuid.UUID) (TenantUsage, error) {
	return TenantUsage{}, ErrNotImplemented
}
