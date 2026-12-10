package ratelimit

import (
	"context"
	"errors"
	"time"
)

var errNotImplemented = errors.New("not implemented")

// MemoryLimiter implementa Limiter em memória (burst shield local por instância usando apenas stdlib).
type MemoryLimiter struct {
	now func() time.Time
}

// NewMemoryLimiter constrói um burst shield em memória com relógio injetável para testes determinísticos.
func NewMemoryLimiter(now func() time.Time) *MemoryLimiter {
	if now == nil {
		now = time.Now
	}
	return &MemoryLimiter{now: now}
}

// Allow avalia se a chave ainda possui cota disponível na janela informada.
func (m *MemoryLimiter) Allow(_ context.Context, _ string, _ int, _ time.Duration) (Decision, error) {
	return Decision{}, errNotImplemented
}
