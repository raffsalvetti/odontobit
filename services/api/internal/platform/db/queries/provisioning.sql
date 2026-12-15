-- name: GetProvisioningRequestByKey :one
SELECT idempotency_key, onboarding_id, tenant_id, status, payload_json, created_at, updated_at
FROM provisioning_requests
WHERE idempotency_key = $1;

-- name: InsertProvisioningRequestPending :execrows
INSERT INTO provisioning_requests (
    idempotency_key, onboarding_id, tenant_id, status, payload_json, created_at, updated_at
) VALUES (
    $1, $2, NULL, 'PENDING', $3, $4, $4
)
ON CONFLICT (idempotency_key) DO NOTHING;

-- name: MarkProvisioningRequestDBProvisioned :exec
UPDATE provisioning_requests
SET tenant_id = $2,
    status = 'DB_PROVISIONED',
    payload_json = $3,
    updated_at = $4
WHERE idempotency_key = $1;

-- name: MarkProvisioningRequestCompleted :exec
UPDATE provisioning_requests
SET status = 'COMPLETED',
    updated_at = $2
WHERE idempotency_key = $1;

-- name: ListProvisioningRequests :many
SELECT idempotency_key, onboarding_id, tenant_id, status, payload_json, created_at, updated_at
FROM provisioning_requests
WHERE (sqlc.narg(status)::text IS NULL OR status = sqlc.narg(status)::text)
ORDER BY created_at DESC, idempotency_key DESC
LIMIT sqlc.arg(page_limit)::bigint OFFSET sqlc.arg(page_offset)::bigint;

-- name: InsertTenant :exec
INSERT INTO tenants (
    id, slug, plan_code, plan_limits_json, billing_provider, billing_subscription_id,
    storage_used_bytes, status, entity_type,
    country_code, default_locale, currency_code, data_region, password_policy_json,
    password_expiration_days, version, created_at, updated_at
) VALUES (
    $1, $2, $3, $4, $5, $6,
    0, $7, $8,
    $9, $10, $11, $12, $13,
    NULL, 1, $14, $14
);

-- name: UpdateTenantStatusAdmin :execrows
UPDATE tenants
SET status = $2,
    version = version + 1,
    updated_at = $3
WHERE id = $1;

-- name: FindUserTenantByFirebaseUIDOrEmail :many
SELECT tenant_id, id, firebase_uid, email
FROM users
WHERE firebase_uid = $1 OR lower(email) = lower($2)
LIMIT 5;

-- name: InsertUnit :exec
INSERT INTO units (
    tenant_id, id, name, is_default, timezone,
    slot_minutes, default_appt_minutes, inactivity_timeout_min, operating_hours_json,
    status, version, created_at, updated_at
) VALUES (
    $1, $2, $3, $4, $5,
    30, 30, 30, '{}'::jsonb,
    'ACTIVE', 1, $6, $6
);

-- name: InsertClinicProfile :exec
INSERT INTO clinic_profiles (
    tenant_id, unit_id, legal_name, trade_name, tax_id, tax_id_type,
    address_json, country_metadata_json, contacts_json,
    logo_size_bytes, logo_mono_size_bytes, version, created_at, updated_at
) VALUES (
    $1, $2, $3, $4, $5, $6,
    '{}'::jsonb, '{}'::jsonb, '{}'::jsonb,
    0, 0, 1, $7, $7
);

-- name: InsertTenantEntitlement :exec
INSERT INTO tenant_entitlements (
    tenant_id, module_code, contracted_enabled, operational_enabled, limits_json, updated_at
) VALUES (
    $1, $2, true, true, '{}'::jsonb, $3
);

-- name: InsertRole :exec
INSERT INTO roles (
    tenant_id, id, code, name, is_system, data_scope, can_view_clinical_data,
    version, created_at, updated_at
) VALUES (
    $1, $2, $3, $4, $5, $6, $7,
    1, $8, $8
);

-- name: InsertRolePermission :exec
INSERT INTO role_permissions (
    tenant_id, role_id, module_code, resource, action
) VALUES (
    $1, $2, $3, $4, $5
);

-- name: InsertUser :exec
INSERT INTO users (
    tenant_id, id, firebase_uid, role_id, default_unit_id,
    full_name, display_name, national_id_type, national_id, national_id_normalized,
    email, is_dentist, status, invite_sent_at, activated_at, password_changed_at, version, created_at
) VALUES (
    $1, $2, $3, $4, $5,
    $6, $7, $8, $9, $10,
    $11, $12, $13, $14, $15, $16, 1, $17
);

