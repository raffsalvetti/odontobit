# Execução por Sprints — Padrão de Fatias Executáveis (Gherkin + ATDD + HITL)

Este diretório centraliza o detalhamento operacional (*Just-in-Time*) das **Sprints do OdontoBit** (MVP Sprints 1 a 8 e futuras releases), quebrando as Histórias de Usuário do [Backlog MVP](../mvp/README.md) em **fatias técnicas/funcionais pequenas e ordenadas por dependência**.

> **Hierarquia de Governança (Fonte Única da Verdade):** os requisitos (`RF-*`, `RN-*`, `RNF-*`), épicos/histórias (`EP-*`, `US-*`), schemas e contratos canônicos continuam centralizados em `docs/especificacao-funcional/`, `docs/mvp/`, `docs/arquitetura/` e `docs/adr/`. As fatias em `docs/sprints/` **não duplicam** a especificação — elas referenciam os IDs canônicos e traduzem cada entrega em **recorte exato de PR, invariantes, casos de borda, critérios de aceite em Gherkin e roteiro de validação humana**.

---

## 1. Princípio de Execução: 1 Fatia = 1 Branch = 1 PR

O desenvolvimento combina **agentes de IA** executando o ciclo *Contract → Red → Green* ([ADR-0007](../adr/0007-estrategia-testes-tdd-e-isolamento.md)) com **validação final humana (*Human-in-the-Loop* — HITL)**:

1. **Planejamento *Just-in-Time*:** detalhamos as fatias de cada sprint imediatamente antes de iniciá-la, preservando aderência ao código real já entregue.
2. **Nomenclatura padrão:**
   - Diretório por sprint: `docs/sprints/sprint-NN/` (ex.: `sprint-01`, `sprint-02`), contendo um `README.md` com o sequenciamento, a **Matriz de Cobertura de Critérios (RTM Anti-Limbo)** e os eventuais **Diferimentos Formais** da sprint.
   - Arquivo de fatia: `NN-US-XX-YY[letra]-slug-curto.md` (ex.: `01-US-01-05a-scaffolding-api-ambiente-local.md`). O sufixo alfabético (`a`, `b`, `c`) identifica subdivisões de uma história-mãe; quando a história cabe em um único PR, o sufixo é omitido (`NN-US-XX-YY-slug.md`).
   - Template copiável: [_template-fatia.md](_template-fatia.md).
3. **Conservação de Escopo (Regra dos 100% / RTM Anti-Limbo):**
   - Todo `docs/sprints/sprint-NN/README.md` deve conter a seção `## Matriz de Cobertura de Critérios (RTM Anti-Limbo)` cobrindo **100% dos critérios de aceite (`AC-1..AC-K`)** de todas as `US-*` alocadas à Sprint em [01-escopo-e-roadmap-mvp.md](../mvp/01-escopo-e-roadmap-mvp.md), com status explícito `COBERTO`, `PARCIAL` ou `DIFERIDO`.
   - Todo item `PARCIAL` ou `DIFERIDO` com corte de história (`US-XX-YYb`) deve ter sua fatia/parte destino registrada imediatamente na Sprint destino em [01-escopo-e-roadmap-mvp.md](../mvp/01-escopo-e-roadmap-mvp.md) e no respectivo backlog em `docs/mvp/02-*.md` ou `03-*.md` — validado deterministicamente por `validar_cobertura_sprint.py --strict`.
4. **Sem runtime Cucumber/Godog:** o Gherkin serve como contrato legível por humanos e oráculo determinístico para agentes derivarem diretamente testes nativos (`t.Run("CA-XX_...", ...)` em Go e `testWidgets("CA-XX ...", ...)` / `test("CA-XX ...", ...)` em Flutter).

---

## 2. Estrutura Obrigatória de Cada Fatia

Toda fatia em `docs/sprints/sprint-NN/` inicia com um **Cabeçalho de Metadados e Recorte do PR** seguido de **6 seções obrigatórias (`## 1` a `## 6`)**:

- **Cabeçalho, Rastreabilidade e Recorte Exato do PR:**
  - Metadados (`Fatia`, `História-mãe`, `Épico`, `Branch sugerida`, `Commit base`, `Módulos`, `Rastreabilidade`, `Documentos de referência`).
  - Lista explícita de **Entra nesta fatia** vs. **Não entra nesta fatia** (guardrail anti-*scope creep* para agentes).

1. **`## 1. Objetivo`:** valor técnico ou funcional pronto no merge do PR.
2. **`## 2. Regras de Negócio e Invariantes`:** checklist curto referenciando os IDs oficiais (`RF-*`, `RN-*`, `RNF-*`, `ADR-*`).
3. **`## 3. Casos de Borda Obrigatórios`:** cenários críticos de falha, segurança, concorrência e limites. Todo item listado aqui deve ter cenário correspondente em `## 4` (ou estar marcado explicitamente como verificação estática em `## 5`).
4. **`## 4. Critérios de Aceite (Gherkin)`:** especificação executável seguindo rigorosamente as regras da Seção 3 abaixo.
5. **`## 5. Definition of Done (DoD) e Evidência do Agente`:** comandos objetivos de verificação + protocolo de entrega *Contract → Red → Green*.
6. **`## 6. Checklist de Validação Humana (HITL)`:** roteiro enxuto (3 a 5 minutos) para validação final do humano antes do merge.

---

## 3. Padrão Gherkin (Obrigatório em Todas as Sprints)

Todo bloco ` ```gherkin ` em fatias deve seguir estas regras (verificadas automaticamente por `validar_especificacao.py`):

1. **Idioma e narrativa:** iniciar com `# language: pt` e `Funcionalidade: <título>`, seguido de narrativa curta (`Como ...` / `Quero ...` / `Para ...`).
2. **Agrupamento por `Regra:`:** agrupar cenários relacionados por invariante ou subdomínio usando `Regra: <nome>` (keyword Gherkin 6 em português).
3. **Atomicidade estrita (1 comportamento = 1 `Cenário`):**
   - Cada `Cenário` ou `Esquema do Cenário` deve conter **no máximo um bloco `Quando` → `Então`**.
   - **Proibido** encadear múltiplos ciclos `Quando → Então → Quando → Então` no mesmo cenário (quebre em cenários independentes ou use `Esquema do Cenário` com tabela `Exemplos:` para gerar *table-driven tests*).
   - **Proibido** usar construções inválidas como `Mas quando`.
4. **Identificador único `CA-NN` por cenário:**
   - Todo `Cenário` / `Esquema do Cenário` deve começar com `CA-NN — <descrição curta>` (ex.: `Cenário: CA-01 — Probe /healthz retorna 200 com X-Request-Id`), sem duplicidade na mesma fatia.
   - O agente **deve** preservar o mesmo prefixo `CA-NN` no nome do teste automatizado (`t.Run("CA-01_...", ...)` ou `testWidgets("CA-01 ...", ...)`), permitindo auditoria 1-para-1 pelo humano.
5. **Tags obrigatórias por camada ([ADR-0007](../adr/0007-estrategia-testes-tdd-e-isolamento.md)):**
   - Cada cenário deve carregar **ao menos uma tag de camada de teste**:
     - `@unit` — teste unitário puro, determinístico, sem I/O.
     - `@integration-db` — teste de integração com PostgreSQL real via `testcontainers-go` (RLS, triggers, `EXCLUDE USING gist`, `goose up/down/up`).
     - `@http-contract` — teste HTTP integrado (`httptest` sobre Huma v2 + RFC 9457 + contrato OpenAPI 3.1).
     - `@widget` — teste comportamental Flutter (`flutter_test` / `testWidgets`).
   - Tags transversais complementares (quando aplicável):
     - `@security` — autenticação, RBAC, sigilo clínico, isolamento multi-tenant, `READ_ONLY`/`SUSPENDED`, redação de segredos.
     - `@modular` — degradação graciosa com módulo ON vs. OFF (`RNF-ARQ-001`).
