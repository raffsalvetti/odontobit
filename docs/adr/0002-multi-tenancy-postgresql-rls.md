# ADR-0002 — Multi-Tenancy no Cloud SQL (PostgreSQL) com Row-Level Security (RLS)

- **Status:** Aceito
- **Data:** 2026-12-03
- **Requisitos Relacionados:** `RF-MOD-001`, `RN-MOD-006`, `RF-CLI-008`, `RNF-SEG-001`, `RNF-SEG-003`, `MOD-CORE`, `MOD-MULTI`, `EP-01`, `US-01-01`

---

## Contexto

O `RNF-SEG-001` exige isolamento rigoroso entre clínicas (tenants) para impedir qualquer vazamento de dados clínicos, cadastrais ou financeiros em consultas, buscas, relatórios ou endpoints. Ao mesmo tempo, o produto precisa operar com baixo custo operacional no Cloud SQL (PostgreSQL), suportar centenas ou milhares de consultórios individuais/clínicas e preparar a base para o futuro módulo multi-unidade (`MOD-MULTI`).

## Decisão

Adotar o modelo **Banco Compartilhado + Schema Compartilhado** com defesa em profundidade via **PostgreSQL Row-Level Security (RLS)**:

1. **Coluna `tenant_id` obrigatória:** toda tabela de domínio pertencente a um tenant possui a coluna `tenant_id UUID NOT NULL` (e, quando aplicável a recursos de unidade, `unit_id UUID NOT NULL` desde o MVP com uma unidade padrão por tenant).
2. **Chaves estrangeiras compostas `(tenant_id, id)`:** sempre que possível, chaves únicas e relacionamentos entre tabelas de domínio incluem `tenant_id`, garantindo integridade referencial dentro do mesmo tenant também no nível relacional.
3. **Políticas RLS obrigatórias (`ENABLE` + `FORCE ROW LEVEL SECURITY`):**
   - Todas as tabelas com escopo de tenant possuem política:
     - `USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid)`
     - `WITH CHECK (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid)`
     O uso de `NULLIF(..., '')` é obrigatório porque, no PostgreSQL, uma GUC customizada já utilizada e redefinida para string vazia `''` lançaria erro de cast (`invalid input syntax for type uuid`) sem o `NULLIF`, quebrando o comportamento *fail-closed*.
   - **Exceções explícitas e tabelas sem coluna `tenant_id`:**
     - `tenants`: possui política RLS própria sobre a chave primária (`id = NULLIF(current_setting('app.tenant_id', true), '')::uuid`).
     - `procedure_reference_catalog`: tabela de referência global (ex.: TUSS para `MOD-LOC-BR`, extensível para catálogos de outros países — `ADR-0008`), concedida apenas com `SELECT` para `odontobit_app` (sem escrita em runtime).
     - `provisioning_requests`: tabela interna sem acesso para `odontobit_app` (restrita exclusivamente a `odontobit_provisioner`).
     - `internal_idempotency_keys`: tabela interna de controle de idempotência das rotas administrativas e workers internos (`/internal/v1/*`, como `POST /internal/v1/tasks/send-email` e `PUT /internal/v1/tenants/{tenantId}/entitlements`), sem coluna `tenant_id`, restrita exclusivamente a `odontobit_provisioner` (sem acesso para `odontobit_app`), preservando `api_idempotency_keys` isolada em `odontobit_app` para que payloads clínicos/financeiros nunca fiquem acessíveis ao plano de controle (`RN-MOD-006`).
     - `platform_admin_audit_logs`: tabela *append-only* interna de ações operacionais do Superadmin (`cmd/admin-cli` / `/internal/v1/*`), restrita a `odontobit_provisioner` (sem acesso para `odontobit_app`).
     - `rate_limit_buckets`: tabela interna `UNLOGGED` de contadores distribuídos de rate limiting (`ADR-0009`), sem coluna `tenant_id` (chaveada por escopo de rota/IP/usuário) e sem dados clínicos/pessoais, com `GRANT SELECT, INSERT, UPDATE, DELETE` concedido a `odontobit_app` (para `/public/v1/*` e `/api/v1/*`).
     - `document_verifications`: tabela pública de verificação de autenticidade (`GET /public/v1/documents/verify/{verificationCode}`), protegida com `REVOKE UPDATE, DELETE` para `odontobit_app` + trigger *append-only* e coluna `tenant_id` (nunca exposta na resposta pública) com `WITH CHECK (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid)` na inserção, impedindo que um tenant altere ou sobrescreva códigos de outro tenant.
   - **Tabelas auxiliares sob RLS padrão:** `tenant_sequences` (contadores atômicos por tenant para `record_number`, `plan_number` e `receipt_number`), `tenant_legal_acceptances` (*append-only* de Termos de Uso e DPA — `RN-MOD-006`) e `patient_exports` (tracking de dossiês exportáveis — `RF-PAC-009`) utilizam rigorosamente o mesmo template RLS (`ENABLE` + `FORCE ROW LEVEL SECURITY`) com `tenant_id`.
