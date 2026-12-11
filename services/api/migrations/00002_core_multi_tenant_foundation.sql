-- +goose Up
-- +goose StatementBegin
-- ==============================================================================
-- OdontoBit — Migration 00002: Schema Núcleo Multi-Tenant (MOD-CORE) + RLS
-- Referências: docs/arquitetura/modelo-de-dados-mvp.md §4.1, ADR-0001, ADR-0002,
--              ADR-0005, ADR-0008, ADR-0009, US-01-01a
-- ==============================================================================

-- 1. Função de imutabilidade legal (append-only) para triggers FOR EACH STATEMENT.
-- Statement-level dispara antes da filtragem RLS, garantindo bloqueio inclusive para
-- a role dona odontobit_migrator (NOSUPERUSER NOBYPASSRLS).
CREATE OR REPLACE FUNCTION prevent_append_only_mutation()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    RAISE EXCEPTION 'Tabela % é append-only (imutabilidade legal): operação % não permitida', TG_TABLE_NAME, TG_OP
        USING ERRCODE = 'P0001';
END;
$$;

REVOKE ALL ON FUNCTION prevent_append_only_mutation() FROM PUBLIC;

-- 2. Tabelas canônicas de MOD-CORE (21 tabelas — modelo-de-dados-mvp.md §4.1)

-- 2.1. tenants
CREATE TABLE tenants (
    id UUID PRIMARY KEY,
    slug TEXT NOT NULL UNIQUE,
    plan_code TEXT NOT NULL,
    plan_limits_json JSONB NOT NULL DEFAULT '{}'::jsonb,
    storage_used_bytes BIGINT NOT NULL DEFAULT 0 CHECK (storage_used_bytes >= 0),
    status TEXT NOT NULL CHECK (status IN ('PENDING_PAYMENT', 'ACTIVE', 'GRACE_PERIOD', 'READ_ONLY', 'SUSPENDED')),
    entity_type TEXT NOT NULL DEFAULT 'ORGANIZATION' CHECK (entity_type IN ('INDIVIDUAL', 'ORGANIZATION')),
    country_code TEXT NOT NULL,
    default_locale TEXT NOT NULL,
    currency_code TEXT NOT NULL,
    data_region TEXT NOT NULL DEFAULT 'southamerica-east1',
    password_policy_json JSONB NOT NULL DEFAULT '{}'::jsonb,
    password_expiration_days INT CHECK (password_expiration_days IS NULL OR password_expiration_days > 0),
    version INT NOT NULL DEFAULT 1,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 2.2. provisioning_requests (interno — exclusivo odontobit_provisioner)
CREATE TABLE provisioning_requests (
    idempotency_key TEXT PRIMARY KEY,
    onboarding_id TEXT NOT NULL UNIQUE,
    tenant_id UUID REFERENCES tenants(id),
    status TEXT NOT NULL CHECK (status IN ('PENDING', 'DB_PROVISIONED', 'COMPLETED')),
    payload_json JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 2.3. tenant_sequences (exclusivo odontobit_app sob RLS)
CREATE TABLE tenant_sequences (
    tenant_id UUID NOT NULL REFERENCES tenants(id),
    sequence_key TEXT NOT NULL,
    current_value BIGINT NOT NULL CHECK (current_value >= 0),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (tenant_id, sequence_key)
);

-- 2.4. units
CREATE TABLE units (
    tenant_id UUID NOT NULL REFERENCES tenants(id),
    id UUID NOT NULL,
    name TEXT NOT NULL,
    is_default BOOLEAN NOT NULL DEFAULT false,
    country_code TEXT,
    locale TEXT,
    currency_code TEXT,
    timezone TEXT NOT NULL,
    slot_minutes INT NOT NULL DEFAULT 30 CHECK (slot_minutes > 0),
    default_appt_minutes INT NOT NULL DEFAULT 30 CHECK (default_appt_minutes > 0),
    inactivity_timeout_min INT NOT NULL DEFAULT 30 CHECK (inactivity_timeout_min > 0),
    operating_hours_json JSONB NOT NULL DEFAULT '{}'::jsonb,
    status TEXT NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'INACTIVE')),
    version INT NOT NULL DEFAULT 1,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (tenant_id, id)
);

