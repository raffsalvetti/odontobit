# ADR-0002 — Multi-Tenancy no Cloud SQL (PostgreSQL) com Row-Level Security (RLS)

- **Status:** Aceito
- **Data:** 2026-12-03
- **Requisitos Relacionados:** `RF-MOD-001`, `RF-CLI-008`, `RNF-SEG-001`, `RNF-SEG-003`, `MOD-CORE`, `MOD-MULTI`, `EP-01`, `US-01-01`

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
     - `document_verifications`: tabela pública de verificação de autenticidade (`GET /public/v1/documents/verify/{verificationCode}`), protegida com `REVOKE UPDATE, DELETE` para `odontobit_app` + trigger *append-only* e coluna `tenant_id` (nunca exposta na resposta pública) com `WITH CHECK (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid)` na inserção, impedindo que um tenant altere ou sobrescreva códigos de outro tenant.
4. **Roles do Cloud SQL e isolamento de pools de conexão:**
   - **`odontobit_migrator`:** usada exclusivamente pelo `goose` nas migrações CI/CD (dona do schema).
   - **`odontobit_app`:** usada pelas rotas de domínio `/api/v1/*` e pela consulta pública somente leitura `/public/v1/*` (`NOSUPERUSER NOBYPASSRLS`).
   - **`odontobit_provisioner`:** usada exclusivamente pelas rotas internas autenticadas via OIDC em `/internal/v1/*` (`POST /internal/v1/tenants/provision`, `PUT /internal/v1/tenants/{tenantId}/entitlements` e `POST /internal/v1/audit/auth-events`), com permissões restritas apenas às tabelas necessárias a esses fluxos (sem `SUPERUSER`). No `services/api`, opera em um `pgxpool` separado com credencial própria no Secret Manager, injetado **apenas** nos handlers `/internal/v1/*` e nunca exposto aos módulos de domínio `/api/v1/*` (podendo ser extraído para um serviço Cloud Run dedicado caso a superfície interna cresça).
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
