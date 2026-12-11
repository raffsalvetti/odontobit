package ratelimit

import (
	"context"
	"time"
)

// LayeredLimiter compõe burst shield local (memória) com limiter distribuído (PostgreSQL) — ADR-0009.
type LayeredLimiter struct {
	local       Limiter
	distributed Limiter
}

// NewLayeredLimiter cria um limiter em duas camadas (local -> distribuído).
func NewLayeredLimiter(local, distributed Limiter) *LayeredLimiter {
	return &LayeredLimiter{
		local:       local,
		distributed: distributed,
	}
}

// Allow avalia primeiro o burst shield local e, quando permitido, o contador distribuído.
func (l *LayeredLimiter) Allow(ctx context.Context, key string, limit int, window time.Duration) (Decision, error) {
	if l == nil {
		return Decision{Allowed: true, Remaining: limit}, nil
	}

	var localDecision Decision
	if l.local != nil {
		dec, err := l.local.Allow(ctx, key, limit, window)
		if err != nil {
			return Decision{}, err
		}
		if !dec.Allowed {
			return dec, nil
		}
		localDecision = dec
	}

	if l.distributed != nil {
		return l.distributed.Allow(ctx, key, limit, window)
	}

	return localDecision, nil
}
