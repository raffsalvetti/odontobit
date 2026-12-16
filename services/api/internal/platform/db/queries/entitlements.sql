-- name: GetTenantQuotaAndStatus :one
SELECT id, plan_code, plan_limits_json, status, storage_used_bytes
FROM tenants
WHERE id = $1;

-- name: GetTenantForEntitlementsUpdate :one
SELECT id, plan_code, plan_limits_json, status, storage_used_bytes
FROM tenants
WHERE id = $1
FOR UPDATE;

-- name: GetTenantUsageCounts :one
SELECT
    (SELECT count(*)::bigint FROM users u WHERE u.tenant_id = sqlc.arg(tenant_id) AND u.is_dentist = true AND u.status IN ('ACTIVE', 'INVITED')) AS active_dentists,
    (SELECT count(*)::bigint FROM users u WHERE u.tenant_id = sqlc.arg(tenant_id) AND u.status IN ('ACTIVE', 'INVITED')) AS active_users,
    (SELECT count(*)::bigint FROM units un WHERE un.tenant_id = sqlc.arg(tenant_id) AND un.status = 'ACTIVE') AS active_units;

-- name: ListTenantEntitlements :many
SELECT module_code, contracted_enabled, operational_enabled, limits_json, valid_until, updated_at
FROM tenant_entitlements
WHERE tenant_id = $1
ORDER BY module_code ASC;

-- name: ListTenantEntitlementsForUpdate :many
SELECT module_code, contracted_enabled, operational_enabled, limits_json, valid_until, updated_at
FROM tenant_entitlements
WHERE tenant_id = $1
ORDER BY module_code ASC
FOR UPDATE;

-- name: UpdateTenantPlanAndStatus :exec
UPDATE tenants
SET plan_code = $2,
    plan_limits_json = $3,
    status = $4,
    version = version + 1,
    updated_at = $5
WHERE id = $1;

-- name: UpsertTenantEntitlement :exec
INSERT INTO tenant_entitlements (
    tenant_id, module_code, contracted_enabled, operational_enabled, limits_json, valid_until, updated_at
) VALUES (
    $1, $2, $3, true, $4, $5, $6
)
ON CONFLICT (tenant_id, module_code)
DO UPDATE SET
    contracted_enabled = EXCLUDED.contracted_enabled,
    limits_json = CASE
        WHEN sqlc.arg(update_limits)::boolean THEN EXCLUDED.limits_json
        ELSE tenant_entitlements.limits_json
    END,
    valid_until = CASE
        WHEN sqlc.arg(update_valid_until)::boolean THEN EXCLUDED.valid_until
        ELSE tenant_entitlements.valid_until
    END,
    updated_at = EXCLUDED.updated_at;

-- name: InsertTenantAuditLog :exec
INSERT INTO audit_logs (
    tenant_id, id, unit_id, timestamp_utc,
    actor_user_id, actor_name, actor_role, module_code,
    action_type, entity_type, entity_id,
    before_state_json, after_state_json, ip_address, user_agent, justification
) VALUES (
    $1, $2, $3, $4,
    $5, $6, $7, $8,
    $9, $10, $11,
    $12, $13, $14, $15, $16
);
