# ADR-0007 — Estratégia de Testes Automatizados, Fluxo ATDD (*Test-First*) e Isolamento Real com PostgreSQL

- **Status:** Aceito
- **Data:** 2026-12-03
- **Requisitos Relacionados:** `RF-MOD-002`, `RF-MOD-003`, `RF-MOD-004`, `RN-MOD-001`, `RN-MOD-004`, `RN-MOD-005`, `RN-MOD-006`, `RF-LOC-001`, `RF-LOC-002`, `RF-LOC-005`, `RN-LOC-001`, `RN-LOC-002`, `RN-LOC-003`, `RN-LOC-004`, `RF-USR-003`, `RN-PER-002`, `RN-PER-003`, `RN-AUD-001`, `RF-PAC-009`, `RF-AGE-006`, `RF-CLN-005`, `RF-DOC-009`, `RNF-SEG-001`, `RNF-SEG-004`, `RNF-DES-001`, `RNF-ARQ-001`, `RNF-LEG-001`, `MOD-LOC-BR`, `EP-01`, `US-01-03`, `US-01-05`, `US-01-06`

---

## Contexto

O **OdontoBit** manipula dados sensíveis de saúde (LGPD / CFO), regras fiscais (Carnê-Leão / DMED) e módulos opcionais ativáveis/desativáveis em tempo real (`MOD-*`), além de adotar desenvolvimento guiado por agentes de IA no monorepo. Nesse cenário, testes automatizados cumprem papel duplo:
1. Garantir de forma determinística o cumprimento de invariantes críticos (isolamento multi-tenant via RLS, sigilo clínico, imutabilidade legal, concorrência na agenda e degradação graciosa entre módulos).
2. Servir como **oráculo objetivo** para agentes de código (evitando regressões silenciosas e testes enviesados escritos apenas após uma implementação potencialmente defeituosa).

## Decisão

### 1. Fluxo ATDD / *Contract-First TDD* por História (`US-*`)

Para toda história de negócio ou segurança, a ordem padrão de execução será:
1. **Contrato & Schema:** definir migration SQL (`goose` + `sqlc`) e structs/rotas *stub* no Huma v2, gerando o diff de `docs/api/openapi.yaml` (`ADR-0004`).
2. **Testes antes da lógica (*Red*):** escrever os testes derivados 1-para-1 dos **Critérios de Aceite** da `US-*` (cobrindo *happy path*, casos negativos, RBAC, RLS e módulo ON/OFF). Os testes devem compilar contra o contrato e falhar antes da implementação.
3. **Implementação (*Green* + *Refactor*):** implementar os casos de uso e a UI até que todos os testes e linters passem.
4. **Regra Anti-Regressão (obrigatória para humanos e agentes):** **nunca** relaxar, pular (`t.Skip`) ou remover asserções de testes aprovados para forçar o build a passar — se um requisito mudou, atualizar primeiro a especificação/contrato e o teste com justificativa explícita.

> **Exceção pragmática:** detalhes puramente cosméticos de layout visual no Flutter (cores, espaçamentos, posicionamento fino) não exigem *test-first*; na UI, o foco *test-first* recai sobre comportamento, permissões, sigilo clínico, validações e degradação modular.

### 2. Arquitetura de Testes no Backend Go (`services/api/`)

1. **Testes Unitários e de Contrato de Localização (rápidos, sem I/O):**
   - Cobrem regras puras de domínio: suíte obrigatória `RunCountryPackContractTests(t, pack)` (`RN-LOC-003`, `ADR-0008`) executada por `GENERIC`, `MOD-LOC-BR` e todo novo `MOD-LOC-<ISO>` (validação/normalização/formatação de documentos, erros estruturados `ValidationError`, suporte central a `PASSPORT`/`FOREIGN_ID`, `ClientMetadata(locale)` em múltiplos idiomas e capacidades opcionais), grafo de dependências (`RF-MOD-002`), máquina de estados da consulta (`RN-AGE-002`), regime de caixa/estornos (`RN-IR-001`), verificação de alergia medicamentosa (`RN-DOC-003`), exportadores fiscais (`TaxExportProvider` / Carnê-Leão `RF-IR-003`) e renderização PDF (`pdf.Renderer` com SHA-256 determinístico).
