---
name: fatiamento-sprint-odontobit
description: >-
  Orquestra o fatiamento Just-in-Time de Sprints do OdontoBit em fatias
  executáveis (Gherkin + ATDD + HITL) dentro de docs/sprints/sprint-NN/,
  coordenando múltiplos subagentes paralelos (1 agente isolado por fatia) e
  executando a auditoria de consistência cruzada e validação estrita final.
  Use sempre que o usuário pedir para detalhar as fatias de uma Sprint, dividir
  histórias US-* em arquivos docs/sprints/sprint-NN/NN-US-*.md ou revisar a
  coerência entre fatias de uma mesma Sprint.
---

# Fatiamento de Sprint com Múltiplos Agentes — OdontoBit

Esta skill define o protocolo do **agente coordenador (maestro)** para detalhar uma Sprint inteira em `docs/sprints/sprint-NN/` usando **1 subagente independente por fatia** (zero contaminação de contexto entre fatias), seguido de consolidação e auditoria cruzada.

> **Fronteira desta skill:** cobre exclusivamente a **especificação de fatias de Sprint** (`docs/sprints/`). Não cobre execução paralela de código/PRs (que exige workspaces Git isolados e suítes Go/Flutter) nem criação livre de `RF-*`/`RN-*`/`ADR-*` (use `especificacao-odontobit`).

---

## Referências Auxiliares e Scripts (Carregar Sob Demanda)

- [brief-subagente-fatia.md](./references/brief-subagente-fatia.md) — molde de prompt isolado para cada subagente de fatia, incluindo regras de escrita, alocação `AC-N`, travas do validador e formato de retorno de interfaces.
- [checklist-auditoria-cruzada.md](./references/checklist-auditoria-cruzada.md) — checklist dos 7 vetores de consistência cruzada e conservação de escopo (RTM Anti-Limbo) entre fatias produzidas em paralelo.
- [validar_cobertura_sprint.py](./scripts/validar_cobertura_sprint.py) — validador determinístico Python da Lei da Conservação de Escopo (RTM `AC-1..AC-K`, conservação de `RF/RN/RNF`, fechamento de diferimentos no roadmap, zero órfãos em *Não entra* e anticolisão de migrations).

---

## Fluxo do Coordenador (5 Etapas)

### Etapa 1 — Levantamento e Estado Real (Pré-voo)
Antes de desenhar as fatias ou lançar subagentes, inspecione:
1. O padrão oficial e template: `docs/sprints/README.md` e `docs/sprints/_template-fatia.md`.
2. O escopo da sprint em `docs/mvp/01-escopo-e-roadmap-mvp.md` e **todos os critérios numerados (`AC-1..AC-K`) e a linha `Rastreabilidade:`** de cada história-mãe (`US-*`) alocada à Sprint em `docs/mvp/02-*.md` ou `docs/mvp/03-*.md`.
3. O estado real do repositório (`services/api/migrations/`, `docs/api/openapi.yaml`, `apps/manager/`, e `docs/sprints/sprint-NN/README.md` se já existir) para saber o último número de migration (`0000N`) e o que já está concluído na `master`.
4. Os contratos e tabelas canônicas aplicáveis em `docs/arquitetura/modelo-de-dados-mvp.md` e `docs/arquitetura/contratos-api-mvp.md`.

### Etapa 2 — Matriz de Fronteiras e Conservação 100% de Critérios (RTM)
Antes de disparar subagentes, monte duas matrizes fechadas cobrindo **100% do escopo** da Sprint (Regra dos 100% / *Story Splitting* sem perda):
1. **Matriz de Propriedade Exclusiva por Fatia (`01..NN`):**
   - Nome exato do arquivo (`NN-US-XX-YY[letra]-slug.md`), história-mãe, branch sugerida e ordem (`MM/TT`);
   - Qual fatia é dona de cada migration (`0000N_*.sql`) — nunca deixar *"se necessário"*;
   - Qual fatia é dona de cada rota `/api/v1/*`, `/public/v1/*` e `/internal/v1/*`;
   - Nomes canônicos únicos de middlewares, guards, helpers e providers compartilhados;
   - Recorte explícito **Entra nesta fatia** vs. **Não entra nesta fatia** (todo item em *Não entra* deve declarar destino explícito: fatia irmã, Sprint futura, `US-XX-YYb`/`EP-NN`, `Pós-MVP` ou `apps/landing-page`).
2. **Matriz Prévia de Conservação de Critérios (`AC-1..AC-K`):**
   - Liste **cada critério numerado** de todas as `US-*` da Sprint e atribua seu status previsto: `COBERTO` (100% nesta Sprint), `PARCIAL` (parte nesta Sprint + destino explícito) ou `DIFERIDO` (corte formal `US-XX-YYb` → Sprint destino).
   - **Proibição de limbo:** nenhuma frase ou sub-cláusula de um critério pode ser cortada em *"Não entra"* sem ganhar dono imediato (outra fatia da mesma Sprint ou diferimento formal `US-XX-YYb` com Sprint destino explícita).
3. **Alinhamento prévio:** se `docs/sprints/sprint-NN/README.md` ainda não existir, se o fatiamento alterar o sequenciamento planejado ou se houver qualquer **Diferimento Formal** (`US-XX-YYb` para outra Sprint), apresente as duas matrizes ao usuário e aguarde confirmação antes de disparar os subagentes.

