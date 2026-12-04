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
   - Todas as tabelas com escopo de tenant possuem política `USING (tenant_id = current_setting('app.tenant_id', true)::uuid)` e `WITH CHECK (tenant_id = current_setting('app.tenant_id', true)::uuid)`.
   - A aplicação conecta-se ao Cloud SQL usando uma role dedicada (`odontobit_app`) **sem** `SUPERUSER` e **sem** `BYPASSRLS`.
   - Migrações (`goose`) e jobs administrativos utilizam uma role separada (`odontobit_migrator` / `odontobit_admin`), nunca utilizada pelas rotas HTTP de tenant.
4. **Contexto por transação (`SET LOCAL`):**
   - Um helper/middleware central no `services/api` abre uma transação (`pgx.Tx`) para cada requisição autenticada de tenant e executa `SELECT set_config('app.tenant_id', $1, true)` (escopo `LOCAL` à transação — seguro com *connection pooling* `pgxpool`).
   - Se `app.tenant_id` não estiver definido na transação, `current_setting(..., true)` retorna nulo/vazio e a política RLS nega acesso por padrão (*fail-closed*).

## Alternativas Consideradas

- **Opção A — Schema separado por tenant (`schema-per-tenant`):** descartada porque eleva drasticamente a complexidade de migrações (`goose` precisaria iterar sobre milhares de schemas), degrada o catálogo interno do PostgreSQL em alta escala e complica *connection pooling*.
- **Opção B — Banco separado por tenant (`database-per-tenant`):** descartada pelo custo e limite operacional no Cloud SQL para planos de entrada (*Individual* e *Consultório*).
- **Opção C — Filtragem apenas na camada de aplicação (`WHERE tenant_id = $1` sem RLS):** descartada porque um único esquecimento de `WHERE` em uma query ou relatório causaria vazamento crítico de prontuários entre clínicas.

## Consequências

- **Positivas:** isolamento garantido pelo próprio motor do PostgreSQL (*fail-closed*), migrações simples e atômicas, custo otimizado no Cloud SQL e compatibilidade natural com `pgx/v5` + `sqlc`.
- **Trade-offs / Atenções:** toda requisição de domínio precisa executar dentro de uma transação com `SET LOCAL app.tenant_id`; endpoints internos de provisionamento (`POST /internal/v1/tenants/provision`) utilizam a role dedicada `odontobit_provisioner` e contexto auditado. Para rotas públicas sem `tenant_id` — como a validação de QR Code de documentos (`GET /public/v1/documents/verify/{verificationCode}`) — nunca se relaxa o RLS das tabelas clínicas/financeiras: utiliza-se uma tabela dedicada (`document_verifications`, sem RLS de tenant) contendo exclusivamente metadados públicos não-sigilosos. Testes automatizados de integração devem validar explicitamente que o Tenant A nunca lê nem modifica registros do Tenant B.
