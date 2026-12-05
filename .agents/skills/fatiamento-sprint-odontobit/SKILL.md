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

## Referências Auxiliares (Carregar Sob Demanda)

- [brief-subagente-fatia.md](./references/brief-subagente-fatia.md) — molde de prompt isolado para cada subagente de fatia, incluindo regras de escrita, travas do validador e formato de retorno de interfaces.
- [checklist-auditoria-cruzada.md](./references/checklist-auditoria-cruzada.md) — checklist dos 6 vetores de inconsistência entre fatias produzidas em paralelo.

---

## Fluxo do Coordenador (5 Etapas)

### Etapa 1 — Levantamento e Estado Real (Pré-voo)
Antes de desenhar as fatias ou lançar subagentes, inspecione:
1. O padrão oficial e template: `docs/sprints/README.md` e `docs/sprints/_template-fatia.md`.
2. O escopo da sprint em `docs/mvp/01-escopo-e-roadmap-mvp.md` e as histórias-mãe (`US-*`) em `docs/mvp/02-*.md` ou `docs/mvp/03-*.md`.
3. O estado real do repositório (`services/api/migrations/`, `docs/api/openapi.yaml`, `apps/manager/`, e `docs/sprints/sprint-NN/README.md` se já existir) para saber o último número de migration (`0000N`) e o que já está concluído na `master`.
4. Os contratos e tabelas canônicas aplicáveis em `docs/arquitetura/modelo-de-dados-mvp.md` e `docs/arquitetura/contratos-api-mvp.md`.

### Etapa 2 — Matriz de Fronteiras Anti-Sobreposição
Antes de disparar subagentes, monte uma matriz fechada cobrindo cada fatia `01..NN` da Sprint:
- **Identificação:** nome exato do arquivo (`NN-US-XX-YY[letra]-slug.md`), história-mãe, branch sugerida e ordem (`MM/TT`).
- **Propriedade exclusiva de artefatos:**
  - Qual fatia é dona de cada migration (`0000N_*.sql`) — nunca deixar "se necessário";
  - Qual fatia é dona de cada rota `/api/v1/*`, `/public/v1/*` e `/internal/v1/*`;
  - Nomes canônicos únicos de middlewares, guards, helpers e providers compartilhados;
  - Recorte explícito **Entra nesta fatia** vs. **Não entra nesta fatia** (citando em qual fatia/sprint cada item fora de escopo entra).
- **Alinhamento prévio:** se `docs/sprints/sprint-NN/README.md` ainda não existir (ou se o fatiamento alterar o sequenciamento planejado), apresente a tabela proposta ao usuário e aguarde confirmação antes de disparar os subagentes.

### Etapa 3 — Execução Paralela com Contexto Isolado (1 Agente = 1 Fatia)
Dispare **1 subagente (`invoke_subagent`, `TypeName: "self"`) por fatia pendente** em paralelo, seguindo o molde em [brief-subagente-fatia.md](./references/brief-subagente-fatia.md):
- **Regra absoluta de isolamento de escrita:** cada subagente cria **exclusivamente** o seu arquivo `docs/sprints/sprint-NN/NN-US-*.md` e está **proibido** de editar `README.md`, `docs/arquitetura/` ou arquivos de fatias irmãs.
- **Fontes de verdade no brief:** indique os arquivos exatos de `docs/` que o subagente deve ler para nunca inventar IDs (`RF-*`, `RN-*`, `RNF-*`, `ADR-*`, `MOD-*`), nomes de tabelas ou rotas.
- **Retorno estruturado:** exija que cada subagente devolva a contagem `CA-01..CA-NN`, os IDs usados e uma lista de **Observações de interface para a consolidação** (dependências assumidas, campos de payload esperados e eventuais lacunas em `docs/arquitetura/`).
- Não faça polling em loop; aguarde as notificações de conclusão de todos os subagentes.

### Etapa 4 — Auditoria de Consistência Cruzada (Consolidação)
Quando **todos** os subagentes concluírem, leia os cabeçalhos, recortes *Entra vs. Não entra*, invariantes e observações de interface de todas as fatias e aplique rigorosamente o [checklist-auditoria-cruzada.md](./references/checklist-auditoria-cruzada.md), corrigindo diretamente nas fatias qualquer desalinhamento encontrado:
1. Fronteiras de rotas e itens *Não entra* entre fatias irmãs;
2. Nomenclatura canônica de middlewares, tabelas e colunas;
3. Contratos de payload entre produtor (API Go) e consumidor (Flutter);
4. Sequenciamento determinístico de migrations `goose`;
5. Fidelidade semântica de `RF-*`/`RN-*`/`RNF-*` e invariantes globais (`AGENTS.md` §4).

### Etapa 5 — Índices, Validação Estrita e Deltas Arquiteturais
1. Atualize `docs/sprints/sprint-NN/README.md` (links relativos para todas as fatias e status atualizado) e a tabela de §5 em `docs/sprints/README.md`.
2. Execute obrigatoriamente o validador oficial em modo estrito a partir da raiz do repositório:

```bash
python3 .agents/skills/especificacao-odontobit/scripts/validar_especificacao.py --strict
```

3. Corrija qualquer erro ou aviso até obter **saída `0` (`[OK]`)**.
4. **Não altere `docs/arquitetura/` silenciosamente:** se o detalhamento das fatias revelar sub-endpoints ou ajustes menores a espelhar em `contratos-api-mvp.md` ou `modelo-de-dados-mvp.md`, liste-os explicitamente no resumo final para decisão do usuário antes de editar.
5. Entregue um resumo consolidado contendo: tabela das fatias criadas (links `file://` + quantidade de `CA-NN`), lista objetiva dos ajustes de consolidação aplicados e resultado do validador `--strict`.
