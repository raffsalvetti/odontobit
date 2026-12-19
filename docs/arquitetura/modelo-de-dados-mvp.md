# Modelagem de Dados do MVP (PostgreSQL + RLS)

Este documento define o modelo lógico/físico inicial do **Cloud SQL (PostgreSQL)** para a **Release 1 (MVP — `EP-01` a `EP-09`)**, em conformidade com a [Especificação Funcional](../especificacao-funcional/01-visao-geral-e-arquitetura-modular.md), o [Backlog MVP](../mvp/01-escopo-e-roadmap-mvp.md) e as decisões [ADR-0001](../adr/0001-arquitetura-gcp-cloud-run-go-e-onboarding-firebase.md) a [ADR-0009](../adr/0009-operacao-saas-mailer-rate-limiting-e-infra-piloto.md).

---

## 1. Convenções Globais do Banco de Dados

| Aspecto | Padrão Adotado | Motivo |
| :--- | :--- | :--- |
| **Identificadores** | `UUID` (geração **UUIDv7** na aplicação) | Ordenação temporal amigável a índices B-Tree + unicidade global sem vazamento de contagem sequencial. |
| **Multi-Tenancy (`ADR-0002`)** | `tenant_id UUID NOT NULL` em todas as tabelas de domínio + PK/UK composta `(tenant_id, id)` para FKs intratenant | Isolamento estrito e integridade referencial garantida dentro do mesmo tenant. |
| **Preparação Multi-Unidade** | `unit_id UUID NOT NULL` em tabelas operacionais **e imutáveis** (`clinical_evolutions`, `treatment_plans`, `clinical_documents`, `exam_requests`, `financial_entries`, `financial_receipts`, salas, agenda, contas, caixa); `origin_unit_id` opcional em `patients` | Permite ativar `MOD-MULTI` na Release 4 sem migração destrutiva nem alteração de triggers `append-only`. |
| **Datas e Horas** | `TIMESTAMPTZ` (sempre em UTC) para instantes; `DATE` para datas civis (nascimento, vencimento, competência — sempre derivadas de `TIMESTAMPTZ AT TIME ZONE unit.timezone`, nunca UTC cru) | Evita bugs de fuso horário e deslocamento de caixa após 21h BRT; a exibição respeita o fuso da clínica (`RF-CLI-007`). |
| **Valores Monetários** | `BIGINT` (*minor units* da moeda, ex.: centavos) + `currency_code (ISO 4217)`; percentuais em `INT` (*basis points*, ex.: `299` = `2,99%`) | Aritmética inteira exata sem erro de ponto flutuante e sem dependências extras em Go/Dart, suportando moedas de `0`, `2`, `3` e `4` casas decimais via `currency.MinorUnits(currencyCode)`. Parcelamentos aplicam arredondamento *half-even* com ajuste determinístico de resto na última parcela. **Invariante (`RN-LOC-005`):** contas e lançamentos preservam sua moeda original; nunca somar ou transferir entre moedas distintas sem conversão explícita. |
| **Exclusão Segura e Unicidade** | `deleted_at TIMESTAMPTZ` / `status` (`ACTIVE`/`INACTIVE`) + **índices únicos parciais** (`WHERE deleted_at IS NULL` / `WHERE status != 'INACTIVE'`) | Proibição de exclusão física em dados clínicos, usuários com histórico, lançamentos e auditoria (`RF-USR-005`, `RN-PAC-002`, `RNF-LEG-001`), sem bloquear recriação de salas inativas nem mesclagem de pacientes (`RF-PAC-005`). |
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

