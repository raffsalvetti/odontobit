# Execução por Sprints — Padrão de Fatias Executáveis (Gherkin + ATDD + HITL)

Este diretório centraliza o detalhamento operacional (*Just-in-Time*) das **Sprints do OdontoBit** (MVP Sprints 1 a 8 e futuras releases), quebrando as Histórias de Usuário do [Backlog MVP](../mvp/README.md) em **fatias técnicas/funcionais pequenas e ordenadas por dependência**.

> **Hierarquia de Governança (Fonte Única da Verdade):** os requisitos (`RF-*`, `RN-*`, `RNF-*`), épicos/histórias (`EP-*`, `US-*`), schemas e contratos canônicos continuam centralizados em `docs/especificacao-funcional/`, `docs/mvp/`, `docs/arquitetura/` e `docs/adr/`. As fatias em `docs/sprints/` **não duplicam** a especificação — elas referenciam os IDs canônicos e traduzem cada entrega em **recorte exato de PR, invariantes, casos de borda, critérios de aceite em Gherkin e roteiro de validação humana**.

---

## 1. Princípio de Execução: 1 Fatia = 1 Branch = 1 PR

O desenvolvimento combina **agentes de IA** executando o ciclo *Contract → Red → Green* ([ADR-0007](../adr/0007-estrategia-testes-tdd-e-isolamento.md)) com **validação final humana (*Human-in-the-Loop* — HITL)**:

1. **Planejamento *Just-in-Time*:** detalhamos as fatias de cada sprint imediatamente antes de iniciá-la, preservando aderência ao código real já entregue.
2. **Nomenclatura padrão:**
   - Diretório por sprint: `docs/sprints/sprint-NN/` (ex.: `sprint-01`, `sprint-02`), contendo um `README.md` com o sequenciamento e status da sprint.
   - Arquivo de fatia: `NN-US-XX-YY[letra]-slug-curto.md` (ex.: `01-US-01-05a-scaffolding-api-ambiente-local.md`). O sufixo alfabético (`a`, `b`, `c`) identifica subdivisões de uma história-mãe; quando a história cabe em um único PR, o sufixo é omitido (`NN-US-XX-YY-slug.md`).
   - Template copiável: [_template-fatia.md](_template-fatia.md).
3. **Sem runtime Cucumber/Godog:** o Gherkin serve como contrato legível por humanos e oráculo determinístico para agentes derivarem diretamente testes nativos (`t.Run("CA-XX_...", ...)` em Go e `testWidgets("CA-XX ...", ...)` / `test("CA-XX ...", ...)` em Flutter).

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

## 4. Protocolo de Execução (Agente) e Validação Humana (HITL)

Ao executar qualquer fatia deste diretório, o agente deve:
1. Ler os documentos referenciados no cabeçalho da fatia e respeitar rigorosamente o recorte **Entra vs. Não entra**.
2. Executar o ciclo ***Contract → Red → Green*** ([ADR-0007](../adr/0007-estrategia-testes-tdd-e-isolamento.md)):
   - **Contract:** criar/atualizar migrations (`goose` + `sqlc`) e structs/rotas Huma v2 + `docs/api/openapi.yaml` (ou contratos Dart gerados).
   - **Red:** escrever todos os testes `CA-01..CA-NN` antes da implementação e confirmar que falham pelo motivo esperado.
   - **Green:** implementar a lógica até todos os testes e linters passarem, **sem nunca relaxar ou pular (`t.Skip`) asserções**.
3. Entregar no resumo do PR (para o humano validar):
   - **Diff de contrato:** resumo das alterações em migrations e `docs/api/openapi.yaml` (se houver);
   - **Tabela de rastreabilidade:** `CA-NN` → arquivo/função de teste (`Red` → `Green`);
   - **Verificação do DoD:** comandos executados e status final;
   - **Guia de Revisão Go (HITL):** quando houver código Go em `services/api/`, incluir o resumo objetivo conforme a Seção 6 de [services/api/AGENTS.md](../../services/api/AGENTS.md) (ordem de leitura, pontos críticos de auditoria, explicação de idiomas Go com paralelos em Java/C# e separação de código gerado);
   - **Roteiro HITL pronto:** indicar os passos da Seção `6` para a validação final humana.

---

## 5. Índice de Sprints

| Sprint | Foco Principal | Épicos | Status |
| :---: | :--- | :---: | :---: |
| [Sprint 1](sprint-01/README.md) | Fundação Multi-Tenant, Ambiente Local, `CountryPack`, Auth/Gates, Entitlements, Shell Modular e Clínica | `EP-01`, `EP-02` | Em detalhamento |
| Sprint 2 | Clínica Completa (Jornada/Salas), Ocultação de Módulos, Usuários/Convites, RBAC/Sigilo, Log de Acessos e Sessões | `EP-01`, `EP-02` | A detalhar (*Just-in-Time*) |
| Sprint 3 | Pacientes (Ficha 360°, Alertas, LGPD, Anexos, Exportação) e Catálogo de Serviços/Preços (`procedure_reference_catalog`) | `EP-03`, `EP-05` | A detalhar (*Just-in-Time*) |
| Sprint 4 | Escalas, Bloqueios, Calendário Individual/Global Lado a Lado, Conflitos e Marcação Rápida | `EP-04` | A detalhar (*Just-in-Time*) |
| Sprint 5 | Ciclo da Consulta, Sala de Espera, Checkout Adaptativo e Prontuário Parte 1 (Anamnese e Evolução Imutável) | `EP-04`, `EP-06` | A detalhar (*Just-in-Time*) |
| Sprint 6 | Odontograma FDI, Planos/Orçamentos e Documentos Clínicos Parte 1 (Receituário Simples e Controle Especial) | `EP-06`, `EP-07` | A detalhar (*Just-in-Time*) |
| Sprint 7 | Documentos Clínicos Parte 2 (Atestados, Exames, Declarações) e Financeiro Básico (Contas, Receber/Pagar e Recibo) | `EP-07`, `EP-08` | A detalhar (*Just-in-Time*) |
| Sprint 8 | Livro Caixa, Carnê-Leão (`MOD-LOC-BR`), Dashboard/Relatórios Essenciais e Hardening Modular | `EP-08`, `EP-09` | A detalhar (*Just-in-Time*) |
