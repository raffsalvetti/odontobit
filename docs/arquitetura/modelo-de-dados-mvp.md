# Modelagem de Dados do MVP (PostgreSQL + RLS)

Este documento define o modelo lógico/físico inicial do **Cloud SQL (PostgreSQL)** para a **Release 1 (MVP — `EP-01` a `EP-09`)**, em conformidade com a [Especificação Funcional](../especificacao-funcional/01-visao-geral-e-arquitetura-modular.md), o [Backlog MVP](../mvp/01-escopo-e-roadmap-mvp.md) e as decisões [ADR-0001](../adr/0001-arquitetura-gcp-cloud-run-go-e-onboarding-firebase.md) a [ADR-0009](../adr/0009-operacao-saas-mailer-rate-limiting-e-infra-piloto.md).

---

## 1. Convenções Globais do Banco de Dados

| Aspecto | Padrão Adotado | Motivo |
| :--- | :--- | :--- |
| **Identificadores** | `UUID` (geração **UUIDv7** na aplicação) | Ordenação temporal amigável a índices B-Tree + unicidade global sem vazamento de contagem sequencial. |
| **Multi-Tenancy (`ADR-0002`)** | `tenant_id UUID NOT NULL` em todas as tabelas de domínio + PK/UK composta `(tenant_id, id)` para FKs intratenant | Isolamento estrito e integridade referencial garantida dentro do mesmo tenant. |
| **Preparação Multi-Unidade** | `unit_id UUID NOT NULL` em tabelas operacionais (salas, agenda, contas, caixa) | Permite ativar `MOD-MULTI` na Release 4 sem migração destrutiva. |
| **Datas e Horas** | `TIMESTAMPTZ` (sempre em UTC) para instantes; `DATE` para datas civis (nascimento, vencimento, competência) | Evita bugs de fuso horário; a exibição respeita o fuso da clínica (`RF-CLI-007`). |
| **Valores Monetários** | `NUMERIC(14,2)` + `currency_code (ISO 4217)` | Aritmética decimal exata sem erro de ponto flutuante (cobre moedas de até 2 casas decimais no MVP, com `minor_units` resolvido via lookup `ISO 4217` na plataforma e evolução limpa para `NUMERIC(16,4)` se moedas de 3+ casas entrarem em escopo). **Invariante (`RN-LOC-005`):** contas e lançamentos preservam sua moeda original; nunca somar ou transferir entre moedas distintas sem conversão explícita. |
| **Exclusão Segura** | `deleted_at TIMESTAMPTZ` / `status` (`ACTIVE`/`INACTIVE`) | Proibição de exclusão física em dados clínicos, usuários com histórico, lançamentos e auditoria (`RF-USR-005`, `RN-PAC-002`, `RNF-LEG-001`). |
| **Concorrência Otimista** | `version INT NOT NULL DEFAULT 1` nas entidades mutáveis críticas | Previne *lost updates* em edições simultâneas (recepção + dentista) via `ETag` / `If-Match` → `412 PRECONDITION_FAILED` (`CONCURRENT_MODIFICATION`). Aplicada em `clinic_profiles`, `users`, `roles`, `patients`, `appointments`, `clinical_evolutions` (rascunho), `treatment_plans` e `financial_entries`. |
| **Sequências por Tenant** | Tabela `tenant_sequences` (`INSERT ... ON CONFLICT DO UPDATE RETURNING`) | Garante numeração sequencial atômica por tenant (`patients.record_number`, `treatment_plans.plan_number`, `financial_receipts.receipt_number`) sem `unique_violation` sob concorrência e sem vazar volume entre clínicas. |
| **Extensões PostgreSQL** | `pg_trgm`, `btree_gist` | Busca incremental por trigramas em ≤ 300 ms (`RNF-DES-001`, sobre coluna `full_name_normalized`) e constraints `EXCLUDE USING gist` para prevenção atômica de sobreposição de horários na agenda (`RF-AGE-006`). |

---

## 2. Padrão Obrigatório de Row-Level Security (RLS) e Imutabilidade

### 2.1. Roles do Cloud SQL

- `odontobit_migrator`: usada exclusivamente pelo `goose` nas migrações CI/CD.
- `odontobit_app`: usada pelo serviço Go no Cloud Run (`NOSUPERUSER NOBYPASSRLS`).
- `odontobit_provisioner`: usada exclusivamente pelo pool isolado das rotas **administrativas/de controle** autenticadas via OIDC em `/internal/v1/*` (provisionamento, entitlements, `cmd/admin-cli`, auditoria de login e envio de e-mail — `ADR-0001`, `ADR-0002`, `ADR-0009`). Opera como `NOSUPERUSER NOBYPASSRLS` com `GRANT` e policies RLS dedicadas estritamente limitadas às tabelas administrativas/controle (`tenants`, `units`, `clinic_profiles`, `tenant_entitlements`, `tenant_legal_acceptances`, `roles`, `role_permissions`, `users`, `user_units`, `dentist_profiles`, `provisioning_requests`, `internal_idempotency_keys`, `platform_admin_audit_logs` e `INSERT`/`SELECT` em `audit_logs`) e **sem acesso** a `api_idempotency_keys`, `patients`, `MOD-CLIN`, `MOD-AGE`, `MOD-FIN` ou `tenant_sequences` (`RN-MOD-006`). Workers assíncronos de domínio em escopo de tenant (ex.: `POST /internal/v1/tasks/patient-exports/{exportId}` e job de offboarding) utilizam o pool **`odontobit_app` + `WithTenantTx(tenant_id)`** com RLS ativo.

