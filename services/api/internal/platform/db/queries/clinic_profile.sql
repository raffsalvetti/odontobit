-- name: GetClinicProfileByUnit :one
SELECT
    cp.tenant_id,
    cp.unit_id,
    cp.legal_name,
    cp.trade_name,
    cp.tax_id,
    cp.tax_id_type,
    cp.health_facility_reg,
    cp.sanitary_license_num,
    cp.sanitary_license_expires_at,
    cp.technical_director_user_id,
    cp.address_json,
    cp.country_metadata_json,
    cp.contacts_json,
    cp.logo_gcs_path,
    cp.logo_size_bytes,
    cp.logo_mono_gcs_path,
    cp.logo_mono_size_bytes,
    cp.primary_color,
    cp.footer_text,
    cp.version AS profile_version,
    t.entity_type,
    t.plan_limits_json,
    t.storage_used_bytes,
    coalesce(nullif(u.country_code, ''), t.country_code)::text AS effective_country_code
FROM clinic_profiles cp
JOIN tenants t ON t.id = cp.tenant_id
JOIN units u ON u.tenant_id = cp.tenant_id AND u.id = cp.unit_id
WHERE cp.tenant_id = $1
  AND cp.unit_id = $2
  AND u.status = 'ACTIVE';

-- name: GetClinicProfileByUnitForUpdate :one
SELECT
    cp.tenant_id,
    cp.unit_id,
    cp.legal_name,
    cp.trade_name,
    cp.tax_id,
    cp.tax_id_type,
    cp.health_facility_reg,
    cp.sanitary_license_num,
    cp.sanitary_license_expires_at,
    cp.technical_director_user_id,
    cp.address_json,
    cp.country_metadata_json,
    cp.contacts_json,
    cp.logo_gcs_path,
    cp.logo_size_bytes,
    cp.logo_mono_gcs_path,
    cp.logo_mono_size_bytes,
    cp.primary_color,
    cp.footer_text,
    cp.version AS profile_version,
    t.entity_type,
    t.plan_limits_json,
    t.storage_used_bytes,
    coalesce(nullif(u.country_code, ''), t.country_code)::text AS effective_country_code
FROM clinic_profiles cp
JOIN tenants t ON t.id = cp.tenant_id
JOIN units u ON u.tenant_id = cp.tenant_id AND u.id = cp.unit_id
WHERE cp.tenant_id = $1
  AND cp.unit_id = $2
  AND u.status = 'ACTIVE'
FOR UPDATE OF cp, t;

-- name: ListEligibleTechnicalDirectors :many
SELECT
    u.id AS user_id,
    u.full_name,
    dp.license_authority,
    dp.license_region,
    dp.license_number,
    dp.license_formatted
FROM users u
JOIN dentist_profiles dp
  ON dp.tenant_id = u.tenant_id
 AND dp.user_id = u.id
WHERE u.tenant_id = $1
  AND u.status = 'ACTIVE'
  AND u.is_dentist = true
ORDER BY u.full_name ASC, u.id ASC;

-- name: GetTechnicalDirectorCandidate :one
SELECT
    u.id AS user_id,
    u.full_name,
    u.is_dentist,
    u.status,
    dp.license_authority,
    dp.license_region,
    dp.license_number,
    dp.license_formatted
FROM users u
LEFT JOIN dentist_profiles dp
  ON dp.tenant_id = u.tenant_id
 AND dp.user_id = u.id
WHERE u.tenant_id = $1
  AND u.id = $2;

-- name: UpdateClinicProfile :one
UPDATE clinic_profiles
SET legal_name = $3,
    trade_name = $4,
    tax_id = sqlc.narg(tax_id)::text,
    tax_id_type = sqlc.narg(tax_id_type)::text,
    health_facility_reg = sqlc.narg(health_facility_reg)::text,
    sanitary_license_num = sqlc.narg(sanitary_license_num)::text,
    sanitary_license_expires_at = sqlc.narg(sanitary_license_expires_at)::date,
    technical_director_user_id = sqlc.narg(technical_director_user_id)::uuid,
    address_json = $5,
    country_metadata_json = $6,
    contacts_json = $7,
    primary_color = sqlc.narg(primary_color)::text,
    footer_text = sqlc.narg(footer_text)::text,
    version = version + 1,
    updated_at = $8
WHERE tenant_id = $1
  AND unit_id = $2
RETURNING version;

-- name: UpdateTenantEntityType :exec
UPDATE tenants
SET entity_type = $2,
    version = version + 1,
    updated_at = $3
WHERE id = $1;

-- name: UpdateClinicPrimaryLogo :one
UPDATE clinic_profiles
SET logo_gcs_path = $3,
    logo_size_bytes = $4,
    version = version + 1,
    updated_at = $5
WHERE tenant_id = $1
  AND unit_id = $2
RETURNING version;

-- name: UpdateClinicMonoLogo :one
UPDATE clinic_profiles
SET logo_mono_gcs_path = $3,
    logo_mono_size_bytes = $4,
    version = version + 1,
    updated_at = $5
WHERE tenant_id = $1
  AND unit_id = $2
RETURNING version;

-- name: ApplyTenantStorageDelta :one
UPDATE tenants
SET storage_used_bytes = GREATEST(0, storage_used_bytes + sqlc.arg(delta_bytes)::bigint),
    updated_at = $2
WHERE id = $1
RETURNING storage_used_bytes;
