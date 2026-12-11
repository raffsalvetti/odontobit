---
name: prontidao-sprint-odontobit
description: >-
  Executa auditoria read-only de prontidão (Gate Go/No-Go) de uma Sprint do
  OdontoBit em docs/sprints/sprint-NN/ antes de iniciar o desenvolvimento.
  Valida cobertura real dos critérios de aceite do Backlog MVP (DoR), aderência
  das fatias ao código real na master (drift de migrations, pacotes e CI),
  blindagem de segurança/testabilidade (ADR-0007 e invariantes de AGENTS.md),
  preflight do ambiente local e gera o Plano de Ondas (sequencial vs. paralelo).
  Use sempre que o usuário pedir para validar uma Sprint antes de codar, auditar
  a prontidão de docs/sprints/sprint-NN/ ou verificar se uma Sprint está pronta
  para iniciar desenvolvimento.
---

# Auditoria de Prontidão de Sprint (Gate Go / No-Go) — OdontoBit

Esta skill transforma o agente em um **auditor *read-only* independente** que valida se uma Sprint fatiada em `docs/sprints/sprint-NN/` está realmente pronta para entrar em desenvolvimento sem retrabalho, lacunas de escopo ou *drift* em relação ao repositório real.

> **Regra de ouro (*Read-Only*):** durante a execução desta skill, **NÃO edite arquivos** de especificação, fatias ou código. Produza apenas o parecer estruturado com veredito objetivo (`APROVADA`, `APROVADA COM RESSALVAS` ou `BLOQUEADA`) e achados acionáveis. Correções só são aplicadas se o usuário aprovar após o parecer.

---

## Referência Auxiliar (Carregar Sob Demanda)

- [template-parecer-prontidao.md](./references/template-parecer-prontidao.md) — formato padronizado do parecer Go/No-Go, critérios de severidade (`P0` / `P1` / `P2`) e tabelas de rastreabilidade DoR, *drift* e Plano de Ondas.

---

## Fluxo de Auditoria (5 Pilares)

### Pilar 1 — Gate Estrutural e Anti-Limbo Automatizado (Pré-requisito Bloqueante)
Execute na raiz do repositório:

```bash
python3 .agents/skills/especificacao-odontobit/scripts/validar_especificacao.py --strict
python3 .agents/skills/fatiamento-sprint-odontobit/scripts/validar_cobertura_sprint.py --sprint <N> --strict
```

- Qualquer erro ou aviso sob `--strict` em qualquer um dos dois scripts é automaticamente um **Bloqueador `P0`**.
- Não repita manualmente o que os scripts já validam (links, regex Gherkin, IDs existentes, conservação estrutural de `AC-1..AC-K` e registro de diferimentos no roadmap); concentre o esforço analítico nos Pilares 2 a 5 (incluindo caça a limbos **semânticos intra-frase** em critérios compostos).

### Pilar 2 — Cobertura Real do Backlog da Sprint (DoR sem Limbo)
Leia `docs/mvp/01-escopo-e-roadmap-mvp.md` (tabela da Sprint `N`) e todas as Histórias-Mãe (`US-*`) alocadas à Sprint em `docs/mvp/02-*.md` ou `03-*.md`, confrontando com todas as fatias `docs/sprints/sprint-NN/*.md`:
- Verifique **critério de aceite por critério de aceite (`1..N`)** de cada `US-*` da Sprint.
- Caçe **lacunas de limbo**: itens marcados como *"Não entra"* em uma fatia que **não** apareceram em *"Entra"* de nenhuma outra fatia da mesma Sprint nem foram explicitamente diferidos para outra Sprint com justificativa aderente ao roadmap.
- Confirme se cada fatia tem recorte realizável em 1 PR (sem misturar responsabilidades desconexas nem depender de artefatos de Sprints futuras).