2. **Testes de Integração com PostgreSQL Real (`testcontainers-go`):**
   - **Proibido mockar o PostgreSQL** para validar RLS, constraints `EXCLUDE USING gist`, triggers de imutabilidade ou queries `sqlc`.
   - A suíte sobe uma instância descartável de PostgreSQL aplicando as migrations reais do `goose` com as roles `odontobit_migrator` e `odontobit_app` (`ADR-0002`), validando obrigatoriamente:
     - **Isolamento Multi-Tenant (RLS):** Tenant A nunca lê, altera ou exclui registros do Tenant B; transação sem `SET LOCAL app.tenant_id` (ou com string vazia `''`) falha fechada (*fail-closed*).
     - **Imutabilidade Legal:** `UPDATE` e `DELETE` em `audit_logs`, `platform_admin_audit_logs`, `tenant_legal_acceptances`, `clinical_evolutions` assinadas, `clinical_evolution_addenda`, `clinical_documents`, `financial_receipts` e `document_verifications` são rejeitados pelo banco.
     - **Concorrência, Sequências por Tenant, Limites, Idempotência e Migrações:**
       - agendamentos concorrentes (mesmo dentista, sala ou paciente) retornam `409 APPOINTMENT_CONFLICT` (`RF-AGE-006`);
       - criação concorrente de pacientes, planos de tratamento ou recibos no mesmo tenant incrementa `tenant_sequences` sem `unique_violation` e sem vazamento entre tenants;
       - `PATCH`/`PUT` concorrentes com `If-Match` desatualizado nas entidades versionadas (`patients`, `appointments`, `treatment_plans`, etc.) retornam `412 PRECONDITION_FAILED` (`CONCURRENT_MODIFICATION`), prevenindo *lost updates*;
       - criação concorrente de usuários/dentistas respeita `plan_limits_json` (`403 PLAN_LIMIT_EXCEEDED`) e cenários de downgrade preservam usuários existentes bloqueando apenas novos cadastros (`RN-MOD-005`);
       - fluxo completo `INVITED → ACTIVE` no primeiro login, `POST /api/v1/users/{id}/resend-invite` (com `429 RATE_LIMIT_EXCEEDED`) e troca de e-mail sincronizada com fake de IdP (`ADR-0003`);
       - chamadas simultâneas ou repetidas com a mesma `Idempotency-Key` em `api_idempotency_keys` não duplicam pagamentos ou documentos; retries de `POST /internal/v1/tenants/provision` após falha simulada no Identity Platform completam a transição `DB_PROVISIONED` → `COMPLETED` sem duplicidade; e a suíte valida ciclicamente **`goose up` → `goose down` → `goose up`** para garantir migrações reversíveis e idempotentes.
3. **Testes HTTP de Contrato e Segurança (`httptest` sobre Huma v2 + `chi` + Postgres real + fakes de IdP/GCS/Mailer):**
   - Todo endpoint protegido em `/api/v1/*` deve cobrir a matriz mínima de **6 cenários**:
     1. Sem token ou com sessão revogada → `401` (`AUTH_TOKEN_INVALID` / `SESSION_REVOKED`).
     2. Módulo dono desativado no tenant (incluindo tentativas de acionar `tax-exports` ou extensões de um país cujo `MOD-LOC-<ISO>` não está ativo) → `403 MODULE_DISABLED`.
     3. Perfil sem permissão, sem sigilo clínico (ex.: Recepcionista tentando acessar `MOD-CLIN`), senha expirada (`403 PASSWORD_EXPIRED`) ou Termos/DPA pendentes (`403 LEGAL_ACCEPTANCE_REQUIRED`) → `403`.
     4. Ciclo de assinatura (`RN-MOD-004`): `403 TENANT_READ_ONLY` em rotas operacionais de escrita (garantindo liberação de `GET` e rotas *allowlisted* de exportação legal, incluindo `POST /api/v1/patients/{id}/export`, `reports/*/export` e `tax-exports/*`, em `READ_ONLY`) e `403 TENANT_SUSPENDED` quando `PENDING_PAYMENT`/`SUSPENDED`.
     5. Isolamento entre tenants (Tenant A tentando acessar/mutar recurso por ID do Tenant B) → `404` / `403` sem vazamento de metadados.
     6. *Happy path* + casos negativos (incluindo `If-Match`/`412` e `403 PLAN_LIMIT_EXCEEDED` onde aplicável) e validação de contrato OpenAPI.