### 2.2. Template de Política RLS (aplicado a toda tabela com `tenant_id`)

```sql
ALTER TABLE <tabela> ENABLE ROW LEVEL SECURITY;
ALTER TABLE <tabela> FORCE ROW LEVEL SECURITY;

CREATE POLICY tenant_isolation ON <tabela>
    FOR ALL
    TO odontobit_app
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid)
    WITH CHECK (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);
```

> **Comportamento *fail-closed*:** se uma transação de `odontobit_app` não executar `SELECT set_config('app.tenant_id', $1, true)`, `NULLIF(..., '')` retorna `NULL` e nenhuma linha é lida ou escrita. Nas tabelas administrativas listadas em `ADR-0002`, cria-se adicionalmente a policy dedicada `TO odontobit_provisioner` (mantendo `NOBYPASSRLS` e zero acesso sobre tabelas clínicas/financeiras).

### 2.3. Triggers de Imutabilidade Legal

Oito tabelas exigem proteção física contra mutação/exclusão mesmo via SQL da aplicação:
1. **`audit_logs` (`RN-AUD-001`):** `REVOKE UPDATE, DELETE` para `odontobit_app` + trigger `BEFORE UPDATE OR DELETE` levantando exceção (*append-only*).
2. **`platform_admin_audit_logs` (`RN-MOD-006`, `ADR-0009`):** `REVOKE UPDATE, DELETE` para `odontobit_provisioner` + trigger `BEFORE UPDATE OR DELETE` (*append-only* de ações do Superadmin).
3. **`tenant_legal_acceptances` (`RN-MOD-006`):** `REVOKE UPDATE, DELETE` para `odontobit_app` + trigger `BEFORE UPDATE OR DELETE` (*append-only* de aceites versionados de Termos de Uso e DPA).
4. **`clinical_evolutions` (`RF-CLN-005`, `RNF-LEG-001`):** trigger `BEFORE UPDATE OR DELETE` bloqueia alteração ou exclusão quando `OLD.signed_at IS NOT NULL` (correções entram apenas em `clinical_evolution_addenda`).
5. **`clinical_evolution_addenda` (`RF-CLN-005`, `RNF-LEG-001`):** trigger `BEFORE UPDATE OR DELETE` impede alteração ou exclusão após criação.
6. **`clinical_documents` (`RF-DOC-009`, `RN-CLI-001`):** trigger `BEFORE UPDATE OR DELETE` impede alteração do `gcs_pdf_path`, `sha256_hash`, `snapshot_json` e `issued_at`.
7. **`financial_receipts` (`RF-FIN-007`, `RN-CLI-001`):** trigger `BEFORE UPDATE OR DELETE` garante imutabilidade do recibo numerado emitido, seu `sha256_hash`, `snapshot_json` e `gcs_pdf_path`.
8. **`document_verifications` (`RF-DOC-007`, `ADR-0002`, `ADR-0005`):** `REVOKE UPDATE, DELETE` para `odontobit_app` + trigger `BEFORE UPDATE OR DELETE` + `WITH CHECK` de `tenant_id` na inserção, impedindo que qualquer tenant sobrescreva ou invalide códigos de verificação alheios.

---

## 3. Diagrama Entidade-Relacionamento (Visão Geral do MVP)

```mermaid
erDiagram
    TENANTS ||--o{ UNITS : possui
    TENANTS ||--o{ TENANT_ENTITLEMENTS : habilita
    TENANTS ||--o{ USERS : emprega
    TENANTS ||--o{ ROLES : define
    ROLES ||--o{ ROLE_PERMISSIONS : contem
    USERS ||--o{ USER_SESSIONS : abre
    USERS ||--o{ USER_UNITS : vincula
    UNITS ||--o{ USER_UNITS : autoriza
    USERS ||--o| DENTIST_PROFILES : estende
    UNITS ||--o{ CLINIC_ROOMS : possui

    TENANTS ||--o{ PATIENTS : cadastra
    PATIENTS ||--o{ PATIENT_GUARDIANS : vincula
    PATIENTS ||--o{ PATIENT_ALERTS : destaca
    PATIENTS ||--o{ PATIENT_ATTACHMENTS : anexa
    PATIENTS ||--o{ PATIENT_CONSENTS : registra

    PATIENTS ||--o{ APPOINTMENTS : agenda
    USERS ||--o{ APPOINTMENTS : atende
    CLINIC_ROOMS ||--o{ APPOINTMENTS : aloca
    APPOINTMENTS ||--o{ APPOINTMENT_STATUS_HISTORY : registra

    TENANTS ||--o{ SERVICE_ITEMS : cataloga
    TENANTS ||--o{ PRICE_TABLES : mantem
    PRICE_TABLES ||--o{ PRICE_TABLE_ITEMS : precifica
    SERVICE_ITEMS ||--o{ PRICE_TABLE_ITEMS : referencia

    PATIENTS ||--o{ PATIENT_ANAMNESES : preenche
    PATIENTS ||--o{ ODONTOGRAM_ENTRIES : marca
    PATIENTS ||--o{ CLINICAL_EVOLUTIONS : evolui
    CLINICAL_EVOLUTIONS ||--o{ CLINICAL_EVOLUTION_ADDENDA : retifica
    PATIENTS ||--o{ TREATMENT_PLANS : orca
    TREATMENT_PLANS ||--o{ TREATMENT_PLAN_ITEMS : detalha
    PATIENTS ||--o{ CLINICAL_DOCUMENTS : recebe
    PATIENTS ||--o{ EXAM_REQUESTS : solicita

    TENANTS ||--o{ FINANCIAL_ACCOUNTS : controla
    TENANTS ||--o{ CHART_OF_ACCOUNTS : classifica
    FINANCIAL_ENTRIES ||--o{ FINANCIAL_PAYMENTS : liquida
    FINANCIAL_PAYMENTS ||--o| FINANCIAL_RECEIPTS : emite
    PATIENTS ||--o{ FINANCIAL_ENTRIES : origina
    TREATMENT_PLANS ||--o{ FINANCIAL_ENTRIES : gera_opcional
```

