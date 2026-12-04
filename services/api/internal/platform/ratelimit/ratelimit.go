package ratelimit

import (
	"context"
	"time"
)

// Decision representa o resultado de uma verificação de limite de taxa (ADR-0009).
type Decision struct {
	Allowed    bool
	Remaining  int
	RetryAfter time.Duration
}

// Limiter define o contrato plugável de rate limiting distribuído.
type Limiter interface {
	Allow(ctx context.Context, key string, limit int, window time.Duration) (Decision, error)
}
