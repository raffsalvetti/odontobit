package ratelimit

import (
	"context"
	"errors"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"
)

// ErrNotImplemented indica stub de contrato no estágio Red.
var ErrNotImplemented = errors.New("ratelimit: not implemented")

// PostgresLimiter implementa Limiter distribuído sobre a UNLOGGED TABLE rate_limit_buckets (ADR-0009).
type PostgresLimiter struct {
	pool *pgxpool.Pool
	now  func() time.Time
}

// NewPostgresLimiter constrói um limiter distribuído apoiado no PostgreSQL com relógio injetável.
func NewPostgresLimiter(pool *pgxpool.Pool, now func() time.Time) *PostgresLimiter {
	if now == nil {
		now = time.Now
	}
	return &PostgresLimiter{
		pool: pool,
		now:  now,
	}
}

// Allow avalia e incrementa atomicamente a cota distribuída na janela fixa.
func (p *PostgresLimiter) Allow(_ context.Context, _ string, _ int, _ time.Duration) (Decision, error) {
	return Decision{}, ErrNotImplemented
}

// PruneExpired remove apenas buckets expirados em rate_limit_buckets, preservando janelas ativas.
func (p *PostgresLimiter) PruneExpired(_ context.Context) (int64, error) {
	return 0, ErrNotImplemented
}