---

## 4. Catálogo de Tabelas por Módulo (Escopo MVP)

### 4.1. Núcleo, Clínica, Usuários, RBAC e Auditoria (`MOD-CORE`)

| Tabela | RLS | Colunas Principais | Notas e Regras |
| :--- | :---: | :--- | :--- |
| `tenants` | Especial* | `id (PK)`, `slug (UK)`, `plan_code`, `plan_limits_json`, `storage_used_bytes BIGINT NOT NULL DEFAULT 0`, `status (PENDING_PAYMENT/ACTIVE/GRACE_PERIOD/READ_ONLY/SUSPENDED)`, `entity_type (INDIVIDUAL/ORGANIZATION)`, `country_code (ISO 3166-1)`, `default_locale (BCP 47)`, `currency_code (ISO 4217)`, `data_region`, `password_policy_json`, `password_expiration_days (nullable)`, `version INT NOT NULL DEFAULT 1`, `created_at`, `updated_at` | `*` Lida e atualizada pelo tenant atual via `id = app.tenant_id` (policy `SELECT, UPDATE` para `odontobit_app`, restrita em `/api/v1/*` a parâmetros regionais/cadastrais e `storage_used_bytes` — nunca `status`/`plan_code`/`plan_limits_json`). `plan_code` segue os 4 níveis comerciais configuráveis (`INDIVIDUAL`, `ESSENCIAL`, `CLINICA`, `CORPORATIVO` — `RF-MOD-008`). `plan_limits_json` define os tetos efetivos do plano (`max_active_dentists`, `max_active_users`, `max_units`, `max_storage_bytes` e, quando habilitados, `max_patients`, `max_files`, além de `allow_quota_expansion`; `null` = ilimitado — `RN-MOD-005`, `RF-MOD-009`), e `storage_used_bytes` mantém o total agregado atualizado atomicamente em uploads/exclusões de anexos e emissão de PDFs (validação `O(1)` de cota e leitura administrativa via `admin-cli` sem tocar em tabelas clínicas). Agnóstico de país (`ADR-0008`, `RF-LOC-001`, `RF-LOC-005`): resolve `MOD-LOC-<ISO>` ou fallback `GENERIC` via `coalesce(unit, tenant)` (`RN-LOC-005`), alternável pelo Admin em `PUT /api/v1/clinic/localization` com `If-Match`/`version` (`RN-LOC-004`). `status = 'READ_ONLY'` bloqueia mutações preservando leitura e exportação legal de prontuários (`RN-MOD-004`, `RF-PAC-009`, `ADR-0003`). `password_expiration_days = NULL` por padrão (NIST SP 800-63B — `RF-USR-004`, `ADR-0003`). |
| `provisioning_requests` | Não (interno) | `idempotency_key (PK)`, `onboarding_id (UK)`, `tenant_id`, `status (PENDING/DB_PROVISIONED/COMPLETED)`, `payload_json`, `created_at`, `updated_at` | Garante idempotência e recuperação de falhas parciais entre PostgreSQL e Identity Platform (`ADR-0001`). |
| `tenant_sequences` | Sim | `(tenant_id, sequence_key) PK`, `current_value BIGINT NOT NULL`, `updated_at` | Contadores atômicos por tenant (`patient_record`, `treatment_plan`, `financial_receipt`) incrementados via `INSERT ... ON CONFLICT DO UPDATE RETURNING` dentro de `WithTenantTx` (evita `unique_violation` sob concorrência e vazamento de contagem entre clínicas). |
| `tenant_legal_acceptances` | Sim | `(tenant_id, id) PK`, `document_type (TERMS_OF_USE/DPA/PRIVACY_POLICY)`, `document_version`, `document_sha256`, `accepted_by_user_id`, `accepted_at`, `ip_address`, `user_agent` | **Append-only** via `REVOKE` + trigger (`RN-MOD-006`): registra aceite versionado de Termos de Uso e DPA (vínculo Controlador ↔ Operador sob LGPD/Global) no onboarding ou no primeiro login do Administrador. |
| `tenant_entitlements` | Sim | `(tenant_id, module_code) PK`, `contracted_enabled`, `operational_enabled`, `limits_json`, `valid_until`, `updated_at` | Módulo efetivo = `contracted_enabled AND operational_enabled` (`RF-MOD-001`, `RF-MOD-006`). `limits_json` guarda limites específicos do módulo (tetos globais ficam em `tenants.plan_limits_json` — `RN-MOD-005`). Pacotes `MOD-LOC-<ISO>` instalados são inclusos automaticamente em todos os planos e sincronizados conforme a localização ativa (`RN-LOC-004`). |
| `units` | Sim | `(tenant_id, id) PK`, `name`, `is_default`, `country_code (nullable=herda tenant)`, `locale (nullable)`, `currency_code (nullable)`, `timezone`, `slot_minutes`, `default_appt_minutes`, `inactivity_timeout_min`, `operating_hours_json`, `status`, `version INT NOT NULL DEFAULT 1` | 1 unidade padrão criada no provisionamento (`RF-CLI-005`, `RF-CLI-007`); pronta para filiais multi-país em `MOD-MULTI` com resolução `coalesce(unit, tenant)` (`RN-LOC-005`) e concorrência otimista (`version` / `If-Match`) em `PUT /api/v1/clinic/localization`. |
| `clinic_profiles` | Sim | `(tenant_id, unit_id) PK`, `legal_name`, `trade_name`, `tax_id`, `tax_id_type`, `health_facility_reg`, `sanitary_license_num`, `sanitary_license_expires_at`, `technical_director_user_id`, `address_json`, `country_metadata_json`, `contacts_json`, `logo_gcs_path`, `logo_size_bytes BIGINT NOT NULL DEFAULT 0`, `logo_mono_gcs_path`, `logo_mono_size_bytes BIGINT NOT NULL DEFAULT 0`, `primary_color`, `footer_text`, `version INT NOT NULL DEFAULT 1` | `country_metadata_json` armazena e valida via `CountryPack` campos específicos do país (no `MOD-LOC-BR`: `municipal_reg`, `state_reg`, `tax_regime`, `cro_cl`, `cnes`, `ibge_city_code` — `RN-CLI-002`, `ADR-0008`). `logo_size_bytes` e `logo_mono_size_bytes` (`CHECK >= 0`) permitem calcular atomicamente em `O(1)` o delta líquido de `tenants.storage_used_bytes` em substituições de logomarca (`RN-MOD-005`). Protegida por concorrência otimista (`version` / `If-Match`). |
| `clinic_rooms` | Sim | `(tenant_id, id) PK`, `unit_id`, `code`, `name`, `specialty`, `status (ACTIVE/MAINTENANCE/INACTIVE)` | Salas/cadeiras para visão global da agenda (`RF-CLI-006`). |
| `clinic_holidays` | Sim | `(tenant_id, id) PK`, `unit_id (nullable=global)`, `holiday_date`, `name`, `is_recurring` | Feriados e recessos (`RF-CLI-005`). |
| `roles` | Sim | `(tenant_id, id) PK`, `code`, `name`, `is_system`, `data_scope (OWN/UNIT/TENANT)`, `can_view_clinical_data`, `version INT NOT NULL DEFAULT 1` | Perfis padrão + customizados (`RF-PER-001..005`); protegida por concorrência otimista (`version`). |
| `role_permissions` | Sim | `(tenant_id, role_id, module_code, resource, action) PK` | Matriz granular `módulo:recurso:ação` (`RF-PER-003`). |
| `users` | Sim | `(tenant_id, id) PK`, `firebase_uid (UK por tenant)`, `role_id`, `default_unit_id`, `full_name`, `display_name`, `national_id_type`, `national_id`, `national_id_normalized`, `email (UK por tenant)`, `phone (E.164)`, `preferred_locale (nullable)`, `job_title`, `is_dentist`, `status (INVITED/ACTIVE/SUSPENDED/INACTIVE)`, `avatar_gcs_path`, `invite_sent_at (nullable)`, `activated_at (nullable)`, `password_changed_at`, `version INT NOT NULL DEFAULT 1`, `created_at`, `deactivated_at` | Soft delete obrigatório (`RF-USR-005`); promove `INVITED → ACTIVE` no primeiro login verificado (`ADR-0003`); documento validado via `CountryPack` (`ADR-0008`); `password_changed_at` controla expiração opcional de senha (`RF-USR-004`, `ADR-0003`); `UNIQUE (tenant_id, firebase_uid)`; trigger/check impede desativar último admin (`RN-PER-001`); protegida por `version` e enforcement de cota (`RN-MOD-005`). |
| `user_units` | Sim | `(tenant_id, user_id, unit_id) PK`, `created_at` | Vincula um único usuário/e-mail a múltiplas filiais (`units`) do mesmo tenant para gestão multi-unidade (`MOD-MULTI`, header `X-Unit-Id`). |
| `dentist_profiles` | Sim | `(tenant_id, user_id) PK`, `license_authority`, `license_region`, `license_number`, `license_formatted`, `specialties_json`, `calendar_color`, `signature_gcs_path`, `default_duration_min`, `country_metadata_json` | Obrigatório quando `users.is_dentist = true` (`RF-USR-002`, `RN-DOC-001`). Ex.: `CRO` / `SP` / `12345` no `MOD-LOC-BR`, ou autoridade/região do país no `GENERIC`/outros packs (`ADR-0008`). |
| `user_sessions` | Sim | `(tenant_id, id) PK`, `user_id`, `unit_id`, `ip_address`, `user_agent`, `created_at`, `last_seen_at`, `expires_at`, `revoked_at`, `revoked_by_user_id` | Validação imediata no Cloud Run com *write-throttling* em `last_seen_at` (atualizar apenas se diferença ≥ 2–5 min — `ADR-0003`, `RF-AUD-002`). |
| `api_idempotency_keys` | Sim | `(tenant_id, idempotency_key, route_key) PK`, `request_hash`, `status_code`, `response_body_json`, `created_at`, `expires_at` | Garante idempotência em rotas de domínio (`odontobit_app`): pagamentos (`POST /api/v1/financial/payments`) e emissão de documentos (`POST /api/v1/clinical/documents/*`). Sem acesso para `odontobit_provisioner` (`RN-MOD-006`). |
| `internal_idempotency_keys` | Não (interno) | `(route_key, idempotency_key) PK`, `request_hash`, `status (IN_PROGRESS/COMPLETED/FAILED)`, `status_code (nullable)`, `response_body_json (nullable)`, `locked_until (nullable)`, `created_at`, `completed_at (nullable)`, `expires_at` | Exclusiva de `odontobit_provisioner` (sem acesso para `odontobit_app` — `ADR-0002`, `ADR-0009`): garante idempotência durável, detecção de conflito de payload (`request_hash`) e *claim/lease* (`locked_until`) para rotas `/internal/v1/*` (`PUT /internal/v1/tenants/{tenantId}/entitlements` transacional e `POST /internal/v1/tasks/send-email` fora da transação de I/O externo, sem jamais persistir links de senha em `response_body_json`). Índice `BTREE (expires_at)` para limpeza periódica. |
| `document_verifications` | Especial (público)* | `verification_code (PK)`, `tenant_id`, `doc_category (CLINICAL/RECEIPT)`, `clinic_name`, `issuer_name`, `issuer_license`, `issued_at`, `sha256_hash` | `*` Espelho mínimo não-sigiloso para `GET /public/v1/documents/verify/{code}` sem relaxar RLS das tabelas clínicas/financeiras (`ADR-0002`, `ADR-0005`). `tenant_id` nunca é exposto na API pública; `INSERT` exige `tenant_id = app.tenant_id` e `UPDATE`/`DELETE` são bloqueados (*append-only* — a existência do registro com `sha256_hash` comprova a emissão autêntica). |
| `audit_logs` | Sim | `(tenant_id, id) PK`, `unit_id`, `timestamp_utc`, `actor_user_id`, `actor_name`, `actor_role`, `module_code`, `action_type`, `entity_type`, `entity_id`, `before_state_json`, `after_state_json`, `ip_address`, `user_agent`, `justification` | **Append-only** via `REVOKE` + trigger (`RN-AUD-001`). Particionamento mensal opcional em escala. |
| `platform_admin_audit_logs` | Não (interno) | `id (PK)`, `timestamp_utc`, `operator_email`, `target_tenant_id (nullable)`, `action_type`, `payload_summary_json`, `reason`, `ip_address` | **Append-only** via `REVOKE` + trigger (`RN-MOD-006`, `ADR-0009`): registra 100% das ações executadas via `cmd/admin-cli` / `/internal/v1/*`. |
| `rate_limit_buckets` | Não (interno, `UNLOGGED`) | `(bucket_key, window_start) PK`, `hits INT NOT NULL`, `expires_at TIMESTAMPTZ NOT NULL` | Tabela `UNLOGGED` (zero WAL) para rate limiting distribuído sem Redis no MVP (`ADR-0009`, `RNF-SEG-004`), com `GRANT SELECT, INSERT, UPDATE, DELETE` para `odontobit_app`. |

