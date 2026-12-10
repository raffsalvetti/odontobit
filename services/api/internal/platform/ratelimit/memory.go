package ratelimit

import (
	"context"
	"sync"
	"time"
)

const (
	defaultMaxBuckets    = 10_000
	defaultSweepInterval = time.Minute
)

type memoryBucket struct {
	count   int
	resetAt time.Time
}

// MemoryLimiter implementa Limiter em memória (burst shield local por instância usando apenas stdlib).
type MemoryLimiter struct {
	mu         sync.Mutex
	now        func() time.Time
	buckets    map[string]memoryBucket
	maxBuckets int
	lastSweep  time.Time
}

// NewMemoryLimiter constrói um burst shield em memória com relógio injetável para testes determinísticos.
func NewMemoryLimiter(now func() time.Time) *MemoryLimiter {
	if now == nil {
		now = time.Now
	}
	return &MemoryLimiter{
		now:        now,
		buckets:    make(map[string]memoryBucket),
		maxBuckets: defaultMaxBuckets,
	}
}

// Allow avalia se a chave ainda possui cota disponível na janela fixa informada.
func (m *MemoryLimiter) Allow(ctx context.Context, key string, limit int, window time.Duration) (Decision, error) {
	if ctx != nil {
		if err := ctx.Err(); err != nil {
			return Decision{}, err
		}
	}
	if limit <= 0 || window <= 0 {
		return Decision{
			Allowed:    false,
			Remaining:  0,
			RetryAfter: time.Second,
		}, nil
	}

	now := m.now()

	m.mu.Lock()
	defer m.mu.Unlock()

	if m.buckets == nil {
		m.buckets = make(map[string]memoryBucket)
	}
	if m.maxBuckets <= 0 {
		m.maxBuckets = defaultMaxBuckets
	}

	if m.lastSweep.IsZero() {
		m.lastSweep = now
	} else if !now.Before(m.lastSweep.Add(defaultSweepInterval)) || len(m.buckets) >= m.maxBuckets {
		m.sweepLocked(now)
	}

	bucket, exists := m.buckets[key]
	if !exists || !now.Before(bucket.resetAt) {
		if !exists && len(m.buckets) >= m.maxBuckets {
			m.evictOldestLocked()
		}
		m.buckets[key] = memoryBucket{
			count:   1,
			resetAt: now.Add(window),
		}
		return Decision{
			Allowed:   true,
			Remaining: limit - 1,
		}, nil
	}

	if bucket.count >= limit {
		retryAfter := bucket.resetAt.Sub(now)
		if retryAfter <= 0 {
			retryAfter = time.Second
		}
		return Decision{
			Allowed:    false,
			Remaining:  0,
			RetryAfter: retryAfter,
		}, nil
	}

	bucket.count++
	m.buckets[key] = bucket
	return Decision{
		Allowed:   true,
		Remaining: limit - bucket.count,
	}, nil
}

func (m *MemoryLimiter) sweepLocked(now time.Time) {
	for k, b := range m.buckets {
		if !now.Before(b.resetAt) {
			delete(m.buckets, k)
		}
	}
	m.lastSweep = now
}

func (m *MemoryLimiter) evictOldestLocked() {
	var (
		oldestKey   string
		oldestReset time.Time
		found       bool
	)
	for k, b := range m.buckets {
		if !found || b.resetAt.Before(oldestReset) {
			oldestKey = k
			oldestReset = b.resetAt
			found = true
		}
	}
	if found {
		delete(m.buckets, oldestKey)
	}
}
