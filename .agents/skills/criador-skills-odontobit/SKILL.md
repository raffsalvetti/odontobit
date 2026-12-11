---
name: criador-skills-odontobit
description: >-
  Cria, evolui, testa com evals e audita skills do projeto OdontoBit em
  .agents/skills/ para o Antigravity, garantindo Progressive Disclosure,
  scripts determinísticos, aderência às invariantes de AGENTS.md e fronteiras
  sem colisão de gatilho. Use sempre que o usuário pedir para criar uma nova
  skill, transformar um fluxo da conversa em skill, melhorar ou endurecer uma
  skill existente, rodar evals comparativos ou otimizar a description de disparo.
---

# Criador e Evolução de Skills — OdontoBit

Esta meta-skill conduz o ciclo completo de engenharia de skills do projeto em `.agents/skills/`: **projetar com fronteira clara → redigir enxuto → validar deterministicamente → testar contra baseline → generalizar sem overfitting**.

> **Por que seguir este ciclo?** Skills mal delimitadas desperdiçam contexto, colidem com skills irmãs ou funcionam apenas no exemplo que motivou sua criação. Validar estrutura com script e testar contra baseline (`without_skill` ou `old_skill`) garante ganho real e mensurável antes de commitar.

---

## Referências Auxiliares (Carregar Sob Demanda)

- [guia-design-skill-odontobit.md](./references/guia-design-skill-odontobit.md) — anatomia no Antigravity, *Progressive Disclosure*, redação da `description`, níveis de liberdade, extração para `scripts/` e alinhamento a `AGENTS.md`.
- [protocolo-evals-e-trigger.md](./references/protocolo-evals-e-trigger.md) — execução paralela `with_skill` vs baseline via subagentes, papéis de **Grader**, **Blind Comparator** e **Analyzer**, e matriz de teste de gatilho (*Trigger Matrix*).
- [checklist-auditoria-skill.md](./references/checklist-auditoria-skill.md) — gate objetivo de aprovação antes de finalizar ou commitar qualquer skill nova ou alterada.

---

## Modos de Entrada

Identifique primeiro em qual ponto o usuário está e pule direto para a etapa útil (sem burocracia desnecessária):

1. **Criar do zero:** iniciar na Etapa 1.
2. **Capturar fluxo da conversa atual** (*"transforme o que fizemos em skill"*): extrair ferramentas, sequência de passos, correções feitas pelo usuário e formato de saída antes de perguntar apenas o que faltou.
3. **Evoluir ou endurecer skill existente** (ex.: adicionar script determinístico ou novas checagens): fazer cópia *snapshot* da versão anterior em `scratch/` antes de editar para usar como baseline na Etapa 4.
4. **Auditar ou otimizar gatilhos:** rodar o validador na Etapa 3 e ir para a *Trigger Matrix* na Etapa 5.

---

## Fluxo de Trabalho (5 Etapas)

### Etapa 1 — Intenção, Fronteira e Anti-Colisão
Antes de criar qualquer pasta em `.agents/skills/`:
1. **Inspecione o catálogo existente:** liste `.agents/skills/*/SKILL.md` (nomes e `description`s) para verificar se o objetivo já pertence a uma skill existente (caso em que evoluir a skill atual é preferível a duplicar escopo).
2. **Feche o contrato mínimo com o usuário** (se algo ainda estiver aberto):
   - Qual problema concreto e recorrente a skill resolve no OdontoBit?
   - Quais frases/cenários devem acioná-la — e quais cenários parecidos **não** devem acioná-la?
   - A skill é estritamente ***read-only*** (auditoria/parecer) ou **altera arquivos/código**?
   - Qual o formato esperado da entrega e o nível de verificação desejado (rápido vs. com evals comparativos)?
3. **Respeite o alinhamento prévio:** se a skill introduzir um novo fluxo estrutural ou scripts novos, apresente a estrutura proposta de arquivos antes de criar.

### Etapa 2 — Projeto e Redação da Skill
Carregue [guia-design-skill-odontobit.md](./references/guia-design-skill-odontobit.md) e construa `.agents/skills/<nome-kebab-case>/`:
1. **Frontmatter enxuto e acionável:**
   - `name` idêntico ao nome do diretório (`a-z`, `0-9`, `-`, `<= 64` chars).
   - `description` em `pt-BR` (`<= 1024` chars, sem `< >`), focada na intenção do usuário, explicitando **o que faz** e **quando usar** (*"Use sempre que..."*) para evitar sub-disparo (*undertriggering*) sem invadir o território de skills irmãs.
