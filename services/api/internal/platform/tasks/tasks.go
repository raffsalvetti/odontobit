package tasks

import "context"

// Task representa uma unidade de trabalho assíncrona idempotente (Cloud Tasks em prod, inline em dev).
type Task struct {
	Name           string
	IdempotencyKey string
	PathParams     map[string]string
	Payload        []byte
}

// Handler executa o processamento de uma tarefa enfileirada.
type Handler func(ctx context.Context, task Task) error

// Enqueuer abstrai o enfileiramento assíncrono (ADR-0001).
type Enqueuer interface {
	Enqueue(ctx context.Context, task Task) error
}