-- name: InsertUserUnit :exec
INSERT INTO user_units (
    tenant_id, user_id, unit_id, created_at
) VALUES (
    $1, $2, $3, $4
);

-- name: InsertDentistProfile :exec
INSERT INTO dentist_profiles (
    tenant_id, user_id, license_authority, license_region, license_number, license_formatted,
    specialties_json, default_duration_min, country_metadata_json, created_at, updated_at
) VALUES (
    $1, $2, $3, $4, $5, $6,
    '[]'::jsonb, 30, '{}'::jsonb, $7, $7
);

-- name: InsertTenantLegalAcceptance :exec
INSERT INTO tenant_legal_acceptances (
    tenant_id, id, document_type, document_version, document_sha256,
    accepted_by_user_id, accepted_at, ip_address, user_agent
) VALUES (
    $1, $2, $3, $4, $5,
    $6, $7, $8, $9
);

-- name: InsertPlatformAdminAuditLog :exec
INSERT INTO platform_admin_audit_logs (
    id, timestamp_utc, operator_email, target_tenant_id, action_type,
    payload_summary_json, reason, ip_address
) VALUES (
    $1, $2, $3, $4, $5,
    $6, $7, $8
);

-- name: CountTenants :one
SELECT count(*)::bigint AS total
FROM tenants;

-- name: ListTenantsAdmin :many
SELECT
    t.id,
    t.slug,
    t.status,
    t.entity_type,
    t.plan_code,
    t.plan_limits_json,
    t.billing_provider,
    t.billing_subscription_id,
    t.storage_used_bytes,
    t.country_code,
    t.default_locale,
    t.currency_code,
    t.data_region,
    t.created_at,
    (SELECT count(*)::bigint FROM units u WHERE u.tenant_id = t.id) AS units_count,
    (SELECT count(*)::bigint FROM users usr WHERE usr.tenant_id = t.id) AS users_count
FROM tenants t
ORDER BY t.created_at DESC, t.id DESC
LIMIT sqlc.arg(page_limit)::bigint OFFSET sqlc.arg(page_offset)::bigint;

-- name: GetTenantAdmin :one
SELECT
    t.id,
    t.slug,
    t.status,
    t.entity_type,
    t.plan_code,
    t.plan_limits_json,
    t.billing_provider,
    t.billing_subscription_id,
    t.storage_used_bytes,
    t.country_code,
    t.default_locale,
    t.currency_code,
    t.data_region,
    t.created_at,
    (SELECT count(*)::bigint FROM units u WHERE u.tenant_id = t.id) AS units_count,
    (SELECT count(*)::bigint FROM users usr WHERE usr.tenant_id = t.id) AS users_count
FROM tenants t
WHERE t.id = $1;

-- name: ListTenantEnabledModules :many
SELECT module_code
FROM tenant_entitlements
WHERE tenant_id = $1
  AND contracted_enabled = true
  AND operational_enabled = true
ORDER BY module_code ASC;

-- name: ListTenantLegalAcceptances :many
SELECT document_type, document_version, accepted_at
FROM tenant_legal_acceptances
WHERE tenant_id = $1
ORDER BY accepted_at ASC, id ASC;

-- name: ClaimInternalIdempotencyKey :execrows
INSERT INTO internal_idempotency_keys (
    route_key, idempotency_key, request_hash, status, locked_until, created_at, expires_at
) VALUES (
    $1, $2, $3, 'IN_PROGRESS', $4, $5, $6
)
ON CONFLICT (route_key, idempotency_key) DO NOTHING;

-- name: GetInternalIdempotencyKeyForUpdate :one
SELECT route_key, idempotency_key, request_hash, status, status_code, response_body_json, locked_until, created_at, completed_at, expires_at
FROM internal_idempotency_keys
WHERE route_key = $1 AND idempotency_key = $2
FOR UPDATE;

-- name: ReclaimInternalIdempotencyKey :exec
UPDATE internal_idempotency_keys
SET status = 'IN_PROGRESS',
    locked_until = $3
WHERE route_key = $1 AND idempotency_key = $2;

-- name: CompleteInternalIdempotencyKey :exec
UPDATE internal_idempotency_keys
SET status = 'COMPLETED',
    status_code = $3,
    response_body_json = $4,
    locked_until = NULL,
    completed_at = $5
WHERE route_key = $1 AND idempotency_key = $2;

-- name: FailInternalIdempotencyKey :exec
UPDATE internal_idempotency_keys
SET status = 'FAILED',
    status_code = $3,
    locked_until = NULL
WHERE route_key = $1 AND idempotency_key = $2;
