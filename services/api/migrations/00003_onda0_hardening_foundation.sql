-- +goose Up
-- +goose StatementBegin
-- ==============================================================================
-- OdontoBit — Migration 00003: Hardening Fundacional (Onda 0)
-- Referências: docs/arquitetura/modelo-de-dados-mvp.md, ADR-0002, ADR-0003,
--              ADR-0005, ADR-0009, P0-1, P0-5, P1-3, P1-5
-- ==============================================================================

-- 1. Colunas de billing em tenants (R1.5 Comercial) + GRANT UPDATE restrito por coluna para odontobit_app.
ALTER TABLE tenants
    ADD COLUMN billing_provider TEXT,
    ADD COLUMN billing_subscription_id TEXT;

REVOKE UPDATE ON tenants FROM odontobit_app;
GRANT UPDATE (
    entity_type,
    country_code,
    default_locale,
    currency_code,
    password_policy_json,
    password_expiration_days,
    storage_used_bytes,
    version,
    updated_at
) ON tenants TO odontobit_app;

-- 2. Índices de unicidade parcial, lookup de e-mail, pruning e suporte futuro a MOD-MULTI.
CREATE UNIQUE INDEX idx_units_single_default
    ON units (tenant_id)
    WHERE is_default = true;

ALTER TABLE user_units
    ADD COLUMN role_id UUID,
    ADD CONSTRAINT fk_user_units_role
        FOREIGN KEY (tenant_id, role_id) REFERENCES roles(tenant_id, id);

ALTER TABLE clinic_rooms
    DROP CONSTRAINT IF EXISTS clinic_rooms_tenant_id_unit_id_code_key;

CREATE UNIQUE INDEX idx_clinic_rooms_active_code
    ON clinic_rooms (tenant_id, unit_id, code)
    WHERE status <> 'INACTIVE';

CREATE INDEX idx_users_lower_email
    ON users (lower(email));

CREATE INDEX idx_user_sessions_expires_at
    ON user_sessions (expires_at);

-- 3. document_verifications (RLS estrita sem USING(true)) + document_verification_events (append-only)
--    + função pública SECURITY DEFINER para verificação via QR Code sem vazar tenant_id.
DROP POLICY IF EXISTS document_verifications_app_public_select ON document_verifications;

CREATE POLICY document_verifications_app_tenant_select ON document_verifications
    FOR SELECT TO odontobit_app
    USING (tenant_id = app_current_tenant_id());

CREATE POLICY document_verifications_migrator_verify_read ON document_verifications
    FOR SELECT TO odontobit_migrator
    USING (true);

CREATE TABLE document_verification_events (
    tenant_id UUID NOT NULL REFERENCES tenants(id),
    id UUID NOT NULL,
    verification_code TEXT NOT NULL REFERENCES document_verifications(verification_code),
    event_type TEXT NOT NULL CHECK (event_type IN ('ISSUED', 'REVOKED', 'SUPERSEDED')),
    reason TEXT,
    event_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    actor_user_id UUID,
    PRIMARY KEY (tenant_id, id),
    FOREIGN KEY (tenant_id, actor_user_id) REFERENCES users(tenant_id, id)
);

CREATE INDEX idx_document_verification_events_code
    ON document_verification_events (verification_code, event_at DESC, id DESC);

CREATE TRIGGER trg_document_verification_events_append_only
    BEFORE UPDATE OR DELETE ON document_verification_events
    FOR EACH STATEMENT
    EXECUTE FUNCTION prevent_append_only_mutation();

ALTER TABLE document_verification_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE document_verification_events FORCE ROW LEVEL SECURITY;

CREATE POLICY document_verification_events_app_select ON document_verification_events
    FOR SELECT TO odontobit_app
    USING (tenant_id = app_current_tenant_id());

CREATE POLICY document_verification_events_app_insert ON document_verification_events
    FOR INSERT TO odontobit_app
    WITH CHECK (tenant_id = app_current_tenant_id());

CREATE POLICY document_verification_events_migrator_verify_read ON document_verification_events
    FOR SELECT TO odontobit_migrator
    USING (true);

REVOKE ALL ON document_verification_events FROM PUBLIC, odontobit_app, odontobit_provisioner;
GRANT SELECT, INSERT ON document_verification_events TO odontobit_app;
REVOKE UPDATE, DELETE ON document_verification_events FROM odontobit_app;

