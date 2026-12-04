package inline

import (
	"context"
	"errors"
	"fmt"
	"sync"
	"time"

	"github.com/raffsalvetti/odontobit/services/api/internal/platform/tasks"
)

var ErrUnknownTask = errors.New("tasks/inline: handler não registrado")

// Enqueuer executa tarefas localmente em processo com retentativa controlada para erros transitórios.
type Enqueuer struct {
	mu          sync.RWMutex
	maxAttempts int
	backoff     time.Duration
	handlers    map[string]tasks.Handler
}

// New cria um Enqueuer inline para APP_ENV=local.
func New(maxAttempts int, backoff time.Duration) *Enqueuer {
	if maxAttempts < 1 {
		maxAttempts = 1
	}
	return &Enqueuer{
		maxAttempts: maxAttempts,
		backoff:     backoff,
		handlers:    make(map[string]tasks.Handler),
	}
}

// Register associa um nome de tarefa ao seu handler local.
func (e *Enqueuer) Register(taskName string, handler tasks.Handler) {
	e.mu.Lock()
	defer e.mu.Unlock()
	e.handlers[taskName] = handler
}

// Enqueue despacha a tarefa localmente aplicando retentativas em falhas transitórias.
func (e *Enqueuer) Enqueue(ctx context.Context, task tasks.Task) error {
	e.mu.RLock()
	handler, ok := e.handlers[task.Name]
	e.mu.RUnlock()
	if !ok {
		return fmt.Errorf("%w: %s", ErrUnknownTask, task.Name)
	}

	var lastErr error
	for attempt := 1; attempt <= e.maxAttempts; attempt++ {
		if err := ctx.Err(); err != nil {
			return err
		}
		err := handler(ctx, task)
		if err == nil {
			return nil
		}
		lastErr = err

		if attempt < e.maxAttempts && e.backoff > 0 {
			timer := time.NewTimer(e.backoff)
			select {
			case <-ctx.Done():
				timer.Stop()
				return ctx.Err()
			case <-timer.C:
			}
		}
	}

	return fmt.Errorf("tasks/inline: tarefa %q falhou após %d tentativas: %w", task.Name, e.maxAttempts, lastErr)
}