-- 2.5. roles
CREATE TABLE roles (
    tenant_id UUID NOT NULL REFERENCES tenants(id),
    id UUID NOT NULL,
    code TEXT NOT NULL,
    name TEXT NOT NULL,
    is_system BOOLEAN NOT NULL DEFAULT false,
    data_scope TEXT NOT NULL DEFAULT 'TENANT' CHECK (data_scope IN ('OWN', 'UNIT', 'TENANT')),
    can_view_clinical_data BOOLEAN NOT NULL DEFAULT false,
    version INT NOT NULL DEFAULT 1,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (tenant_id, id),
    UNIQUE (tenant_id, code)
);

-- 2.6. role_permissions
CREATE TABLE role_permissions (
    tenant_id UUID NOT NULL,
    role_id UUID NOT NULL,
    module_code TEXT NOT NULL,
    resource TEXT NOT NULL,
    action TEXT NOT NULL,
    PRIMARY KEY (tenant_id, role_id, module_code, resource, action),
    FOREIGN KEY (tenant_id, role_id) REFERENCES roles(tenant_id, id) ON DELETE CASCADE
);

-- 2.7. users
CREATE TABLE users (
    tenant_id UUID NOT NULL REFERENCES tenants(id),
    id UUID NOT NULL,
    firebase_uid TEXT NOT NULL,
    role_id UUID NOT NULL,
    default_unit_id UUID NOT NULL,
    full_name TEXT NOT NULL,
    display_name TEXT NOT NULL,
    national_id_type TEXT,
    national_id TEXT,
    national_id_normalized TEXT,
    email TEXT NOT NULL,
    phone TEXT,
    preferred_locale TEXT,
    job_title TEXT,
    is_dentist BOOLEAN NOT NULL DEFAULT false,
    status TEXT NOT NULL CHECK (status IN ('INVITED', 'ACTIVE', 'SUSPENDED', 'INACTIVE')),
    avatar_gcs_path TEXT,
    invite_sent_at TIMESTAMPTZ,
    activated_at TIMESTAMPTZ,
    password_changed_at TIMESTAMPTZ,
    version INT NOT NULL DEFAULT 1,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    deactivated_at TIMESTAMPTZ,
    PRIMARY KEY (tenant_id, id),
    UNIQUE (tenant_id, firebase_uid),
    UNIQUE (tenant_id, email),
    FOREIGN KEY (tenant_id, role_id) REFERENCES roles(tenant_id, id),
    FOREIGN KEY (tenant_id, default_unit_id) REFERENCES units(tenant_id, id)
);

-- 2.8. clinic_profiles
CREATE TABLE clinic_profiles (
    tenant_id UUID NOT NULL,
    unit_id UUID NOT NULL,
    legal_name TEXT NOT NULL DEFAULT '',
    trade_name TEXT NOT NULL DEFAULT '',
    tax_id TEXT,
    tax_id_type TEXT,
    health_facility_reg TEXT,
    sanitary_license_num TEXT,
    sanitary_license_expires_at DATE,
    technical_director_user_id UUID,
    address_json JSONB NOT NULL DEFAULT '{}'::jsonb,
    country_metadata_json JSONB NOT NULL DEFAULT '{}'::jsonb,
    contacts_json JSONB NOT NULL DEFAULT '{}'::jsonb,
    logo_gcs_path TEXT,
    logo_size_bytes BIGINT NOT NULL DEFAULT 0 CHECK (logo_size_bytes >= 0),
    logo_mono_gcs_path TEXT,
    logo_mono_size_bytes BIGINT NOT NULL DEFAULT 0 CHECK (logo_mono_size_bytes >= 0),
    primary_color TEXT,
    footer_text TEXT,
    version INT NOT NULL DEFAULT 1,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (tenant_id, unit_id),
    FOREIGN KEY (tenant_id, unit_id) REFERENCES units(tenant_id, id),
    FOREIGN KEY (tenant_id, technical_director_user_id) REFERENCES users(tenant_id, id)
);