CREATE OR REPLACE FUNCTION public_verify_document(p_verification_code TEXT)
RETURNS TABLE (
    verification_code TEXT,
    doc_category TEXT,
    clinic_name TEXT,
    issuer_name TEXT,
    issuer_license TEXT,
    issued_at TIMESTAMPTZ,
    sha256_hash TEXT,
    current_status TEXT,
    status_reason TEXT,
    status_event_at TIMESTAMPTZ
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT
        dv.verification_code,
        dv.doc_category,
        dv.clinic_name,
        dv.issuer_name,
        dv.issuer_license,
        dv.issued_at,
        dv.sha256_hash,
        COALESCE(ev.event_type, 'ISSUED') AS current_status,
        ev.reason AS status_reason,
        COALESCE(ev.event_at, dv.issued_at) AS status_event_at
    FROM document_verifications dv
    LEFT JOIN LATERAL (
        SELECT e.event_type, e.reason, e.event_at
        FROM document_verification_events e
        WHERE e.verification_code = dv.verification_code
          AND e.tenant_id = dv.tenant_id
        ORDER BY e.event_at DESC, e.id DESC
        LIMIT 1
    ) ev ON true
    WHERE dv.verification_code = p_verification_code
    LIMIT 1;
$$;

REVOKE ALL ON FUNCTION public_verify_document(TEXT) FROM PUBLIC, odontobit_provisioner;
GRANT EXECUTE ON FUNCTION public_verify_document(TEXT) TO odontobit_app;

-- 4. Particionamento nativo de audit_logs por RANGE (timestamp_utc) preservando RLS e imutabilidade.
DROP TRIGGER IF EXISTS trg_audit_logs_append_only ON audit_logs;
ALTER TABLE audit_logs RENAME TO audit_logs_legacy;

CREATE TABLE audit_logs (
    tenant_id UUID NOT NULL REFERENCES tenants(id),
    id UUID NOT NULL,
    unit_id UUID,
    timestamp_utc TIMESTAMPTZ NOT NULL DEFAULT now(),
    actor_user_id UUID,
    actor_name TEXT NOT NULL,
    actor_role TEXT NOT NULL,
    module_code TEXT NOT NULL,
    action_type TEXT NOT NULL,
    entity_type TEXT NOT NULL,
    entity_id UUID,
    before_state_json JSONB,
    after_state_json JSONB,
    ip_address TEXT,
    user_agent TEXT,
    justification TEXT,
    PRIMARY KEY (tenant_id, timestamp_utc, id)
) PARTITION BY RANGE (timestamp_utc);

CREATE TABLE audit_logs_2025 PARTITION OF audit_logs
    FOR VALUES FROM ('2025-01-01 00:00:00+00') TO ('2026-01-01 00:00:00+00');
CREATE TABLE audit_logs_2026 PARTITION OF audit_logs
    FOR VALUES FROM ('2026-01-01 00:00:00+00') TO ('2027-01-01 00:00:00+00');
CREATE TABLE audit_logs_2027 PARTITION OF audit_logs
    FOR VALUES FROM ('2027-01-01 00:00:00+00') TO ('2028-01-01 00:00:00+00');
CREATE TABLE audit_logs_2028 PARTITION OF audit_logs
    FOR VALUES FROM ('2028-01-01 00:00:00+00') TO ('2029-01-01 00:00:00+00');
CREATE TABLE audit_logs_default PARTITION OF audit_logs DEFAULT;

INSERT INTO audit_logs (
    tenant_id, id, unit_id, timestamp_utc, actor_user_id, actor_name, actor_role,
    module_code, action_type, entity_type, entity_id,
    before_state_json, after_state_json, ip_address, user_agent, justification
)
SELECT
    tenant_id, id, unit_id, timestamp_utc, actor_user_id, actor_name, actor_role,
    module_code, action_type, entity_type, entity_id,
    before_state_json, after_state_json, ip_address, user_agent, justification
FROM audit_logs_legacy;

DROP TABLE audit_logs_legacy;

CREATE INDEX idx_audit_logs_tenant_timestamp
    ON audit_logs (tenant_id, timestamp_utc DESC);

CREATE INDEX idx_audit_logs_tenant_entity
    ON audit_logs (tenant_id, entity_type, entity_id);

CREATE TRIGGER trg_audit_logs_append_only_row
    BEFORE UPDATE OR DELETE ON audit_logs
    FOR EACH ROW
    EXECUTE FUNCTION prevent_append_only_mutation();

CREATE TRIGGER trg_audit_logs_append_only_stmt
    AFTER UPDATE OR DELETE ON audit_logs
    FOR EACH STATEMENT
    EXECUTE FUNCTION prevent_append_only_mutation();

ALTER TABLE audit_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE audit_logs FORCE ROW LEVEL SECURITY;

CREATE POLICY audit_logs_app_select ON audit_logs
    FOR SELECT TO odontobit_app
    USING (tenant_id = app_current_tenant_id());

CREATE POLICY audit_logs_app_insert ON audit_logs
    FOR INSERT TO odontobit_app
    WITH CHECK (tenant_id = app_current_tenant_id());

CREATE POLICY audit_logs_provisioner_select ON audit_logs
    FOR SELECT TO odontobit_provisioner
    USING (true);

CREATE POLICY audit_logs_provisioner_insert ON audit_logs
    FOR INSERT TO odontobit_provisioner
    WITH CHECK (true);

REVOKE ALL ON audit_logs FROM PUBLIC, odontobit_app, odontobit_provisioner;
GRANT SELECT, INSERT ON audit_logs TO odontobit_app, odontobit_provisioner;
REVOKE UPDATE, DELETE ON audit_logs FROM odontobit_app, odontobit_provisioner;
-- +goose StatementEnd

-- +goose Down
-- +goose StatementBegin
-- 1. Reverter audit_logs particionada para tabela regular (00002).
DROP TRIGGER IF EXISTS trg_audit_logs_append_only_row ON audit_logs;
DROP TRIGGER IF EXISTS trg_audit_logs_append_only_stmt ON audit_logs;
ALTER TABLE audit_logs RENAME TO audit_logs_partitioned_old;

CREATE TABLE audit_logs (
    tenant_id UUID NOT NULL REFERENCES tenants(id),
    id UUID NOT NULL,
    unit_id UUID,
    timestamp_utc TIMESTAMPTZ NOT NULL DEFAULT now(),
    actor_user_id UUID,
    actor_name TEXT NOT NULL,
    actor_role TEXT NOT NULL,
    module_code TEXT NOT NULL,
    action_type TEXT NOT NULL,
    entity_type TEXT NOT NULL,
    entity_id UUID,
    before_state_json JSONB,
    after_state_json JSONB,
    ip_address TEXT,
    user_agent TEXT,
    justification TEXT,
    PRIMARY KEY (tenant_id, id)
);

INSERT INTO audit_logs (
    tenant_id, id, unit_id, timestamp_utc, actor_user_id, actor_name, actor_role,
    module_code, action_type, entity_type, entity_id,
    before_state_json, after_state_json, ip_address, user_agent, justification
)
SELECT
    tenant_id, id, unit_id, timestamp_utc, actor_user_id, actor_name, actor_role,
    module_code, action_type, entity_type, entity_id,
    before_state_json, after_state_json, ip_address, user_agent, justification
FROM audit_logs_partitioned_old;

DROP TABLE audit_logs_partitioned_old;

CREATE INDEX idx_audit_logs_tenant_timestamp
    ON audit_logs (tenant_id, timestamp_utc DESC);

CREATE INDEX idx_audit_logs_tenant_entity
    ON audit_logs (tenant_id, entity_type, entity_id);

CREATE TRIGGER trg_audit_logs_append_only
    BEFORE UPDATE OR DELETE ON audit_logs
    FOR EACH STATEMENT
    EXECUTE FUNCTION prevent_append_only_mutation();

ALTER TABLE audit_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE audit_logs FORCE ROW LEVEL SECURITY;

CREATE POLICY audit_logs_app_select ON audit_logs
    FOR SELECT TO odontobit_app
    USING (tenant_id = app_current_tenant_id());

CREATE POLICY audit_logs_app_insert ON audit_logs
    FOR INSERT TO odontobit_app
    WITH CHECK (tenant_id = app_current_tenant_id());

CREATE POLICY audit_logs_provisioner_select ON audit_logs
    FOR SELECT TO odontobit_provisioner
    USING (true);

CREATE POLICY audit_logs_provisioner_insert ON audit_logs
    FOR INSERT TO odontobit_provisioner
    WITH CHECK (true);

REVOKE ALL ON audit_logs FROM PUBLIC, odontobit_app, odontobit_provisioner;
GRANT SELECT, INSERT ON audit_logs TO odontobit_app, odontobit_provisioner;
REVOKE UPDATE, DELETE ON audit_logs FROM odontobit_app, odontobit_provisioner;

-- 2. Reverter função pública, document_verification_events e policy de document_verifications.
DROP FUNCTION IF EXISTS public_verify_document(TEXT);
DROP TABLE IF EXISTS document_verification_events;

DROP POLICY IF EXISTS document_verifications_migrator_verify_read ON document_verifications;
DROP POLICY IF EXISTS document_verifications_app_tenant_select ON document_verifications;
CREATE POLICY document_verifications_app_public_select ON document_verifications
    FOR SELECT TO odontobit_app
    USING (true);

-- 3. Reverter índices e colunas auxiliares.
DROP INDEX IF EXISTS idx_user_sessions_expires_at;
DROP INDEX IF EXISTS idx_users_lower_email;
DROP INDEX IF EXISTS idx_clinic_rooms_active_code;

ALTER TABLE clinic_rooms
    ADD CONSTRAINT clinic_rooms_tenant_id_unit_id_code_key UNIQUE (tenant_id, unit_id, code);

ALTER TABLE user_units
    DROP CONSTRAINT IF EXISTS fk_user_units_role,
    DROP COLUMN IF EXISTS role_id;

DROP INDEX IF EXISTS idx_units_single_default;

-- 4. Reverter GRANT UPDATE em tenants e remover colunas de billing.
GRANT UPDATE ON tenants TO odontobit_app;

ALTER TABLE tenants
    DROP COLUMN IF EXISTS billing_subscription_id,
    DROP COLUMN IF EXISTS billing_provider;
-- +goose StatementEnd