### 4.2. Pacientes e Conformidade de Privacidade (`MOD-PAC`)

| Tabela | RLS | Colunas Principais | Notas e Regras |
| :--- | :---: | :--- | :--- |
| `patients` | Sim | `(tenant_id, id) PK`, `record_number (UK por tenant via tenant_sequences)`, `full_name`, `full_name_normalized`, `social_name`, `national_id_type`, `national_id`, `national_id_normalized (UK parcial por tenant + tipo WHERE national_id_normalized IS NOT NULL)`, `secondary_id_type`, `secondary_id`, `nationality_country_code (nullable)`, `birth_date`, `gender`, `phone_primary (E.164)`, `whatsapp_opt_in`, `phone_secondary`, `email`, `address_json`, `photo_gcs_path`, `reference_dentist_id`, `origin`, `tags_json`, `status`, `is_quick_registration`, `version INT NOT NULL DEFAULT 1`, `created_at`, `updated_at` | Sem exclusão física (`RN-PAC-002`); protegida por concorrência otimista (`version` / `If-Match`). Aceita documentos do país da clínica e `PASSPORT`/`FOREIGN_ID` para pacientes estrangeiros com chave normalizada `<ISO>:<NUM>` evitando falsas colisões entre países emissores (`RF-LOC-004`, `RN-LOC-006`). `full_name_normalized` indexada com `GIN (full_name_normalized gin_trgm_ops)` + índices em `(tenant_id, national_id_normalized)` e `(tenant_id, phone_primary)` (`RNF-DES-001`). |
| `patient_guardians` | Sim | `(tenant_id, id) PK`, `patient_id`, `linked_patient_id (nullable)`, `full_name`, `national_id_type`, `national_id`, `national_id_normalized`, `relationship`, `phone (E.164)`, `is_legal_guardian`, `is_default_payer` | `is_default_payer` alimenta recibos e declarações fiscais locais (`RF-PAC-002`, `RN-PAC-001`). |
| `patient_alerts` | Sim | `(tenant_id, id) PK`, `patient_id`, `category (ALLERGY/SYSTEMIC/SPECIAL_CARE/ADMIN)`, `severity (CRITICAL/WARNING)`, `active_ingredient (nullable)`, `description`, `source (MANUAL/ANAMNESIS)`, `is_active`, `created_by_user_id`, `created_at` | `active_ingredient` viabiliza alerta de alergia medicamentosa (`RN-DOC-003`). |
| `patient_attachments` | Sim | `(tenant_id, id) PK`, `patient_id`, `category`, `title`, `description`, `mime_type`, `size_bytes`, `gcs_path`, `sha256_hash`, `uploaded_by_user_id`, `created_at`, `deleted_at` | Arquivos privados no GCS (`ADR-0005`); `size_bytes` contabilizado na cota `max_storage_bytes` (`RN-MOD-005`). |
| `patient_consents` | Sim | `(tenant_id, id) PK`, `patient_id`, `consent_type (PRIVACY_POLICY/IMAGE_USE/COMMUNICATION)`, `regulatory_framework (ex.: LGPD/PIPEDA/GDPR/GENERIC)`, `term_version`, `granted`, `recorded_at`, `recorded_by_user_id`, `ip_address` | Histórico versionado de opt-in/opt-out (`RF-PAC-007`). |
| `patient_exports` | Sim | `(tenant_id, id) PK`, `patient_id`, `requested_by_user_id`, `include_clinical_data`, `status (PENDING/PROCESSING/READY/FAILED/EXPIRED)`, `gcs_zip_path (nullable)`, `sha256_hash (nullable)`, `size_bytes (nullable)`, `expires_at (nullable)`, `error_message (nullable)`, `created_at`, `completed_at (nullable)` | Dossiê exportável do prontuário do paciente (`RF-PAC-009`, `RNF-SEG-003`, `RN-MOD-004` — liberado inclusive em `READ_ONLY`), gerado assincronamente em `exports/` no GCS com expurgo em 24h. |

