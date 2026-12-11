-- name: IncrementRateLimitBucket :one
INSERT INTO rate_limit_buckets (bucket_key, window_start, hits, expires_at)
VALUES ($1, $2, 1, $3)
ON CONFLICT (bucket_key, window_start)
DO UPDATE SET
    hits = rate_limit_buckets.hits + 1,
    expires_at = GREATEST(rate_limit_buckets.expires_at, EXCLUDED.expires_at)
RETURNING hits, expires_at;

-- name: PruneExpiredRateLimitBuckets :execrows
DELETE FROM rate_limit_buckets
WHERE expires_at <= $1;