-- 2.9. tenant_entitlements
CREATE TABLE tenant_entitlements (
    tenant_id UUID NOT NULL REFERENCES tenants(id),
    module_code TEXT NOT NULL,
    contracted_enabled BOOLEAN NOT NULL DEFAULT true,
    operational_enabled BOOLEAN NOT NULL DEFAULT true,
    limits_json JSONB NOT NULL DEFAULT '{}'::jsonb,
    valid_until TIMESTAMPTZ,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (tenant_id, module_code)
);

-- 2.10. tenant_legal_acceptances (append-only)
CREATE TABLE tenant_legal_acceptances (
    tenant_id UUID NOT NULL REFERENCES tenants(id),
    id UUID NOT NULL,
    document_type TEXT NOT NULL CHECK (document_type IN ('TERMS_OF_USE', 'DPA', 'PRIVACY_POLICY')),
    document_version TEXT NOT NULL,
    document_sha256 TEXT NOT NULL,
    accepted_by_user_id UUID NOT NULL,
    accepted_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    ip_address TEXT,
    user_agent TEXT,
    PRIMARY KEY (tenant_id, id),
    FOREIGN KEY (tenant_id, accepted_by_user_id) REFERENCES users(tenant_id, id)
);

-- 2.11. clinic_rooms (exclusivo odontobit_app sob RLS)
CREATE TABLE clinic_rooms (
    tenant_id UUID NOT NULL,
    id UUID NOT NULL,
    unit_id UUID NOT NULL,
    code TEXT NOT NULL,
    name TEXT NOT NULL,
    specialty TEXT,
    status TEXT NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'MAINTENANCE', 'INACTIVE')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (tenant_id, id),
    UNIQUE (tenant_id, unit_id, code),
    FOREIGN KEY (tenant_id, unit_id) REFERENCES units(tenant_id, id)
);

-- 2.12. clinic_holidays (exclusivo odontobit_app sob RLS)
CREATE TABLE clinic_holidays (
    tenant_id UUID NOT NULL REFERENCES tenants(id),
    id UUID NOT NULL,
    unit_id UUID,
    holiday_date DATE NOT NULL,
    name TEXT NOT NULL,
    is_recurring BOOLEAN NOT NULL DEFAULT false,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (tenant_id, id),
    FOREIGN KEY (tenant_id, unit_id) REFERENCES units(tenant_id, id)
);

-- 2.13. user_units
CREATE TABLE user_units (
    tenant_id UUID NOT NULL,
    user_id UUID NOT NULL,
    unit_id UUID NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (tenant_id, user_id, unit_id),
    FOREIGN KEY (tenant_id, user_id) REFERENCES users(tenant_id, id),
    FOREIGN KEY (tenant_id, unit_id) REFERENCES units(tenant_id, id)
);

-- 2.14. dentist_profiles
CREATE TABLE dentist_profiles (
    tenant_id UUID NOT NULL,
    user_id UUID NOT NULL,
    license_authority TEXT NOT NULL DEFAULT '',
    license_region TEXT NOT NULL DEFAULT '',
    license_number TEXT NOT NULL DEFAULT '',
    license_formatted TEXT NOT NULL DEFAULT '',
    specialties_json JSONB NOT NULL DEFAULT '[]'::jsonb,
    calendar_color TEXT,
    signature_gcs_path TEXT,
    default_duration_min INT NOT NULL DEFAULT 30 CHECK (default_duration_min > 0),
    country_metadata_json JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (tenant_id, user_id),
    FOREIGN KEY (tenant_id, user_id) REFERENCES users(tenant_id, id)
);

