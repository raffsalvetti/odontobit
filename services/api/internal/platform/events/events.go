package events

import (
	"context"

	"github.com/jackc/pgx/v5"
)

// Event representa um evento síncrono/transacional interno entre módulos (ADR-0004).
type Event interface {
	Name() string
}

// Handler processa um evento de domínio dentro da mesma pgx.Tx do emissor.
type Handler func(ctx context.Context, tx pgx.Tx, event Event) error

// Bus despacha eventos internos síncronos preservando atomicidade e RLS.
type Bus interface {
	Subscribe(eventName string, handler Handler)
	Publish(ctx context.Context, tx pgx.Tx, event Event) error
}