### 4.3. Agenda e Gestão de Consultas (`MOD-AGE`)

| Tabela | RLS | Colunas Principais | Notas e Regras |
| :--- | :---: | :--- | :--- |
| `dentist_schedules` | Sim | `(tenant_id, id) PK`, `unit_id`, `dentist_user_id`, `day_of_week (0..6)`, `start_time`, `end_time`, `room_id (nullable)`, `effective_from`, `effective_until` | Escala semanal recorrente por dentista (`RF-AGE-003`). |
| `agenda_blocks` | Sim | `(tenant_id, id) PK`, `unit_id`, `dentist_user_id (nullable)`, `room_id (nullable)`, `starts_at`, `ends_at`, `reason`, `recurrence_rule (nullable)` | Bloqueios por dentista, sala ou global (`RF-AGE-004`). |
| `appointments` | Sim | `(tenant_id, id) PK`, `unit_id`, `patient_id`, `dentist_user_id`, `room_id (nullable)`, `starts_at`, `ends_at`, `appointment_type`, `title_free_text`, `planned_service_ids_json`, `status`, `is_overbooking`, `overbooking_authorized_by`, `rescheduled_from_id (nullable)`, `cancel_reason_code`, `notes`, `checked_in_at`, `started_at`, `finished_at`, `version INT NOT NULL DEFAULT 1`, `created_by_user_id`, `created_at` | **3 constraints `EXCLUDE USING gist` parciais independentes** usando `tstzrange(starts_at, ends_at, '[)') WITH &&` (`WHERE status NOT IN ('CANCELLED','RESCHEDULED','NO_SHOW') AND is_overbooking = false`): (1) por dentista `(tenant_id, dentist_user_id)`, (2) por sala `(tenant_id, room_id)` com `room_id IS NOT NULL`, e (3) por paciente `(tenant_id, patient_id)` — impedindo sobreposição concorrente de forma atômica (`RF-AGE-006`). Protegida por concorrência otimista (`version` / `If-Match`). |
| `appointment_status_history` | Sim | `(tenant_id, id) PK`, `appointment_id`, `from_status`, `to_status`, `reason`, `changed_by_user_id`, `changed_at` | Calcula tempo de espera e duração real (`RN-AGE-002`). |