Nove tabelas exigem proteção física contra mutação/exclusão mesmo via SQL da aplicação:
1. **`audit_logs` (`RN-AUD-001`):** `PARTITION BY RANGE (timestamp_utc)`, `REVOKE UPDATE, DELETE` para `odontobit_app` + trigger `BEFORE UPDATE OR DELETE` levantando exceção (*append-only*).
2. **`platform_admin_audit_logs` (`RN-MOD-006`, `ADR-0009`):** `REVOKE UPDATE, DELETE` para `odontobit_provisioner` + trigger `BEFORE UPDATE OR DELETE` (*append-only* de ações do Superadmin).
3. **`tenant_legal_acceptances` (`RN-MOD-006`):** `REVOKE UPDATE, DELETE` para `odontobit_app` + trigger `BEFORE UPDATE OR DELETE` (*append-only* de aceites versionados de Termos de Uso e DPA).
4. **`clinical_evolutions` (`RF-CLN-005`, `RNF-LEG-001`):** trigger `BEFORE UPDATE OR DELETE` bloqueia alteração ou exclusão quando `OLD.signed_at IS NOT NULL` (correções entram apenas em `clinical_evolution_addenda`).
5. **`clinical_evolution_addenda` (`RF-CLN-005`, `RNF-LEG-001`):** trigger `BEFORE UPDATE OR DELETE` impede alteração ou exclusão após criação.
6. **`clinical_documents` (`RF-DOC-009`, `RN-CLI-001`):** trigger `BEFORE UPDATE OR DELETE` impede alteração do `gcs_pdf_path`, `sha256_hash`, `snapshot_json` e `issued_at` (permitindo apenas a transição inicial `storage_status: PENDING_ARCHIVE -> ARCHIVED` quando aplicável).
7. **`financial_receipts` (`RF-FIN-007`, `RN-CLI-001`):** trigger `BEFORE UPDATE OR DELETE` garante imutabilidade do recibo numerado emitido, seu `sha256_hash`, `snapshot_json` e `gcs_pdf_path`.
8. **`document_verifications` (`RF-DOC-007`, `ADR-0002`, `ADR-0005`):** `REVOKE UPDATE, DELETE` para `odontobit_app` + trigger `BEFORE UPDATE OR DELETE` + RLS estrita `tenant_id = current_tenant_id()` (acesso público feito exclusivamente via função `SECURITY DEFINER` por `verification_code`, sem `USING (true)`).
9. **`document_verification_events` (`RF-FIN-008`, `ADR-0005`):** tabela filha *append-only* (`ISSUED`, `REVOKED`, `SUPERSEDED`, `reason`, `event_at`) com `REVOKE UPDATE, DELETE` + trigger `BEFORE UPDATE OR DELETE`, permitindo invalidar/revogar QR Codes de recibos estornados sem mutar `document_verifications`.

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
    PATIENTS ||--o{ PATIENT_ATTACHMENT_FOLDERS : organiza
    PATIENT_ATTACHMENT_FOLDERS ||--o{ PATIENT_ATTACHMENTS : agrupa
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
    USERS ||--o{ FINANCIAL_SAVED_FILTERS : salva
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
| `tenants` | Especial* | `id (PK)`, `slug (UK)`, `plan_code`, `plan_limits_json`, `billing_provider (nullable)`, `billing_subscription_id (nullable)`, `storage_used_bytes BIGINT NOT NULL DEFAULT 0`, `status (PENDING_PAYMENT/ACTIVE/GRACE_PERIOD/READ_ONLY/SUSPENDED)`, `entity_type (INDIVIDUAL/ORGANIZATION)`, `country_code (ISO 3166-1)`, `default_locale (BCP 47)`, `currency_code (ISO 4217)`, `data_region`, `password_policy_json`, `password_expiration_days (nullable)`, `version INT NOT NULL DEFAULT 1`, `created_at`, `updated_at` | `*` Lida pelo tenant atual via `id = app.tenant_id`, com **`GRANT UPDATE` restrito por coluna** para `odontobit_app` (apenas colunas operacionais/regionais como `country_code`, `default_locale`, `currency_code`, `password_policy_json`, `password_expiration_days`, `storage_used_bytes`, `version`, `updated_at` — **revogado em `status`, `plan_code`, `plan_limits_json`, `billing_provider`, `billing_subscription_id`**, exclusivos de `odontobit_provisioner`). `plan_code` segue os 4 níveis comerciais configuráveis (`INDIVIDUAL`, `ESSENCIAL`, `CLINICA`, `CORPORATIVO` — `RF-MOD-008`). `billing_provider` e `billing_subscription_id` preparam o vínculo com a R1.5 Comercial (`ADR-0001`). `storage_used_bytes` é atualizado atomicamente com guarda de cota + job periódico de reconciliação (`RN-MOD-005`). Agnóstico de país (`ADR-0008`, `RF-LOC-001`, `RF-LOC-005`): resolve `MOD-LOC-<ISO>` ou fallback `GENERIC` via `coalesce(unit, tenant)` (`RN-LOC-005`), alternável pelo Admin em `PUT /api/v1/clinic/localization` com `If-Match`/`version` (`RN-LOC-004`). `status = 'READ_ONLY'` bloqueia mutações preservando leitura e exportação legal (`RN-MOD-004`, `RF-PAC-009`, `ADR-0003`). `password_expiration_days = NULL` por padrão (NIST SP 800-63B — `RF-USR-004`, `ADR-0003`). |
| `provisioning_requests` | Não (interno) | `idempotency_key (PK)`, `onboarding_id (UK)`, `tenant_id`, `status (PENDING/DB_PROVISIONED/COMPLETED)`, `payload_json`, `created_at`, `updated_at` | Garante idempotência e recuperação de falhas parciais entre PostgreSQL e Identity Platform (`ADR-0001`). |
| `tenant_sequences` | Sim | `(tenant_id, sequence_key) PK`, `current_value BIGINT NOT NULL`, `updated_at` | Contadores atômicos por tenant (`patient_record`, `treatment_plan`, `financial_receipt`) incrementados via `INSERT ... ON CONFLICT DO UPDATE RETURNING` dentro de `WithTenantTx` (evita `unique_violation` sob concorrência e vazamento de contagem entre clínicas). |
| `tenant_legal_acceptances` | Sim | `(tenant_id, id) PK`, `document_type (TERMS_OF_USE/DPA/PRIVACY_POLICY)`, `document_version`, `document_sha256`, `accepted_by_user_id`, `accepted_at`, `ip_address`, `user_agent` | **Append-only** via `REVOKE` + trigger (`RN-MOD-006`): registra aceite versionado de Termos de Uso e DPA (vínculo Controlador ↔ Operador sob LGPD/Global) no onboarding ou no primeiro login do Administrador. |
| `tenant_entitlements` | Sim | `(tenant_id, module_code) PK`, `contracted_enabled`, `operational_enabled`, `limits_json`, `valid_until`, `updated_at` | Módulo efetivo = `contracted_enabled AND operational_enabled` (`RF-MOD-001`, `RF-MOD-006`). `limits_json` guarda limites específicos do módulo (tetos globais ficam em `tenants.plan_limits_json` — `RN-MOD-005`). Pacotes `MOD-LOC-<ISO>` instalados são inclusos automaticamente em todos os planos e sincronizados conforme a localização ativa (`RN-LOC-004`). |
| `units` | Sim | `(tenant_id, id) PK`, `name`, `is_default`, `country_code (nullable=herda tenant)`, `locale (nullable)`, `currency_code (nullable)`, `timezone`, `slot_minutes`, `default_appt_minutes`, `inactivity_timeout_min`, `operating_hours_json`, `status`, `version INT NOT NULL DEFAULT 1` | 1 unidade padrão criada no provisionamento (`RF-CLI-005`, `RF-CLI-007`) protegida por índice único parcial **`UNIQUE (tenant_id) WHERE is_default = true`**; pronta para filiais multi-país em `MOD-MULTI` com resolução `coalesce(unit, tenant)` (`RN-LOC-005`) e concorrência otimista (`version` / `If-Match`) em `PUT /api/v1/clinic/localization`. |
| `clinic_profiles` | Sim | `(tenant_id, unit_id) PK`, `legal_name`, `trade_name`, `tax_id`, `tax_id_type`, `health_facility_reg`, `sanitary_license_num`, `sanitary_license_expires_at`, `technical_director_user_id`, `address_json`, `country_metadata_json`, `contacts_json`, `logo_gcs_path`, `logo_size_bytes BIGINT NOT NULL DEFAULT 0`, `logo_mono_gcs_path`, `logo_mono_size_bytes BIGINT NOT NULL DEFAULT 0`, `primary_color`, `footer_text`, `version INT NOT NULL DEFAULT 1` | `country_metadata_json` armazena e valida via `CountryPack` campos específicos do país (no `MOD-LOC-BR`: `municipal_reg`, `state_reg`, `tax_regime`, `cro_cl`, `cnes`, `ibge_city_code` — `RN-CLI-002`, `ADR-0008`). `logo_size_bytes` e `logo_mono_size_bytes` (`CHECK >= 0`) permitem calcular atomicamente em `O(1)` o delta líquido de `tenants.storage_used_bytes` em substituições de logomarca (`RN-MOD-005`). Protegida por concorrência otimista (`version` / `If-Match`). |
| `clinic_rooms` | Sim | `(tenant_id, id) PK`, `unit_id`, `code`, `name`, `specialty`, `status (ACTIVE/MAINTENANCE/INACTIVE)` | Salas/cadeiras para visão global da agenda (`RF-CLI-006`), com índice único parcial `UNIQUE (tenant_id, unit_id, code) WHERE status != 'INACTIVE'`. |
| `clinic_holidays` | Sim | `(tenant_id, id) PK`, `unit_id (nullable=global)`, `holiday_date`, `name`, `is_recurring` | Feriados e recessos (`RF-CLI-005`). |
| `roles` | Sim | `(tenant_id, id) PK`, `code`, `name`, `is_system`, `data_scope (OWN/UNIT/TENANT)`, `can_view_clinical_data`, `version INT NOT NULL DEFAULT 1` | Perfis padrão + customizados (`RF-PER-001..005`); protegida por concorrência otimista (`version`). |
| `role_permissions` | Sim | `(tenant_id, role_id, module_code, resource, action) PK` | Matriz granular `módulo:recurso:ação` (`RF-PER-003`). Novas permissões de releases futuras sincronizadas em roles `is_system = true` via migration idempotente. |
| `users` | Sim | `(tenant_id, id) PK`, `firebase_uid (UK por tenant)`, `role_id`, `default_unit_id`, `full_name`, `display_name`, `national_id_type`, `national_id`, `national_id_normalized`, `email (UK por tenant)`, `phone (formato livre)`, `preferred_locale (nullable)`, `job_title`, `is_dentist`, `status (INVITED/ACTIVE/SUSPENDED/INACTIVE)`, `avatar_gcs_path`, `invite_sent_at (nullable)`, `activated_at (nullable)`, `password_changed_at`, `version INT NOT NULL DEFAULT 1`, `created_at`, `deactivated_at` | Soft delete obrigatório (`RF-USR-005`); promove `INVITED → ACTIVE` no primeiro login verificado (`ADR-0003`); índice funcional `idx_users_lower_email` em `(lower(email))`; documento validado via `CountryPack` (`ADR-0008`); `password_changed_at` controla expiração opcional de senha (`RF-USR-004`, `ADR-0003`); `UNIQUE (tenant_id, firebase_uid)`; trigger/check impede desativar último admin (`RN-PER-001`); protegida por `version` e enforcement de cota (`RN-MOD-005`). |
| `user_units` | Sim | `(tenant_id, user_id, unit_id) PK`, `role_id (nullable=herda users.role_id)`, `created_at` | Vincula um único usuário/e-mail a múltiplas filiais (`units`) do mesmo tenant para gestão multi-unidade (`MOD-MULTI`, header `X-Unit-Id`), suportando papel específico por unidade na R4. |
| `dentist_profiles` | Sim | `(tenant_id, user_id) PK`, `license_authority`, `license_region`, `license_number`, `license_formatted`, `specialties_json`, `calendar_color`, `signature_gcs_path`, `default_duration_min`, `country_metadata_json` | Obrigatório quando `users.is_dentist = true` (`RF-USR-002`, `RN-DOC-001`). Ex.: `CRO` / `SP` / `12345` no `MOD-LOC-BR`, ou autoridade/região do país no `GENERIC`/outros packs (`ADR-0008`). |
| `user_sessions` | Sim | `(tenant_id, id) PK`, `user_id`, `unit_id`, `ip_address`, `user_agent`, `created_at`, `last_seen_at`, `expires_at`, `revoked_at`, `revoked_by_user_id` | Validação imediata no Cloud Run com *write-throttling* em `last_seen_at` (atualizar apenas se diferença ≥ 2–5 min — `ADR-0003`, `RF-AUD-002`). |
| `api_idempotency_keys` | Sim | `(tenant_id, idempotency_key, route_key) PK`, `request_hash`, `status_code`, `response_body_json`, `created_at`, `expires_at` | Garante idempotência em rotas de domínio (`odontobit_app`): pagamentos (`POST /api/v1/financial/payments`) e emissão de documentos (`POST /api/v1/clinical/documents/*`). Sem acesso para `odontobit_provisioner` (`RN-MOD-006`). |
| `internal_idempotency_keys` | Não (interno) | `(route_key, idempotency_key) PK`, `request_hash`, `status (IN_PROGRESS/COMPLETED/FAILED)`, `status_code (nullable)`, `response_body_json (nullable)`, `locked_until (nullable)`, `created_at`, `completed_at (nullable)`, `expires_at` | Exclusiva de `odontobit_provisioner` (sem acesso para `odontobit_app` — `ADR-0002`, `ADR-0009`): garante idempotência durável, detecção de conflito de payload (`request_hash`) e *claim/lease* (`locked_until`) para rotas `/internal/v1/*` (`PUT /internal/v1/tenants/{tenantId}/entitlements` transacional e `POST /internal/v1/tasks/send-email` fora da transação de I/O externo, sem jamais persistir links de senha em `response_body_json`). Índice `BTREE (expires_at)` para limpeza periódica. |
| `document_verifications` | Sim + fn pública* | `verification_code (PK)`, `tenant_id`, `doc_category (CLINICAL/RECEIPT)`, `clinic_name`, `issuer_name`, `issuer_license`, `issued_at`, `sha256_hash` | `*` Espelho mínimo não-sigiloso para `GET /public/v1/documents/verify/{code}` (`ADR-0002`, `ADR-0005`). RLS estrita por `tenant_id = current_tenant_id()` (sem `USING (true)`); leitura pública ocorre exclusivamente por função `SECURITY DEFINER` dedicada filtrando por `verification_code` + estado consolidado de `document_verification_events`, nunca expondo `tenant_id`. |
| `document_verification_events` | Sim | `(tenant_id, id) PK`, `verification_code`, `event_type (ISSUED/REVOKED/SUPERSEDED)`, `reason (nullable)`, `event_at`, `actor_user_id (nullable)` | **Append-only** (`RF-FIN-008`, `ADR-0005`): registra revogação de recibos estornados ou substituição de documentos sem mutar `document_verifications`. |
| `audit_logs` | Sim | `(tenant_id, timestamp_utc, id) PK` (`PARTITION BY RANGE (timestamp_utc)`), `unit_id`, `actor_user_id`, `actor_name`, `actor_role`, `module_code`, `action_type`, `entity_type`, `entity_id`, `before_state_json`, `after_state_json`, `ip_address`, `user_agent`, `justification` | **Append-only** via `REVOKE` + trigger (`RN-AUD-001`) e **particionada nativamente por tempo** (evitando migração traumática sob trigger imutável em escala). Evita replicar PII desnecessária em claro no JSON (`RN-PAC-002`). |
| `platform_admin_audit_logs` | Não (interno) | `id (PK)`, `timestamp_utc`, `operator_email`, `target_tenant_id (nullable)`, `action_type`, `payload_summary_json`, `reason`, `ip_address` | **Append-only** via `REVOKE` + trigger (`RN-MOD-006`, `ADR-0009`): registra 100% das ações executadas via `cmd/admin-cli` / `/internal/v1/*`. |
| `rate_limit_buckets` | Não (interno, `UNLOGGED`) | `(bucket_key, window_start) PK`, `hits INT NOT NULL`, `expires_at TIMESTAMPTZ NOT NULL` | Tabela `UNLOGGED` (zero WAL) para rate limiting distribuído sem Redis no MVP (`ADR-0009`, `RNF-SEG-004`), com `GRANT SELECT, INSERT, UPDATE, DELETE` para `odontobit_app`. |

### 4.2. Pacientes e Conformidade de Privacidade (`MOD-PAC`)

| Tabela | RLS | Colunas Principais | Notas e Regras |
| :--- | :---: | :--- | :--- |
| `patients` | Sim | `(tenant_id, id) PK`, `origin_unit_id (nullable)`, `merged_into_patient_id (nullable)`, `record_number (UK por tenant via tenant_sequences)`, `external_legacy_code (nullable)`, `full_name`, `full_name_normalized`, `social_name`, `national_id_type`, `national_id`, `national_id_normalized (UK parcial WHERE national_id_normalized IS NOT NULL AND merged_into_patient_id IS NULL AND anonymized_at IS NULL)`, `secondary_id_type`, `secondary_id`, `nationality_country_code (nullable)`, `birth_date`, `gender`, `phone_primary (formato livre)`, `whatsapp_opt_in`, `phone_secondary`, `email`, `address_json`, `photo_gcs_path`, `reference_dentist_id`, `origin`, `tags_json`, `status`, `is_quick_registration`, `anonymized_at (nullable)`, `version INT NOT NULL DEFAULT 1`, `created_at`, `updated_at` | Regra dual de guarda legal vs. anonimização de pré-cadastro sem atendimento (`RN-PAC-002`) + suporte a mesclagem segura (`merged_into_patient_id`, `RF-PAC-005`) + código legado opcional para migrações (`external_legacy_code`, `RF-PAC-001`); protegida por `version` / `If-Match`. `origin_unit_id` prepara relatórios por unidade em `MOD-MULTI` mantendo o paciente compartilhado no tenant. Aceita documentos do país e `PASSPORT`/`FOREIGN_ID` com chave `<ISO>:<NUM>` (`RF-LOC-004`, `RN-LOC-006`). Telefones são salvos em formato livre (sem obrigatoriedade de `E.164`); a busca incremental tolerante à formatação (`US-03-04`) normaliza dígitos na consulta/índice funcional. |
| `patient_guardians` | Sim | `(tenant_id, id) PK`, `patient_id`, `linked_patient_id (nullable)`, `full_name`, `national_id_type`, `national_id`, `national_id_normalized`, `relationship`, `phone (formato livre)`, `is_legal_guardian`, `is_default_payer` | `is_default_payer` alimenta recibos e declarações fiscais locais (`RF-PAC-002`, `RN-PAC-001`). |
| `patient_alerts` | Sim | `(tenant_id, id) PK`, `patient_id`, `category (ALLERGY/SYSTEMIC/SPECIAL_CARE/ADMIN)`, `severity (CRITICAL/WARNING)`, `active_ingredient (nullable)`, `description`, `source (MANUAL/ANAMNESIS)`, `is_active`, `created_by_user_id`, `created_at` | `active_ingredient` viabiliza alerta de alergia medicamentosa (`RN-DOC-003`). |
| `patient_attachment_folders` | Sim | `(tenant_id, id) PK`, `patient_id`, `parent_folder_id (nullable FK patient_attachment_folders)`, `name`, `created_by_user_id`, `created_at`, `deleted_at` | Organização hierárquica **multi-nível** na galeria de anexos/fotos do paciente (`RF-PAC-006`, `RN-PAC-003`), com validação anti-ciclo e exclusão lógica em cascata exigindo dupla confirmação quando houver arquivos na pasta/subpastas. |
| `patient_attachments` | Sim | `(tenant_id, id) PK`, `patient_id`, `folder_id (nullable FK patient_attachment_folders)`, `category`, `title`, `description`, `mime_type`, `size_bytes`, `gcs_path`, `sha256_hash`, `uploaded_by_user_id`, `created_at`, `deleted_at` | Arquivos privados no GCS (`ADR-0005`); `size_bytes` contabilizado na cota `max_storage_bytes` (`RN-MOD-005`). |
| `patient_consents` | Sim | `(tenant_id, id) PK`, `patient_id`, `guardian_id (nullable FK patient_guardians)`, `guardian_verified_method (nullable)`, `consent_type (PRIVACY_POLICY/IMAGE_USE/COMMUNICATION)`, `regulatory_framework (ex.: LGPD/PIPEDA/GDPR/GENERIC)`, `term_version`, `granted`, `recorded_at`, `recorded_by_user_id`, `ip_address` | Histórico versionado de opt-in/opt-out (`RF-PAC-007`); exige `guardian_id` para menores de idade (`AgeOfMajority` — LGPD Art. 14). |
| `patient_exports` | Sim | `(tenant_id, id) PK`, `patient_id`, `requested_by_user_id`, `include_clinical_data`, `status (PENDING/PROCESSING/READY/FAILED/EXPIRED)`, `gcs_zip_path (nullable)`, `sha256_hash (nullable)`, `size_bytes (nullable)`, `expires_at (nullable)`, `error_message (nullable)`, `created_at`, `completed_at (nullable)` | Dossiê exportável do prontuário do paciente (`RF-PAC-009`, `RNF-SEG-003`, `RN-MOD-004` — liberado inclusive em `READ_ONLY`), gerado assincronamente em `exports/` no GCS com expurgo em 24h. |

### 4.3. Agenda e Gestão de Consultas (`MOD-AGE`)

| Tabela | RLS | Colunas Principais | Notas e Regras |
| :--- | :---: | :--- | :--- |
| `dentist_schedules` | Sim | `(tenant_id, id) PK`, `unit_id`, `dentist_user_id`, `day_of_week (0..6)`, `start_time`, `end_time`, `room_id (nullable)`, `effective_from`, `effective_until` | Escala semanal recorrente por dentista (`RF-AGE-003`). |
| `agenda_blocks` | Sim | `(tenant_id, id) PK`, `unit_id`, `dentist_user_id (nullable)`, `room_id (nullable)`, `event_kind (BLOCK/COMMITMENT)`, `is_blocking BOOLEAN NOT NULL DEFAULT true`, `title (nullable)`, `starts_at`, `ends_at`, `reason`, `recurrence_rule (nullable)` | Definição de bloqueios (`BLOCK`), compromissos administrativos bloqueantes (`COMMITMENT`, `is_blocking = true`) e lembretes internos não-bloqueantes (`COMMITMENT`, `is_blocking = false`) por dentista, sala ou globais (`RF-AGE-004`, `RN-AGE-003`). `title` nunca é obrigatório (pode ser pré-preenchido como sugestão na UI em `COMMITMENT`). |
| `agenda_block_occurrences` | Sim | `(tenant_id, id) PK`, `block_id`, `unit_id`, `dentist_user_id (nullable)`, `room_id (nullable)`, `slot_range TSRANGE/TSTZRANGE` | Ocorrências materializadas em janela móvel (12 meses) apenas dos eventos com `is_blocking = true` em `agenda_blocks`, permitindo checagem concorrente atômica (`EXCLUDE USING gist`) junto à agenda (`RF-AGE-004`, `RF-AGE-006`, `RN-AGE-003`). |
| `appointments` | Sim | `(tenant_id, id) PK`, `unit_id`, `patient_id`, `dentist_user_id`, `room_id (nullable)`, `starts_at`, `ends_at`, `appointment_type`, `title_free_text`, `planned_service_ids_json`, `status`, `is_overbooking`, `overbooking_authorized_by`, `rescheduled_from_id (nullable)`, `cancel_reason_code`, `notes`, `checked_in_at`, `started_at`, `finished_at`, `version INT NOT NULL DEFAULT 1`, `created_by_user_id`, `created_at` | **3 constraints `EXCLUDE USING gist` parciais independentes** usando `tstzrange(starts_at, ends_at, '[)') WITH &&` (`WHERE status NOT IN ('CANCELLED','RESCHEDULED','NO_SHOW') AND is_overbooking = false`): (1) por dentista `(tenant_id, dentist_user_id)`, (2) por sala `(tenant_id, room_id)` com `room_id IS NOT NULL`, e (3) por paciente `(tenant_id, patient_id)` — impedindo sobreposição concorrente de forma atômica (`RF-AGE-006`). Protegida por concorrência otimista (`version` / `If-Match`). |
| `appointment_status_history` | Sim | `(tenant_id, id) PK`, `appointment_id`, `from_status`, `to_status`, `reason`, `changed_by_user_id`, `changed_at` | Calcula tempo de espera e duração real (`RN-AGE-002`). |

### 4.4. Catálogo de Serviços e Tabela Particular (`MOD-SERV`)

| Tabela | RLS | Colunas Principais | Notas e Regras |
| :--- | :---: | :--- | :--- |
| `procedure_reference_catalog` | Não (global) | `(catalog_system, code) PK`, `country_code (nullable)`, `description`, `specialty`, `item_type`, `anatomical_scope`, `catalog_version` | Base oficial versionada compartilhada somente leitura (`RN-SRV-002`, `RNF-LEG-002`, `ADR-0008` — ex.: `catalog_system = 'TUSS'` para `MOD-LOC-BR`, extensível para CDT/USC&LS). |
| `service_items` | Sim | `(tenant_id, id) PK`, `internal_code`, `external_code_system (nullable)`, `external_code (nullable)`, `item_type (CONSULTATION/PROCEDURE/EXAM/PACKAGE)`, `specialty`, `commercial_name`, `technical_name`, `anatomical_scope (TOOTH/FACE/ARCH/QUADRANT/GENERAL)`, `default_duration_min`, `fiscal_metadata_json`, `is_active` | Catálogo próprio do tenant (`RF-SRV-001..003`); no `MOD-LOC-BR`, `fiscal_metadata_json` pode armazenar `lc116_code`. |
| `price_tables` | Sim | `(tenant_id, id) PK`, `name`, `table_type (PRIVATE)`, `currency_code (ISO 4217)`, `valid_from`, `valid_until`, `is_default`, `is_active` | MVP usa 1 tabela ativa padrão; schema já suporta múltiplas tabelas e moedas distintas por unidade na R2/R4 (`RF-SRV-004`, `RN-LOC-005`). |
| `price_table_items` | Sim | `(tenant_id, price_table_id, service_item_id) PK`, `sale_price_minor BIGINT`, `min_price_minor BIGINT` | Valores em *minor units* copiados (snapshot) ao criar orçamento (`RN-SRV-001`). |

### 4.5. Prontuário Clínico, Odontograma, Orçamentos e Documentos (`MOD-CLIN`)

| Tabela | RLS | Colunas Principais | Notas e Regras |
| :--- | :---: | :--- | :--- |
| `anamnesis_templates` | Sim | `(tenant_id, id) PK`, `name`, `is_default`, `questions_schema_json`, `is_active`, `version` | Define perguntas e quais respostas geram alerta automático (`RF-CLN-001`). |
| `patient_anamneses` | Sim | `(tenant_id, id) PK`, `patient_id`, `template_id`, `template_version`, `answers_json`, `validated_by_dentist_id`, `created_at` | Versionamento histórico preservado (`RF-CLN-001`). |
| `odontogram_entries` | Sim | `(tenant_id, id) PK`, `unit_id`, `patient_id`, `chart_kind (DENTAL_CLINICAL/PEDIATRIC_MIXED/PERIODONTAL/ORTHODONTIC)`, `dentition_context (PERMANENT/DECIDUOUS/MIXED)`, `entry_state (PRE_EXISTING/PLANNED/COMPLETED/NOTE)`, `status (ACTIVE/SUPERSEDED/CANCELLED)`, `supersedes_entry_id (nullable)`, `condition_or_procedure (nullable quando entry_state = NOTE)`, `service_item_id (nullable)`, `treatment_plan_item_id (nullable)`, `clinical_evolution_id (nullable)`, `metadata_json`, `notes`, `recorded_by_dentist_id`, `recorded_at` | Modelo genérico e extensível que abstrai modelos de odontograma (`RF-CLN-003`), incluindo anotações rápidas colaborativas por dente (`entry_state = NOTE`, onde `condition_or_procedure` é opcional; filtros rápidos: *Aberto* = `PLANNED`, *Finalizado* = `COMPLETED` + `PRE_EXISTING`, *Anotações* = `NOTE`), preservando histórico temporal imutável (`supersedes_entry_id`) e vínculo com evoluções e planos. |
| `odontogram_entry_targets` | Sim | `(tenant_id, id) PK`, `entry_id`, `target_type (TOOTH/TOOTH_FACE/ROOT/MAXILLA/MANDIBLE/UPPER_ARCH/LOWER_ARCH/FACE/QUADRANT/FULL_MOUTH)`, `tooth_fdi (nullable, 11..48 permanentes e 51..85 decíduos)`, `tooth_surface (nullable: M/D/O/I/V/L/P com validação anatômica)`, `region_code (nullable: Q1..Q4/MAXILLA/MANDIBLE/UPPER_ARCH/LOWER_ARCH/FACE/FULL_MOUTH)` | Permite vincular **1..N alvos anatômicos simultâneos** a uma mesma anotação (ex.: `UPPER_ARCH` + `LOWER_ARCH`, ou `MAXILLA` + `FACE`, ou múltiplos dentes decíduos/permanentes em dentição mista). Armazenamento canônico em FDI ISO 3950 com conversão plugável para Universal (ADA)/Palmer via `CountryPack` (`RF-CLN-003`, `ADR-0008`). |
| `clinical_evolutions` | Sim | `(tenant_id, id) PK`, `unit_id`, `patient_id`, `appointment_id (nullable)`, `dentist_user_id`, `chief_complaint`, `clinical_exam`, `procedures_summary_json`, `notes`, `signed_at (nullable)`, `signed_by_license`, `version INT NOT NULL DEFAULT 1`, `created_at`, `updated_at` | Imutável após `signed_at IS NOT NULL` (`RF-CLN-005`, `unit_id` preparado para `MOD-MULTI`); protegida por `version` enquanto rascunho. |
| `clinical_evolution_addenda` | Sim | `(tenant_id, id) PK`, `evolution_id`, `dentist_user_id`, `dentist_license`, `content`, `created_at` | Retificações datadas e imutáveis (`RF-CLN-005`). |
| `treatment_plans` | Sim | `(tenant_id, id) PK`, `unit_id`, `patient_id`, `dentist_user_id`, `plan_number (UK por tenant via tenant_sequences)`, `currency_code (ISO 4217)`, `status (DRAFT/PRESENTED/APPROVED/REJECTED/EXPIRED/IN_PROGRESS/COMPLETED)`, `subtotal_minor BIGINT`, `discount_amount_minor BIGINT`, `total_amount_minor BIGINT`, `valid_until`, `payment_terms_text`, `approved_at`, `pdf_document_id (nullable)`, `version INT NOT NULL DEFAULT 1`, `created_at` | `RF-CLN-006`, `RF-CLN-007`; preserva snapshot da moeda vigente na aprovação (`RN-LOC-005`) e `unit_id` para `MOD-MULTI`; protegida por `version` / `If-Match`. |
| `treatment_plan_items` | Sim | `(tenant_id, id) PK`, `treatment_plan_id`, `service_item_id (nullable)`, `description_snapshot`, `anatomical_targets_json`, `unit_price_snapshot_minor BIGINT`, `discount_amount_minor BIGINT`, `final_price_minor BIGINT`, `executor_dentist_id`, `status (PROPOSED/APPROVED/IN_PROGRESS/COMPLETED/CANCELLED)` | Snapshot de preço imutável em *minor units* (`RN-SRV-001`) com status individual suportando aprovação parcial e aditivos (`RF-CLN-007`). |
| `document_templates` | Sim | `(tenant_id, id) PK`, `doc_type (DECLARATION/REFERRAL/POST_OP/TCLE)`, `name`, `body_template`, `is_active` | Variáveis dinâmicas `{{paciente.nome}}` etc. (`RF-DOC-006`). |
| `medication_kits` | Sim | `(tenant_id, id) PK`, `owner_dentist_id (nullable=clínica)`, `kit_type (PRESCRIPTION/EXAM_REQUEST)`, `name`, `items_json` | Kits favoritos de receitas e de solicitações de exames (`RF-DOC-003`, `RF-DOC-010`). |
| `clinical_documents` | Sim | `(tenant_id, id) PK`, `unit_id`, `patient_id`, `appointment_id (nullable)`, `issued_by_user_id`, `issued_by_license (nullable)`, `doc_type (PRESCRIPTION_SIMPLE/PRESCRIPTION_CONTROLLED/CERTIFICATE/EXAM_REQUEST/ATTENDANCE_DECL/GENERIC_DECL/TREATMENT_PLAN/TCLE)`, `layout (A4/A5/LETTER/HALF_LETTER/LETTERHEAD)`, `cid10_code (nullable)`, `cid10_patient_authorized`, `external_prescription_ref (nullable)`, `verification_code (UK)`, `storage_status (PENDING_ARCHIVE/ARCHIVED)`, `snapshot_json`, `gcs_pdf_path`, `file_size_bytes BIGINT`, `sha256_hash`, `signed_sha256_hash (nullable)`, `issued_at` | **Imutável** via trigger (`RF-DOC-009`, `ADR-0005`, `ADR-0008`); inclui `TCLE`, `external_prescription_ref` (`RF-DOC-002`), `storage_status` (evita artefato órfão em bucket WORM), `signed_sha256_hash` (prepara PAdES R2) e `unit_id` (`MOD-MULTI`). |
| `exam_requests` | Sim | `(tenant_id, id) PK`, `unit_id`, `patient_id`, `document_id`, `dentist_user_id`, `urgency (ELECTIVE/URGENT)`, `clinical_indication`, `cid10_code (nullable)`, `suggested_lab`, `items_json`, `status (REQUESTED/RESULT_ATTACHED/EVALUATED)`, `result_attachment_ids_json`, `created_at`, `updated_at` | Ciclo de vida completo da solicitação de exames (`RF-DOC-010`). |

### 4.6. Financeiro Básico e Livro Caixa (`MOD-FIN` — Opcional)

| Tabela | RLS | Colunas Principais | Notas e Regras |
| :--- | :---: | :--- | :--- |
| `financial_accounts` | Sim | `(tenant_id, id) PK`, `unit_id`, `name`, `account_type (CASH/BANK/CARD_ACQUIRER)`, `currency_code (ISO 4217)`, `initial_balance_minor BIGINT`, `is_active` | `RF-FIN-001`; `currency_code` imutável após primeiro pagamento/transferência (`RN-LOC-005`). |
| `chart_of_accounts` | Sim | `(tenant_id, id) PK`, `parent_id (nullable)`, `code`, `name`, `entry_type (INCOME/EXPENSE)`, `tax_metadata_json`, `is_active` | `RF-FIN-002`; `tax_metadata_json` preparado e validado pelo `MetadataSchemaValidator` do `CountryPack` ativo para extensões fiscais na R2 (ex.: naturezas dedutíveis do Carnê-Leão no `MOD-LOC-BR` — `RF-IR-001`, `ADR-0008`). |
| `financial_entries` | Sim | `(tenant_id, id) PK`, `unit_id`, `entry_type (RECEIVABLE/PAYABLE)`, `category_id`, `patient_id (nullable)`, `treatment_plan_id (nullable)`, `appointment_id (nullable)`, `dentist_user_id (nullable)`, `currency_code (ISO 4217)`, `payer_name`, `payer_tax_id_type`, `payer_tax_id`, `beneficiary_name`, `beneficiary_tax_id_type`, `beneficiary_tax_id`, `supplier_name`, `description`, `installment_group_id`, `installment_number`, `installment_total`, `due_date`, `amount_minor BIGINT`, `status (OPEN/PARTIAL/PAID/OVERDUE/CANCELLED)`, `attachment_gcs_path`, `version INT NOT NULL DEFAULT 1`, `created_at` | Suporta receitas avulsas sem vínculo a paciente (`patient_id IS NULL`) além de receitas vinculadas a pacientes/orçamentos (`RF-FIN-005`, `RF-FIN-009`); `payer_tax_id` e `beneficiary_tax_id` viabilizam recibos/Receita Saúde no MVP e exportações fiscais locais na R2 (`RF-IR-001`); protegida por `version` / `If-Match`. |
| `financial_entry_allocations` | Sim | `(tenant_id, entry_id, treatment_plan_item_id) PK`, `amount_minor BIGINT` | Rateio explícito de títulos/parcelas por `treatment_plan_item_id`, preparando repasses por dentista executor na R2 (`RF-FIN-005`, `RF-FIN-012`). |
| `financial_payments` | Sim | `(tenant_id, id) PK`, `unit_id`, `entry_id`, `account_id`, `movement_kind (PAYMENT/REVERSAL)`, `reverses_payment_id (nullable)`, `payment_date (DATE na units.timezone)`, `currency_code (ISO 4217)`, `gross_amount_minor BIGINT`, `fee_amount_minor BIGINT NOT NULL DEFAULT 0`, `net_amount_minor BIGINT`, `installments_count INT NOT NULL DEFAULT 1`, `payment_method (CASH/DEBIT_CARD/CREDIT_CARD/BANK_TRANSFER/INSTANT_PAYMENT/BANK_SLIP/CHECK/OTHER + códigos do CountryPack ex.: PIX/BOLETO)`, `fiscal_receipt_status (PENDING/ISSUED_EXTERNAL/EXEMPT_PJ/NOT_APPLICABLE)`, `fiscal_receipt_ref (nullable)`, `reversal_justification (nullable)`, `recorded_by_user_id`, `created_at` | **Fonte única *append-only* do Livro Caixa** (`RF-FIN-003`, `RF-FIN-006`, `RF-FIN-007`, `RF-FIN-008`, `RN-IR-001`, `RN-FIN-002`). Estorno gera nova linha `movement_kind = 'REVERSAL'` com sinal negativo na data efetiva do estorno (sem alterar dias fechados) e evento `REVOKED` em `document_verification_events`. `fiscal_receipt_status` controla pendências do **Receita Saúde** (PF Brasil) por parcela quitada, recebendo `NOT_APPLICABLE` automaticamente para receitas avulsas sem vínculo a paciente (`patient_id IS NULL` — `RN-FIN-002`). Moeda deve coincidir com `financial_accounts.currency_code` (`RN-LOC-005`). |
| `financial_receipts` | Sim | `(tenant_id, id) PK`, `unit_id`, `payment_id (UK)`, `receipt_number (UK por tenant via tenant_sequences)`, `verification_code (UK)`, `storage_status (PENDING_ARCHIVE/ARCHIVED)`, `snapshot_json`, `gcs_pdf_path`, `file_size_bytes BIGINT`, `sha256_hash`, `issued_at` | Recibo/Comprovante odontológico **imutável** via trigger (`RF-FIN-007`) + espelho em `document_verifications` e eventos em `document_verification_events`. |
| `financial_account_transfers` | Sim | `(tenant_id, id) PK`, `unit_id`, `from_account_id`, `to_account_id`, `currency_code (ISO 4217)`, `transfer_date (DATE na units.timezone)`, `amount_minor BIGINT`, `notes`, `is_reversed`, `reversed_at`, `created_by_user_id`, `created_at` | Transferências internas entre contas/caixas de mesma moeda (`US-08-01`, `RN-LOC-005`): ajustam saldos de conta **sem** entrar como receita/despesa em exportações fiscais (`RN-IR-001`). |
| `financial_saved_filters` | Sim | `(tenant_id, id) PK`, `owner_user_id (FK composta users)`, `scope (CASHBOOK)`, `name`, `filters_json`, `created_at` | Combinações favoritas de filtros salvas no Livro Caixa por usuário (`RF-FIN-003`, `US-08-04`); isoladas por `owner_user_id` (preferência pessoal de UI — exclusão física permitida pelo próprio usuário). |
| `tax_exports` *(R2 — `EP-12`)* | Sim | `(tenant_id, id) PK`, `unit_id`, `country_code (ISO 3166-1)`, `export_type (ex.: br-carne-leao/br-dmed/...)`, `dentist_user_id (nullable)`, `competence_year`, `competence_month (nullable)`, `currency_code (ISO 4217)`, `summary_json`, `gcs_export_path`, `generated_by_user_id`, `generated_at` | **Adiada para Release 2 (`US-12-04`)** — histórico agnóstico de exportações fiscais geradas pelos `TaxExportProvider` de cada `MOD-LOC-<ISO>` (`RF-IR-003`, `RN-IR-002`, `RN-LOC-002`, `ADR-0008`). |

---

## 5. Índices Críticos de Desempenho (`RNF-DES-001`)

| Tabela | Índice | Finalidade |
| :--- | :--- | :--- |
| `users` | `BTREE (lower(email))` + `UNIQUE (tenant_id, firebase_uid)` | Lookup determinístico de e-mail em eventos de auth/recuperação sem sequential scan. |
| `units` / `clinic_rooms` | `UNIQUE (tenant_id) WHERE is_default = true` + `UNIQUE (tenant_id, unit_id, code) WHERE status != 'INACTIVE'` | Garante unidade padrão única e permite recriar códigos de salas inativadas. |
| `patients` | `GIN (full_name_normalized gin_trgm_ops)` + `BTREE (tenant_id, national_id_normalized)` + `BTREE (tenant_id, phone_primary)` + `BTREE (tenant_id, external_legacy_code) WHERE external_legacy_code IS NOT NULL` | Busca incremental sem acento (incluindo código legado `external_legacy_code`) ≤ 300 ms em até 100k registros/tenant. |
| `patient_attachment_folders` / `patient_attachments` | `BTREE (tenant_id, patient_id, parent_folder_id) WHERE deleted_at IS NULL` + `BTREE (tenant_id, patient_id, folder_id, created_at DESC) WHERE deleted_at IS NULL` | Navegação na árvore de pastas multi-nível e galeria de anexos ativos do paciente sem varredura completa. |
| `appointments` / `agenda_block_occurrences` | `BTREE (tenant_id, unit_id, starts_at, ends_at)` + `BTREE (tenant_id, dentist_user_id, starts_at)` + `GIST` exclusão de conflito | Carregamento da agenda global/individual ≤ 400 ms e bloqueio atômico de sobreposição (incluindo bloqueios recorrentes materializados). |
| `odontogram_entries` / `odontogram_entry_targets` | `BTREE (tenant_id, patient_id, status, recorded_at DESC)` + `BTREE (tenant_id, entry_id)` + `BTREE (tenant_id, target_type, tooth_fdi)` | Estado atual e histórico temporal do odontograma por paciente/dente/região. |
| `clinical_evolutions` / `treatment_plans` / `clinical_documents` | `BTREE (tenant_id, patient_id, created_at DESC)` + `BTREE (tenant_id, patient_id, issued_at DESC)` + `BTREE (tenant_id, status)` | Prontuário, timeline 360°, orçamentos e histórico imutável de documentos sem full-table scan. |
| `user_sessions` | `BTREE (tenant_id, user_id, id) WHERE revoked_at IS NULL` + `BTREE (expires_at)` | Validação imediata de sessão ativa no Cloud Run (`ADR-0003`) e pruning periódico. |
| `financial_entries` | `BTREE (tenant_id, unit_id, entry_type, status, due_date)` + `BTREE (tenant_id, patient_id)` + `BTREE (tenant_id, treatment_plan_id)` | Contas a receber/pagar, inadimplência e visão financeira da ficha do paciente. |
| `financial_payments` | `BTREE (tenant_id, unit_id, payment_date, account_id)` + `BTREE (tenant_id, fiscal_receipt_status) WHERE fiscal_receipt_status = 'PENDING'` | Livro Caixa cronológico (incluindo contra-lançamentos `REVERSAL`) e painel de pendências Receita Saúde. |
| `financial_saved_filters` | `BTREE (tenant_id, owner_user_id, scope)` | Carregamento instantâneo dos filtros favoritos do Livro Caixa por usuário. |
| `audit_logs` | Particionada por `RANGE (timestamp_utc)` + `BTREE (tenant_id, timestamp_utc DESC)` + `BTREE (tenant_id, entity_type, entity_id)` | Consulta de trilha por período e histórico de entidade/paciente com escalabilidade de longo prazo. |
