# Modelagem de Dados do MVP (PostgreSQL + RLS)

Este documento define o modelo lógico/físico inicial do **Cloud SQL (PostgreSQL)** para a **Release 1 (MVP — `EP-01` a `EP-09`)**, em conformidade com a [Especificação Funcional](../especificacao-funcional/01-visao-geral-e-arquitetura-modular.md), o [Backlog MVP](../mvp/01-escopo-e-roadmap-mvp.md) e as decisões [ADR-0001](../adr/0001-arquitetura-gcp-cloud-run-go-e-onboarding-firebase.md) a [ADR-0007](../adr/0007-estrategia-testes-tdd-e-isolamento.md).

---

## 1. Convenções Globais do Banco de Dados

| Aspecto | Padrão Adotado | Motivo |
| :--- | :--- | :--- |
| **Identificadores** | `UUID` (geração **UUIDv7** na aplicação) | Ordenação temporal amigável a índices B-Tree + unicidade global sem vazamento de contagem sequencial. |
| **Multi-Tenancy (`ADR-0002`)** | `tenant_id UUID NOT NULL` em todas as tabelas de domínio + PK/UK composta `(tenant_id, id)` para FKs intratenant | Isolamento estrito e integridade referencial garantida dentro do mesmo tenant. |
| **Preparação Multi-Unidade** | `unit_id UUID NOT NULL` em tabelas operacionais (salas, agenda, contas, caixa) | Permite ativar `MOD-MULTI` na Release 4 sem migração destrutiva. |
| **Datas e Horas** | `TIMESTAMPTZ` (sempre em UTC) para instantes; `DATE` para datas civis (nascimento, vencimento, competência) | Evita bugs de fuso horário; a exibição respeita o fuso da clínica (`RF-CLI-007`). |
| **Valores Monetários** | `NUMERIC(14,2)` | Aritmética decimal exata sem erro de ponto flutuante, compatível com relatórios fiscais e Carnê-Leão. |
| **Exclusão Segura** | `deleted_at TIMESTAMPTZ` / `status` (`ACTIVE`/`INACTIVE`) | Proibição de exclusão física em dados clínicos, usuários com histórico, lançamentos e auditoria (`RF-USR-005`, `RN-PAC-002`, `RNF-LEG-001`). |
| **Extensões PostgreSQL** | `pg_trgm`, `btree_gist` | Busca incremental por trigramas em ≤ 300 ms (`RNF-DES-001`, sobre coluna `full_name_normalized`) e constraints `EXCLUDE USING gist` para prevenção atômica de sobreposição de horários na agenda (`RF-AGE-006`). |

---

## 2. Padrão Obrigatório de Row-Level Security (RLS) e Imutabilidade

### 2.1. Roles do Cloud SQL

- `odontobit_migrator`: usada exclusivamente pelo `goose` nas migrações CI/CD.
- `odontobit_app`: usada pelo serviço Go no Cloud Run (`NOSUPERUSER NOBYPASSRLS`).
- `odontobit_provisioner`: usada exclusivamente pelo pool isolado das rotas internas autenticadas via OIDC em `/internal/v1/*` (`POST /internal/v1/tenants/provision`, `PUT /internal/v1/tenants/{tenantId}/entitlements` e `POST /internal/v1/audit/auth-events` — `ADR-0001`, `ADR-0002`).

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

> **Comportamento *fail-closed*:** se uma transação não executar `SELECT set_config('app.tenant_id', $1, true)`, `NULLIF(..., '')` retorna `NULL` e nenhuma linha é lida ou escrita.

### 2.3. Triggers de Imutabilidade Legal