### 4.4. Catálogo de Serviços e Tabela Particular (`MOD-SERV`)

| Tabela | RLS | Colunas Principais | Notas e Regras |
| :--- | :---: | :--- | :--- |
| `procedure_reference_catalog` | Não (global) | `(catalog_system, code) PK`, `country_code (nullable)`, `description`, `specialty`, `item_type`, `anatomical_scope`, `catalog_version` | Base oficial versionada compartilhada somente leitura (`RN-SRV-002`, `RNF-LEG-002`, `ADR-0008` — ex.: `catalog_system = 'TUSS'` para `MOD-LOC-BR`, extensível para CDT/USC&LS). |
| `service_items` | Sim | `(tenant_id, id) PK`, `internal_code`, `external_code_system (nullable)`, `external_code (nullable)`, `item_type (CONSULTATION/PROCEDURE/EXAM/PACKAGE)`, `specialty`, `commercial_name`, `technical_name`, `anatomical_scope (TOOTH/FACE/ARCH/QUADRANT/GENERAL)`, `default_duration_min`, `fiscal_metadata_json`, `is_active` | Catálogo próprio do tenant (`RF-SRV-001..003`); no `MOD-LOC-BR`, `fiscal_metadata_json` pode armazenar `lc116_code`. |
| `price_tables` | Sim | `(tenant_id, id) PK`, `name`, `table_type (PRIVATE)`, `currency_code (ISO 4217)`, `valid_from`, `valid_until`, `is_default`, `is_active` | MVP usa 1 tabela ativa padrão; schema já suporta múltiplas tabelas e moedas distintas por unidade na R2/R4 (`RF-SRV-004`, `RN-LOC-005`). |
| `price_table_items` | Sim | `(tenant_id, price_table_id, service_item_id) PK`, `sale_price NUMERIC(14,2)`, `min_price NUMERIC(14,2)` | Valores são copiados (snapshot) ao criar orçamento (`RN-SRV-001`). |

### 4.5. Prontuário Clínico, Odontograma, Orçamentos e Documentos (`MOD-CLIN`)

