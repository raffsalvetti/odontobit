# AGENTS.md — Backend Go (`services/api`)

Regras específicas do backend do **OdontoBit**. Complementa o [AGENTS.md raiz](../../AGENTS.md).

## 1. Documentos Obrigatórios de Referência

Antes de criar ou alterar rotas, migrações ou regras de domínio, consulte:
- [ADR-0001 — GCP, Cloud Run e Onboarding](../../docs/adr/0001-arquitetura-gcp-cloud-run-go-e-onboarding-firebase.md)
- [ADR-0002 — Multi-Tenancy PostgreSQL + RLS](../../docs/adr/0002-multi-tenancy-postgresql-rls.md)
- [ADR-0003 — Identity Platform, RBAC e Sessões](../../docs/adr/0003-autenticacao-identity-platform-rbac-e-sessoes.md)
- [ADR-0004 — Monólito Modular Go, Huma v2 e sqlc](../../docs/adr/0004-monolito-modular-go-huma-types-first-e-sqlc.md)
- [ADR-0005 — Cloud Storage e PDFs Server-Side](../../docs/adr/0005-storage-gcs-signed-urls-e-pdfs-server-side.md)
- [ADR-0007 — Estratégia de Testes Automatizados e ATDD](../../docs/adr/0007-estrategia-testes-tdd-e-isolamento.md)
- [Modelagem de Dados do MVP](../../docs/arquitetura/modelo-de-dados-mvp.md)
- [Contratos de API REST (MVP)](../../docs/arquitetura/contratos-api-mvp.md)

## 2. Estrutura do Monólito Modular (`ADR-0004`)

```text
services/api/
├── cmd/
│   ├── api/                # Servidor HTTP Cloud Run
│   └── openapi-gen/        # Exporta contrato canônico para docs/api/openapi.yaml
├── internal/
│   ├── platform/           # Infra compartilhada (db/pgx/rls, auth/idp, storage/gcs, pdf, audit, events, http)
│   └── modules/            # Um pacote por domínio (core, patients, agenda, services, clinical, financial, reports)
├── migrations/             # Migrações SQL versionadas (goose — fonte única de schema para sqlc)
├── .golangci.yml           # Linter estrito v2
└── sqlc.yaml               # Configuração sqlc apontando para migrations/
```

## 3. Regras Arquiteturais Inegociáveis

1. **Separação de Camadas por Módulo (`http` ↔ `service` ↔ `repository`):**
   - Nunca exponha structs gerados pelo `sqlc` diretamente como resposta HTTP do Huma v2.
   - Nunca importe tags/tipos HTTP do Huma v2 na camada de domínio (`service`).
   - Rotas especiais que exigem *raw body* (webhooks HMAC) ou streaming SSE podem ser montadas diretamente no roteador `chi` subjacente.

2. **Workflow OpenAPI *Types-First* (Huma v2):**
   - Ao criar ou alterar endpoints: (1) defina/atualize os DTOs e operações no Huma v2, (2) regenere `docs/api/openapi.yaml` via `cmd/openapi-gen`, (3) valide o diff do contrato e (4) implemente casos de uso e testes.
   - Todos os erros HTTP devem seguir **RFC 9457 (Problem Details)** com os códigos de domínio definidos em `docs/arquitetura/contratos-api-mvp.md` (`MODULE_DISABLED`, `PERMISSION_DENIED`, `APPOINTMENT_CONFLICT`, etc.).

3. **Multi-Tenancy e PostgreSQL RLS (`ADR-0002` — Crítico):**
   - Toda operação de banco em escopo de tenant deve rodar dentro do helper central `WithTenantTx` abrindo uma `pgx.Tx` e executando `SELECT set_config('app.tenant_id', $1, true)` (`LOCAL` à transação).
   - **Proibido** usar `SET app.tenant_id` em escopo de sessão (risco de vazamento no `pgxpool`).
   - Toda nova tabela de domínio em `migrations/` deve incluir `tenant_id UUID NOT NULL`, chaves compostas `(tenant_id, id)` quando aplicável e política `ENABLE` + `FORCE ROW LEVEL SECURITY` para `odontobit_app`.
   - Rotas públicas (`/public/v1/*`) nunca relaxam RLS: consultam exclusivamente `document_verifications`.
   - Use **UUIDv7** para IDs, `TIMESTAMPTZ` (UTC) para instantes, `NUMERIC(14,2)` para moeda e `sqlc.narg(...)` para filtros opcionais.

4. **Autenticação, Sessões, RBAC e Módulos (`ADR-0003`):**
   - Valide em cadeia determinística: `AuthMiddleware` (ID Token) → `AccessContextMiddleware` (`user_sessions`, `X-Session-Id`, `X-Unit-Id`/`user_units`, status, entitlements e RBAC no PostgreSQL) → `ModuleGuard` → `RbacGuard` (*deny-by-default*).
   - **Revogação de 1 sessão (`POST /api/v1/sessions/{id}/revoke`):** atualiza apenas `user_sessions.revoked_at = now()`, **sem** chamar `RevokeRefreshTokens`.
   - **Revogação global / inativação de usuário:** revoga todas as `user_sessions` **e** chama `RevokeRefreshTokens(firebase_uid)`.
   - Integrações opcionais entre módulos (ex.: `MOD-CLIN` → `MOD-FIN`) devem usar interfaces opcionais ou eventos internos verificando se o módulo alvo está ativo (`RN-MOD-001`).

5. **Storage, PDFs Imutáveis e Auditoria (`ADR-0005`):**
   - Anexos e PDFs vão exclusivamente para GCS privado com acesso via Signed URLs V4 curtas após validar RBAC.
   - PDFs oficiais são renderizados *in-process* via `internal/platform/pdf.Renderer`, gravados com SHA-256 + espelho público em `document_verifications`.
   - Use apenas `log/slog` estruturado — nunca logue senhas, tokens, CPF completo em claro ou conteúdo clínico de prontuários.
   - Toda mutação crítica e todo acesso/exportação sensível deve gravar registro *append-only* em `audit_logs`.

## 4. Fluxo *Test-First* (ATDD) e Regra Anti-Regressão (`ADR-0007`)

1. **Ordem de execução por história (`US-*`):** (1) migration SQL + tipos/rotas *stub* no Huma v2 + diff de `docs/api/openapi.yaml` → (2) escrever testes que falham (*Red*) a partir dos Critérios de Aceite → (3) implementar casos de uso até tudo passar (*Green*).
2. **PostgreSQL real obrigatório (`testcontainers-go`):** nunca mocke o banco para testar RLS, triggers de imutabilidade, constraints `EXCLUDE USING gist` ou queries `sqlc`.
3. **Matriz mínima por endpoint protegido (`/api/v1/*`):** testar sempre (a) `401` sem token / `SESSION_REVOKED`, (b) `403 MODULE_DISABLED`, (c) `403 PERMISSION_DENIED` / sigilo clínico, (d) isolamento Tenant A vs. Tenant B e (e) *happy path* + casos negativos.
4. **Regra Anti-Regressão:** nunca relaxe, pule (`t.Skip`) ou remova asserções de testes aprovados para forçar o build a passar.

## 5. Verificação Obrigatória Antes de Concluir Qualquer Tarefa

Execute a partir de `services/api/` sempre que alterar código Go, SQL ou rotas:

```bash
sqlc generate && sqlc vet
golangci-lint run
go test -race ./...
go run ./cmd/openapi-gen --check
```