-- 2.15. user_sessions (exclusivo odontobit_app sob RLS)
CREATE TABLE user_sessions (
    tenant_id UUID NOT NULL,
    id UUID NOT NULL,
    user_id UUID NOT NULL,
    unit_id UUID NOT NULL,
    ip_address TEXT,
    user_agent TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    last_seen_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    expires_at TIMESTAMPTZ NOT NULL,
    revoked_at TIMESTAMPTZ,
    revoked_by_user_id UUID,
    PRIMARY KEY (tenant_id, id),
    FOREIGN KEY (tenant_id, user_id) REFERENCES users(tenant_id, id),
    FOREIGN KEY (tenant_id, unit_id) REFERENCES units(tenant_id, id),
    FOREIGN KEY (tenant_id, revoked_by_user_id) REFERENCES users(tenant_id, id)
);

CREATE INDEX idx_user_sessions_active
    ON user_sessions (tenant_id, user_id, id)
    WHERE revoked_at IS NULL;

-- 2.16. api_idempotency_keys (exclusivo odontobit_app sob RLS)
CREATE TABLE api_idempotency_keys (
    tenant_id UUID NOT NULL REFERENCES tenants(id),
    idempotency_key TEXT NOT NULL,
    route_key TEXT NOT NULL,
    request_hash TEXT NOT NULL,
    status_code INT NOT NULL,
    response_body_json JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    expires_at TIMESTAMPTZ NOT NULL,
    PRIMARY KEY (tenant_id, idempotency_key, route_key)
);

CREATE INDEX idx_api_idempotency_keys_expires_at
    ON api_idempotency_keys (expires_at);

-- 2.17. internal_idempotency_keys (interno — exclusivo odontobit_provisioner)
CREATE TABLE internal_idempotency_keys (
    route_key TEXT NOT NULL,
    idempotency_key TEXT NOT NULL,
    request_hash TEXT NOT NULL,
    status TEXT NOT NULL CHECK (status IN ('IN_PROGRESS', 'COMPLETED', 'FAILED')),
    status_code INT,
    response_body_json JSONB,
    locked_until TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    completed_at TIMESTAMPTZ,
    expires_at TIMESTAMPTZ NOT NULL,
    PRIMARY KEY (route_key, idempotency_key)
);

CREATE INDEX idx_internal_idempotency_keys_expires_at
    ON internal_idempotency_keys (expires_at);

-- 2.18. document_verifications (append-only; SELECT público via odontobit_app, INSERT sob RLS)
CREATE TABLE document_verifications (
    verification_code TEXT PRIMARY KEY,
    tenant_id UUID NOT NULL REFERENCES tenants(id),
    doc_category TEXT NOT NULL CHECK (doc_category IN ('CLINICAL', 'RECEIPT')),
    clinic_name TEXT NOT NULL,
    issuer_name TEXT NOT NULL,
    issuer_license TEXT NOT NULL,
    issued_at TIMESTAMPTZ NOT NULL,
    sha256_hash TEXT NOT NULL
);

CREATE INDEX idx_document_verifications_tenant
    ON document_verifications (tenant_id);

-- 2.19. audit_logs (append-only)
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

CREATE INDEX idx_audit_logs_tenant_timestamp
    ON audit_logs (tenant_id, timestamp_utc DESC);

CREATE INDEX idx_audit_logs_tenant_entity
    ON audit_logs (tenant_id, entity_type, entity_id);

-- 2.20. platform_admin_audit_logs (interno append-only — exclusivo odontobit_provisioner)
CREATE TABLE platform_admin_audit_logs (
    id UUID PRIMARY KEY,
    timestamp_utc TIMESTAMPTZ NOT NULL DEFAULT now(),
    operator_email TEXT NOT NULL,
    target_tenant_id UUID,
    action_type TEXT NOT NULL,
    payload_summary_json JSONB NOT NULL DEFAULT '{}'::jsonb,
    reason TEXT NOT NULL DEFAULT '',
    ip_address TEXT
);