6. **Dados concretos e determinísticos:** usar exemplos explícitos e matematicamente válidos (ex.: CPF `529.982.247-25`, CNPJ `11.222.333/0001-81`, status HTTP exatos, códigos RFC 9457 exatos, falhas simuladas declaradas em `Dado`).
7. **Matriz obrigatória de segurança para `/api/v1/*` ([ADR-0007](../adr/0007-estrategia-testes-tdd-e-isolamento.md)):** toda fatia que criar ou alterar rotas em `/api/v1/*` deve incluir uma `Regra: Matriz mínima de segurança HTTP (ADR-0007)` cobrindo os 6 cenários:
   1. `401` sem token ou `SESSION_REVOKED`;
   2. `403 MODULE_DISABLED` com módulo dono desativado;
   3. `403 PERMISSION_DENIED` / sigilo clínico / `PASSWORD_EXPIRED` / `LEGAL_ACCEPTANCE_REQUIRED`;
   4. `403 TENANT_READ_ONLY` (garantindo liberação de `GET` e rotas *allowlisted* `AllowInReadOnly`) e `403 TENANT_SUSPENDED`;
   5. Isolamento multi-tenant (Tenant A acessando recurso do Tenant B → `404`/`403` sem vazamento);
   6. *Happy path* + casos negativos (`412 CONCURRENT_MODIFICATION`, `403 PLAN_LIMIT_EXCEEDED`, `422`, etc.).

---

## 4. Protocolo de Execução Isolada (Testador → Implementador → QA) e Validação Humana (HITL)

Para eliminar o viés de autoconfirmação quando um único agente escreve código e testes no mesmo contexto, a execução de qualquer fatia deste diretório segue o fluxo da skill `execucao-fatia-odontobit` com **3 subagentes em contextos isolados** e **2 commits âncora na branch da fatia** ([ADR-0007](../adr/0007-estrategia-testes-tdd-e-isolamento.md)):

1. **Estágio 1 — Subagente Testador (*Contract + commit Red*):**
   - Lê a fatia e os documentos referenciados no cabeçalho, respeitando rigorosamente **Entra vs. Não entra**.
   - Cria/atualiza contratos (migrations `goose` + `sqlc`, structs/rotas *stub* Huma v2 + `docs/api/openapi.yaml` ou contratos Dart) e escreve **todos os testes `CA-01..CA-NN`** (unitários de domínio puro + integração Postgres/HTTP/Widget).
   - Confirma que os testes compilam e falham pelo motivo esperado (*Red*) e registra o **commit âncora *Red*** (`test(<escopo>): red — contract and CA-01..CA-NN (<US-XX-YY>)`).
2. **Estágio 2 — Checkpoint Humano Pós-*Red* *(Recomendado em Fatias Fundacionais)*:**
   - Em fatias estruturantes (schema/RLS, auth/gates, `CountryPack`, financeiro), pausa opcional de 2 minutos para o humano revisar o diff de contrato e testes antes da implementação.
3. **Estágio 3 — Subagente Implementador (*commit Green*):**
   - Parte do commit *Red* com **proibição estrita de editar os arquivos de teste congelados no *Red*** ou o arquivo da fatia (pode criar novos arquivos de teste para helpers internos). Se identificar erro real em um teste *Red*, para e escala para aprovação humana em vez de editar silenciosamente.
   - Implementa a lógica até toda a bateria de testes, linters e checagens de contrato passar (`make verify`), salvando o log detalhado dos testes e registrando o **commit *Green*** (`feat(<escopo>): green — <resumo> (<US-XX-YY>)`).
4. **Estágio 4 — Subagente QA Adversarial (Contexto Limpo):**
   - Executa o auditor determinístico `python3 .agents/skills/execucao-fatia-odontobit/scripts/auditar_fatia.py --slice <fatia> --red-commit <RED_SHA> --test-log <log> --strict` (valida cobertura 1-para-1 de `CA-NN`, imutabilidade dos testes *Red*, ausência de `t.Skip`/`//nolint` sem justificativa/`SET app.tenant_id` de sessão/`float` financeiro/`print()`).
   - Executa **prova de mutação controlada** em 2–3 invariantes críticas da fatia (confirma que a suíte realmente quebra e reverte o working tree) e validação funcional independente, emitindo parecer **`APROVADO`** ou **`REPROVADO`** (*circuit breaker* de no máximo 2 rodadas antes de escalar ao humano).
