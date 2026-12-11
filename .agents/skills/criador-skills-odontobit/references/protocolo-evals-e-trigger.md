# Protocolo de Evals, Benchmarking e Otimização de Gatilho (Antigravity)

Este guia adapta o ciclo de avaliação empírica (*with_skill vs. baseline*, Grader, Blind Comparator, Analyzer e Trigger Matrix) para funcionar nativamente no Antigravity sem depender de CLIs externas.

---

## 1. Higiene de Workspace para Evals

**Nunca** salve execuções temporárias de eval dentro do repositório Git (`.agents/skills/` ou raiz do projeto). Use o diretório `scratch/` da conversa (ex.: `<scratch>/skill-evals/<nome-skill>/iteration-1/`):

```text
<scratch>/skill-evals/<nome-skill>/
├── evals.json                  # Prompts e asserções objetivas
├── skill-snapshot/             # Apenas ao evoluir skill existente (cópia antes das edições)
└── iteration-1/
    ├── eval-01-<slug>/
    │   ├── with_skill/         # Output + notas da execução com a nova skill
    │   ├── baseline/           # without_skill (nova) OU old_skill (evolução)
    │   └── grading.json        # Veredito do Grader para ambos
    └── resumo-hitl.md          # Comparativo para revisão humana
```

---

## 2. Montando Casos de Teste (`evals.json`)

Crie **2 a 3 prompts realistas** — com o nível de detalhe, nomes de arquivos e linguagem que o usuário realmente usa no OdontoBit (evite prompts abstratos de 4 palavras):

```json
{
  "skill_name": "nome-da-skill",
  "evals": [
    {
      "id": 1,
      "slug": "cenario-realista-1",
      "prompt": "Prompt realista como o usuário digitaria no projeto",
      "assertions": [
        "Critério objetivo verificável 1 (hard to fake)",
        "Critério objetivo verificável 2"
      ]
    }
  ]
}
```

**Como escolher o tipo de subagente:**
- **Skill *read-only*** (auditoria, validação, parecer): use `invoke_subagent` com `TypeName: "research"`.
- **Skill que cria/edita arquivos ou roda build/testes:** use `invoke_subagent` com `TypeName: "self"` e `Workspace: "share"` (ou `"branch"`), garantindo isolamento total da working tree principal.
- **Disparo simultâneo e modelo:** lance todas as execuções `with_skill` e `baseline` **no mesmo turno** em paralelo (sem polling em loop; aguarde as notificações). Use `Model: "flash"` para manter evals e Graders econômicos (ou `"inherit"` apenas quando o objetivo for medir comportamento específico do modelo principal).

> **Dica de produtividade:** enquanto os subagentes executam, refine as asserções objetivas e explique ao usuário o que cada uma mede.

---

## 3. Os 3 Papéis de Avaliação Independente

Para evitar viés de confirmação (*Autor ≠ Avaliador*), separe a avaliação em até três papéis (via subagente `research` independente ou revisão estruturada):

### 3.1 Grader (Verificação Objetiva + Crítica aos Testes)
O Grader lê os outputs reais (e o resumo da execução) e julga cada asserção como **PASS** ou **FAIL** (sem crédito parcial):
- **PASS:** evidência concreta e substancial (não basta existir o arquivo ou citar a palavra-chave; o conteúdo precisa estar correto).
- **FAIL:** sem evidência, evidência contraditória, superficial ou inverificável. Em caso de dúvida, o ônus da prova é da asserção (`FAIL`).
- **Verificação de *claims* implícitos:** além das asserções previstas, o Grader extrai afirmações factuais feitas pelo executor (ex.: *"todas as 7 fatias cobrem a matriz ADR-0007"*) e confere se são verdadeiras.
- **Crítica às próprias asserções:** sinalize asserções fracas que passariam mesmo com resposta ruim, ou falhas graves observadas que nenhuma asserção cobriu.