CREATE INDEX idx_platform_admin_audit_logs_timestamp
    ON platform_admin_audit_logs (timestamp_utc DESC);

CREATE INDEX idx_platform_admin_audit_logs_target_tenant
    ON platform_admin_audit_logs (target_tenant_id)
    WHERE target_tenant_id IS NOT NULL;

-- 2.21. rate_limit_buckets (UNLOGGED — zero WAL, exclusivo odontobit_app)
CREATE UNLOGGED TABLE rate_limit_buckets (
    bucket_key TEXT NOT NULL,
    window_start TIMESTAMPTZ NOT NULL,
    hits INT NOT NULL DEFAULT 1 CHECK (hits >= 0),
    expires_at TIMESTAMPTZ NOT NULL,
    PRIMARY KEY (bucket_key, window_start)
);

CREATE INDEX idx_rate_limit_buckets_expires_at
    ON rate_limit_buckets (expires_at);

-- 3. Triggers de imutabilidade legal (4 tabelas append-only)
CREATE TRIGGER trg_audit_logs_append_only
    BEFORE UPDATE OR DELETE ON audit_logs
    FOR EACH STATEMENT
    EXECUTE FUNCTION prevent_append_only_mutation();

CREATE TRIGGER trg_platform_admin_audit_logs_append_only
    BEFORE UPDATE OR DELETE ON platform_admin_audit_logs
    FOR EACH STATEMENT
    EXECUTE FUNCTION prevent_append_only_mutation();

CREATE TRIGGER trg_tenant_legal_acceptances_append_only
    BEFORE UPDATE OR DELETE ON tenant_legal_acceptances
    FOR EACH STATEMENT
    EXECUTE FUNCTION prevent_append_only_mutation();

CREATE TRIGGER trg_document_verifications_append_only
    BEFORE UPDATE OR DELETE ON document_verifications
    FOR EACH STATEMENT
    EXECUTE FUNCTION prevent_append_only_mutation();

-- 4. Row-Level Security (ENABLE + FORCE ROW LEVEL SECURITY) — fail-closed via app_current_tenant_id()
ALTER TABLE tenants ENABLE ROW LEVEL SECURITY;
ALTER TABLE tenants FORCE ROW LEVEL SECURITY;

ALTER TABLE tenant_sequences ENABLE ROW LEVEL SECURITY;
ALTER TABLE tenant_sequences FORCE ROW LEVEL SECURITY;

ALTER TABLE tenant_legal_acceptances ENABLE ROW LEVEL SECURITY;
ALTER TABLE tenant_legal_acceptances FORCE ROW LEVEL SECURITY;

ALTER TABLE tenant_entitlements ENABLE ROW LEVEL SECURITY;
ALTER TABLE tenant_entitlements FORCE ROW LEVEL SECURITY;

ALTER TABLE units ENABLE ROW LEVEL SECURITY;
ALTER TABLE units FORCE ROW LEVEL SECURITY;

ALTER TABLE clinic_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE clinic_profiles FORCE ROW LEVEL SECURITY;

ALTER TABLE clinic_rooms ENABLE ROW LEVEL SECURITY;
ALTER TABLE clinic_rooms FORCE ROW LEVEL SECURITY;

ALTER TABLE clinic_holidays ENABLE ROW LEVEL SECURITY;
ALTER TABLE clinic_holidays FORCE ROW LEVEL SECURITY;

ALTER TABLE roles ENABLE ROW LEVEL SECURITY;
ALTER TABLE roles FORCE ROW LEVEL SECURITY;

ALTER TABLE role_permissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE role_permissions FORCE ROW LEVEL SECURITY;

ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE users FORCE ROW LEVEL SECURITY;

ALTER TABLE user_units ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_units FORCE ROW LEVEL SECURITY;

