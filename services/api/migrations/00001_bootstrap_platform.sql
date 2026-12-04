-- +goose Up
-- +goose StatementBegin
-- Função auxiliar canônica para políticas RLS fail-closed (ADR-0002).
-- NULLIF(..., '') evita erro de cast para uuid quando a GUC é limpa para string vazia.
CREATE OR REPLACE FUNCTION app_current_tenant_id()
RETURNS uuid
LANGUAGE sql
STABLE
AS $$
    SELECT NULLIF(current_setting('app.tenant_id', true), '')::uuid;
$$;

REVOKE ALL ON FUNCTION app_current_tenant_id() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION app_current_tenant_id() TO odontobit_app, odontobit_provisioner;
-- +goose StatementEnd

-- +goose Down
-- +goose StatementBegin
DROP FUNCTION IF EXISTS app_current_tenant_id();
-- +goose StatementEnd
