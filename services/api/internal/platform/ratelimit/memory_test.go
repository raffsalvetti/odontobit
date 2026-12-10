package ratelimit_test

import (
	"context"
	"fmt"
	"sync"
	"sync/atomic"
	"testing"
	"time"

	"github.com/raffsalvetti/odontobit/services/api/internal/platform/ratelimit"
)

func TestMemoryLimiterConcurrencyAndReset(t *testing.T) {
	now := time.Date(2026, 12, 10, 12, 0, 0, 0, time.UTC)
	var mu sync.Mutex
	limiter := ratelimit.NewMemoryLimiter(func() time.Time {
		mu.Lock()
		defer mu.Unlock()
		return now
	})

	const (
		limit      = 5
		goroutines = 20
	)

	var (
		allowed atomic.Int32
		blocked atomic.Int32
		wg      sync.WaitGroup
	)
	wg.Add(goroutines)
	for range goroutines {
		go func() {
			defer wg.Done()
			dec, err := limiter.Allow(context.Background(), "ip:198.51.100.1", limit, time.Minute)
			if err != nil {
				t.Errorf("Allow retornou erro inesperado: %v", err)
				return
			}
			if dec.Allowed {
				allowed.Add(1)
			} else {
				blocked.Add(1)
				if dec.RetryAfter <= 0 {
					t.Errorf("esperava RetryAfter > 0 quando bloqueado, obteve %v", dec.RetryAfter)
				}
			}
		}()
	}
	wg.Wait()

	if allowed.Load() != limit {
		t.Fatalf("allowed=%d, esperava %d", allowed.Load(), limit)
	}
	if blocked.Load() != goroutines-limit {
		t.Fatalf("blocked=%d, esperava %d", blocked.Load(), goroutines-limit)
	}

	mu.Lock()
	now = now.Add(61 * time.Second)
	mu.Unlock()

	dec, err := limiter.Allow(context.Background(), "ip:198.51.100.1", limit, time.Minute)
	if err != nil {
		t.Fatalf("Allow após janela retornou erro: %v", err)
	}
	if !dec.Allowed || dec.Remaining != limit-1 {
		t.Fatalf("esperava Allowed=true e Remaining=%d após janela, obteve %+v", limit-1, dec)
	}
}

func TestMemoryLimiterCancelledContextAndInvalidConfig(t *testing.T) {
	limiter := ratelimit.NewMemoryLimiter(nil)

	ctx, cancel := context.WithCancel(context.Background())
	cancel()
	if _, err := limiter.Allow(ctx, "k", 10, time.Minute); err == nil {
		t.Fatal("esperava erro com contexto cancelado")
	}

	dec, err := limiter.Allow(context.Background(), "k", 0, time.Minute)
	if err != nil {
		t.Fatalf("Allow com limit=0 retornou erro inesperado: %v", err)
	}
	if dec.Allowed {
		t.Fatalf("esperava Allowed=false para limit=0, obteve %+v", dec)
	}

	for i := range 25 {
		d, aErr := limiter.Allow(context.Background(), fmt.Sprintf("key-%d", i), 1, time.Minute)
		if aErr != nil || !d.Allowed {
			t.Fatalf("chave %d deveria ser permitida, obteve dec=%+v err=%v", i, d, aErr)
		}
	}
}