4. **Benchmarks de Desempenho (`RNF-DES-001`):**
   - Pipeline dedicado (staging/*nightly*) executa testes de carga/query plan validando os SLAs numéricos: busca incremental de pacientes ≤ **300 ms** com até 100.000 registros/tenant (`pg_trgm` sobre `full_name_normalized`) e p95 ≤ **400 ms** nas consultas críticas da agenda.

### 3. Arquitetura de Testes no Frontend Flutter (`apps/manager/`)

1. **Unit Tests (`flutter_test` + `ProviderContainer` do Riverpod + `mocktail`):**
   - Testam `sessionBootstrapProvider`, avaliação de `entitlements`, `localization` (`ClientLocalizationMetadata`) e RBAC, interceptor Dio (`401`, `403 MODULE_DISABLED`, `403 PASSWORD_EXPIRED`, `403 LEGAL_ACCEPTANCE_REQUIRED`, `403 PLAN_LIMIT_EXCEEDED`, `403 TENANT_READ_ONLY`, `403 TENANT_SUSPENDED`, `412 CONCURRENT_MODIFICATION`, `429 RATE_LIMIT_EXCEEDED`, headers `X-Session-Id`/`X-Unit-Id`/`If-Match`/`Idempotency-Key`), validadores de formulário e limpeza imediata de rascunhos locais no logout/timeout (`RNF-DIS-002`).
2. **Widget Tests Comportamentais (rápidos, sem navegador):**
   - Mockando o cliente gerado em `lib/generated/`, validam:
     - **Degradação modular (`RNF-ARQ-001`):** Shell, Dashboard, Checkout e Aprovação de Orçamento com `MOD-FIN` e `MOD-SERV` **ativos vs. desativados** (menus, abas, botões e cards de módulos desativados não aparecem na árvore de widgets).
     - **Sigilo clínico (`RF-PER-005`):** perfis administrativos não visualizam abas ou dados de prontuário.
     - **Regras éticas/sanitárias:** Atestado inicia com CID-10 desmarcado (`RN-DOC-002`); Prescrição exibe alerta explícito em caso de alergia (`RN-DOC-003`).
3. **Smoke E2E de Navegador (enxuto, a partir das Sprints 4–5):**
   - Apenas **3 a 5 fluxos *golden path*** contra ambiente integrado (Docker/staging), incluindo obrigatoriamente a jornada completa com `MOD-FIN` desativado e ativado (`US-01-03`).

### 4. Integração Contínua (`US-01-05`)

- O pipeline de CI executa obrigatoriamente em todo Pull Request:
  - `docs/`: `python3 .agents/skills/especificacao-odontobit/scripts/validar_especificacao.py --strict` e (quando o validador mudar) `python3 -B -m unittest discover -s .agents/skills/especificacao-odontobit/tests -p "test_*.py" -v`
  - `services/api/`: `sqlc generate && sqlc vet`, `golangci-lint run` (incluindo `depguard` de fronteiras modulares), `go test -race ./...` (incluindo integração Postgres) e `go run ./cmd/openapi-gen --check`
  - `apps/manager/`: `dart format --output=none --set-exit-if-changed .`, `flutter analyze` e `flutter test`
  - `apps/landing-page/`: lint, build e testes automatizados das Cloud Functions de onboarding/webhooks (`ADR-0001`, assim que implementadas)

## Alternativas Consideradas

- **Opção A — Mockar repositórios `sqlc` em vez de usar `testcontainers-go`:** descartada porque mocks não executam políticas PostgreSQL RLS, triggers de imutabilidade nem constraints `EXCLUDE USING gist`, mascarando justamente os riscos mais críticos do produto.
- **Opção B — Cobertura extensa por testes E2E de navegador desde a Sprint 1:** descartada por lentidão, instabilidade (*flakiness*) e alto custo de manutenção; testes HTTP integrados no Go + Widget Tests comportamentais no Flutter entregam feedback em segundos com muito maior determinismo.
- **Opção C — Escrever testes apenas depois de concluir cada Sprint:** descartada porque reduz a eficácia do desenvolvimento guiado por agentes e aumenta o risco de testes que apenas validam bugs da implementação já escrita.

## Consequências

- **Positivas:** validação real de RLS, triggers e concorrência no PostgreSQL; contrato executável para agentes no ciclo *Contract → Red → Green*; menor custo de manutenção que E2E pesado; e garantia contínua de degradação graciosa dos 17 módulos (incluindo alternância e fallback `GENERIC` vs. `MOD-LOC-<ISO>`).
- **Trade-offs / Atenções:** o ambiente local e o CI precisam suportar Docker (ou instância PostgreSQL de teste) para rodar a suíte de integração do `services/api/`; testes de integração devem ser mantidos rápidos (reutilizando o container Postgres por pacote com isolamento por tenant/transação ou *truncate* controlado).