Seis tabelas exigem proteção física contra mutação/exclusão mesmo via SQL da aplicação:
1. **`audit_logs` (`RN-AUD-001`):** `REVOKE UPDATE, DELETE` para `odontobit_app` + trigger `BEFORE UPDATE OR DELETE` levantando exceção (*append-only*).
2. **`clinical_evolutions` (`RF-CLN-005`, `RNF-LEG-001`):** trigger `BEFORE UPDATE OR DELETE` bloqueia alteração ou exclusão quando `OLD.signed_at IS NOT NULL` (correções entram apenas em `clinical_evolution_addenda`).
3. **`clinical_evolution_addenda` (`RF-CLN-005`, `RNF-LEG-001`):** trigger `BEFORE UPDATE OR DELETE` impede alteração ou exclusão após criação.
4. **`clinical_documents` (`RF-DOC-009`, `RN-CLI-001`):** trigger `BEFORE UPDATE OR DELETE` impede alteração do `gcs_pdf_path`, `sha256_hash`, `snapshot_json` e `issued_at`.
5. **`financial_receipts` (`RF-FIN-007`, `RN-CLI-001`):** trigger `BEFORE UPDATE OR DELETE` garante imutabilidade do recibo numerado emitido, seu `sha256_hash`, `snapshot_json` e `gcs_pdf_path`.
6. **`document_verifications` (`RF-DOC-007`, `ADR-0002`, `ADR-0005`):** `REVOKE UPDATE, DELETE` para `odontobit_app` + trigger `BEFORE UPDATE OR DELETE` + `WITH CHECK` de `tenant_id` na inserção, impedindo que qualquer tenant sobrescreva ou invalide códigos de verificação alheios.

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
| `tenants` | Especial* | `id (PK)`, `slug (UK)`, `plan_code`, `status (PENDING_PAYMENT/ACTIVE/GRACE_PERIOD/READ_ONLY/SUSPENDED)`, `person_type (PF/PJ)`, `password_policy_json`, `password_expiration_days (nullable)`, `created_at`, `updated_at` | `*` Lida pelo tenant atual via `id = app.tenant_id`. `status = 'READ_ONLY'` bloqueia mutações preservando leitura e exportação legal de prontuários (`RN-MOD-004`, `ADR-0003`). `password_expiration_days = NULL` por padrão (NIST SP 800-63B — `RF-USR-004`, `ADR-0003`). |
| `provisioning_requests` | Não (interno) | `idempotency_key (PK)`, `onboarding_id (UK)`, `tenant_id`, `status (PENDING/DB_PROVISIONED/COMPLETED)`, `payload_json`, `created_at`, `updated_at` | Garante idempotência e recuperação de falhas parciais entre PostgreSQL e Identity Platform (`ADR-0001`). |
| `tenant_entitlements` | Sim | `(tenant_id, module_code) PK`, `contracted_enabled`, `operational_enabled`, `limits_json`, `valid_until`, `updated_at` | Módulo efetivo = `contracted_enabled AND operational_enabled` (`RF-MOD-001`, `RF-MOD-006`). |
| `units` | Sim | `(tenant_id, id) PK`, `name`, `is_default`, `timezone`, `slot_minutes`, `default_appt_minutes`, `inactivity_timeout_min`, `operating_hours_json`, `status` | 1 unidade padrão criada no provisionamento (`RF-CLI-005`, `RF-CLI-007`). |
| `clinic_profiles` | Sim | `(tenant_id, unit_id) PK`, `legal_name`, `trade_name`, `cpf_cnpj`, `municipal_reg`, `state_reg`, `tax_regime`, `cro_cl`, `cnes`, `sanitary_license_num`, `sanitary_license_expires_at`, `technical_director_user_id`, `address_json`, `ibge_city_code`, `contacts_json`, `logo_gcs_path`, `logo_mono_gcs_path`, `primary_color`, `footer_text` | `ibge_city_code` já armazenado para futura NFS-e (`RN-CLI-002`). |
| `clinic_rooms` | Sim | `(tenant_id, id) PK`, `unit_id`, `code`, `name`, `specialty`, `status (ACTIVE/MAINTENANCE/INACTIVE)` | Salas/cadeiras para visão global da agenda (`RF-CLI-006`). |
| `clinic_holidays` | Sim | `(tenant_id, id) PK`, `unit_id (nullable=global)`, `holiday_date`, `name`, `is_recurring` | Feriados e recessos (`RF-CLI-005`). |
| `roles` | Sim | `(tenant_id, id) PK`, `code`, `name`, `is_system`, `data_scope (OWN/UNIT/TENANT)`, `can_view_clinical_data` | Perfis padrão + customizados (`RF-PER-001..005`). |
| `role_permissions` | Sim | `(tenant_id, role_id, module_code, resource, action) PK` | Matriz granular `módulo:recurso:ação` (`RF-PER-003`). |
| `users` | Sim | `(tenant_id, id) PK`, `firebase_uid (UK por tenant)`, `role_id`, `default_unit_id`, `full_name`, `display_name`, `cpf`, `email (UK por tenant)`, `phone`, `job_title`, `is_dentist`, `status (INVITED/ACTIVE/SUSPENDED/INACTIVE)`, `avatar_gcs_path`, `password_changed_at`, `created_at`, `deactivated_at` | Soft delete obrigatório (`RF-USR-005`); `password_changed_at` controla expiração opcional de senha (`RF-USR-004`, `ADR-0003`); `UNIQUE (tenant_id, firebase_uid)` (no MVP: 1 e-mail = 1 tenant, com suporte a múltiplas filiais via `user_units`); trigger/check impede desativar último admin (`RN-PER-001`). |
| `user_units` | Sim | `(tenant_id, user_id, unit_id) PK`, `created_at` | Vincula um único usuário/e-mail a múltiplas filiais (`units`) do mesmo tenant para gestão multi-unidade (`MOD-MULTI`, header `X-Unit-Id`). |
| `dentist_profiles` | Sim | `(tenant_id, user_id) PK`, `cro_number`, `cro_uf`, `specialties_json`, `calendar_color`, `signature_gcs_path`, `default_duration_min` | Obrigatório quando `users.is_dentist = true` (`RF-USR-002`, `RN-DOC-001`). |
| `user_sessions` | Sim | `(tenant_id, id) PK`, `user_id`, `unit_id`, `ip_address`, `user_agent`, `created_at`, `last_seen_at`, `expires_at`, `revoked_at`, `revoked_by_user_id` | Validação imediata no Cloud Run com *write-throttling* em `last_seen_at` (atualizar apenas se diferença ≥ 2–5 min — `ADR-0003`, `RF-AUD-002`). |
| `api_idempotency_keys` | Sim | `(tenant_id, idempotency_key, route_key) PK`, `request_hash`, `status_code`, `response_body_json`, `created_at`, `expires_at` | Garante idempotência em pagamentos (`POST /api/v1/financial/payments`) e emissão de documentos (`POST /api/v1/clinical/documents/*`). |
| `document_verifications` | Especial (público)* | `verification_code (PK)`, `tenant_id`, `doc_category (CLINICAL/RECEIPT)`, `clinic_name`, `issuer_name`, `issuer_cro`, `issued_at`, `sha256_hash`, `is_valid` | `*` Espelho mínimo não-sigiloso para `GET /public/v1/documents/verify/{code}` sem relaxar RLS das tabelas clínicas/financeiras (`ADR-0002`, `ADR-0005`). `tenant_id` nunca é exposto na API pública; `INSERT` exige `tenant_id = app.tenant_id` e `UPDATE`/`DELETE` são bloqueados (*append-only*). |
| `audit_logs` | Sim | `(tenant_id, id) PK`, `unit_id`, `timestamp_utc`, `actor_user_id`, `actor_name`, `actor_role`, `module_code`, `action_type`, `entity_type`, `entity_id`, `before_state_json`, `after_state_json`, `ip_address`, `user_agent`, `justification` | **Append-only** via `REVOKE` + trigger (`RN-AUD-001`). Particionamento mensal opcional em escala. |