| Tabela | RLS | Colunas Principais | Notas e Regras |
| :--- | :---: | :--- | :--- |
| `anamnesis_templates` | Sim | `(tenant_id, id) PK`, `name`, `is_default`, `questions_schema_json`, `is_active`, `version` | Define perguntas e quais respostas geram alerta automático (`RF-CLN-001`). |
| `patient_anamneses` | Sim | `(tenant_id, id) PK`, `patient_id`, `template_id`, `template_version`, `answers_json`, `validated_by_dentist_id`, `created_at` | Versionamento histórico preservado (`RF-CLN-001`). |
| `odontogram_entries` | Sim | `(tenant_id, id) PK`, `patient_id`, `dentition_type (PERMANENT/DECIDUOUS)`, `tooth_fdi (11..85)`, `faces_json (M/D/O/I/V/L/P/ROOT/ARCH)`, `entry_state (PRE_EXISTING/PLANNED/COMPLETED)`, `condition_or_procedure`, `service_item_id (nullable)`, `treatment_plan_item_id (nullable)`, `notes`, `recorded_by_dentist_id`, `recorded_at` | Histórico temporal completo por dente/face (`RF-CLN-003`). |
| `clinical_evolutions` | Sim | `(tenant_id, id) PK`, `patient_id`, `appointment_id (nullable)`, `dentist_user_id`, `chief_complaint`, `clinical_exam`, `procedures_summary_json`, `notes`, `signed_at (nullable)`, `signed_by_license`, `version INT NOT NULL DEFAULT 1`, `created_at`, `updated_at` | Imutável após `signed_at IS NOT NULL` (`RF-CLN-005`); protegida por `version` enquanto rascunho. |
| `clinical_evolution_addenda` | Sim | `(tenant_id, id) PK`, `evolution_id`, `dentist_user_id`, `dentist_license`, `content`, `created_at` | Retificações datadas e imutáveis (`RF-CLN-005`). |
| `treatment_plans` | Sim | `(tenant_id, id) PK`, `patient_id`, `dentist_user_id`, `plan_number (UK por tenant via tenant_sequences)`, `currency_code (ISO 4217)`, `status (DRAFT/PRESENTED/APPROVED/REJECTED/EXPIRED/IN_PROGRESS/COMPLETED)`, `subtotal`, `discount_amount`, `total_amount`, `valid_until`, `payment_terms_text`, `approved_at`, `pdf_document_id (nullable)`, `version INT NOT NULL DEFAULT 1`, `created_at` | `RF-CLN-006`, `RF-CLN-007`; preserva snapshot da moeda vigente na aprovação (`RN-LOC-005`); protegida por `version` / `If-Match`. |
| `treatment_plan_items` | Sim | `(tenant_id, id) PK`, `treatment_plan_id`, `service_item_id (nullable)`, `description_snapshot`, `tooth_fdi (nullable)`, `faces_json`, `unit_price_snapshot`, `discount_amount`, `final_price`, `executor_dentist_id`, `status (PLANNED/COMPLETED/CANCELLED)` | Snapshot de preço imutável (`RN-SRV-001`). |
| `document_templates` | Sim | `(tenant_id, id) PK`, `doc_type (DECLARATION/REFERRAL/POST_OP/TCLE)`, `name`, `body_template`, `is_active` | Variáveis dinâmicas `{{paciente.nome}}` etc. (`RF-DOC-006`). |
| `medication_kits` | Sim | `(tenant_id, id) PK`, `owner_dentist_id (nullable=clínica)`, `kit_type (PRESCRIPTION/EXAM_REQUEST)`, `name`, `items_json` | Kits favoritos de receitas e de solicitações de exames (`RF-DOC-003`, `RF-DOC-010`). |
| `clinical_documents` | Sim | `(tenant_id, id) PK`, `patient_id`, `appointment_id (nullable)`, `issued_by_user_id`, `issued_by_license (nullable)`, `doc_type (PRESCRIPTION_SIMPLE/PRESCRIPTION_CONTROLLED/CERTIFICATE/EXAM_REQUEST/ATTENDANCE_DECL/GENERIC_DECL/TREATMENT_PLAN)`, `layout (A4/A5/LETTER/HALF_LETTER/LETTERHEAD)`, `cid10_code (nullable)`, `cid10_patient_authorized`, `verification_code (UK)`, `snapshot_json`, `gcs_pdf_path`, `file_size_bytes BIGINT`, `sha256_hash`, `issued_at` | **Imutável** via trigger (`RF-DOC-009`, `ADR-0005`, `ADR-0008`); `file_size_bytes` auxilia telemetria/cota de storage (`RN-MOD-005`). |
| `exam_requests` | Sim | `(tenant_id, id) PK`, `patient_id`, `document_id`, `dentist_user_id`, `urgency (ELECTIVE/URGENT)`, `clinical_indication`, `cid10_code (nullable)`, `suggested_lab`, `items_json`, `status (REQUESTED/RESULT_ATTACHED/EVALUATED)`, `result_attachment_ids_json`, `created_at`, `updated_at` | Ciclo de vida completo da solicitação de exames (`RF-DOC-010`). |

### 4.6. Financeiro Básico e Livro Caixa (`MOD-FIN` — Opcional)

