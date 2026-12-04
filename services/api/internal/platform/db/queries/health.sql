-- name: CheckHealth :one
SELECT 1::int AS ok;

-- name: CurrentTenantID :one
SELECT COALESCE(current_setting('app.tenant_id', true), '')::text AS tenant_id;
