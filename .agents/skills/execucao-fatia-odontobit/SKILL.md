---
name: execucao-fatia-odontobit
description: >-
  Orquestra a codificação e validação de uma fatia executável (Go ou Flutter)
  usando três subagentes isolados — Testador (Contract + commit Red),
  Implementador (commit Green com testes Red imutáveis) e QA Adversarial em
  contexto limpo — combinados à auditoria determinística via auditar_fatia.py e
  prova de mutação em invariantes críticas. Use sempre que o usuário pedir para
  implementar, codar, desenvolver ou executar uma fatia US-* em branch de código
  e preparar o PR para revisão HITL.
---

# Execução Isolada de Fatia (Testador → Implementador → QA Adversarial)

Esta skill define o protocolo do **agente coordenador** para implementar qualquer fatia executável (`docs/sprints/sprint-NN/NN-US-*.md`) com separação estrita de papéis e verificação determinística.

> **Por que separar em 3 agentes isolados?** Quando o mesmo agente escreve o código e os próprios testes no mesmo histórico, ocorre viés de autoconfirmação (testes fracos, mocks excessivos ou enfraquecimento silencioso de asserções). Separar Testador, Implementador e QA em sessões independentes, ancorados por um **commit *Red* imutável**, elimina esse ponto cego.

> **Fronteira desta skill:** atua exclusivamente na **codificação e validação de uma fatia já especificada**. Não cria nem detalha specs de sprint (use `fatiamento-sprint-odontobit`) e não faz auditoria pré-sprint *read-only* (use `prontidao-sprint-odontobit`).

---

## Referências Auxiliares (Carregar Sob Demanda)

- [brief-testador-red.md](./references/brief-testador-red.md) — molde de prompt do **Subagente Testador** (carregar no Estágio 1).
- [brief-implementador-green.md](./references/brief-implementador-green.md) — molde de prompt do **Subagente Implementador** (carregar no Estágio 3).
- [brief-qa-adversarial.md](./references/brief-qa-adversarial.md) — molde de prompt do **Subagente QA Adversarial**, incluindo protocolo de prova de mutação e formato do parecer final (carregar no Estágio 4).

---

## Política de Modelos e Economia de Tokens

Para evitar desperdício de tokens sem comprometer o isolamento de `ADR-0007`:
- **Hotfixes pequenos (`fix/` pós-PR com 1–3 arquivos, sem nova migration/contrato):** **não** dispare os 3 subagentes — execute TDD enxuto (*Red → Green*) diretamente na conversa principal (idealmente em modo **Orchestrator** ou **Gemini 4 Hydrogen**).
- **Classificação da fatia (feita no Pré-voo):**
  - **Crítica/Fundacional:** migrations/RLS, Auth/Gates, `CountryPack`, financeiro, sigilo clínico/LGPD ou concorrência crítica (`If-Match`, `EXCLUDE USING gist`, `tenant_sequences`).
  - **Rotineira:** CRUDs padrão, telas Flutter seguindo padrão já estabelecido ou ajustes lineares sobre contratos existentes.
- **Matriz de `Model` no `invoke_subagent`:**
  | Estágio / Subagente | Fatia Rotineira | Fatia Crítica/Fundacional | Motivo |
  | :--- | :---: | :---: | :--- |
  | **Testador (*Contract + Red*)** | `"flash"` | `"inherit"` (ou `"pro"`) | Contrato e testes fundacionais definem toda a barra de segurança. |
  | **Implementador (*Green*)** | `"flash"` | `"flash"` *(escalar para `"pro"` após 2 falhas no mesmo erro)* | Estágio com mais turnos de edição/compilação/lint; protegido por testes *Red* imutáveis e QA. |
  | **QA Adversarial** | `"flash"` | `"inherit"` (ou `"pro"`) | Gate determinístico (`auditar_fatia.py --strict`) e mutações objetivas em rotineiras; rigor máximo em críticas. |

---

## Fluxo de Orquestração (5 Estágios)

### Pré-voo (Coordenador)
Antes de disparar o primeiro subagente:
1. Leia o cabeçalho da fatia alvo (`docs/sprints/sprint-NN/NN-US-*.md`): confirme **Branch sugerida**, **Entra vs. Não entra**, documentos de referência e classifique a fatia como **Crítica/Fundacional** ou **Rotineira** (para aplicar a Matriz de `Model` acima).
2. Verifique `git status`: garanta working tree limpo (se houver alterações não relacionadas pendentes, avise o usuário antes de prosseguir).
3. Crie ou posicione-se na branch da fatia (ex.: `git checkout -b feat/us-01-06a-country-pack-nucleo`) e registre o SHA base (`BASE_SHA = git rev-parse HEAD`).
4. Decida se o **Checkpoint Humano pós-Red** estará ativo: ative por padrão em fatias fundacionais (migrations/RLS, Auth/Gates, `CountryPack`, financeiro ou segurança crítica), salvo se o usuário pedir execução direta até o QA.

---

### Estágio 1 — Subagente Testador (*Contract + Red*)
Carregue [brief-testador-red.md](./references/brief-testador-red.md) e lance **1 subagente isolado** via `invoke_subagent` (`TypeName: "self"`, `Role: "Testador Contract-Red"`, `Model: "inherit"` em fatias críticas ou `Model: "flash"` em fatias rotineiras):
- O Testador recebe **apenas** a fatia, os documentos oficiais referenciados e o estado atual do repositório.
- Ele cria contratos (migrations `goose`/`sqlc`, structs/rotas stub Huma v2, diff de `docs/api/openapi.yaml` ou contratos Dart) e **todos os testes `CA-01..CA-NN`** (unitários de domínio puro + integração Postgres/HTTP/Widget).
- Ele executa os testes para **provar que compilam contra o contrato e falham pelo motivo esperado (*Red*)** e gera o commit âncora:
  `test(<escopo>): red — contract and CA-01..CA-NN (<US-XX-YY>)`