ALTER TABLE dentist_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE dentist_profiles FORCE ROW LEVEL SECURITY;

ALTER TABLE user_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_sessions FORCE ROW LEVEL SECURITY;

ALTER TABLE api_idempotency_keys ENABLE ROW LEVEL SECURITY;
ALTER TABLE api_idempotency_keys FORCE ROW LEVEL SECURITY;

ALTER TABLE document_verifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE document_verifications FORCE ROW LEVEL SECURITY;

ALTER TABLE audit_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE audit_logs FORCE ROW LEVEL SECURITY;

-- 4.1. Policies RLS para odontobit_app
CREATE POLICY tenants_app_select ON tenants
    FOR SELECT TO odontobit_app
    USING (id = app_current_tenant_id());

CREATE POLICY tenants_app_update ON tenants
    FOR UPDATE TO odontobit_app
    USING (id = app_current_tenant_id())
    WITH CHECK (id = app_current_tenant_id());

CREATE POLICY tenant_sequences_app_isolation ON tenant_sequences
    FOR ALL TO odontobit_app
    USING (tenant_id = app_current_tenant_id())
    WITH CHECK (tenant_id = app_current_tenant_id());

CREATE POLICY tenant_legal_acceptances_app_select ON tenant_legal_acceptances
    FOR SELECT TO odontobit_app
    USING (tenant_id = app_current_tenant_id());

CREATE POLICY tenant_legal_acceptances_app_insert ON tenant_legal_acceptances
    FOR INSERT TO odontobit_app
    WITH CHECK (tenant_id = app_current_tenant_id());

CREATE POLICY tenant_entitlements_app_isolation ON tenant_entitlements
    FOR ALL TO odontobit_app
    USING (tenant_id = app_current_tenant_id())
    WITH CHECK (tenant_id = app_current_tenant_id());

CREATE POLICY units_app_isolation ON units
    FOR ALL TO odontobit_app
    USING (tenant_id = app_current_tenant_id())
    WITH CHECK (tenant_id = app_current_tenant_id());

CREATE POLICY clinic_profiles_app_isolation ON clinic_profiles
    FOR ALL TO odontobit_app
    USING (tenant_id = app_current_tenant_id())
    WITH CHECK (tenant_id = app_current_tenant_id());

CREATE POLICY clinic_rooms_app_isolation ON clinic_rooms
    FOR ALL TO odontobit_app
    USING (tenant_id = app_current_tenant_id())
    WITH CHECK (tenant_id = app_current_tenant_id());

CREATE POLICY clinic_holidays_app_isolation ON clinic_holidays
    FOR ALL TO odontobit_app
    USING (tenant_id = app_current_tenant_id())
    WITH CHECK (tenant_id = app_current_tenant_id());

CREATE POLICY roles_app_isolation ON roles
    FOR ALL TO odontobit_app
    USING (tenant_id = app_current_tenant_id())
    WITH CHECK (tenant_id = app_current_tenant_id());

CREATE POLICY role_permissions_app_isolation ON role_permissions
    FOR ALL TO odontobit_app
    USING (tenant_id = app_current_tenant_id())
    WITH CHECK (tenant_id = app_current_tenant_id());

CREATE POLICY users_app_isolation ON users
    FOR ALL TO odontobit_app
    USING (tenant_id = app_current_tenant_id())
    WITH CHECK (tenant_id = app_current_tenant_id());

CREATE POLICY user_units_app_isolation ON user_units
    FOR ALL TO odontobit_app
    USING (tenant_id = app_current_tenant_id())
    WITH CHECK (tenant_id = app_current_tenant_id());

CREATE POLICY dentist_profiles_app_isolation ON dentist_profiles
    FOR ALL TO odontobit_app
    USING (tenant_id = app_current_tenant_id())
    WITH CHECK (tenant_id = app_current_tenant_id());

CREATE POLICY user_sessions_app_isolation ON user_sessions
    FOR ALL TO odontobit_app
    USING (tenant_id = app_current_tenant_id())
    WITH CHECK (tenant_id = app_current_tenant_id());

