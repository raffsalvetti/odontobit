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
- [ADR-0008 — Arquitetura Global-Ready e Módulos de Localização (`MOD-LOC-<ISO>`)](../../docs/adr/0008-arquitetura-global-ready-e-modulos-de-localizacao.md)
- [ADR-0009 — Operação SaaS (`admin-cli`), `Mailer`, Rate Limiting e Perfis de Infra](../../docs/adr/0009-operacao-saas-mailer-rate-limiting-e-infra-piloto.md)
- [Ambiente de Desenvolvimento Local](../../docs/arquitetura/ambiente-desenvolvimento-local.md)
- [Guia e Template de Módulos de Localização (`MOD-LOC-<ISO>`)](../../docs/arquitetura/guia-modulos-localizacao.md)
- [Modelagem de Dados do MVP](../../docs/arquitetura/modelo-de-dados-mvp.md)
- [Contratos de API REST (MVP)](../../docs/arquitetura/contratos-api-mvp.md)

## 2. Estrutura do Monólito Modular (`ADR-0004`)

```text
services/api/
├── cmd/
│   ├── api/                # Servidor HTTP Cloud Run
│   ├── admin-cli/          # CLI operacional do Superadmin via OIDC/IAM (ADR-0009)
│   └── openapi-gen/        # Exporta contrato canônico para docs/api/openapi.yaml
├── internal/
│   ├── platform/           # Infra compartilhada (db/pgx/rls, auth/idp, localization, storage, pdf, mailer, tasks, ratelimit, audit, events, http)
│   └── modules/            # Um pacote por domínio (core, patients, agenda, services, clinical, financial, reports, loc/br)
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

3. **Multi-Tenancy, Banco de Dados e PostgreSQL RLS (`ADR-0002` — Crítico):**
   - Toda operação de banco em escopo de tenant deve rodar dentro do helper central `WithTenantTx` abrindo uma `pgx.Tx` e executando `SELECT set_config('app.tenant_id', $1, true)` (`LOCAL` à transação).
   - **Proibido** usar `SET app.tenant_id` em escopo de sessão (risco de vazamento no `pgxpool`).
   - **Migrations (Expand-and-Contract):** toda alteração de schema deve ser feita exclusivamente via arquivo de migration versionado e reversível (`goose` up/down) em `migrations/`, executada via **Cloud Run Job dedicado** (`odontobit_migrator`) antes do rollout da nova revisão da API — nunca altere o banco manualmente nem rode migrations no startup do servidor HTTP. Evoluções destrutivas (renomear/remover colunas ou alterar constraints em uso) seguem estritamente o padrão **Expand-and-Contract** em 2 releases.
   - Toda nova tabela de domínio em `migrations/` deve usar `snake_case` no plural, incluir `tenant_id UUID NOT NULL`, chaves compostas `(tenant_id, id)` quando aplicável, **índices compostos iniciando por `tenant_id`** e política `ENABLE` + `FORCE ROW LEVEL SECURITY` para `odontobit_app`.
   - Rotas públicas (`/public/v1/*`) nunca relaxam RLS: consultam exclusivamente `public_verify_document(TEXT)` (`SECURITY DEFINER` com retorno mínimo sem `tenant_id` sobre `document_verifications` + `document_verification_events`, cuja RLS exige `tenant_id = app_current_tenant_id()`), o `localization.Registry` em memória (`GET /public/v1/localization/countries`), documentos legais públicos (`GET /public/v1/legal/documents/{documentType}/{version}`) ou resolução restrita de e-mail via pool de controle `odontobit_provisioner` (somente leitura em `users`/`tenants`/`units`, zero acesso a dados clínicos/financeiros, aplicando mutações de sessão/usuário sob `WithTenantTx` em `odontobit_app` — `POST /public/v1/auth/password-reset*`).
   - **Tipos obrigatórios e concorrência:** use **UUIDv7** para chaves primárias (**nunca** exponha IDs sequenciais `SERIAL`/`INT` como PK nas APIs), `tenant_sequences` para numeração sequencial por tenant (`record_number`, `plan_number`, `receipt_number` — nunca `MAX() + 1`), `version INT` + `ETag`/`If-Match` (`412 CONCURRENT_MODIFICATION`, expondo `ETag` no CORS) em entidades mutáveis críticas, `TIMESTAMPTZ` (UTC) para instantes, **`BIGINT` em unidades menores da moeda (`minor units`, ex.: centavos) + `INT` em *basis points* para percentuais** (com serialização JSON canônica em centavos ou string decimal exata conforme contrato — **nunca `float32`/`float64`**) e `sqlc.narg(...)` para filtros opcionais.

4. **Autenticação, Zero Trust, Ciclo de Assinatura, RBAC e Módulos (`ADR-0003`):**
   - **Zero Trust em inputs:** **NUNCA** confie em `tenant_id`, `user_id`, `role` ou `modules` enviados no *body*, *query string* ou *headers* customizados. Extraia `firebase_uid`, `tid`, `uid` e `auth_time` exclusivamente do ID Token validado via `VerifyIDTokenAndCheckRevoked` e resolva status, permissões e módulos a partir do PostgreSQL. O único escopo aceito por header é `X-Unit-Id`, obrigatoriamente validado contra `user_units`.
   - Valide em cadeia determinística: `AuthMiddleware` (ID Token) → `AccessContextMiddleware` (`user_sessions`, `X-Session-Id`, `X-Unit-Id`/`user_units`, status de usuário/tenant, entitlements e RBAC no PostgreSQL) → `ModuleGuard` → `RbacGuard` (*deny-by-default*).
   - **Ciclo de vida da assinatura, primeiro login e Termos/DPA (`RN-MOD-004`, `RN-MOD-006`, `ADR-0003`):** no bootstrap `POST /api/v1/auth/sessions`, aceite `users.status IN ('ACTIVE','INVITED')`, exija `email_verified = true` no ID Token para qualquer usuário (`403 EMAIL_NOT_VERIFIED` caso contrário) e promova `INVITED → ACTIVE` no 1º acesso; exija aceite versionado em `tenant_legal_acceptances` bloqueando todos os usuários do tenant (`403 LEGAL_ACCEPTANCE_REQUIRED` quando pendente, sem nunca bloquear exportações legais `AllowInReadOnly` em `READ_ONLY`); em `tenants.status = 'READ_ONLY'`, bloqueie mutações operacionais com `403 TENANT_READ_ONLY`, mantendo liberadas via *allowlist* explícita (`AllowInReadOnly` na operação Huma v2) todas as leituras `GET`/`HEAD`, gestão da própria sessão, troca obrigatória de senha, aceite de termos e rotas `POST` de exportação legal (`patients/{id}/export`, `reports/*/export`, `tax-exports/*/validate` e `.../export`); em `PENDING_PAYMENT`/`SUSPENDED`, retorne `403 TENANT_SUSPENDED`. Valide limites comerciais (`plan_limits_json`, usando `tenants.storage_used_bytes` para cota `O(1)`) retornando `403 PLAN_LIMIT_EXCEEDED` com *grandfathering* em downgrade (`RN-MOD-005`). Workers assíncronos de domínio (`/internal/v1/tasks/patient-exports/*` e offboarding) rodam no pool `odontobit_app` + `WithTenantTx(tenant_id)` (nunca `odontobit_provisioner`).
   - **Revogação de 1 sessão (`POST /api/v1/sessions/{id}/revoke`):** atualiza apenas `user_sessions.revoked_at = now()`, **sem** chamar `RevokeRefreshTokens`.
   - **Revogação global / inativação de usuário:** revoga todas as `user_sessions` **e** chama `RevokeRefreshTokens(firebase_uid)`.
   - Integrações opcionais entre módulos (ex.: `MOD-CLIN` → `MOD-FIN`) devem usar interfaces opcionais ou eventos internos verificando se o módulo alvo está ativo (`RN-MOD-001`).

5. **Stateless (Cloud Run), Storage, PDFs Imutáveis e Auditoria (`ADR-0005`):**
   - **Stateless:** o serviço roda em contêineres efêmeros no Cloud Run — **nunca** armazene arquivos, sessões ou estado durável em disco local ou memória entre requisições.
   - **Uploads e Storage:** anexos e PDFs vão exclusivamente para GCS privado com acesso via Signed URLs V4 curtas após validar RBAC. Valide tipo MIME real, extensão permitida e tamanho máximo antes de emitir/confirmar uploads (fluxo em 2 fases via `staging/`).
   - **PDFs oficiais:** renderizados *in-process* via `internal/platform/pdf.Renderer` (suportando layouts A4, A5, US Letter, Half-Letter e papel timbrado conforme `CountryPack`), gravados com SHA-256 + espelho público em `document_verifications`.
   - **Logs e privacidade:** use apenas `log/slog` estruturado — nunca logue senhas, tokens, documentos de identificação completos em claro ou conteúdo clínico de prontuários, nem vaze *stack traces* ou detalhes internos do PostgreSQL nas respostas RFC 9457.
   - **Auditoria (`audit_logs`):** operações críticas (login/logout/falha, visualização/edição/exportação de prontuário, alteração de RBAC/módulos/status do tenant, alteração de tabelas de preço, estornos financeiros e ajustes de estoque) devem gravar registro *append-only* (`REVOKE` + trigger) com `tenant_id`, `unit_id`, `actor_user_id`, `actor_name`, `actor_role`, `module_code`, `action_type`, `entity_type`, `entity_id`, `before_state_json`, `after_state_json`, `ip_address`, `user_agent` e `justification` (quando aplicável).

6. **Arquitetura Global-Ready e Interface `CountryPack` (`ADR-0008`):**
   - **Zero hardcode de país no núcleo:** nunca valide CPF, CNPJ, CRO, CEP ou regras brasileiras diretamente em `core`, `patients`, `clinical`, `services` ou `financial`, e **nunca** importe `internal/modules/loc/...` a partir de módulos de domínio (regra validada via `depguard`). Resolva sempre via `localization.Registry.Resolve(coalesce(unit.CountryCode, tenant.CountryCode), enabledModules)` (com fallback automático para `GENERIC` — `RN-LOC-001`, `RN-LOC-005`).
   - **Registro explícito (sem `init()`) e entrega faseada (ISP):** todo módulo de país (`MOD-LOC-<ISO>`, iniciando por `internal/modules/loc/br`) deve implementar `internal/platform/localization.CountryPack` (puro/sem I/O) + capacidades opcionais segregadas implementadas *just-in-time* por épico (`PostalLookupProvider`, `MetadataSchemaValidator`, `ControlledPrescriptionProvider`, `TaxExportProvider`, `AmountSpeller`), ser registrado explicitamente em `cmd/api` (nunca via *blank import*), retornar `*localization.ValidationError` traduzível e aprovar `RunCountryPackContractTests` (`RN-LOC-003`). Casas decimais de moeda (`ISO 4217`) são resolvidas na plataforma (`currency.MinorUnits`), nunca dentro de `CompliancePolicy`.
   - **Estrangeiros e exportações genéricas:** `PASSPORT`/`FOREIGN_ID` são tratados centralmente pelo wrapper `localization.Service` com normalização `<ISO>:<NUM>` (`RF-LOC-004`, `RN-LOC-006`). Exportações fiscais usam a tabela genérica `tax_exports` e rotas `/api/v1/financial/tax-exports/{exportType}/validate|export`, exigindo o respectivo `MOD-LOC-<ISO>` ativo (`RN-LOC-002`).

## 4. Fluxo *Test-First* (ATDD) e Regra Anti-Regressão (`ADR-0007`)

1. **Ordem de execução por história (`US-*`):** (1) migration SQL + tipos/rotas *stub* no Huma v2 + diff de `docs/api/openapi.yaml` → (2) escrever testes que falham (*Red*) a partir dos Critérios de Aceite → (3) implementar casos de uso até tudo passar (*Green*).
2. **PostgreSQL real obrigatório (`testcontainers-go`):** nunca mocke o banco para testar RLS, triggers de imutabilidade, constraints `EXCLUDE USING gist` ou queries `sqlc`.
3. **Matriz mínima por endpoint protegido (`/api/v1/*`):** testar sempre (a) `401` sem token / `SESSION_REVOKED`, (b) `403 MODULE_DISABLED`, (c) `403 PERMISSION_DENIED` / sigilo clínico, (d) `403 TENANT_READ_ONLY` em rotas de escrita (e liberação de `GET`/exportação de prontuários — `RN-MOD-004`), (e) isolamento Tenant A vs. Tenant B e (f) *happy path* + casos negativos.
4. **Regra Anti-Regressão:** nunca relaxe, pule (`t.Skip`) ou remova asserções de testes aprovados para forçar o build a passar.

## 5. Verificação Obrigatória Antes de Concluir Qualquer Tarefa

Execute a partir de `services/api/` sempre que alterar código Go, SQL ou rotas:

```bash
sqlc generate && sqlc vet
golangci-lint run
go test -race ./...
go run ./cmd/openapi-gen --check
```

## 6. Guia de Revisão Go (HITL) — Obrigatório ao Concluir Alterações

Sempre que criar ou alterar código Go em `services/api/`, inclua no resumo final entregue ao usuário (ou descrição do PR) a seção **"Guia de Revisão Go (HITL)"**, concisa e orientada à auditoria por um desenvolvedor backend sênior vindo de **Java / ASP.NET Core (C#) / PHP**:

1. **Ordem sugerida de leitura (3–5 min):** liste os arquivos principais na ordem mais lógica de revisão (ex.: *migration SQL → handler/contrato Huma → regra no `service` → testes `CA-NN`*), com links diretos para arquivo/linhas quando aplicável.
2. **Mapa de fluxo e pontos críticos de auditoria:** aponte exatamente onde cada garantia crítica foi aplicada na mudança — transação e RLS (`WithTenantTx`), validação de módulo/RBAC/`READ_ONLY`, validação de entrada, concorrência (`If-Match`/`version`) e auditoria (`audit_logs`).
3. **Trechos idiomáticos de Go usados nesta entrega:** explique objetivamente (1–2 linhas por conceito) construções específicas de Go presentes no diff (ex.: `defer tx.Rollback`, ponteiros `*T` para campos opcionais, interfaces implícitas, `errors.Is`/`errors.As`, `context.Context`, `sqlc.narg`, *table-driven tests*, goroutines/channels) fazendo paralelo direto com **Java / C#**.
4. **Código gerado vs. código escrito à mão:** separe explicitamente quais arquivos são gerados automaticamente (`sqlc`, `docs/api/openapi.yaml`) e não exigem leitura linha a linha, destacando onde realmente concentra o risco de negócio.