### 4.2. Pacientes e Conformidade LGPD (`MOD-PAC`)

| Tabela | RLS | Colunas Principais | Notas e Regras |
| :--- | :---: | :--- | :--- |
| `patients` | Sim | `(tenant_id, id) PK`, `record_number (UK por tenant)`, `full_name`, `full_name_normalized`, `social_name`, `cpf (UK parcial por tenant WHERE cpf IS NOT NULL)`, `rg`, `birth_date`, `gender`, `phone_primary`, `whatsapp_opt_in`, `phone_secondary`, `email`, `address_json`, `photo_gcs_path`, `reference_dentist_id`, `origin`, `tags_json`, `status`, `is_quick_registration`, `created_at`, `updated_at` | Sem exclusão física (`RN-PAC-002`). `full_name_normalized` (minúsculas sem acentos, mantida pela aplicação/trigger) indexada com `GIN (full_name_normalized gin_trgm_ops)` + índices em `cpf` e `phone_primary` (`RNF-DES-001`). |
| `patient_guardians` | Sim | `(tenant_id, id) PK`, `patient_id`, `linked_patient_id (nullable)`, `full_name`, `cpf`, `relationship`, `phone`, `is_legal_guardian`, `is_default_payer` | `is_default_payer` alimenta recibos e Carnê-Leão (`RF-PAC-002`, `RN-PAC-001`). |
| `patient_alerts` | Sim | `(tenant_id, id) PK`, `patient_id`, `category (ALLERGY/SYSTEMIC/SPECIAL_CARE/ADMIN)`, `severity (CRITICAL/WARNING)`, `active_ingredient (nullable)`, `description`, `source (MANUAL/ANAMNESIS)`, `is_active`, `created_by_user_id`, `created_at` | `active_ingredient` viabiliza alerta de alergia medicamentosa (`RN-DOC-003`). |
| `patient_attachments` | Sim | `(tenant_id, id) PK`, `patient_id`, `category`, `title`, `description`, `mime_type`, `size_bytes`, `gcs_path`, `sha256_hash`, `uploaded_by_user_id`, `created_at`, `deleted_at` | Arquivos privados no GCS (`ADR-0005`). |
| `patient_consents` | Sim | `(tenant_id, id) PK`, `patient_id`, `consent_type (LGPD_PRIVACY/IMAGE_USE/COMMUNICATION)`, `term_version`, `granted`, `recorded_at`, `recorded_by_user_id`, `ip_address` | Histórico versionado de opt-in/opt-out (`RF-PAC-007`). |