2. ***Progressive Disclosure*:** mantenha `SKILL.md` idealmente `<= 300` linhas (nunca `> 500`); mova templates longos, rubricas e checklists detalhados para `references/` (1 nível de profundidade) e linke-os explicitamente de `SKILL.md` indicando **quando** ler cada um.
3. **Explique o porquê:** prefira instruções imperativas claras acompanhadas da motivação técnica em vez de muros de `SEMPRE`/`NUNCA` em caixa alta.
4. **Determinismo via `scripts/`:** tarefas repetitivas ou frágeis (parsing, contagem de migrations, checagem de colisão de arquivos/rotas, validação de formato) devem virar scripts Python 3.8+ (stdlib pura, sem adicionar dependências) acompanhados de `tests/test_*.py`.
5. **Invariantes do OdontoBit:** respeite `AGENTS.md` §3–§5 (especificação como fonte de verdade, zero hardcode de país fora de `MOD-LOC-BR`, `ADR-0007`, guarda legal, etc.).

### Etapa 3 — Validação Estrutural Determinística (Gate Obrigatório)
Execute o validador [validar_skill.py](./scripts/validar_skill.py) na raiz do repositório:

```bash
python3 .agents/skills/criador-skills-odontobit/scripts/validar_skill.py --all --strict
```

- Corrija todos os erros e avisos antes de prosseguir (links quebrados, divergência `name`/pasta, arquivos órfãos em `references/`, erro de sintaxe em `scripts/*.py`, sobreposição alta de `description` com skills irmãs).
- Se a skill incluir scripts próprios com testes, rode também:

```bash
python3 -B -m unittest discover -s .agents/skills/<nome>/tests -p "test_*.py" -v
```

### Etapa 4 — Evals com Baseline e Revisão HITL
*(Obrigatória para skills com saídas objetivamente verificáveis — auditorias, validações de sprint, automação de código/docs. Pode ser simplificada se o usuário pedir apenas um rascunho rápido.)*

Carregue [protocolo-evals-e-trigger.md](./references/protocolo-evals-e-trigger.md) e execute:
1. Defina **2 a 3 prompts realistas** (como o usuário realmente digitaria no projeto) e confirme com o usuário.
2. Salve artefatos temporários **fora do repositório** (no diretório `scratch/` da conversa) — nunca suje `.agents/skills/` com outputs de execução.
3. Dispare em paralelo via `invoke_subagent` o par **`with_skill` vs. baseline** (`without_skill` para skill nova, ou `old_skill` via snapshot para melhoria):
   - Use `TypeName: "research"` para skills *read-only*.
   - Use `TypeName: "self"` com `Workspace: "share"` ou `"branch"` para skills que editam arquivos/código.
   - Prefira `Model: "flash"` nos evals rotineiros (ou `"inherit"` quando o benchmark exigir medir especificamente o modelo frontier).
4. Avalie com **Grader** (asserções objetivas com evidência) e, quando houver dúvida entre versões, **Blind Comparator** (A/B cego).
5. Apresente ao usuário um resumo lado a lado (outputs + notas do grader + observações dos transcripts) para feedback humano (HITL) antes de reescrever a skill.

### Etapa 5 — Iteração Generalizadora, Trigger Matrix e Gate Final
1. **Melhore sem overfitting:** generalize cada correção para toda a classe de problemas; pode instruções que geraram passos improdutivos nos transcripts; extraia para `scripts/` qualquer lógica que os subagentes precisaram reinventar repetidamente.
2. **Teste de roteamento de gatilho (*Trigger Matrix*):** quando a skill competir com skills irmãs, teste 12–20 queries realistas (metade *should-trigger*, metade *near-miss should-not-trigger*) em subagente isolado (`TypeName: "research"`, `Model: "flash_lite"`) recebendo apenas o catálogo `name + description` de `.agents/skills/`.
3. Aplique o [checklist-auditoria-skill.md](./references/checklist-auditoria-skill.md), reexecute `validar_skill.py --all --strict` até `[OK]` e entregue o resumo final com links clicáveis `file://` e próximos passos.