5. **Estágio 5 — Entrega Executiva para Validação Humana (HITL):**
   - **Âncora Git e Diff de contrato:** SHAs `BASE → RED → GREEN` + resumo de migrations e `docs/api/openapi.yaml` (se houver);
   - **Selo determinístico e parecer do QA Adversarial:** resultado `[OK]` do `auditar_fatia.py --strict`, `make verify` e tabela de mutações testadas;
   - **Tabela de rastreabilidade:** `CA-NN` → arquivo/função de teste (`Red` → `Green`);
   - **Guia de Revisão Go (HITL):** quando houver código Go em `services/api/`, incluir o resumo objetivo conforme a Seção 6 de [services/api/AGENTS.md](../../services/api/AGENTS.md) (ordem de leitura, pontos críticos de auditoria, explicação de idiomas Go com paralelos em Java/C# e separação de código gerado);
   - **Roteiro HITL pronto:** indicar os passos da Seção `6` para a validação final humana (3 a 5 minutos) antes do merge.

---

## 5. Índice de Sprints

| Sprint | Foco Principal | Épicos | Status |
| :---: | :--- | :---: | :---: |
| [Sprint 1](sprint-01/README.md) | Fundação Multi-Tenant, Ambiente Local, `CountryPack`, Auth/Gates, Recuperação de Senha, Entitlements, Shell Modular e Clínica Base | `EP-01`, `EP-02` | Em execução (9/9 fatias detalhadas) |
| Sprint 2 | Operação da Clínica (Jornada/Salas), Ocultação de Módulos, Usuários/Convites (`MetadataSchemaValidator`), RBAC/Sigilo, Log de Acessos e Sessões | `EP-01`, `EP-02` | A detalhar (*Just-in-Time*) |
| Sprint 3 | Clínica (`US-02-01b` Lookup Postal + Crop de Logo), Pacientes (Ficha 360°, Menores Art. 14, Mesclagem `RF-PAC-005`, Alertas, Anexos, Exportação `patient_bundle.json`) e Catálogo de Serviços (`procedure_reference_catalog`) | `EP-02`, `EP-03`, `EP-05` | A detalhar (*Just-in-Time*) |
| Sprint 4 | Escalas, Bloqueios Materializados (`EXCLUDE USING gist`), Calendário Individual/Global Lado a Lado, Conflitos e Marcação Rápida | `EP-04` | A detalhar (*Just-in-Time*) |
| Sprint 5 | Staging Mínimo GCP (`US-01-05b`), Ciclo da Consulta (com Reversão de `EmAtendimento`), Sala de Espera, Checkout Adaptativo e Prontuário Parte 1 (Anamnese e Evolução Imutável) | `EP-01` (`US-01-05b`), `EP-04`, `EP-06` | A detalhar (*Just-in-Time*) |
| Sprint 6 | Infraestrutura Base de PDF (`US-07-05a`), Odontograma Genérico Multi-Notação/Multi-Alvo, Planos/Orçamentos (Aprovação Parcial/Aditivos) e Receituário Simples + 2 Vias ANVISA | `EP-06`, `EP-07` | A detalhar (*Just-in-Time*) |
| Sprint 7 | Documentos Clínicos Parte 2 (Atestados, Exames, Declarações, TCLE Básico `US-07-05b`) e Financeiro Básico Completo (`BIGINT` minor units, Contas, Receber/Pagar, Comprovante/Receita Saúde PF, Estorno Contábil + Revogação QR e Livro Caixa) | `EP-07`, `EP-08` | A detalhar (*Just-in-Time*) |
| Sprint 8 | Dashboard/Relatórios Essenciais, Hardening Produção HA/PITR/Alertas + `offboarding-export` (`US-01-05c`) e Hardening Modular E2E | `EP-01` (`US-01-05c`), `EP-09` | A detalhar (*Just-in-Time*) |
| R1.5 Comercial | Lançamento Comercial Self-Service (`apps/landing-page/`, `BillingProvider` Asaas/Stripe, Webhooks, Portal de Regularização e Trial 7 dias `US-17-06`) | `EP-19`, `EP-17` (`US-17-06`) | Pós-Piloto Concierge |
