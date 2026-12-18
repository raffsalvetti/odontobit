-- name: GetUnitAndTenantLocalization :one
SELECT
    u.id AS unit_id,
    u.is_default,
    u.version AS unit_version,
    coalesce(nullif(u.country_code, ''), t.country_code)::text AS effective_country_code,
    coalesce(nullif(u.locale, ''), t.default_locale)::text AS effective_locale,
    coalesce(nullif(u.currency_code, ''), t.currency_code)::text AS effective_currency_code,
    u.timezone AS effective_timezone,
    t.data_region,
    t.country_code AS tenant_country_code,
    t.default_locale AS tenant_default_locale,
    t.currency_code AS tenant_currency_code
FROM units u
JOIN tenants t ON t.id = u.tenant_id
WHERE u.tenant_id = $1
  AND u.id = $2
  AND u.status = 'ACTIVE';

-- name: GetUnitAndTenantLocalizationForUpdate :one
SELECT
    u.id AS unit_id,
    u.is_default,
    u.version AS unit_version,
    coalesce(nullif(u.country_code, ''), t.country_code)::text AS effective_country_code,
    coalesce(nullif(u.locale, ''), t.default_locale)::text AS effective_locale,
    coalesce(nullif(u.currency_code, ''), t.currency_code)::text AS effective_currency_code,
    u.timezone AS effective_timezone,
    t.data_region,
    t.country_code AS tenant_country_code,
    t.default_locale AS tenant_default_locale,
    t.currency_code AS tenant_currency_code
FROM units u
JOIN tenants t ON t.id = u.tenant_id
WHERE u.tenant_id = $1
  AND u.id = $2
  AND u.status = 'ACTIVE'
FOR UPDATE OF u, t;

-- name: UpdateUnitLocalization :one
UPDATE units
SET country_code = $3,
    locale = $4,
    currency_code = $5,
    timezone = $6,
    version = version + 1,
    updated_at = $7
WHERE tenant_id = $1
  AND id = $2
RETURNING version;

-- name: UpdateTenantDefaultLocalization :exec
UPDATE tenants
SET country_code = $2,
    default_locale = $3,
    currency_code = $4,
    version = version + 1,
    updated_at = $5
WHERE id = $1;

-- name: UpsertTenantLocalizationModuleEntitlement :exec
INSERT INTO tenant_entitlements (
    tenant_id, module_code, contracted_enabled, operational_enabled, limits_json, valid_until, updated_at
) VALUES (
    $1, $2, true, true, '{}'::jsonb, NULL, $3
)
ON CONFLICT (tenant_id, module_code)
DO UPDATE SET
    contracted_enabled = true,
    operational_enabled = true,
    updated_at = EXCLUDED.updated_at;

-- name: CountActiveUnitsResolvingToCountry :one
SELECT count(*)::bigint
FROM units u
JOIN tenants t ON t.id = u.tenant_id
WHERE u.tenant_id = $1
  AND u.status = 'ACTIVE'
  AND upper(coalesce(nullif(u.country_code, ''), t.country_code)) = upper(sqlc.arg(country_code)::text);

-- name: DeactivateTenantLocalizationModuleEntitlement :exec
UPDATE tenant_entitlements
SET operational_enabled = false,
    updated_at = $3
WHERE tenant_id = $1
  AND module_code = $2;

-- name: UpdateUserPreferredLocale :execrows
UPDATE users
SET preferred_locale = sqlc.narg(preferred_locale)::text,
    version = version + 1
WHERE tenant_id = $1
  AND id = $2;