4. **Roles do Cloud SQL e isolamento de pools de conexão:**
   - **`odontobit_migrator`:** usada exclusivamente pelo `goose` nas migrações CI/CD (dona do schema).
   - **`odontobit_app`:** usada pelas rotas de domínio `/api/v1/*` e pela consulta pública somente leitura `/public/v1/*` (`NOSUPERUSER NOBYPASSRLS`).
   - **`odontobit_provisioner`:** usada exclusivamente pelo pool isolado das rotas **administrativas/de controle** autenticadas via OIDC em `/internal/v1/*` (`POST /internal/v1/tenants/provision`, `PUT /internal/v1/tenants/{tenantId}/entitlements`, `GET /internal/v1/tenants*`, `resend-invite`, `POST /internal/v1/audit/auth-events` e `POST /internal/v1/tasks/send-email` — `ADR-0001`, `ADR-0009`). Opera como **`NOSUPERUSER NOBYPASSRLS`** com `GRANT` e policies RLS dedicadas (`CREATE POLICY provisioner_access ON <tabela_admin> ... TO odontobit_provisioner`) **estritamente limitadas às tabelas administrativas/controle** (`tenants`, `units`, `clinic_profiles`, `tenant_entitlements`, `tenant_legal_acceptances`, `roles`, `role_permissions`, `users`, `user_units`, `dentist_profiles`, `provisioning_requests`, `internal_idempotency_keys`, `platform_admin_audit_logs` e `INSERT`/`SELECT` em `audit_logs`), **com proibição explícita de `SELECT`/`INSERT`/`UPDATE`/`DELETE` em `api_idempotency_keys`, `patients`, tabelas clínicas (`MOD-CLIN`), agenda (`MOD-AGE`), financeiro (`MOD-FIN`) ou `tenant_sequences`** (garantindo sigilo clínico por construção — `RN-MOD-006`). No `services/api`, opera em um `pgxpool` separado com credencial própria no Secret Manager, nunca exposto aos módulos de domínio `/api/v1/*`.
   - **Separação de pools em workers assíncronos (`/internal/v1/tasks/*`):** workers de domínio em escopo de tenant que precisam ler dados clínicos/de pacientes — como `POST /internal/v1/tasks/patient-exports/{exportId}` (`RF-PAC-009`) e o worker assíncrono de offboarding do Controlador (`RN-MOD-006`) — **não** utilizam `odontobit_provisioner`; executam exclusivamente sobre o pool **`odontobit_app`** dentro de `WithTenantTx(tenant_id)` (com RLS 100% ativo para aquele único tenant).
5. **Contexto por transação (`SET LOCAL`), timeouts e `unit_id`:**
   - Um helper central (`WithTenantTx`) no `services/api` abre uma transação (`pgx.Tx`) para cada requisição autenticada de tenant e executa `SELECT set_config('app.tenant_id', $1, true)` (escopo `LOCAL` à transação — seguro com *connection pooling* `pgxpool`).
   - Se `app.tenant_id` não estiver definido ou estiver vazio na transação, `NULLIF(current_setting(..., true), '')` retorna `NULL` e a política RLS nega acesso por padrão (*fail-closed*).
   - O pool `odontobit_app` aplica `statement_timeout` (ex.: `15s`) e `idle_in_transaction_session_timeout` (ex.: `30s`) para prevenir transações presas ou exaustão de conexões no Cloud SQL.
   - No MVP, o escopo de unidade (`unit_id` / `X-Unit-Id`) é validado contra `user_units` e aplicado nas queries da aplicação; quando `MOD-MULTI` for ativado na Release 4, a mesma mecânica `SET LOCAL` poderá ser estendida para `app.unit_id` sem alterações destrutivas de schema.

## Alternativas Consideradas

- **Opção A — Schema separado por tenant (`schema-per-tenant`):** descartada porque eleva drasticamente a complexidade de migrações (`goose` precisaria iterar sobre milhares de schemas), degrada o catálogo interno do PostgreSQL em alta escala e complica *connection pooling*.
- **Opção B — Banco separado por tenant (`database-per-tenant`):** descartada pelo custo e limite operacional no Cloud SQL para planos de entrada (*Individual* e *Consultório*).
- **Opção C — Filtragem apenas na camada de aplicação (`WHERE tenant_id = $1` sem RLS):** descartada porque um único esquecimento de `WHERE` em uma query ou relatório causaria vazamento crítico de prontuários entre clínicas.

## Consequências

- **Positivas:** isolamento garantido pelo próprio motor do PostgreSQL (*fail-closed*), migrações simples e atômicas, custo otimizado no Cloud SQL e compatibilidade natural com `pgx/v5` + `sqlc`.
- **Trade-offs / Atenções:** toda requisição de domínio precisa executar dentro de uma transação com `SET LOCAL app.tenant_id` via `WithTenantTx`; endpoints internos (`/internal/v1/*`) utilizam o pool isolado da role `odontobit_provisioner` com acesso estritamente limitado e contexto auditado. Para rotas públicas sem `tenant_id` — como a validação de QR Code de documentos (`GET /public/v1/documents/verify/{verificationCode}`) — nunca se relaxa o RLS das tabelas clínicas/financeiras: consulta-se exclusivamente `document_verifications` (protegida como *append-only* contra escrita cruzada entre tenants), expondo apenas metadados públicos não-sigilosos. Testes automatizados de integração com PostgreSQL real (`ADR-0007`) devem validar explicitamente que o Tenant A nunca lê nem modifica registros do Tenant B e que transações sem `app.tenant_id` (ou com string vazia `''`) falham fechadas.
