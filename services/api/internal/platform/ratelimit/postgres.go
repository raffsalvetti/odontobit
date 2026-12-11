package ratelimit

import (
	"context"
	"errors"
	"fmt"
	"time"

	"github.com/jackc/pgx/v5/pgtype"
	"github.com/jackc/pgx/v5/pgxpool"

	"github.com/raffsalvetti/odontobit/services/api/internal/platform/db/sqlc"
)

// ErrNilPool indica PostgresLimiter construído sem pool PostgreSQL válido.
var ErrNilPool = errors.New("ratelimit: pool PostgreSQL não inicializado")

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
func (p *PostgresLimiter) Allow(ctx context.Context, key string, limit int, window time.Duration) (Decision, error) {
	if ctx != nil {
		if err := ctx.Err(); err != nil {
			return Decision{}, err
		}
	}
	if p == nil || p.pool == nil {
		return Decision{}, ErrNilPool
	}
	if limit <= 0 || window <= 0 {
		return Decision{
			Allowed:    false,
			Remaining:  0,
			RetryAfter: time.Second,
		}, nil
	}

	now := p.now().UTC()
	windowStart := now.Truncate(window)
	expiresAt := windowStart.Add(window)

	row, err := sqlc.New(p.pool).IncrementRateLimitBucket(ctx, sqlc.IncrementRateLimitBucketParams{
		BucketKey:   key,
		WindowStart: pgtype.Timestamptz{Time: windowStart, Valid: true},
		ExpiresAt:   pgtype.Timestamptz{Time: expiresAt, Valid: true},
	})
	if err != nil {
		return Decision{}, fmt.Errorf("ratelimit: falha ao atualizar rate_limit_buckets: %w", err)
	}

	hits := int(row.Hits)
	if hits > limit {
		resetAt := expiresAt
		if row.ExpiresAt.Valid {
			resetAt = row.ExpiresAt.Time.UTC()
		}
		retryAfter := resetAt.Sub(now)
		if retryAfter <= 0 {
			retryAfter = time.Second
		}
		return Decision{
			Allowed:    false,
			Remaining:  0,
			RetryAfter: retryAfter,
		}, nil
	}

	return Decision{
		Allowed:   true,
		Remaining: limit - hits,
	}, nil
}

// PruneExpired remove apenas buckets expirados em rate_limit_buckets, preservando janelas ativas.
func (p *PostgresLimiter) PruneExpired(ctx context.Context) (int64, error) {
	if ctx != nil {
		if err := ctx.Err(); err != nil {
			return 0, err
		}
	}
	if p == nil || p.pool == nil {
		return 0, ErrNilPool
	}

	deleted, err := sqlc.New(p.pool).PruneExpiredRateLimitBuckets(
		ctx,
		pgtype.Timestamptz{Time: p.now().UTC(), Valid: true},
	)
	if err != nil {
		return 0, fmt.Errorf("ratelimit: falha ao limpar buckets expirados: %w", err)
	}
	return deleted, nil
}