### Pilar 3 — Aderência Spec vs. Código Real na `master` (*Drift de Realidade*)
Inspecione o estado real do repositório (`git status`, `git log -n 5`, `services/api/`, `apps/manager/`, `docs/api/`, `Makefile`, `docker-compose.yml`, `.github/workflows/ci.yml`):
- **Migrations `goose`:** confira qual é a última migration em `services/api/migrations/` e verifique se a numeração (`0000N`) nas fatias pendentes segue a sequência real sem colisão nem lacuna.
- **Pacotes, símbolos e arquivos citados:** verifique se arquivos/helpers que uma fatia declara como *"já existentes"* de fato existem na `master` (ou pertencem a uma fatia anterior ainda pendente da mesma Sprint).
- **Dependências e CI:** confira se alterações em `go.mod`, `pubspec.yaml` ou `.github/workflows/ci.yml` exigidas pelas fatias estão justificadas e aderentes às ADRs (regra de restrição de dependências em `AGENTS.md` §5).
- **Fatias já concluídas:** valide se o status em `docs/sprints/sprint-NN/README.md` reflete fielmente o que já foi mergeado na `master`.

### Pilar 4 — Auditoria Adversarial de Segurança, Testabilidade e Invariantes
Assuma postura cética (*Autor ≠ Revisor*) sobre cada fatia pendente (se a Sprint tiver muitas fatias, delegue leitura paralela a subagentes `research` estritamente *read-only* com `Model: "flash"` — ou `"flash_lite"` para extração de checklist objetivo — mantendo o Coordenador no modelo principal para consolidar o veredito Go/No-Go):
- **Matriz HTTP `ADR-0007`:** toda fatia que cria ou altera rotas `/api/v1/*` cobre explicitamente os **6 cenários obrigatórios** (`401`, `403 MODULE_DISABLED`, `403 PERMISSION_DENIED`/gates, `403 TENANT_READ_ONLY` + `AllowInReadOnly` / `TENANT_SUSPENDED`, isolamento Tenant A vs. B, happy path + negativos como `412`/`403 PLAN_LIMIT_EXCEEDED`/`422`)?
- **Determinismo e executabilidade dos `CA-NN`:** algum cenário depende de serviço externo real (SMTP/Resend real, GCP real, CEP externo) sem declarar adaptador local/fake ou `testcontainers-go`? Algum cenário tem asserção vaga impossível de virar teste automatizado estrito?
- **Invariantes críticas (`AGENTS.md` §4):**
  - Zero hardcode de país no núcleo (`depguard`, `CountryPack`, `.arb`);
  - Guarda legal (sem `DELETE` físico em registros clínicos/financeiros/auditoria);
  - `AllowInReadOnly` preservado para leituras e exportação legal (`RF-PAC-009`);
  - `tenant_sequences` e `If-Match`/`version` (`412`) nas entidades críticas;
  - *Grandfathering* em downgrade e isenção de PDFs médico-legais na cota de storage;
  - `odontobit_provisioner` / `cmd/admin-cli` bloqueados para `patients`/prontuários/financeiro;
  - Rotas `/internal/v1/*` ocultas (`Hidden: true`) do `docs/api/openapi.yaml` cliente.

### Pilar 5 — Preflight do Ambiente Local e Plano de Ondas de Execução
1. **Preflight técnico (somente leitura/versão):** verifique rapidamente as ferramentas exigidas pelas fatias da Sprint (ex.: `go version`, `sqlc version`, `golangci-lint --version`, `docker info` para `testcontainers-go`, `flutter --version`, `dart --version`), classificando ausência de ferramenta obrigatória para a próxima fatia como ressalva/bloqueio operacional.
2. **Mapa de Ondas de Desenvolvimento:** construa o grafo real de dependências entre as fatias pendentes, separando:
   - **Fatias sequenciais (caminho crítico):** compartilham migrations, `sqlc`, middlewares core ou `docs/api/openapi.yaml`;
   - **Oportunidades de paralelismo seguro:** fatias que só tocam camadas/pacotes disjuntos após um ponto de sincronização (ex.: Go vs. Flutter após congelamento de `openapi.yaml`, ou módulos independentes em Sprints 3+).

---

## Entrega do Parecer

Carregue [template-parecer-prontidao.md](./references/template-parecer-prontidao.md) e apresente o parecer diretamente na resposta (ou em artifact markdown apenas se a Sprint tiver > 10 fatias e o relatório for extenso), usando links clicáveis `file://` para cada arquivo/linha apontada e encerrando com a decisão clara **Go / No-Go**.