### 4.3. Agenda e Gestão de Consultas (`MOD-AGE`)

| Tabela | RLS | Colunas Principais | Notas e Regras |
| :--- | :---: | :--- | :--- |
| `dentist_schedules` | Sim | `(tenant_id, id) PK`, `unit_id`, `dentist_user_id`, `day_of_week (0..6)`, `start_time`, `end_time`, `room_id (nullable)`, `effective_from`, `effective_until` | Escala semanal recorrente por dentista (`RF-AGE-003`). |
| `agenda_blocks` | Sim | `(tenant_id, id) PK`, `unit_id`, `dentist_user_id (nullable)`, `room_id (nullable)`, `starts_at`, `ends_at`, `reason`, `recurrence_rule (nullable)` | Bloqueios por dentista, sala ou global (`RF-AGE-004`). |
| `appointments` | Sim | `(tenant_id, id) PK`, `unit_id`, `patient_id`, `dentist_user_id`, `room_id (nullable)`, `starts_at`, `ends_at`, `appointment_type`, `title_free_text`, `planned_service_ids_json`, `status`, `is_overbooking`, `overbooking_authorized_by`, `rescheduled_from_id (nullable)`, `cancel_reason_code`, `notes`, `checked_in_at`, `started_at`, `finished_at`, `created_by_user_id`, `created_at` | **3 constraints `EXCLUDE USING gist` parciais independentes** usando `tstzrange(starts_at, ends_at, '[)') WITH &&` (`WHERE status NOT IN ('CANCELLED','RESCHEDULED','NO_SHOW') AND is_overbooking = false`): (1) por dentista `(tenant_id, dentist_user_id)`, (2) por sala `(tenant_id, room_id)` com `room_id IS NOT NULL`, e (3) por paciente `(tenant_id, patient_id)` — impedindo sobreposição concorrente de forma atômica (`RF-AGE-006`). |
| `appointment_status_history` | Sim | `(tenant_id, id) PK`, `appointment_id`, `from_status`, `to_status`, `reason`, `changed_by_user_id`, `changed_at` | Calcula tempo de espera e duração real (`RN-AGE-002`). |