### Etapa 3 — Execução Paralela com Contexto Isolado (1 Agente = 1 Fatia)
Dispare **1 subagente (`invoke_subagent`, `TypeName: "self"`, `Model: "flash"`) por fatia pendente** em paralelo, seguindo o molde em [brief-subagente-fatia.md](./references/brief-subagente-fatia.md):
- **Economia de tokens com segurança:** use `Model: "flash"` nos redatores paralelos porque o Coordenador (modelo forte) já fechou as matrizes de fronteiras e `AC-N` na Etapa 2 e todas as fatias passam pelos 2 validadores `--strict` + auditoria cruzada nas Etapas 4–5 (use `Model: "inherit"` apenas se alguma fatia pontual exigir arquitetura transversal muito complexa).
- **Regra absoluta de isolamento de escrita:** cada subagente cria **exclusivamente** o seu arquivo `docs/sprints/sprint-NN/NN-US-*.md` e está **proibido** de editar `README.md`, `docs/mvp/`, `docs/arquitetura/` ou arquivos de fatias irmãs.
- **Fontes de verdade e critérios no brief:** informe os arquivos exatos de `docs/` e a lista exata de `AC-N` atribuídos à fatia para que nenhum ID (`RF-*`, `RN-*`, `RNF-*`, `ADR-*`, `MOD-*`) seja inventado nem sub-requisito esquecido.
- **Retorno estruturado:** exija que cada subagente devolva a contagem `CA-01..CA-NN`, o **mapeamento `AC-N → CA-NN`**, os IDs usados e a lista de **Observações de interface para a consolidação**.
- Não faça polling em loop; aguarde as notificações de conclusão de todos os subagentes.

### Etapa 4 — Consolidação, Matriz RTM e Sincronia de Diferimentos
Quando **todos** os subagentes concluírem, leia os cabeçalhos, recortes *Entra vs. Não entra*, invariantes e observações de interface de todas as fatias e aplique rigorosamente os **7 vetores** de [checklist-auditoria-cruzada.md](./references/checklist-auditoria-cruzada.md), corrigindo diretamente nas fatias qualquer desalinhamento encontrado:
1. Fronteiras de rotas e itens *Não entra* (zero itens órfãos) entre fatias irmãs;
2. Nomenclatura canônica de middlewares, tabelas e colunas;
3. Contratos de payload entre produtor (API Go) e consumidor (Flutter);
4. Sequenciamento determinístico de migrations `goose`;
5. Fidelidade semântica de `RF-*`/`RN-*`/`RNF-*` e invariantes globais (`AGENTS.md` §4);
6. Deltas arquiteturais (reportar sem editar `docs/arquitetura/` silenciosamente);
7. **Conservação de Escopo (RTM Anti-Limbo):** grave em `docs/sprints/sprint-NN/README.md` a tabela padronizada `## Matriz de Cobertura de Critérios (RTM Anti-Limbo)` cobrindo 100% dos `AC-1..AC-K` e, se houver diferimentos formais aprovados (`US-XX-YYb` → `Sprint M`), registre a seção `## Diferimentos Formais` e sincronize a alocação da parte `b` na linha da `Sprint M` em `docs/mvp/01-escopo-e-roadmap-mvp.md` e na história-mãe em `docs/mvp/02..03-*.md`.

### Etapa 5 — Gates Determinísticos e Auditoria Semântica de Limbo (Contexto Limpo)
1. Atualize `docs/sprints/sprint-NN/README.md` (sequenciamento, links relativos, Matriz RTM e Diferimentos) e a tabela de §5 em `docs/sprints/README.md`.
2. Execute obrigatoriamente os **dois validadores determinísticos** em modo estrito a partir da raiz do repositório até obter saída `0` (`[OK]`) em ambos:

```bash
python3 .agents/skills/especificacao-odontobit/scripts/validar_especificacao.py --strict
python3 .agents/skills/fatiamento-sprint-odontobit/scripts/validar_cobertura_sprint.py --sprint <N> --strict
```

3. **Auditoria semântica anti-limbo (*Autor ≠ Revisor*):** após os dois scripts retornarem `[OK]`, dispare **1 subagente `research` *read-only*** (`Model: "flash"`, ou `"inherit"` em sprints fundacionais críticas) em contexto limpo recebendo apenas o backlog da Sprint (`docs/mvp/`) e `docs/sprints/sprint-NN/` com uma única missão: verificar frase por frase se algum critério composto marcado como `COBERTO` omitiu silenciosamente alguma sub-cláusula dentro da frase. Corrija qualquer achado real e reexecute os dois validadores `--strict`.
4. **Não altere `docs/arquitetura/` silenciosamente:** se o detalhamento das fatias revelar sub-endpoints ou ajustes menores a espelhar em `contratos-api-mvp.md` ou `modelo-de-dados-mvp.md`, liste-os explicitamente no resumo final para decisão do usuário antes de editar.
5. Entregue um resumo consolidado contendo: tabela das fatias criadas (links `file://` + quantidade de `CA-NN`), resumo da Matriz RTM (`COBERTO`/`PARCIAL`/`DIFERIDO`), lista objetiva dos ajustes de consolidação/auditoria aplicados e resultado `[OK]` dos dois validadores `--strict`.