- Registre o `RED_SHA` devolvido pelo Testador.

---

### Estágio 2 — Checkpoint Humano Pós-*Red* *(Recomendado em Fatias Fundacionais)*
Se o checkpoint estiver ativo:
- Apresente ao usuário um resumo de 1 tela com: (a) arquivos de contrato/migration criados, (b) lista `CA-01..CA-NN` → arquivo de teste e (c) motivo confirmado da falha *Red*.
- Aguarde um "pode seguir" (ou ajustes nos testes) antes de disparar o Implementador. Corrigir um contrato ou critério aqui custa uma fração do retrabalho pós-implementação.

---

### Estágio 3 — Subagente Implementador (*Green*)
Carregue [brief-implementador-green.md](./references/brief-implementador-green.md) e lance um **novo subagente isolado** via `invoke_subagent` (`TypeName: "self"`, `Role: "Implementador Green"`, `Model: "flash"` por padrão — escale para `Model: "pro"` apenas se travar 2× no mesmo erro complexo ou em reprovação complexa do QA):
- O Implementador trabalha sobre `RED_SHA` com a restrição estrita de **não editar nenhum arquivo de teste criado/modificado no commit *Red*** nem editar o arquivo da fatia.
- Se precisar testar helpers privados/internos que surgiram durante o design, ele pode **criar arquivos de teste novos** sem tocar nos testes congelados do *Red*.
- Se identificar um erro genuíno em um teste do *Red* (ex.: dado de teste matematicamente inválido ou contradição com `ADR-*`), ele **deve parar e reportar ao coordenador** em vez de editar silenciosamente — apenas o usuário autoriza exceção (`--allow-red-test-edit`).
- Ele implementa até todos os testes, linters e validações (`make verify` ou comandos da stack) passarem, salva a saída detalhada dos testes em `<scratch>/test-green.log` e gera o commit:
  `feat(<escopo>): green — <resumo> (<US-XX-YY>)`

---

### Estágio 4 — Subagente QA Adversarial (Contexto Limpo)
Carregue [brief-qa-adversarial.md](./references/brief-qa-adversarial.md) e lance um **terceiro subagente isolado** via `invoke_subagent` (`TypeName: "self"`, `Role: "QA Adversarial"`, `Model: "inherit"` em fatias críticas ou `Model: "flash"` em fatias rotineiras). **Não passe o raciocínio nem justificativas do Implementador** — passe apenas `BASE_SHA`, `RED_SHA`, caminho da fatia e caminho do log de testes.

O QA Adversarial executa obrigatoriamente:
1. **Auditoria determinística (bloqueante):**
   ```bash
   python3 .agents/skills/execucao-fatia-odontobit/scripts/auditar_fatia.py \
     --slice <caminho-da-fatia> \
     --red-commit <RED_SHA> \
     --base-commit <BASE_SHA> \
     --test-log <scratch>/test-green.log \
     --strict
   ```
2. **Revisão de força de asserções e escopo:** verifica se os testes realmente validam as invariantes (`AGENTS.md` §4 e `ADR-0007`) e se o diff respeita **Entra vs. Não entra**.
3. **Prova de mutação controlada (2 a 3 invariantes críticas):** injeta deliberadamente uma mutação por vez no código implementado (ex.: remove uma checagem de permissão, quebra filtro de tenant/RLS ou inverte validação crítica), confirma que a suíte de testes **falha** (mutante abatido), e reverte imediatamente (`git checkout -- <arquivo>`) garantindo working tree 100% limpo ao final.
4. **Verificação exploratória / funcional real:** executa verificações ponta a ponta adequadas à camada da fatia (ex.: `go test -race`, `goose up/down/up`, chamadas HTTP reais ou `flutter test`) tentando quebrar casos de borda.
5. Emite parecer objetivo **`APROVADO`** ou **`REPROVADO`** com evidências executadas.

**Circuit Breaker (máximo 2 rodadas):**
- Se o QA retornar **`REPROVADO`**, encaminhe apenas os achados objetivos e reproduzíveis para o Subagente Implementador corrigir (criando um commit `fix(...): ...`) e reexecute o QA Adversarial em **novo contexto limpo**.
- Se o QA reprovar pela **2ª vez** no mesmo problema, **interrompa o ciclo automaticamente** e escale para o usuário com o diagnóstico dos dois lados — isso quase sempre indica ambiguidade de especificação.

---

### Estágio 5 — Entrega Executiva para Validação Humana (HITL)
Somente após `auditar_fatia.py --strict` retornar `[OK]` e o QA Adversarial emitir **`APROVADO`**, apresente ao usuário:
1. **Âncora Git:** links/SHAs de `BASE_SHA` → `RED_SHA` → `HEAD` (*Green*).
2. **Evidência Determinística:** resultado de `auditar_fatia.py --strict` e `make verify` (ou bateria Go/Flutter completa).
3. **Parecer do QA Adversarial:** resumo dos testes exploratórios e tabela das mutações testadas (mutante injetado → teste que falhou → revertido).
4. **Tabela de Rastreabilidade:** `CA-01..CA-NN` → arquivo/função de teste (`Red` → `Green`).
5. **Guia de Revisão Go (HITL):** obrigatório sempre que houver código Go em `services/api/` (conforme `services/api/AGENTS.md` §6).
6. **Roteiro HITL pronto:** os passos curtos (3–5 min) da Seção `6` da fatia para aprovação final antes do merge.