### 4.4. Catálogo de Serviços e Tabela Particular (`MOD-SERV`)

| Tabela | RLS | Colunas Principais | Notas e Regras |
| :--- | :---: | :--- | :--- |
| `tuss_reference_catalog` | Não (global) | `tuss_code (PK)`, `description`, `specialty`, `item_type`, `anatomical_scope`, `catalog_version` | Base oficial versionada compartilhada somente leitura (`RN-SRV-002`, `RNF-LEG-002`). |
| `service_items` | Sim | `(tenant_id, id) PK`, `internal_code`, `tuss_code (nullable)`, `item_type (CONSULTATION/PROCEDURE/EXAM/PACKAGE)`, `specialty`, `commercial_name`, `technical_name`, `anatomical_scope (TOOTH/FACE/ARCH/QUADRANT/GENERAL)`, `default_duration_min`, `lc116_code (nullable)`, `is_active` | Catálogo próprio do tenant (`RF-SRV-001..003`). |
| `price_tables` | Sim | `(tenant_id, id) PK`, `name`, `table_type (PRIVATE)`, `valid_from`, `valid_until`, `is_default`, `is_active` | MVP usa 1 tabela ativa padrão; schema já suporta múltiplas tabelas na R2 (`RF-SRV-004`). |
| `price_table_items` | Sim | `(tenant_id, price_table_id, service_item_id) PK`, `sale_price NUMERIC(14,2)`, `min_price NUMERIC(14,2)` | Valores são copiados (snapshot) ao criar orçamento (`RN-SRV-001`). |

### 4.5. Prontuário Clínico, Odontograma, Orçamentos e Documentos (`MOD-CLIN`)

