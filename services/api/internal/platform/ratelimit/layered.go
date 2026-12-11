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
func (l *LayeredLimiter) Allow(_ context.Context, _ string, _ int, _ time.Duration) (Decision, error) {
	return Decision{}, ErrNotImplemented
}
