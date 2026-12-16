package entitlements

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgtype"
	"github.com/jackc/pgx/v5/pgxpool"

	"github.com/raffsalvetti/odontobit/services/api/internal/platform/db"
	"github.com/raffsalvetti/odontobit/services/api/internal/platform/db/sqlc"
)

// EvaluateLimit valida puremente se currentUsage + delta excede maxAllowed (nil = ilimitado).
// Deltas <= 0 (ex.: substituição de anexo sem aumento líquido de bytes) nunca bloqueiam.
func EvaluateLimit(key LimitKey, maxAllowed *int64, currentUsage, delta int64) error {
	if maxAllowed == nil || delta <= 0 {
		return nil
	}
	if *maxAllowed < 0 || currentUsage > *maxAllowed-delta {
		return &PlanLimitExceededError{
			LimitKey:     key,
			CurrentUsage: currentUsage,
			MaxAllowed:   *maxAllowed,
		}
	}
	return nil
}

// EvaluateStorageQuota valida cota de armazenamento aplicando a isenção para PDFs médico-legais obrigatórios (RN-MOD-005).
func EvaluateStorageQuota(maxAllowed *int64, currentUsage, deltaBytes int64, category StorageCategory) error {
	switch category {
	case StorageCategoryClinicalLegalPDF, StorageCategoryClinicalPrescriptionPDF:
		return nil
	case StorageCategoryPatientAttachment, StorageCategoryClinicLogo:
		return EvaluateLimit(LimitKeyMaxStorageBytes, maxAllowed, currentUsage, deltaBytes)
	default:
		return EvaluateLimit(LimitKeyMaxStorageBytes, maxAllowed, currentUsage, deltaBytes)
	}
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
func (c *PostgresLimitChecker) CheckActiveDentists(ctx context.Context, tenantID uuid.UUID, delta int64) error {
	limits, usage, err := c.loadLimitsAndUsage(ctx, tenantID)
	if err != nil {
		return err
	}
	return EvaluateLimit(LimitKeyMaxActiveDentists, intPtrToInt64Ptr(limits.MaxActiveDentists), usage.ActiveDentists, delta)
}

// CheckActiveUsers valida a cota max_active_users contabilizando apenas usuários ACTIVE e INVITED (RN-MOD-005).
func (c *PostgresLimitChecker) CheckActiveUsers(ctx context.Context, tenantID uuid.UUID, delta int64) error {
	limits, usage, err := c.loadLimitsAndUsage(ctx, tenantID)
	if err != nil {
		return err
	}
	return EvaluateLimit(LimitKeyMaxActiveUsers, intPtrToInt64Ptr(limits.MaxActiveUsers), usage.ActiveUsers, delta)
}

// CheckUnits valida a cota max_units contra unidades ativas no PostgreSQL.
func (c *PostgresLimitChecker) CheckUnits(ctx context.Context, tenantID uuid.UUID, delta int64) error {
	limits, usage, err := c.loadLimitsAndUsage(ctx, tenantID)
	if err != nil {
		return err
	}
	return EvaluateLimit(LimitKeyMaxUnits, intPtrToInt64Ptr(limits.MaxUnits), usage.ActiveUnits, delta)
}

// CheckStorage valida a cota max_storage_bytes via leitura O(1) de tenants.storage_used_bytes.
func (c *PostgresLimitChecker) CheckStorage(ctx context.Context, tenantID uuid.UUID, deltaBytes int64, category StorageCategory) error {
	if c == nil || c.appPool == nil {
		return db.ErrNilPool
	}
	var (
		limits           PlanLimits
		storageUsedBytes int64
	)
	err := db.WithTenantTx(ctx, c.appPool, tenantID, func(txCtx context.Context, tx pgx.Tx) error {
		q := sqlc.New(tx)
		row, qErr := q.GetTenantQuotaAndStatus(txCtx, pgtype.UUID{Bytes: tenantID, Valid: true})
		if qErr != nil {
			if errors.Is(qErr, pgx.ErrNoRows) {
				return ErrTenantNotFound
			}
			return fmt.Errorf("entitlements: falha ao consultar cota de storage do tenant: %w", qErr)
		}
		if len(row.PlanLimitsJson) > 0 {
			if uErr := json.Unmarshal(row.PlanLimitsJson, &limits); uErr != nil {
				return fmt.Errorf("entitlements: falha ao decodificar plan_limits_json: %w", uErr)
			}
		}
		storageUsedBytes = row.StorageUsedBytes
		return nil
	})
	if err != nil {
		return err
	}
	return EvaluateStorageQuota(limits.MaxStorageBytes, storageUsedBytes, deltaBytes, category)
}

// GetUsage retorna os contadores agregados reais do tenant sob WithTenantTx.
func (c *PostgresLimitChecker) GetUsage(ctx context.Context, tenantID uuid.UUID) (TenantUsage, error) {
	_, usage, err := c.loadLimitsAndUsage(ctx, tenantID)
	if err != nil {
		return TenantUsage{}, err
	}
	return usage, nil
}

func (c *PostgresLimitChecker) loadLimitsAndUsage(ctx context.Context, tenantID uuid.UUID) (PlanLimits, TenantUsage, error) {
	if c == nil || c.appPool == nil {
		return PlanLimits{}, TenantUsage{}, db.ErrNilPool
	}
	var (
		limits PlanLimits
		usage  TenantUsage
	)
	err := db.WithTenantTx(ctx, c.appPool, tenantID, func(txCtx context.Context, tx pgx.Tx) error {
		q := sqlc.New(tx)
		pgTenantID := pgtype.UUID{Bytes: tenantID, Valid: true}

		tenantRow, qErr := q.GetTenantQuotaAndStatus(txCtx, pgTenantID)
		if qErr != nil {
			if errors.Is(qErr, pgx.ErrNoRows) {
				return ErrTenantNotFound
			}
			return fmt.Errorf("entitlements: falha ao consultar plano e limites do tenant: %w", qErr)
		}
		if len(tenantRow.PlanLimitsJson) > 0 {
			if uErr := json.Unmarshal(tenantRow.PlanLimitsJson, &limits); uErr != nil {
				return fmt.Errorf("entitlements: falha ao decodificar plan_limits_json: %w", uErr)
			}
		}

		loadedUsage, uErr := loadUsageCountsInTx(txCtx, q, pgTenantID, tenantRow.StorageUsedBytes)
		if uErr != nil {
			return uErr
		}
		usage = loadedUsage
		return nil
	})
	if err != nil {
		return PlanLimits{}, TenantUsage{}, err
	}
	return limits, usage, nil
}

func loadUsageCountsInTx(ctx context.Context, q *sqlc.Queries, pgTenantID pgtype.UUID, storageUsedBytes int64) (TenantUsage, error) {
	counts, err := q.GetTenantUsageCounts(ctx, pgTenantID)
	if err != nil {
		return TenantUsage{}, fmt.Errorf("entitlements: falha ao consultar contadores de uso do tenant: %w", err)
	}
	return TenantUsage{
		ActiveDentists:   counts.ActiveDentists,
		ActiveUsers:      counts.ActiveUsers,
		ActiveUnits:      counts.ActiveUnits,
		StorageUsedBytes: storageUsedBytes,
	}, nil
}

func intPtrToInt64Ptr(v *int) *int64 {
	if v == nil {
		return nil
	}
	converted := int64(*v)
	return &converted
}
