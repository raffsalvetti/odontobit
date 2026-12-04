# ADR-0004 — Monólito Modular em Go, Acesso a Dados (`pgx/sqlc`) e OpenAPI 3.1 "Types-First" com Huma v2

- **Status:** Aceito
- **Data:** 2026-12-03
- **Requisitos Relacionados:** `RF-MOD-002`, `RF-MOD-003`, `RF-MOD-004`, `RN-MOD-001`, `RF-LOC-001`, `RF-LOC-002`, `RN-LOC-001`, `RN-LOC-002`, `RNF-ARQ-001`, `RNF-DES-001`, `MOD-CORE`, `MOD-LOC-BR`, `EP-01`, `US-01-03`, `US-01-06`

---

## Contexto

O backend em `services/api/` será desenvolvido em **Go** como um monólito modular rodando no **Cloud Run**. Ele precisa:
- refletir de forma rigorosa as fronteiras dos 16 módulos (`MOD-CORE` a `MOD-MULTI` + família de localização `MOD-LOC-<ISO>`, iniciando por `MOD-LOC-BR` — `ADR-0008`) evitando acoplamento indevido e dependências circulares (`RNF-ARQ-001`);
- garantir controle explícito de transações PostgreSQL para execução segura de RLS (`ADR-0002`);
- expor contratos **REST + OpenAPI 3.1** estáveis e sem *drift* entre o código Go e o cliente Dart em `apps/manager/`.

## Decisão

1. **Estrutura de Monólito Modular por Domínio (`services/api/internal/modules/` — escopo MVP e expansão):**
   ```text
   services/api/
   ├── cmd/
   │   ├── api/            # Servidor HTTP (Cloud Run)
   │   ├── admin-cli/      # CLI administrativa do Superadmin via OIDC/IAM (ADR-0009)
   │   └── openapi-gen/    # CLI que exporta o schema do Huma para docs/api/openapi.yaml
   ├── internal/
   │   ├── platform/       # Infra compartilhada (db/pgx/rls, auth/idp, localization, storage, pdf, mailer, tasks, ratelimit, events, audit, config)
   │   └── modules/        # 8 módulos no MVP (Releases 2–4 adicionam módulos irmãos: crm, fiscal, conventions, stock, prosthesis, devices, audit, multi e novos países em loc/<iso>)
   │       ├── core/       # MOD-CORE (tenants, units, clinic, users, rbac, sessions, entitlements)
   │       ├── patients/   # MOD-PAC
   │       ├── agenda/     # MOD-AGE
   │       ├── services/   # MOD-SERV
   │       ├── clinical/   # MOD-CLIN (anamnese, odontograma, evoluções, orçamentos, documentos)
   │       ├── financial/  # MOD-FIN (contas, livro caixa, recibos, engine genérica tax_exports)
   │       ├── reports/    # MOD-REL
   │       └── loc/
   │           └── br/     # MOD-LOC-BR (implementação CountryPack + capacidades BR — ADR-0008)
   └── migrations/         # Migrações SQL versionadas (goose)
   ```
   - **Fronteira de Auditoria (`platform/audit` vs. `MOD-AUD`):** `internal/platform/audit` provê exclusivamente o *writer append-only* base exigido pelo `MOD-CORE` (autenticação, sessões, alterações de módulos/RBAC e eventos críticos). Os recursos avançados opcionais do `MOD-AUD` (trilha CRUD com diff completo, auditoria de leitura de prontuário, alertas de anomalia e dossiê LGPD — Release 2) viverão em um pacote próprio `internal/modules/audit/` sujeito ao `Module Entitlement Guard`.
   - **Fronteira de Localização (`platform/localization` vs. `modules/loc/<iso>` — `ADR-0008`):** nenhum módulo de domínio (`core`, `patients`, `agenda`, `services`, `clinical`, `financial`, `reports`) pode importar `internal/modules/loc/...`. Todos consomem exclusivamente os contratos de `internal/platform/localization` (`CountryPack` e interfaces opcionais de capacidade). O registro de pacotes de país ocorre por **injeção explícita na raiz de composição (`cmd/api`)**, sem uso de `init()` ou *blank imports* (aderente ao `revive: blank-imports`).
   - **Enforcement estático de fronteiras:** cada módulo só pode importar `internal/platform/*` e interfaces/contratos explícitos expostos por módulos dos quais depende (conforme grafo de `01-visao-geral-e-arquitetura-modular.md`), validado automaticamente no CI por regras **`depguard`** em `services/api/.golangci.yml`.
   - **Semântica transacional das integrações opcionais:** integrações opcionais (ex.: aprovação de orçamento no `MOD-CLIN` criando contas a receber no `MOD-FIN`) ocorrem via **interfaces opcionais injetadas** ou **barramento de eventos síncrono/transacional interno**, executando **dentro da mesma `pgx.Tx`** (herdando `SET LOCAL app.tenant_id` e atomicidade transacional) e sempre verificando se o módulo destino está ativo no tenant antes de atuar (degradação graciosa — `RN-MOD-001`). Efeitos colaterais externos (ex.: envio de e-mail ou webhook) são enfileirados no Cloud Tasks apenas após o commit.
