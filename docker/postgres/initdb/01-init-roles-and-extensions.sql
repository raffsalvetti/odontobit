-- ==============================================================================
-- OdontoBit — Inicialização PostgreSQL 16 (3 Roles + Extensões)
-- Referências: ADR-0002, docs/arquitetura/ambiente-desenvolvimento-local.md
-- ==============================================================================

-- 1. Extensões obrigatórias (busca trigram e exclusão de conflitos de agenda)
CREATE EXTENSION IF NOT EXISTS pg_trgm;
CREATE EXTENSION IF NOT EXISTS btree_gist;

-- 2. Roles isoladas (nunca usar superusuário postgres em runtime)
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'odontobit_migrator') THEN
        CREATE ROLE odontobit_migrator
            LOGIN
            NOSUPERUSER
            NOCREATEDB
            NOCREATEROLE
            NOBYPASSRLS
            PASSWORD 'migrator_dev_only';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'odontobit_app') THEN
        CREATE ROLE odontobit_app
            LOGIN
            NOSUPERUSER
            NOCREATEDB
            NOCREATEROLE
            NOBYPASSRLS
            PASSWORD 'app_dev_only';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'odontobit_provisioner') THEN
        CREATE ROLE odontobit_provisioner
            LOGIN
            NOSUPERUSER
            NOCREATEDB
            NOCREATEROLE
            NOBYPASSRLS
            PASSWORD 'provisioner_dev_only';
    END IF;
END
$$;

-- 3. Permissões no banco atual e propriedade do schema public para o migrator
DO $$
BEGIN
    EXECUTE format(
        'GRANT CONNECT ON DATABASE %I TO odontobit_migrator, odontobit_app, odontobit_provisioner',
        current_database()
    );
END
$$;

ALTER SCHEMA public OWNER TO odontobit_migrator;
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
GRANT USAGE ON SCHEMA public TO odontobit_app, odontobit_provisioner;