Formato mínimo de `grading.json`:
```json
{
  "expectations": [
    {"text": "Descrição da asserção", "passed": true, "evidence": "Citação/prova concreta"}
  ],
  "claims_checked": [
    {"claim": "Afirmação feita na saída", "verified": true, "evidence": "..."}
  ],
  "eval_feedback": ["Sugestões concretas para fortalecer as asserções"]
}
```

### 3.2 Blind Comparator (Comparação A/B Cega — Opcional)
Use quando quiser responder rigorosamente *"a nova versão da skill ficou mesmo melhor?"* (especialmente ao evoluir uma skill existente):
1. Entregue a um subagente independente apenas o `prompt`, a **Saída A** e a **Saída B** — **sem revelar** qual veio de `with_skill` vs `baseline` (randomizando a ordem A/B).
2. Peça pontuação 1–5 em duas dimensões:
   - **Conteúdo:** corretude factual, completude, precisão técnica/domínio.
   - **Estrutura:** organização, clareza acionável, aderência ao formato esperado.
3. Exija um vencedor (`A`, `B` ou `TIE` apenas em empate genuíno) com justificativa concreta.

### 3.3 Analyzer (Causa Raiz e Padrões)
Depois de revelar quem foi A e quem foi B (ou ao consolidar os resultados do Grader):
- **Asserções não-discriminativas:** sempre passam com e sem skill → não provam valor da skill (substituir ou remover).
- **Ganhos reais:** falham no baseline e passam com a skill → valor comprovado.
- **Regressões:** passam no baseline e falham com a skill → a skill está atrapalhando ou induzindo erro.
- **Desperdício de passos:** identifique instruções que fizeram o agente ler arquivos irrelevantes ou repetir comandos.

---

## 4. Como Iterar Sem Overfitting

Após apresentar o comparativo ao usuário e receber o feedback humano (HITL):
1. **Generalize a correção:** pergunte *"qual princípio faltou na skill?"* em vez de colar uma exceção válida só para o exemplo de teste.
2. **Enxugue antes de engordar:** se uma regra não puxa peso ou atrasa a execução, remova-a.
3. **Transforme trabalho repetido em script:** se em 2 ou mais casos de teste o agente escreveu comandos parecidos em shell/Python para extrair dados, transforme isso em um script determinístico em `scripts/`.
4. **Reexecute e compare:** rode nova iteração contra o mesmo baseline e pare quando o feedback humano for limpo ou os ganhos estabilizarem.

---

## 5. Trigger Matrix no Antigravity (Otimização de `description`)

Como o Antigravity roteia skills pelo catálogo `name + description` de `.agents/skills/`, teste o disparo real **incluindo competição com skills irmãs**:

1. **Monte 12 a 20 queries realistas** (divididas em treino ~60% e validação *holdout* ~40%):
   - **50% *should-trigger*:** formulações variadas (formais, casuais, sem mencionar o nome da skill, casos de borda que realmente precisam dela).
   - **50% *should-not-trigger* (*near-misses*):** prompts que compartilham vocabulário com a skill, mas pertencem a **outra skill** em `.agents/skills/` ou a nenhuma skill. Evite negativos óbvios demais (ex.: *"faça um fibonacci"*).
2. **Simule o roteamento em subagente isolado (`research`, `Model: "flash_lite"`):** forneça **somente** a lista `name + description` de todas as skills de `.agents/skills/` (sem o corpo dos `SKILL.md`) e peça que classifique cada query informando qual skill ativaria (ou `NENHUMA`) e o motivo em 1 linha.
3. **Ajuste a `description` apenas pelos erros do conjunto de treino** — generalizando categorias de intenção (sem colar palavras literais das queries) — e valide o ganho no conjunto *holdout* para garantir que não houve overfitting nem regressão nas skills irmãs.
4. Reexecute `validar_skill.py --all --strict` para confirmar tamanho (`<= 1024` chars) e baixa sobreposição lexical.