2. **Camada de Dados com `pgx/v5` + `sqlc` + `goose`:**
   - **`pgx/v5` (`pgxpool`):** driver nativo de alta performance para PostgreSQL com controle direto de `pgx.Tx` para `SET LOCAL app.tenant_id`.
   - **`sqlc`:** gera código Go fortemente tipado a partir de queries SQL puras por módulo, eliminando erros de SQL em tempo de execução e evitando abstrações ocultas de ORM.
   - **`goose`:** migrações SQL versionadas e idempotentes executadas no pipeline de CI/CD (`US-01-05`).
3. **API REST + OpenAPI 3.1 no modelo "Types-First" com `Huma v2` sobre `chi`:**
   - As operações HTTP, parâmetros, DTOs de entrada/saída, códigos de status e erros padronizados (**RFC 9457 Problem Details**) são definidos primeiro como **tipos Go tipados no Huma v2**.
   - Um utilitário (`cmd/openapi-gen`) exporta e versiona o contrato canônico em **`docs/api/openapi.yaml`** (OpenAPI 3.1).
   - **Fluxo de revisão antes da implementação:** ao criar ou alterar endpoints, o desenvolvedor define/atualiza os tipos e assinaturas no Huma, regenera `docs/api/openapi.yaml` e **revisa o diff do contrato** antes de implementar os casos de uso e o consumo no Flutter.
   - **Consumo nativo OpenAPI 3.1 no Flutter + fallback `Downgrade()`:** o cliente Dart em `apps/manager/` consome **`docs/api/openapi.yaml` (3.1) diretamente via `swagger_parser`** (`ADR-0006`), dispensando artefatos intermediários no fluxo padrão. O comando `openapi-gen` mantém suporte opcional a `api.OpenAPI().DowngradeYAML()` (3.0.3) apenas como fallback para ferramentas ou integradores externos que ainda exijam 3.0.3.
   - **Proteção de Drift no CI:** o pipeline executa `go run ./cmd/openapi-gen --check` e falha o build caso haja diferença não commitada em `docs/api/openapi.yaml`.

## Alternativas Consideradas

- **Opção A — Spec-First manual em YAML (`oapi-codegen`):** descartada para evitar manutenção duplicada de um YAML gigante à mão e pela limitação histórica de geradores Go antigos em recursos de OpenAPI 3.1; o modelo *Types-First* com Huma v2 mantém a mesma disciplina de revisão de diff de contrato sem risco de *drift*.
- **Opção B — ORM (`GORM` / `Ent`):** descartada porque ORMs tendem a abstrair o ciclo de vida das conexões/transações e gerar queries menos previsíveis para políticas de PostgreSQL RLS e relatórios analíticos/Livro Caixa.
- **Opção C — Microsserviços por módulo desde o MVP:** descartada por overhead desproporcional de deploy, rede, transações distribuídas e custo no MVP; o monólito modular bem isolado permite extrair serviços futuros apenas quando houver demanda real (ex.: *worker* fiscal/TISS).

## Consequências

- **Positivas:** contrato OpenAPI 3.1 sempre 100% sincronizado com o código Go, zero *drift* validado em CI, geração automática de cliente Dart (com fallback seguro `Downgrade()` para 3.0.3), performance elevada no Cloud Run e segurança de tipos de ponta a ponta (SQL → Go → OpenAPI → Dart).
- **Trade-offs / Atenções:** exige disciplina da equipe para revisar alterações nos structs de contrato Huma e no diff de `docs/api/openapi.yaml` antes de mergulhar na implementação dos serviços de domínio.
