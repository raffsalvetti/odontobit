-- name: NextTenantSequence :one
INSERT INTO tenant_sequences (tenant_id, sequence_key, current_value, updated_at)
VALUES ($1, $2, 1, now())
ON CONFLICT (tenant_id, sequence_key)
DO UPDATE SET
    current_value = tenant_sequences.current_value + 1,
    updated_at = now()
RETURNING current_value;