| Tabela | RLS | Colunas Principais | Notas e Regras |
| :--- | :---: | :--- | :--- |
| `anamnesis_templates` | Sim | `(tenant_id, id) PK`, `name`, `is_default`, `questions_schema_json`, `is_active`, `version` | Define perguntas e quais respostas geram alerta automático (`RF-CLN-001`). |
| `patient_anamneses` | Sim | `(tenant_id, id) PK`, `patient_id`, `template_id`, `template_version`, `answers_json`, `validated_by_dentist_id`, `created_at` | Versionamento histórico preservado (`RF-CLN-001`). |
| `odontogram_entries` | Sim | `(tenant_id, id) PK`, `patient_id`, `dentition_type (PERMANENT/DECIDUOUS)`, `tooth_fdi (11..85)`, `faces_json (M/D/O/I/V/L/P/ROOT/ARCH)`, `entry_state (PRE_EXISTING/PLANNED/COMPLETED)`, `condition_or_procedure`, `service_item_id (nullable)`, `treatment_plan_item_id (nullable)`, `notes`, `recorded_by_dentist_id`, `recorded_at` | Histórico temporal completo por dente/face (`RF-CLN-003`). |
| `clinical_evolutions` | Sim | `(tenant_id, id) PK`, `patient_id`, `appointment_id (nullable)`, `dentist_user_id`, `chief_complaint`, `clinical_exam`, `procedures_summary_json`, `notes`, `signed_at (nullable)`, `signed_by_cro`, `created_at`, `updated_at` | Imutável após `signed_at IS NOT NULL` (`RF-CLN-005`). |
| `clinical_evolution_addenda` | Sim | `(tenant_id, id) PK`, `evolution_id`, `dentist_user_id`, `dentist_cro`, `content`, `created_at` | Retificações datadas e imutáveis (`RF-CLN-005`). |
| `treatment_plans` | Sim | `(tenant_id, id) PK`, `patient_id`, `dentist_user_id`, `plan_number`, `status (DRAFT/PRESENTED/APPROVED/REJECTED/EXPIRED/IN_PROGRESS/COMPLETED)`, `subtotal`, `discount_amount`, `total_amount`, `valid_until`, `payment_terms_text`, `approved_at`, `pdf_document_id (nullable)`, `created_at` | `RF-CLN-006`, `RF-CLN-007`. |
| `treatment_plan_items` | Sim | `(tenant_id, id) PK`, `treatment_plan_id`, `service_item_id (nullable)`, `description_snapshot`, `tooth_fdi (nullable)`, `faces_json`, `unit_price_snapshot`, `discount_amount`, `final_price`, `executor_dentist_id`, `status (PLANNED/COMPLETED/CANCELLED)` | Snapshot de preço imutável (`RN-SRV-001`). |
| `document_templates` | Sim | `(tenant_id, id) PK`, `doc_type (DECLARATION/REFERRAL/POST_OP/TCLE)`, `name`, `body_template`, `is_active` | Variáveis dinâmicas `{{paciente.nome}}` etc. (`RF-DOC-006`). |
| `medication_kits` | Sim | `(tenant_id, id) PK`, `owner_dentist_id (nullable=clínica)`, `kit_type (PRESCRIPTION/EXAM_REQUEST)`, `name`, `items_json` | Kits favoritos de receitas e de solicitações de exames (`RF-DOC-003`, `RF-DOC-010`). |
| `clinical_documents` | Sim | `(tenant_id, id) PK`, `patient_id`, `appointment_id (nullable)`, `issued_by_user_id`, `issued_by_cro (nullable)`, `doc_type (PRESCRIPTION_SIMPLE/PRESCRIPTION_CONTROLLED/CERTIFICATE/EXAM_REQUEST/ATTENDANCE_DECL/GENERIC_DECL/TREATMENT_PLAN)`, `layout (A4/A5/LETTERHEAD)`, `cid10_code (nullable)`, `cid10_patient_authorized`, `verification_code (UK)`, `snapshot_json`, `gcs_pdf_path`, `sha256_hash`, `issued_at` | **Imutável** via trigger (`RF-DOC-009`, `ADR-0005`). |
| `exam_requests` | Sim | `(tenant_id, id) PK`, `patient_id`, `document_id`, `dentist_user_id`, `urgency (ELECTIVE/URGENT)`, `clinical_indication`, `cid10_code (nullable)`, `suggested_lab`, `items_json`, `status (REQUESTED/RESULT_ATTACHED/EVALUATED)`, `result_attachment_ids_json`, `created_at`, `updated_at` | Ciclo de vida completo da solicitação de exames (`RF-DOC-010`). |

### 4.6. Financeiro Básico, Livro Caixa e Carnê-Leão (`MOD-FIN` — Opcional)