CREATE POLICY api_idempotency_keys_app_isolation ON api_idempotency_keys
    FOR ALL TO odontobit_app
    USING (tenant_id = app_current_tenant_id())
    WITH CHECK (tenant_id = app_current_tenant_id());

CREATE POLICY document_verifications_app_public_select ON document_verifications
    FOR SELECT TO odontobit_app
    USING (true);

CREATE POLICY document_verifications_app_tenant_insert ON document_verifications
    FOR INSERT TO odontobit_app
    WITH CHECK (tenant_id = app_current_tenant_id());

CREATE POLICY audit_logs_app_select ON audit_logs
    FOR SELECT TO odontobit_app
    USING (tenant_id = app_current_tenant_id());

CREATE POLICY audit_logs_app_insert ON audit_logs
    FOR INSERT TO odontobit_app
    WITH CHECK (tenant_id = app_current_tenant_id());

-- 4.2. Policies RLS dedicadas para odontobit_provisioner (apenas tabelas administrativas — ADR-0002)
CREATE POLICY tenants_provisioner_access ON tenants
    FOR ALL TO odontobit_provisioner
    USING (true)
    WITH CHECK (true);

CREATE POLICY units_provisioner_access ON units
    FOR ALL TO odontobit_provisioner
    USING (true)
    WITH CHECK (true);

CREATE POLICY clinic_profiles_provisioner_access ON clinic_profiles
    FOR ALL TO odontobit_provisioner
    USING (true)
    WITH CHECK (true);

CREATE POLICY tenant_entitlements_provisioner_access ON tenant_entitlements
    FOR ALL TO odontobit_provisioner
    USING (true)
    WITH CHECK (true);

CREATE POLICY tenant_legal_acceptances_provisioner_select ON tenant_legal_acceptances
    FOR SELECT TO odontobit_provisioner
    USING (true);

CREATE POLICY tenant_legal_acceptances_provisioner_insert ON tenant_legal_acceptances
    FOR INSERT TO odontobit_provisioner
    WITH CHECK (true);

CREATE POLICY roles_provisioner_access ON roles
    FOR ALL TO odontobit_provisioner
    USING (true)
    WITH CHECK (true);

CREATE POLICY role_permissions_provisioner_access ON role_permissions
    FOR ALL TO odontobit_provisioner
    USING (true)
    WITH CHECK (true);

CREATE POLICY users_provisioner_access ON users
    FOR ALL TO odontobit_provisioner
    USING (true)
    WITH CHECK (true);

CREATE POLICY user_units_provisioner_access ON user_units
    FOR ALL TO odontobit_provisioner
    USING (true)
    WITH CHECK (true);

CREATE POLICY dentist_profiles_provisioner_access ON dentist_profiles
    FOR ALL TO odontobit_provisioner
    USING (true)
    WITH CHECK (true);

CREATE POLICY audit_logs_provisioner_select ON audit_logs
    FOR SELECT TO odontobit_provisioner
    USING (true);

CREATE POLICY audit_logs_provisioner_insert ON audit_logs
    FOR INSERT TO odontobit_provisioner
    WITH CHECK (true);

-- 5. Segregação estrita de privilégios (GRANT / REVOKE / ALTER DEFAULT PRIVILEGES)
REVOKE ALL ON
    tenants,
    provisioning_requests,
    tenant_sequences,
    tenant_legal_acceptances,
    tenant_entitlements,
    units,
    clinic_profiles,
    clinic_rooms,
    clinic_holidays,
    roles,
    role_permissions,
    users,
    user_units,
    dentist_profiles,
    user_sessions,
    api_idempotency_keys,
    internal_idempotency_keys,
    document_verifications,
    audit_logs,
    platform_admin_audit_logs,
    rate_limit_buckets
FROM PUBLIC, odontobit_app, odontobit_provisioner;