| Tabela | RLS | Colunas Principais | Notas e Regras |
| :--- | :---: | :--- | :--- |
| `financial_accounts` | Sim | `(tenant_id, id) PK`, `unit_id`, `name`, `account_type (CASH/BANK/CARD_ACQUIRER)`, `currency_code (ISO 4217)`, `initial_balance`, `is_active` | `RF-FIN-001`; `currency_code` imutável após primeiro pagamento/transferência (`RN-LOC-005`). |
| `chart_of_accounts` | Sim | `(tenant_id, id) PK`, `parent_id (nullable)`, `code`, `name`, `entry_type (INCOME/EXPENSE)`, `tax_metadata_json`, `is_active` | `RF-FIN-002`; `tax_metadata_json` preparado e validado pelo `MetadataSchemaValidator` do `CountryPack` ativo para extensões fiscais na R2 (ex.: naturezas dedutíveis do Carnê-Leão no `MOD-LOC-BR` — `RF-IR-001`, `ADR-0008`). |
| `financial_entries` | Sim | `(tenant_id, id) PK`, `unit_id`, `entry_type (RECEIVABLE/PAYABLE)`, `category_id`, `patient_id (nullable)`, `treatment_plan_id (nullable)`, `appointment_id (nullable)`, `dentist_user_id (nullable)`, `currency_code (ISO 4217)`, `payer_name`, `payer_tax_id_type`, `payer_tax_id`, `beneficiary_name`, `beneficiary_tax_id_type`, `beneficiary_tax_id`, `supplier_name`, `description`, `installment_group_id`, `installment_number`, `installment_total`, `due_date`, `amount`, `status (OPEN/PARTIAL/PAID/OVERDUE/CANCELLED)`, `attachment_gcs_path`, `version INT NOT NULL DEFAULT 1`, `created_at` | `payer_tax_id` e `beneficiary_tax_id` viabilizam recibos internacionais no MVP e exportações fiscais locais na R2 (`RF-FIN-005`, `RF-FIN-009`, `RF-IR-001`); protegida por `version` / `If-Match`. |
| `financial_payments` | Sim | `(tenant_id, id) PK`, `unit_id`, `entry_id`, `account_id`, `payment_date (DATE)`, `currency_code (ISO 4217)`, `amount`, `payment_method (CASH/DEBIT_CARD/CREDIT_CARD/BANK_TRANSFER/INSTANT_PAYMENT/BANK_SLIP/CHECK/OTHER + códigos do CountryPack ex.: PIX/BOLETO)`, `is_reversed`, `reversed_at`, `reversed_by_user_id`, `reversal_justification`, `recorded_by_user_id`, `created_at` | **Fonte única do Livro Caixa** (e futura base de `tax_exports` na R2) — regime estrito de caixa por `payment_date` (`RF-FIN-003`, `RF-FIN-008`, `RN-IR-001`). Moeda deve coincidir com `financial_accounts.currency_code` (`RN-LOC-005`). |
| `financial_receipts` | Sim | `(tenant_id, id) PK`, `payment_id (UK)`, `receipt_number (UK por tenant via tenant_sequences)`, `verification_code (UK)`, `snapshot_json`, `gcs_pdf_path`, `file_size_bytes BIGINT`, `sha256_hash`, `issued_at` | Recibo odontológico **imutável** via trigger (`RF-FIN-007`) + espelho em `document_verifications`. |
| `financial_account_transfers` | Sim | `(tenant_id, id) PK`, `unit_id`, `from_account_id`, `to_account_id`, `currency_code (ISO 4217)`, `transfer_date (DATE)`, `amount`, `notes`, `is_reversed`, `reversed_at`, `created_by_user_id`, `created_at` | Transferências internas entre contas/caixas de mesma moeda (`US-08-01`, `RN-LOC-005`): ajustam saldos de conta **sem** entrar como receita/despesa em exportações fiscais (`RN-IR-001`). |
| `tax_exports` *(R2 — `EP-12`)* | Sim | `(tenant_id, id) PK`, `unit_id`, `country_code (ISO 3166-1)`, `export_type (ex.: br-carne-leao/br-dmed/...)`, `dentist_user_id (nullable)`, `competence_year`, `competence_month (nullable)`, `currency_code (ISO 4217)`, `summary_json`, `gcs_export_path`, `generated_by_user_id`, `generated_at` | **Adiada para Release 2 (`US-12-04`)** — histórico agnóstico de exportações fiscais geradas pelos `TaxExportProvider` de cada `MOD-LOC-<ISO>` (`RF-IR-003`, `RN-IR-002`, `RN-LOC-002`, `ADR-0008`). |

---

## 5. Índices Críticos de Desempenho (`RNF-DES-001`)

| Tabela | Índice | Finalidade |
| :--- | :--- | :--- |
| `patients` | `GIN (full_name_normalized gin_trgm_ops)` + `BTREE (tenant_id, national_id_normalized)` + `BTREE (tenant_id, phone_primary)` | Busca incremental sem acento de pacientes ≤ 300 ms em até 100k registros/tenant (evita erro de `unaccent` `STABLE` em expressão de índice). |
| `appointments` | `BTREE (tenant_id, unit_id, starts_at, ends_at)` + `BTREE (tenant_id, dentist_user_id, starts_at)` + `GIST` exclusão de conflito | Carregamento da agenda global/individual ≤ 400 ms e bloqueio atômico de sobreposição. |
| `user_sessions` | `BTREE (tenant_id, user_id, id) WHERE revoked_at IS NULL` | Validação imediata de sessão ativa no Cloud Run (`ADR-0003`). |
| `financial_payments` | `BTREE (tenant_id, payment_date, account_id) WHERE is_reversed = false` | Livro Caixa cronológico e exportações fiscais (`tax_exports`) sem full-table scan. |
| `audit_logs` | `BTREE (tenant_id, timestamp_utc DESC)` + `BTREE (tenant_id, entity_type, entity_id)` | Consulta de trilha por período e histórico de entidade/paciente. |
