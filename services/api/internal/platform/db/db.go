package db

import (
	"context"
	"errors"
	"fmt"
	"strconv"
	"strings"
	"time"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgtype"
	"github.com/jackc/pgx/v5/pgxpool"

	"github.com/raffsalvetti/odontobit/services/api/internal/platform/db/sqlc"
)

const (
	AppStatementTimeout             = 15 * time.Second
	AppIdleInTransactionSessTimeout = 30 * time.Second
)

var (
	ErrEmptyTenantID    = errors.New("db: tenant_id obrigatório para transação multi-tenant")
	ErrEmptySequenceKey = errors.New("db: sequence_key obrigatória para sequência por tenant")
	ErrNilPool          = errors.New("db: pool PostgreSQL não inicializado")
	ErrNotImplemented   = errors.New("db: operação não implementada")
)

// PoolConfig define parâmetros opcionais para abertura do pool odontobit_app.
type PoolConfig struct {
	MaxConns int32
}

// NewAppPool cria um pgxpool para a role odontobit_app aplicando timeouts de segurança (ADR-0002).
func NewAppPool(ctx context.Context, dsn string, opts ...PoolConfig) (*pgxpool.Pool, error) {
	return newPool(ctx, "odontobit_app", dsn, opts...)
}

func newPool(ctx context.Context, roleLabel, dsn string, opts ...PoolConfig) (*pgxpool.Pool, error) {
	poolCfg, err := pgxpool.ParseConfig(dsn)
	if err != nil {
		return nil, fmt.Errorf("db: DSN inválido (%s): %w", roleLabel, err)
	}

	if poolCfg.ConnConfig.RuntimeParams == nil {
		poolCfg.ConnConfig.RuntimeParams = make(map[string]string)
	}
	poolCfg.ConnConfig.RuntimeParams["statement_timeout"] = strconv.FormatInt(AppStatementTimeout.Milliseconds(), 10)
	poolCfg.ConnConfig.RuntimeParams["idle_in_transaction_session_timeout"] = strconv.FormatInt(AppIdleInTransactionSessTimeout.Milliseconds(), 10)

	for _, opt := range opts {
		if opt.MaxConns > 0 {
			poolCfg.MaxConns = opt.MaxConns
		}
	}

	pool, err := pgxpool.NewWithConfig(ctx, poolCfg)
	if err != nil {
		return nil, fmt.Errorf("db: falha ao criar pool %s: %w", roleLabel, err)
	}

	if err := pool.Ping(ctx); err != nil {
		pool.Close()
		return nil, fmt.Errorf("db: falha ao conectar no PostgreSQL (%s): %w", roleLabel, err)
	}

	return pool, nil
}

// WithTenantTx abre uma transação pgx.Tx e configura app.tenant_id em escopo LOCAL (ADR-0002).
// Rejeita tenantID vazio (uuid.Nil) antes de abrir conexão/transação (fail-closed).
func WithTenantTx(ctx context.Context, pool *pgxpool.Pool, tenantID uuid.UUID, fn func(ctx context.Context, tx pgx.Tx) error) (retErr error) {
	if tenantID == uuid.Nil {
		return ErrEmptyTenantID
	}
	if pool == nil {
		return ErrNilPool
	}

	tx, err := pool.Begin(ctx)
	if err != nil {
		return fmt.Errorf("db: falha ao iniciar transação: %w", err)
	}
	defer func() {
		if rbErr := tx.Rollback(ctx); rbErr != nil && !errors.Is(rbErr, pgx.ErrTxClosed) {
			retErr = errors.Join(retErr, fmt.Errorf("db: falha no rollback: %w", rbErr))
		}
	}()

	if _, err := tx.Exec(ctx, `SELECT set_config('app.tenant_id', $1, true)`, tenantID.String()); err != nil {
		return fmt.Errorf("db: falha ao definir app.tenant_id LOCAL: %w", err)
	}

	if err := fn(ctx, tx); err != nil {
		return err
	}

	if err := tx.Commit(ctx); err != nil {
		return fmt.Errorf("db: falha ao confirmar transação: %w", err)
	}

	return nil
}

// NewProvisionerPool cria um pgxpool isolado para a role odontobit_provisioner (ADR-0002, ADR-0009).
// Nunca deve ser exposto aos módulos de domínio /api/v1/*.
func NewProvisionerPool(ctx context.Context, dsn string, opts ...PoolConfig) (*pgxpool.Pool, error) {
	return newPool(ctx, "odontobit_provisioner", dsn, opts...)
}

// NextTenantSequence inicializa sob demanda e incrementa atomicamente a sequência por tenant dentro de WithTenantTx.
func NextTenantSequence(ctx context.Context, tx pgx.Tx, tenantID uuid.UUID, sequenceKey string) (int64, error) {
	if tx == nil {
		return 0, ErrNilPool
	}
	if tenantID == uuid.Nil {
		return 0, ErrEmptyTenantID
	}
	key := strings.TrimSpace(sequenceKey)
	if key == "" {
		return 0, ErrEmptySequenceKey
	}

	val, err := sqlc.New(tx).NextTenantSequence(ctx, sqlc.NextTenantSequenceParams{
		TenantID:    pgtype.UUID{Bytes: tenantID, Valid: true},
		SequenceKey: key,
	})
	if err != nil {
		return 0, fmt.Errorf("db: falha ao incrementar sequência %q do tenant: %w", key, err)
	}
	return val, nil
}
