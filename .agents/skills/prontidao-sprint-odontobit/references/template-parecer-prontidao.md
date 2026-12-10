# Template de Parecer de Prontidão de Sprint (Go / No-Go)

Use esta estrutura objetiva ao concluir os 5 Pilares da auditoria `prontidao-sprint-odontobit`.

---

## Critérios de Classificação do Veredito

| Veredito | Critério Objetivo |
| :--- | :--- |
| **APROVADA (`GO`)** | **0 bloqueadores `P0`** e **0 ressalvas `P1`** que impeçam iniciar a Onda 1. Validador `--strict` em `[OK]`. |
| **APROVADA COM RESSALVAS (`GO CONDICIONAL`)** | **0 bloqueadores `P0`**, mas existem **ressalvas `P1`** localizadas (ex.: ajuste fino de uma fatia futura da mesma sprint ou ferramenta local opcional ausente que só será necessária na Onda 3). Pode iniciar a Onda 1 após ciência do usuário. |
| **BLOQUEADA (`NO-GO`)** | **1 ou mais bloqueadores `P0`**: falha em `validar_especificacao.py --strict`, requisito crítico de `US-*` no limbo, colisão de migration/rota, violação de invariante do `AGENTS.md` §4, ausência de cenário obrigatório da matriz `ADR-0007`, *drift* grave contra a `master`, ou ambiente quebrado para a Onda 1. |

### Definição de Severidade dos Achados
- **`P0` (Bloqueador):** causa retrabalho imediato, falha de segurança/invariante ou conflito técnico garantido se o código começar assim.
- **`P1` (Ressalva):** ambiguidade moderada, desalinhamento documental menor ou dependência de ferramenta local para ondas posteriores.
- **`P2` (Melhoria):** sugestão de clareza ou refinamento não bloqueante.

---

## Estrutura do Relatório

```markdown
## Parecer de Prontidão — Sprint <N>

**Veredito:** `<APROVADA (GO) | APROVADA COM RESSALVAS (GO CONDICIONAL) | BLOQUEADA (NO-GO)>`
**Escopo auditado:** `docs/sprints/sprint-<NN>/` (`X` fatias concluídas na `master`, `Y` pendentes)

### 1. Gate Estrutural (`validar_especificacao.py --strict`)
- Status: `[OK]` / `[FALHA]` (`N` fatias | `M` cenários Gherkin)

### 2. Achados (Ordenados por Severidade)
*(Se vazio, declarar explicitamente: "Nenhum bloqueador P0 ou ressalva P1 encontrado.")*
- **[P0/P1/P2] `<Título curto>`:** `<evidência objetiva com link file:// para arquivo/linha>` → **Ação recomendada:** `<correção exata>`.

### 3. Matriz de Cobertura DoR (`docs/mvp/` ↔ Fatias)
| História (`US-*`) | Critérios de Aceite (`docs/mvp/`) | Fatias Cobertas | Lacunas / Diferimentos Explícitos |
| :---: | :---: | :--- | :--- |
| `US-XX-YY` | `1..N` | `01`, `02` | Nenhum (ou citar diferimento documentado) |

### 4. Aderência Spec vs. `master` (*Drift*)
| Verificação | Estado na `master` | Estado nas Fatias | Status |
| :--- | :--- | :--- | :---: |
| Última migration `goose` | `00001_...` | Próxima: `00002_...` | OK / Drift |
| Status em `sprint-NN/README.md` | PRs mergeados | Status listado | OK / Drift |
| Pacotes / dependências / CI | Estado atual | Referenciado nas fatias | OK / Drift |

### 5. Preflight do Ambiente Local
| Ferramenta | Versão / Estado | Exigida a partir da Fatia | Status |
| :--- | :--- | :---: | :---: |
| `go` | `...` | `02` | OK / Ausente |
| `sqlc` | `...` | `03` | OK / Ausente |
| `golangci-lint` | `...` | `02` | OK / Ausente |
| `docker` (`testcontainers-go`) | `...` | `03` | OK / Ausente |
| `flutter` / `dart` | `...` | `06` | OK / Ausente |

### 6. Plano de Ondas de Execução (Sequencial vs. Paralelo)
| Onda | Fatias | Modo | Pré-requisito de Entrada |
| :-: | :--- | :---: | :--- |
| 1 | `02-US-01-06a` | Sequencial | `master` atual |
| 2 | `...` | Sequencial / Paralelo | Merge da Onda 1 |
```
