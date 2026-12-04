# `<US-XX-YYa>` — <Título Conciso da Fatia>

- **Fatia:** `<US-XX-YYa>` (História-mãe: `<US-XX-YY>` | Épico: `<EP-XX>` | Sprint `<N>` — Ordem `<MM/TT>`)
- **Branch sugerida:** `feat/<us-xx-yya-slug-curto>`
- **Commit base:** `feat(<escopo>): <descrição objetiva> (<US-XX-YY>)`
- **Módulos:** `<MOD-CORE>`, `<...>`
- **Rastreabilidade:** `<RF-*>`, `<RN-*>`, `<RNF-*>`, `<ADR-*>`
- **Documentos de referência:**
  - [Padrão Global de Execução por Fatias](README.md) *(ao copiar para `sprint-NN/`, ajuste para `../README.md`)*
  - [Índice da Documentação](../README.md) *(ao copiar para `sprint-NN/`, ajuste para `../../README.md`)*

### Recorte Exato do PR
- **Entra nesta fatia:**
  - <Entregável concreto 1>
  - <Entregável concreto 2>
- **Não entra nesta fatia:**
  - <Fora de escopo explícito 1 (indicar fatia futura)>
  - <Fora de escopo explícito 2>

---

## 1. Objetivo

<1 parágrafo curto explicando o valor técnico/funcional pronto no merge desta fatia.>

---

## 2. Regras de Negócio e Invariantes

- **<Nome do invariante> (`<RF/RN/RNF/ADR>`):** <regra verificável e sem duplicar a especificação>.
- **<Nome do invariante> (`<RF/RN/RNF/ADR>`):** <regra verificável>.

---

## 3. Casos de Borda Obrigatórios

1. **<Caso de borda 1>:** <comportamento esperado> → coberto por `CA-0X`.
2. **<Caso de borda 2>:** <comportamento esperado> → coberto por `CA-0Y`.

---

## 4. Critérios de Aceite (Gherkin)

> Siga as regras de [docs/sprints/README.md](README.md): **1 comportamento por cenário**, IDs sequenciais `CA-01..CA-NN`, tags de camada (`@unit`, `@integration-db`, `@http-contract`, `@widget`, mais `@security`/`@modular` quando aplicável) e matriz de 6 cenários HTTP (`ADR-0007`) sempre que houver endpoints `/api/v1/*`.

```gherkin
# language: pt
Funcionalidade: <Título da funcionalidade da fatia>
  Como <persona>
  Quero <capacidade>
  Para <valor gerado>

  Regra: <Subdomínio ou invariante principal>

    @unit
    Cenário: CA-01 — <Comportamento único e verificável>
      Dado <pré-condição concreta>
      Quando <ação única>
      Então <resultado observável exato>

    @unit
    Esquema do Cenário: CA-02 — <Tabela de variações / table-driven test>
      Dado <pré-condição>
      Quando <ação com "<entrada>">
      Então <resultado "<esperado>">

      Exemplos:
        | entrada | esperado |
        | valor-1 | ok       |
        | valor-2 | erro     |

  # Para fatias com rotas /api/v1/*, incluir obrigatoriamente:
  # Regra: Matriz mínima de segurança HTTP (ADR-0007)
  #   @http-contract @security — 401 sem token / SESSION_REVOKED
  #   @http-contract @modular  — 403 MODULE_DISABLED
  #   @http-contract @security — 403 PERMISSION_DENIED / sigilo / LEGAL_ACCEPTANCE_REQUIRED
  #   @http-contract @security — 403 TENANT_READ_ONLY (e liberação AllowInReadOnly) / TENANT_SUSPENDED
  #   @http-contract @security — Isolamento Tenant A vs. Tenant B (404/403 sem vazamento)
  #   @http-contract           — Happy path + 412 CONCURRENT_MODIFICATION / 403 PLAN_LIMIT_EXCEEDED
```

---

## 5. Definition of Done (DoD) e Evidência do Agente

### Verificação Automatizada
- [ ] Todos os cenários `CA-01..CA-NN` implementados 1-para-1 como testes automatizados (ciclo *Contract → Red → Green* sem `t.Skip` nem enfraquecimento de asserções).
- [ ] `services/api/`: `sqlc generate && sqlc vet`, `golangci-lint run`, `go test -race ./...` e `go run ./cmd/openapi-gen --check` passam com saída `0` *(quando aplicável)*.
- [ ] `apps/manager/`: `dart format --output=none --set-exit-if-changed .`, `flutter analyze` e `flutter test` passam com saída `0` *(quando aplicável)*.
- [ ] `python3 .agents/skills/especificacao-odontobit/scripts/validar_especificacao.py --strict` passa com saída `0`.

### Evidência Obrigatória no Resumo do PR
- [ ] Resumo do diff de contrato (`migrations/` e/ou `docs/api/openapi.yaml`).
- [ ] Tabela `CA-NN` → nome do teste automatizado (confirmando *Red* antes da lógica e *Green* ao final).
- [ ] Log resumido dos comandos do DoD com saída `0`.
- [ ] **Guia de Revisão Go (HITL)** conforme Seção 6 de `services/api/AGENTS.md` *(quando a fatia criar ou alterar código Go)*.

---

## 6. Checklist de Validação Humana (HITL — 3 a 5 min)

- [ ] Conferir que nenhum arquivo fora do recorte **Entra nesta fatia** foi criado ou alterado.
- [ ] Revisar o diff de contrato (`docs/api/openapi.yaml` / `migrations/`).
- [ ] Executar 1–2 verificações manuais objetivas (ex.: `curl`, Mailpit ou fluxo na UI Flutter) e confirmar comportamento esperado.
- [ ] Conferir na tabela do PR que todos os `CA-NN` possuem teste correspondente sem asserções frouxas.
