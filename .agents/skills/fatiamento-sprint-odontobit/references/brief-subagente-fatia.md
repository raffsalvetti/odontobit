# Molde de Brief para Subagente de Fatia (`1 Agente = 1 Fatia`)

Use este molde ao invocar cada subagente (`invoke_subagent`, `TypeName: "self"`, `Model: "flash"` por padrão), preenchendo os campos `<...>` a partir da Matriz de Fronteiras construída na Etapa 2.

---

## Template de Prompt

```markdown
Você é responsável exclusivamente por redigir a fatia executável **<MM>/<TT> da Sprint <N>** do OdontoBit:
- **Arquivo a criar (ÚNICO arquivo que você deve criar/editar):** `/home/raffaello/dev/workspace/FLUTTER/odontobit/docs/sprints/sprint-<NN>/<NN>-<US-XX-YY[letra]>-<slug>.md`
- **NÃO edite** `docs/sprints/sprint-<NN>/README.md`, `docs/sprints/README.md`, `docs/arquitetura/*` nem nenhum outro arquivo (a consolidação será feita pelo coordenador).

### 1. Leitura obrigatória antes de escrever (Focada na Fatia)
Consulte os documentos canônicos aplicáveis — **lendo apenas as seções, tabelas e rotas pertencentes a esta fatia** nos arquivos extensos para economizar contexto — para extrair IDs, tabelas, colunas, rotas, permissões RBAC e códigos RFC 9457 exatos (NUNCA invente IDs `RF-*`/`RN-*`/`RNF-*`/`ADR-*`/`MOD-*`, nomes de tabelas ou rotas):
- `/home/raffaello/dev/workspace/FLUTTER/odontobit/docs/sprints/README.md`
- `/home/raffaello/dev/workspace/FLUTTER/odontobit/docs/sprints/_template-fatia.md`
- `<fatia de referência recente para nível de detalhe, ex.: docs/sprints/sprint-01/02-US-01-06a-country-pack-nucleo.md>`
- `<arquivo(s) de backlog docs/mvp/02-*.md ou 03-*.md com as US-* desta fatia>`
- `<arquivo(s) de especificação docs/especificacao-funcional/0X-*.md correspondentes>`
- `/home/raffaello/dev/workspace/FLUTTER/odontobit/docs/arquitetura/modelo-de-dados-mvp.md` *(quando envolver banco/schema)*
- `/home/raffaello/dev/workspace/FLUTTER/odontobit/docs/arquitetura/contratos-api-mvp.md` *(quando envolver API ou cliente Dart)*
- `<ADRs diretamente aplicáveis, sempre incluindo ADR-0007>`
- `<services/api/AGENTS.md e/ou apps/manager/AGENTS.md conforme as camadas tocadas>`

### 2. Metadados e Fronteira Exata desta Fatia (Anti-Sobreposição)
- **Fatia:** `<US-XX-YY[letra]>` (História-mãe: `<US-XX-YY>` | Épico: `<EP-XX>` | Sprint `<N>` — Ordem `<MM>/<TT>`)
- **Branch sugerida:** `feat/<us-xx-yy-slug>`
- **Commit base:** `feat(<escopo>): <descrição objetiva> (<US-XX-YY>)`
- **Módulos:** `<MOD-...>`
- **Critérios de Aceite da história-mãe alocados (`AC-N`):** `<ex.: US-02-01 AC-1 (integral), AC-2 (upload/sanitização — recorte diferido para US-02-01b na Sprint 2), AC-4 (integral)>`
- **Pré-requisitos assumidos:** `<listar fatias anteriores e artefatos já existentes que esta fatia consome>`
- **Nomes canônicos compartilhados:** `<middlewares, migrations 0000N, providers, helpers — fixados pela Matriz de Fronteiras>`
- **Entra nesta fatia:**
  - `<entregável concreto 1>`
  - `<entregável concreto 2>`
  - *(Se houver rotas `/api/v1/*`: incluir obrigatoriamente `Regra: Matriz mínima de segurança HTTP (ADR-0007)` cobrindo os 6 cenários HTTP obrigatórios.)*
- **Não entra nesta fatia:** *(obrigatório: todo item deve indicar destino explícito — fatia irmã `NN-US-XX-YY[a-z]`, `Sprint M` + `US-XX-YY[a-z]`/`EP-NN`, `Pós-MVP`/`release futura` ou `apps/landing-page` — jamais deixe item órfão sem dono)*
  - `<item fora de escopo 1 — indicar fatia/sprint correta>`
  - `<item fora de escopo 2 — indicar fatia/sprint correta>`

### 3. Regras Estritas do Validador (`validar_especificacao.py --strict`)
- Use exatamente os 6 cabeçalhos H2 obrigatórios:
  1. `## 1. Objetivo`
  2. `## 2. Regras de Negócio e Invariantes`
  3. `## 3. Casos de Borda Obrigatórios`
  4. `## 4. Critérios de Aceite (Gherkin)`
  5. `## 5. Definition of Done (DoD) e Evidência do Agente`
  6. `## 6. Checklist de Validação Humana (HITL — 3 a 5 min)`
- Links relativos corretos a partir de `docs/sprints/sprint-<NN>/` (`../README.md`, `../../...`, `../../../services/api/AGENTS.md`). Para fatias irmãs sendo criadas em paralelo, referencie em backticks (evite links quebrados antes da consolidação).
- Só mencione IDs (`RF-*`, `RN-*`, `RNF-*`, `MOD-*`, `EP-*`, `US-*`, `ADR-*`) existentes na documentação canônica.
- Bloco ` ```gherkin `:
  - Primeira linha não vazia: `# language: pt`
  - `Funcionalidade:` + narrativa `Como / Quero / Para`, agrupado por `Regra:`
  - Todo `Cenário:` / `Esquema do Cenário:` deve começar com `CA-01 — ...`, `CA-02 — ...` sequenciais **sem lacunas nem duplicidade**
  - **1 comportamento por cenário:** proibido `Quando` após `Então`, proibido `Mas quando`; todo cenário precisa de `Quando` e `Então`; todo `Esquema do Cenário` precisa de `Exemplos:` com cabeçalho e ao menos 1 linha de dados
  - Tags válidas **somente**: `@unit`, `@integration-db`, `@http-contract`, `@widget`, `@security`, `@modular` — todo cenário precisa de ao menos 1 tag de camada (`@unit`, `@integration-db`, `@http-contract` ou `@widget`)
  - Dados concretos e determinísticos (documentos matematicamente válidos, status HTTP e códigos RFC 9457 exatos)
- Todo item de `## 3. Casos de Borda Obrigatórios` deve mapear para `CA-NN` (ou indicar verificação estática no DoD).

### 4. Retorno Obrigatório ao Coordenador
Ao concluir, retorne um resumo objetivo contendo:
1. Caminho absoluto do arquivo criado (confirmando que nenhum outro arquivo foi alterado);
2. Quantidade de cenários `CA-01..CA-NN` e o **mapeamento `AC-N → CA-NN`** para a Matriz RTM da Sprint (indicando se algum `AC-N` ficou parcial e qual subparte ficou para outra fatia/sprint);
3. Lista de IDs canônicos referenciados (`RF-*`, `RN-*`, `RNF-*`, `ADR-*`, `MOD-*`);
4. **Observações de interface para a consolidação:** tabelas/colunas/payloads assumidos de fatias anteriores, contratos expostos para fatias seguintes e eventuais sub-endpoints ou ajustes sugeridos em `docs/arquitetura/`.
```