| Tabela | RLS | Colunas Principais | Notas e Regras |
| :--- | :---: | :--- | :--- |
| `financial_accounts` | Sim | `(tenant_id, id) PK`, `unit_id`, `name`, `account_type (CASH/BANK/CARD_ACQUIRER)`, `initial_balance`, `is_active` | `RF-FIN-001`. |
| `chart_of_accounts` | Sim | `(tenant_id, id) PK`, `parent_id (nullable)`, `code`, `name`, `entry_type (INCOME/EXPENSE)`, `is_carne_leao_deductible`, `carne_leao_nature_code (nullable)`, `is_active` | Mapeia naturezas dedutíveis da Receita Federal (`RF-FIN-002`, `RF-IR-001`). |
| `financial_entries` | Sim | `(tenant_id, id) PK`, `unit_id`, `entry_type (RECEIVABLE/PAYABLE)`, `category_id`, `patient_id (nullable)`, `treatment_plan_id (nullable)`, `appointment_id (nullable)`, `dentist_user_id (nullable)`, `payer_name`, `payer_cpf_cnpj`, `beneficiary_name`, `beneficiary_cpf`, `supplier_name`, `description`, `installment_group_id`, `installment_number`, `installment_total`, `due_date`, `amount`, `status (OPEN/PARTIAL/PAID/OVERDUE/CANCELLED)`, `attachment_gcs_path`, `created_at` | `payer_cpf_cnpj` e `beneficiary_cpf` viabilizam recibos e Carnê-Leão (`RF-FIN-005`, `RF-FIN-009`, `RF-IR-001`). |
| `financial_payments` | Sim | `(tenant_id, id) PK`, `unit_id`, `entry_id`, `account_id`, `payment_date (DATE)`, `amount`, `payment_method (CASH/PIX/DEBIT/CREDIT/BOLETO/TRANSFER)`, `is_reversed`, `reversed_at`, `reversed_by_user_id`, `reversal_justification`, `recorded_by_user_id`, `created_at` | **Fonte única do Livro Caixa e Carnê-Leão** — regime estrito de caixa por `payment_date` (`RF-FIN-003`, `RF-FIN-008`, `RN-IR-001`). |
| `financial_receipts` | Sim | `(tenant_id, id) PK`, `payment_id (UK)`, `receipt_number (UK por tenant)`, `verification_code (UK)`, `snapshot_json`, `gcs_pdf_path`, `sha256_hash`, `issued_at` | Recibo odontológico **imutável** via trigger (`RF-FIN-007`) + espelho em `document_verifications`. |
| `financial_account_transfers` | Sim | `(tenant_id, id) PK`, `unit_id`, `from_account_id`, `to_account_id`, `transfer_date (DATE)`, `amount`, `notes`, `is_reversed`, `reversed_at`, `created_by_user_id`, `created_at` | Transferências internas entre contas/caixas (`US-08-01`): ajustam saldos de conta **sem** entrar como receita/despesa no Carnê-Leão (`RN-IR-001`). |
| `carne_leao_exports` | Sim | `(tenant_id, id) PK`, `dentist_user_id (nullable)`, `competence_year`, `competence_month`, `total_income`, `total_deductible_expense`, `gcs_export_path`, `generated_by_user_id`, `generated_at` | Histórico das exportações geradas (`RF-IR-003`, `RN-IR-002`). |

---

## 5. Índices Críticos de Desempenho (`RNF-DES-001`)

| Tabela | Índice | Finalidade |
| :--- | :--- | :--- |
| `patients` | `GIN (full_name_normalized gin_trgm_ops)` + `BTREE (tenant_id, cpf)` + `BTREE (tenant_id, phone_primary)` | Busca incremental sem acento de pacientes ≤ 300 ms em até 100k registros/tenant (evita erro de `unaccent` `STABLE` em expressão de índice). |
| `appointments` | `BTREE (tenant_id, unit_id, starts_at, ends_at)` + `BTREE (tenant_id, dentist_user_id, starts_at)` + `GIST` exclusão de conflito | Carregamento da agenda global/individual ≤ 400 ms e bloqueio atômico de sobreposição. |
| `user_sessions` | `BTREE (tenant_id, user_id, id) WHERE revoked_at IS NULL` | Validação imediata de sessão ativa no Cloud Run (`ADR-0003`). |
| `financial_payments` | `BTREE (tenant_id, payment_date, account_id) WHERE is_reversed = false` | Livro Caixa cronológico e exportação Carnê-Leão sem full-table scan. |
| `audit_logs` | `BTREE (tenant_id, timestamp_utc DESC)` + `BTREE (tenant_id, entity_type, entity_id)` | Consulta de trilha por período e histórico de entidade/paciente. |