-- 5.1. Privilégios mínimos de odontobit_app (sem acesso a provisioning_requests, internal_idempotency_keys, platform_admin_audit_logs)
GRANT SELECT, UPDATE ON tenants TO odontobit_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON
    tenant_sequences,
    tenant_entitlements,
    units,
    clinic_profiles,
    clinic_rooms,
    clinic_holidays,
    roles,
    role_permissions,
    users,
    user_units,
    dentist_profiles,
    user_sessions,
    api_idempotency_keys,
    rate_limit_buckets
TO odontobit_app;

-- Tabelas append-only para odontobit_app: somente SELECT e INSERT (REVOKE UPDATE, DELETE explícito)
GRANT SELECT, INSERT ON
    tenant_legal_acceptances,
    document_verifications,
    audit_logs
TO odontobit_app;
REVOKE UPDATE, DELETE ON
    tenant_legal_acceptances,
    document_verifications,
    audit_logs
FROM odontobit_app;

-- 5.2. Privilégios mínimos de odontobit_provisioner (estritamente tabelas administrativas/controle)
GRANT SELECT, INSERT, UPDATE ON
    tenants,
    provisioning_requests
TO odontobit_provisioner;

GRANT SELECT, INSERT, UPDATE, DELETE ON
    units,
    clinic_profiles,
    tenant_entitlements,
    roles,
    role_permissions,
    users,
    user_units,
    dentist_profiles,
    internal_idempotency_keys
TO odontobit_provisioner;

-- Tabelas append-only acessíveis a odontobit_provisioner: somente SELECT e INSERT
GRANT SELECT, INSERT ON
    tenant_legal_acceptances,
    audit_logs,
    platform_admin_audit_logs
TO odontobit_provisioner;
REVOKE UPDATE, DELETE ON
    tenant_legal_acceptances,
    audit_logs,
    platform_admin_audit_logs
FROM odontobit_provisioner;

-- 5.3. Garantia para tabelas futuras (ex.: patients, MOD-CLIN, MOD-AGE, MOD-FIN):
-- odontobit_provisioner nunca herda privilégios por padrão sobre futuras tabelas criadas por odontobit_migrator.
ALTER DEFAULT PRIVILEGES FOR ROLE odontobit_migrator IN SCHEMA public
    REVOKE ALL ON TABLES FROM PUBLIC, odontobit_provisioner;
ALTER DEFAULT PRIVILEGES FOR ROLE odontobit_migrator IN SCHEMA public
    REVOKE ALL ON SEQUENCES FROM PUBLIC, odontobit_provisioner;
-- +goose StatementEnd

-- +goose Down
-- +goose StatementBegin
DROP TABLE IF EXISTS rate_limit_buckets;
DROP TABLE IF EXISTS platform_admin_audit_logs;
DROP TABLE IF EXISTS audit_logs;
DROP TABLE IF EXISTS document_verifications;
DROP TABLE IF EXISTS internal_idempotency_keys;
DROP TABLE IF EXISTS api_idempotency_keys;
DROP TABLE IF EXISTS user_sessions;
DROP TABLE IF EXISTS dentist_profiles;
DROP TABLE IF EXISTS user_units;
DROP TABLE IF EXISTS clinic_holidays;
DROP TABLE IF EXISTS clinic_rooms;
DROP TABLE IF EXISTS tenant_legal_acceptances;
DROP TABLE IF EXISTS tenant_entitlements;
DROP TABLE IF EXISTS clinic_profiles;
DROP TABLE IF EXISTS users;
DROP TABLE IF EXISTS role_permissions;
DROP TABLE IF EXISTS roles;
DROP TABLE IF EXISTS units;
DROP TABLE IF EXISTS tenant_sequences;
DROP TABLE IF EXISTS provisioning_requests;
DROP TABLE IF EXISTS tenants;

DROP FUNCTION IF EXISTS prevent_append_only_mutation();
-- +goose StatementEnd
