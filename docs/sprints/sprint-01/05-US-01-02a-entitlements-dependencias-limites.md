# `US-01-02a` — Engine de Entitlements, Grafo de Dependências, Limites Comerciais e Guard `RequireModule`

- **Fatia:** `US-01-02a` (História-mãe: `US-01-02` | Épico: `EP-01` | Sprint 1 — Ordem `05/09`)
- **Branch sugerida:** `feat/us-01-02a-entitlements-limites`
- **Commit base:** `feat(entitlements): add module dependency graph, plan limits, grandfathering and RequireModule guard (US-01-02)`
- **Módulos:** `MOD-CORE`
- **Rastreabilidade:** `RF-MOD-001`, `RF-MOD-002`, `RF-MOD-003`, `RF-MOD-004`, `RF-MOD-005`, `RN-MOD-001`, `RN-MOD-002`, `RN-MOD-003`, `RN-MOD-004`, `RN-MOD-005`, `RN-MOD-006`, `RN-LOC-004`, `RF-PAC-009`, `RNF-ARQ-001`, `RNF-SEG-001`, `RNF-LEG-001`, `ADR-0002`, `ADR-0003`, `ADR-0004`, `ADR-0007`, `ADR-0008`, `ADR-0009`
- **Pré-requisitos assumidos:** `03-US-01-01a` (schema PostgreSQL com `tenants`, `tenant_entitlements`, `role_permissions`, `audit_logs`, `platform_admin_audit_logs`, `internal_idempotency_keys`, RLS e estrutura base de `cmd/admin-cli`) e `04-US-02-04a` (middlewares de autenticação, sessões, gates de status do tenant e contexto RBAC).
- **Documentos de referência:**
  - [Padrão Global de Execução por Fatias](../README.md)
  - [01 — Visão Geral e Arquitetura Modular](../../especificacao-funcional/01-visao-geral-e-arquitetura-modular.md)
  - [02 — Backlog do MVP (Parte 1)](../../mvp/02-backlog-mvp-nucleo-e-clinica.md)
  - [Modelagem de Dados do MVP](../../arquitetura/modelo-de-dados-mvp.md)
  - [Contratos de API REST (MVP)](../../arquitetura/contratos-api-mvp.md)
  - [ADR-0002 — Multi-Tenancy PostgreSQL + RLS](../../adr/0002-multi-tenancy-postgresql-rls.md)
  - [ADR-0003 — Identity Platform, RBAC e Sessões](../../adr/0003-autenticacao-identity-platform-rbac-e-sessoes.md)
  - [ADR-0007 — Estratégia de Testes Automatizados e ATDD](../../adr/0007-estrategia-testes-tdd-e-isolamento.md)
  - [ADR-0009 — Operação SaaS (`admin-cli`), `Mailer`, Rate Limiting e Perfis de Infra](../../adr/0009-operacao-saas-mailer-rate-limiting-e-infra-piloto.md)
  - [AGENTS.md — Backend Go](../../../services/api/AGENTS.md)

### Recorte Exato do PR
- **Entra nesta fatia:**
  - **Engine pura de Entitlements e Grafo de Dependências** (ex.: `internal/modules/core/entitlements/`):
    - Catálogo canônico dos **16 módulos universais** (`MOD-CORE`, `MOD-PAC`, `MOD-AGE`, `MOD-CLIN`, `MOD-SERV`, `MOD-CONV`, `MOD-CRM`, `MOD-FIN`, `MOD-FISC`, `MOD-EST`, `MOD-PROT`, `MOD-PER`, `MOD-AUD`, `MOD-REL`, `MOD-MULTI`, `MOD-IA`) **mais composição dinâmica dos pacotes de localização `MOD-LOC-<ISO>` registrados no `localization.Registry`** (zero literais de país como `MOD-LOC-BR` hardcoded em `internal/modules/core/entitlements/` — `AGENTS.md` §4, `ADR-0008`), aplicando a matriz de dependências obrigatórias (`RF-MOD-002`), proteção imutável dos 3 módulos base (`MOD-CORE`, `MOD-PAC`, `MOD-AGE`) e inclusão comercial automática dos pacotes `MOD-LOC-<ISO>` em todos os planos (`RN-LOC-004`).
    - Resolução de ativação com dependência desligada (bloqueio com `409 MODULE_DEPENDENCY_CONFLICT` listando dependências faltantes ou ativação conjunta explícita via `auto_enable_dependencies: true`) e de desativação com dependente ativo (bloqueio com `409 MODULE_DEPENDENCY_CONFLICT` listando dependentes ou desativação em cascata explícita via `cascade_disable: true`), acoplando o validador do grafo `RF-MOD-002` também ao serviço de provisionamento (`POST /internal/v1/tenants/provision` entregue na `03-US-01-01a`).
    - Cálculo do estado efetivo do módulo (`effective_enabled = contracted_enabled AND operational_enabled`) e filtragem não-destrutiva de permissões RBAC no `AccessContext`: desativar módulo opcional preserva integralmente registros históricos e `role_permissions` no PostgreSQL, suspendendo as permissões vinculadas ao módulo e restaurando-as imediatamente na reativação (`RF-MOD-005`, `RN-MOD-002`).
  - **Extensão de `RequireModule` e integração com ciclo de vida da assinatura:**
    - Evolução do guard `RequireModule(code)` (base entregue na `04-US-02-04a`) com suporte a composição multi-módulo (`RequireModules` para extensões regionais `MOD-LOC-<ISO>`) e prova de degradação graciosa imediata retornando RFC 9457 `403 MODULE_DISABLED` com campo `"module"` sem impactar módulos base e sem cache local defasado entre instâncias (`RF-MOD-003`, `RF-MOD-004`, `ADR-0003`).
    - Consolidação da validação do ciclo de vida da assinatura (`PENDING_PAYMENT`, `ACTIVE`, `GRACE_PERIOD`, `READ_ONLY`, `SUSPENDED`) com *allowlist* explícita `AllowInReadOnly` na operação Huma v2 (`RN-MOD-004`).
  - **Engine de Limites Comerciais e *Grandfathering* (`RN-MOD-005`):**
    - Serviço centralizado (`LimitChecker`) validando `tenants.plan_limits_json` (`max_active_dentists`, `max_active_users`, `max_units`, `max_storage_bytes` e chaves opcionais `max_patients`, `max_files` e `allow_quota_expansion`; `null` = ilimitado — expandindo/unificando `provisioning.PlanLimits` em `services/api/internal/modules/core/provisioning/types.go` para contemplar as 7 chaves sem perda na serialização de `tenants.plan_limits_json`) com leitura `O(1)` de `tenants.storage_used_bytes` (aceitando `deltaBytes int64` para suportar substituições de ativos com delta líquido `<= 0` sem falso bloqueio de cota) e contagem de usuários em `ACTIVE` + `INVITED`.
    - Mapeamento RFC 9457 `403 PLAN_LIMIT_EXCEEDED` contendo `limit_key`, `current_usage` e `max_allowed`, evoluindo `platformhttp.ProblemDetail` em `services/api/internal/platform/http/server.go` (e em `docs/api/openapi.yaml`) com os campos opcionais (`omitempty`) `missing_dependencies`, `active_dependents`, `limit_key`, `current_usage` e `max_allowed` (além de `module` já adicionado na `04-US-02-04a`).
    - Preservação integral de recursos existentes em downgrade (*grandfathering*) e isenção explícita para emissão de PDFs médico-legais obrigatórios, que nunca são bloqueados por cota de storage (`RN-MOD-005`, `RNF-LEG-001`).
  - **Administração SaaS (`PUT /internal/v1/tenants/{tenantId}/entitlements` + `cmd/admin-cli`):**
    - Endpoint interno Huma v2 registrado com **`Hidden: true`** (nunca exposto em `docs/api/openapi.yaml` nem no cliente Dart gerado), autenticado via OIDC/IAM com `Idempotency-Key` (persistida atomicamente em `internal_idempotency_keys` na mesma transação, retornando `409 IDEMPOTENCY_KEY_CONFLICT` em reuso com payload divergente) e `reason` obrigatório, executando exclusivamente no pool isolado `odontobit_provisioner` (`ADR-0002`, `RN-MOD-006`) para alterar `plan_code`, `plan_limits_json`, `status` da assinatura e módulos em `tenant_entitlements`.
    - Trilha dupla *append-only* obrigatória em `platform_admin_audit_logs` (autor OIDC, timestamp, resumo e `reason`) e em `audit_logs` do tenant (`MODULE_TOGGLE`, `TENANT_STATUS_CHANGE`, `PLAN_LIMITS_UPDATED` — `RN-MOD-003`, `ADR-0009`).
    - Subcomandos operacionais em `services/api/cmd/admin-cli` para alterar plano/limites, status da assinatura e módulos via `PUT /internal/v1/tenants/{tenantId}/entitlements` (ex.: `admin-cli tenants entitlements`) com `--reason` obrigatório, coexistindo sem colisão e preservando a retrocompatibilidade do fallback `admin-cli tenants status` (`PATCH /internal/v1/tenants/{tenantId}/status`) entregue na Onda 0.
  - **Endpoint autenticado de leitura no Manager (`GET /api/v1/modules`):**
    - Implementação da rota canônica `GET /api/v1/modules` ([contratos-api-mvp.md](../../arquitetura/contratos-api-mvp.md) §4.1), registrada incondicionalmente em `platformhttp.NewServer` (tolerando dependências `nil` em `cmd/openapi-gen`), retornando a lista tipada de módulos do tenant (`code`, `is_base`, `contracted_enabled`, `operational_enabled`, `effective_enabled`, `dependencies`, `limits_json`, `valid_until`), somada ao resumo de assinatura (`plan_code`, `tenant_status`, `plan_limits` e contadores agregados `usage`), com atualização de `docs/api/openapi.yaml` via `cmd/openapi-gen`.
  - *Nota de teste:* rotas sintéticas `/api/v1/_test/*` usadas em `CA-15`, `CA-17`, `CA-18` e `CA-19` devem ser registradas exclusivamente em arquivos `*_test.go`, nunca montadas em `cmd/api` nem exportadas por `cmd/openapi-gen`.
- **Não entra nesta fatia:**
  - Ocultação operacional de módulos pelo Administrador da Clínica (`PATCH /api/v1/modules/{code}` e tela *Configurações → Módulos* — `US-01-04`, Sprint 2).
  - Guards de rota, menus adaptativos e Shell Flutter modular (`06-US-01-03a`).
  - Alternância regional `GET/PUT /api/v1/clinic/localization` (`07-US-01-06b`).
  - Perfil institucional da clínica e upload de logomarca (`08-US-02-01a`).
  - Automação de expiração de período *trial* por módulo (`RF-MOD-007` — release futura; apenas o campo `valid_until` existente no schema é preservado e exposto).

---

## 1. Objetivo

Entregar a engine backend de *entitlements*, grafo canônico de dependências entre módulos, limites comerciais com *grandfathering*, middleware `RequireModule(code)`, gestão administrativa SaaS auditada (`PUT /internal/v1/tenants/{tenantId}/entitlements` + `cmd/admin-cli`) e consulta autenticada `GET /api/v1/modules` no contrato OpenAPI 3.1, garantindo ativação/desativação segura de módulos em tempo real sem quebra de integridade nem perda de dados históricos.

---

## 2. Regras de Negócio e Invariantes

- **Grafo canônico de dependências obrigatórias (`RF-MOD-002`, `ADR-0008`):** as dependências fortes definidas em [01-visao-geral-e-arquitetura-modular.md](../../especificacao-funcional/01-visao-geral-e-arquitetura-modular.md) §4.2 são fonte única de verdade: `MOD-PAC → MOD-CORE`; `MOD-AGE → MOD-CORE, MOD-PAC`; `MOD-CLIN → MOD-PAC`; `MOD-SERV → MOD-CORE`; `MOD-CONV → MOD-SERV`; `MOD-CRM → MOD-PAC, MOD-AGE`; `MOD-FIN → MOD-CORE`; `MOD-FISC → MOD-FIN`; `MOD-EST → MOD-CORE`; `MOD-PROT → MOD-CLIN`; `MOD-PER → MOD-PAC`; `MOD-AUD → MOD-CORE`; `MOD-REL → MOD-CORE`; `MOD-MULTI → MOD-CORE`; `MOD-IA → MOD-CORE`; e regra genérica **`MOD-LOC-<ISO> → MOD-CORE`** aplicada dinamicamente para todos os pacotes registrados no `localization.Registry` (sem literal de país no núcleo). Integrações opcionais (ex.: `MOD-CLIN -.-> MOD-FIN`) nunca geram bloqueio de dependência.
- **Módulos base imutáveis e `MOD-LOC-<ISO>` inclusos (`RF-MOD-001`, `RN-MOD-001`, `RN-LOC-004`):** `MOD-CORE`, `MOD-PAC` e `MOD-AGE` nunca podem ser desativados (nem em cascata). Todos os pacotes de localização `MOD-LOC-<ISO>` instalados (iniciando por `MOD-LOC-BR`) são inclusos comercialmente em todos os planos sem bloqueio comercial.
- **Semântica explícita de conflito e cascata (`RF-MOD-002`):** ativar módulo com dependência obrigatória desligada falha com `409 MODULE_DEPENDENCY_CONFLICT` listando `missing_dependencies`, salvo quando `auto_enable_dependencies = true` (que ativa atomicamente toda a cadeia transitiva); desativar módulo exigido por outro ativo falha com `409 MODULE_DEPENDENCY_CONFLICT` listando `active_dependents`, salvo quando `cascade_disable = true` (que desativa atomicamente a subárvore opcional).
- **Estado efetivo, preservação histórica e suspensão não-destrutiva de RBAC (`RF-MOD-005`, `RN-MOD-002`):** um módulo está ativo somente quando `contracted_enabled AND operational_enabled`. Desativar um módulo opcional nunca apaga dados históricos nem linhas de `role_permissions`; apenas filtra/suspende em tempo de execução as permissões vinculadas ao módulo no `AccessContext`, restaurando-as automaticamente ao reativar.
- **Proteção em tempo real sem cache obsoleto (`RF-MOD-003`, `RF-MOD-004`, `ADR-0003`):** `RequireModule(code)` lê os entitlements carregados do PostgreSQL na requisição atual (`AccessContextStore`) e bloqueia rotas de módulos desativados com RFC 9457 `403 MODULE_DISABLED` (campo `"module"`), sem impactar o funcionamento dos módulos base (`RN-MOD-001`).
- **Ciclo de assinatura e `AllowInReadOnly` (`RN-MOD-004`, `RF-PAC-009`, `ADR-0003`):** status válidos são `PENDING_PAYMENT`, `ACTIVE`, `GRACE_PERIOD`, `READ_ONLY` e `SUSPENDED`. Em `READ_ONLY`, mutações operacionais retornam `403 TENANT_READ_ONLY`, mantendo liberadas todas as leituras `GET`/`HEAD` e as rotas mutáveis declaradas com `AllowInReadOnly: true` (sessão/senha, aceite legal e exportações médico-legais/fiscais). Em `PENDING_PAYMENT` e `SUSPENDED`, todo acesso operacional retorna `403 TENANT_SUSPENDED`.
- **Limites comerciais, *grandfathering* e exceção médico-legal (`RN-MOD-005`, `RNF-LEG-001`):** `LimitChecker` valida `max_active_dentists`, `max_active_users` (contabilizando `ACTIVE` e `INVITED`), `max_units`, `max_storage_bytes` e, quando configurados, `max_patients` e `max_files` (`null` = ilimitado), preservando a flag `allow_quota_expansion` em `plan_limits_json` e retornando `403 PLAN_LIMIT_EXCEEDED` com `limit_key`, `current_usage` e `max_allowed` em novas inclusões/reativações. Em downgrade ou remoção de pacote adicional, recursos existentes permanecem ativos (*grandfathering*). Emissão de PDFs médico-legais obrigatórios (receitas, atestados, evoluções/documentos clínicos) **nunca** é bloqueada por `max_storage_bytes` ou `max_files` (embora incremente `tenants.storage_used_bytes`).
- **Auditoria dupla, idempotência transacional e sigilo do suporte SaaS (`RN-MOD-003`, `RN-MOD-006`, `ADR-0002`, `ADR-0009`):** `PUT /internal/v1/tenants/{tenantId}/entitlements` executa exclusivamente sob `odontobit_provisioner` (sem permissão sobre `api_idempotency_keys`, `patients`, prontuários ou financeiro), exige token OIDC, `Idempotency-Key` e `reason` não vazio, controla deduplicação e `request_hash` na mesma transação via `internal_idempotency_keys` (`409 IDEMPOTENCY_KEY_CONFLICT` se payload divergente) e grava na mesma transação registro *append-only* em `platform_admin_audit_logs` e eventos `MODULE_TOGGLE` / `TENANT_STATUS_CHANGE` / `PLAN_LIMITS_UPDATED` em `audit_logs`.

---

## 3. Casos de Borda Obrigatórios

1. **Ativação com dependência obrigatória desligada (direta e transitiva):** tentar ativar `MOD-CONV` sem `MOD-SERV`, `MOD-FISC` sem `MOD-FIN` ou `MOD-PROT` sem `MOD-CLIN` retorna `409 MODULE_DEPENDENCY_CONFLICT` listando dependências faltantes (`CA-01`); com `auto_enable_dependencies = true` habilita a cadeia completa atomicamente (`CA-02`).
2. **Desativação de módulo com dependente ativo:** tentar desativar `MOD-FIN` com `MOD-FISC` ativo ou `MOD-SERV` com `MOD-CONV` ativo bloqueia com `409 MODULE_DEPENDENCY_CONFLICT` listando dependentes; com `cascade_disable = true` desativa ambos em conjunto (`CA-03`).
3. **Tentativa de desativar módulo base (`MOD-CORE`, `MOD-PAC`, `MOD-AGE`):** bloqueada com `409 MODULE_DEPENDENCY_CONFLICT` mesmo quando `cascade_disable = true` (`CA-04`).
4. **Pacote de localização `MOD-LOC-BR` incluso em todos os planos:** aceito sem restrição comercial em `INDIVIDUAL`, `ESSENCIAL`, `CLINICA` e `CORPORATIVO` (`CA-05`).
5. **Preservação de `role_permissions` e restauração imediata:** desativar `MOD-FIN` suspende permissões `financial:*` no `AccessContext` sem remover registros do PostgreSQL (`CA-06`); reativar `MOD-FIN` restaura as mesmas permissões sem recriar perfis (`CA-07`).
6. **Combinações `contracted_enabled` × `operational_enabled`:** reativar contrato SaaS (`contracted_enabled = true`) não sobrescreve `operational_enabled = false`, e `contracted_enabled = false` mantém o módulo inativo mesmo se `operational_enabled = true` (`CA-08`).
7. **Contagem de limites comerciais (`ACTIVE` + `INVITED`, `null` ilimitado e teto exato):** usuários `INVITED` consomem cota de `max_active_users`, enquanto `INACTIVE`/`SUSPENDED` não consomem; teto `null` permite criação sem bloqueio; atingir `current_usage == max_allowed` bloqueia a próxima inclusão com `PLAN_LIMIT_EXCEEDED` (`CA-09`).
8. **Downgrade com *grandfathering*:** reduzir `max_active_users` de `5` para `2` em tenant com `4` usuários ativos mantém os `4` operacionais, bloqueando apenas o `5º` cadastro ou reativação (`CA-10`).
9. **Storage acima de 100% × PDFs médico-legais:** novo upload de anexo comum falha com `PLAN_LIMIT_EXCEEDED`, mas emissão de PDF clínico obrigatório (receita/atestado) prossegue normalmente (`CA-11`).
10. **Mutações administrativas inválidas, provisionamento com grafo `RF-MOD-002`, atomicidade, idempotência e `cmd/admin-cli`:** `PUT /internal/v1/tenants/{tenantId}/entitlements` grava trilha dupla sem tocar em tabelas clínicas (`CA-12`), rejeita ausência de OIDC (`401`), Service Account não autorizada (`403`), tenant inexistente (`404`), ausência de `Idempotency-Key` / `reason` vazio / módulo desconhecido / `status` inválido / limite negativo (`422`) e conflito de dependência (`409`) sem mutação parcial nem retenção indevida da chave (`CA-13`), garante idempotência transacional via `internal_idempotency_keys` sem duplicar auditoria — rejeitando payload divergente com `409 IDEMPOTENCY_KEY_CONFLICT` (`CA-14`), bloqueia `POST /internal/v1/tenants/provision` com `addon_modules` violando o grafo `RF-MOD-002` sem criar tenant parcial (`CA-24`), e subcomandos do `cmd/admin-cli` validam `--reason` localmente sem vazar token (`CA-23`).
11. **Degradação imediata em `RequireModule` sem afetar módulos base:** desligar `MOD-FIN` bloqueia rota financeira com `403 MODULE_DISABLED` enquanto rotas de `MOD-CORE`/`MOD-PAC`/`MOD-AGE` seguem `200 OK` (`CA-15`).
12. **Matriz mínima de segurança HTTP (`ADR-0007`):** `401` sem token/`SESSION_REVOKED` (`CA-16`), `403 MODULE_DISABLED` (`CA-17`), `403 PASSWORD_EXPIRED`/`LEGAL_ACCEPTANCE_REQUIRED`/`PERMISSION_DENIED` (`CA-18`), `403 TENANT_READ_ONLY` + `AllowInReadOnly` / `403 TENANT_SUSPENDED` (`CA-19`), isolamento Tenant A vs. Tenant B (`CA-20`), *happy path* de `GET /api/v1/modules` (`CA-21`) e contrato RFC 9457 `403 PLAN_LIMIT_EXCEEDED` (`CA-22`).
13. **Ausência de hardcode de país e aderência ao OpenAPI 3.1 (verificações estáticas no DoD):** `golangci-lint run` (incluindo `depguard`), `sqlc vet` e `go run ./cmd/openapi-gen --check` → verificados no DoD (Seção 5).

---

## 4. Critérios de Aceite (Gherkin)

```gherkin
# language: pt
Funcionalidade: Engine de entitlements, grafo de dependências, limites comerciais e guard RequireModule
  Como plataforma SaaS modular do OdontoBit
  Quero governar a ativação de módulos, cotas comerciais e estados da assinatura por tenant com efeito imediato e auditoria
  Para comercializar planos distintos com integridade referencial, degradação graciosa e preservação de dados históricos

  Regra: Grafo de dependências entre módulos, módulos base imutáveis e inclusão automática de MOD-LOC-<ISO>

    @unit @modular
    Esquema do Cenário: CA-01 — Ativação de módulo com dependência obrigatória desligada retorna MODULE_DEPENDENCY_CONFLICT
      Dado um tenant com apenas os módulos base "MOD-CORE", "MOD-PAC" e "MOD-AGE" ativos
      Quando solicito ativar o módulo "<modulo_alvo>" com auto_enable_dependencies = false
      Então a operação deve falhar com erro "MODULE_DEPENDENCY_CONFLICT"
      E a lista "missing_dependencies" deve conter "<dependencia_faltante>"

      Exemplos:
        | modulo_alvo | dependencia_faltante |
        | MOD-CONV    | MOD-SERV             |
        | MOD-FISC    | MOD-FIN              |
        | MOD-PROT    | MOD-CLIN             |

    @unit @modular
    Esquema do Cenário: CA-02 — Ativação com auto_enable_dependencies habilita módulo alvo e cadeia obrigatória em conjunto
      Dado um tenant com apenas os módulos base "MOD-CORE", "MOD-PAC" e "MOD-AGE" ativos
      Quando solicito ativar o módulo "<modulo_alvo>" com auto_enable_dependencies = true
      Então a resolução do grafo deve ser aprovada sem erro
      E o conjunto resultante de módulos ativos deve incluir "<dependencia_ativada>" e "<modulo_alvo>"

      Exemplos:
        | modulo_alvo | dependencia_ativada |
        | MOD-CONV    | MOD-SERV            |
        | MOD-FISC    | MOD-FIN             |
        | MOD-PROT    | MOD-CLIN            |

    @unit @modular
    Esquema do Cenário: CA-03 — Desativação de módulo com dependente ativo bloqueia ou executa cascata explícita
      Dado um tenant com os módulos "<modulo_pai>" e "<modulo_dependente>" ativos
      Quando solicito desativar o módulo "<modulo_pai>" com cascade_disable = <cascata>
      Então o resultado deve ser "<status>"
      E quando bloqueado a lista "active_dependents" deve conter "<modulo_dependente>"
      E quando aprovado ambos "<modulo_pai>" e "<modulo_dependente>" devem constar na lista de desativação

      Exemplos:
        | modulo_pai | modulo_dependente | cascata | status    |
        | MOD-FIN    | MOD-FISC          | false   | bloqueado |
        | MOD-FIN    | MOD-FISC          | true    | aprovado  |
        | MOD-SERV   | MOD-CONV          | false   | bloqueado |
        | MOD-SERV   | MOD-CONV          | true    | aprovado  |
        | MOD-CLIN   | MOD-PROT          | false   | bloqueado |
        | MOD-CLIN   | MOD-PROT          | true    | aprovado  |

    @unit @modular
    Esquema do Cenário: CA-04 — Módulos base obrigatórios são imutáveis e nunca podem ser desativados
      Dado um tenant ativo com os módulos base "MOD-CORE", "MOD-PAC" e "MOD-AGE"
      Quando solicito desativar o módulo base "<modulo_base>" com cascade_disable = true
      Então a operação deve falhar com erro "MODULE_DEPENDENCY_CONFLICT"
      E o módulo "<modulo_base>" deve permanecer marcado como obrigatório e ativo

      Exemplos:
        | modulo_base |
        | MOD-CORE    |
        | MOD-PAC     |
        | MOD-AGE     |

    @unit @modular
    Esquema do Cenário: CA-05 — Pacote de localização MOD-LOC-BR é incluso automaticamente em todos os planos
      Dado a engine de entitlements configurada com o catálogo canônico de módulos
      Quando avalio a ativação de "MOD-LOC-BR" para um tenant no plano "<plano>"
      Então a operação deve ser aprovada sem bloqueio comercial
      E "MOD-LOC-BR" deve constar como elegível sob a dependência obrigatória "MOD-CORE"

      Exemplos:
        | plano       |
        | INDIVIDUAL  |
        | ESSENCIAL   |
        | CLINICA     |
        | CORPORATIVO |

  Regra: Preservação histórica e suspensão não-destrutiva de permissões RBAC ao desativar módulos

    @integration-db @modular
    Cenário: CA-06 — Desativar MOD-FIN preserva role_permissions no PostgreSQL e suspende permissões no AccessContext
      Dado um tenant no PostgreSQL real com "MOD-FIN" ativo e um perfil "FINANCEIRO" contendo permissões "financial:entries:view" e "core:clinic:view" em "role_permissions"
      Quando desativo comercialmente "MOD-FIN" em "tenant_entitlements" (contracted_enabled = false)
      Então todas as linhas de "role_permissions" do perfil "FINANCEIRO" devem permanecer intactas no PostgreSQL
      E o "AccessContext" carregado para o usuário deve conter "core:clinic:view" e omitir "financial:entries:view"

    @integration-db @modular
    Cenário: CA-07 — Reativar MOD-FIN restaura imediatamente permissões RBAC previamente preservadas
      Dado um tenant no PostgreSQL real com "MOD-FIN" previamente desativado (contracted_enabled = false) e "financial:entries:view" preservada em "role_permissions"
      Quando reativo "MOD-FIN" em "tenant_entitlements" (contracted_enabled = true e operational_enabled = true)
      Então o "AccessContext" carregado na consulta seguinte deve voltar a conter "financial:entries:view" sem reconfiguração de perfil

    @integration-db @modular
    Esquema do Cenário: CA-08 — Estado efetivo do módulo obedece à conjunção contracted_enabled AND operational_enabled
      Dado um tenant no PostgreSQL real com "MOD-FIN" configurado em "tenant_entitlements" com contracted_enabled = <contratado> e operational_enabled = <operacional>
      Quando o "AccessContextStore" carrega o mapa de módulos efetivos do tenant
      Então o estado efetivo de "MOD-FIN" deve ser <efetivo>

      Exemplos:
        | contratado | operacional | efetivo |
        | true       | true        | true    |
        | true       | false       | false   |
        | false      | true        | false   |
        | false      | false       | false   |

  Regra: Engine de limites comerciais (plan_limits_json), grandfathering e exceção médico-legal

    @unit
    Esquema do Cenário: CA-09 — LimitChecker valida cotas do plano, contagem ACTIVE+INVITED e limite ilimitado (null)
      Dado um tenant com limite "<chave_limite>" configurado como "<teto>" e uso atual <uso_atual> (contando apenas usuários ACTIVE e INVITED quando aplicável)
      Quando valido a criação de novo recurso com incremento <incremento>
      Então a validação deve retornar "<resultado>"
      E quando bloqueada o erro deve ser "PLAN_LIMIT_EXCEEDED" com limit_key "<chave_limite>", current_usage <uso_atual> e max_allowed <teto_numerico>

      Exemplos:
        | chave_limite        | teto       | uso_atual  | incremento | resultado | teto_numerico |
        | max_active_dentists | 3          | 3          | 1          | bloqueado | 3             |
        | max_active_users    | 5          | 5          | 1          | bloqueado | 5             |
        | max_units           | 1          | 1          | 1          | bloqueado | 1             |
        | max_storage_bytes   | 1073741824 | 1073741000 | 2048       | bloqueado | 1073741824    |
        | max_active_dentists | null       | 25         | 1          | permitido | 0             |
        | max_active_users    | 5          | 4          | 1          | permitido | 5             |

    @integration-db
    Cenário: CA-10 — Downgrade de plano preserva recursos existentes (grandfathering) e SQL real contabiliza ACTIVE+INVITED ignorando INACTIVE/SUSPENDED
      Dado um tenant no PostgreSQL real com 3 usuários "ACTIVE", 1 usuário "INVITED", 1 usuário "INACTIVE", 1 usuário "SUSPENDED" e limite inicial "max_active_users = 5"
      Quando o plano do tenant sofre downgrade reduzindo "max_active_users" para 2 em "tenants.plan_limits_json"
      Então todos os 4 usuários elegíveis ("ACTIVE" e "INVITED") devem permanecer inalterados no PostgreSQL sem inativação
      E a tentativa do "LimitChecker" via query SQL real de validar a criação de um 5º usuário deve falhar com "PLAN_LIMIT_EXCEEDED" (current_usage = 4, max_allowed = 2) ignorando os usuários "INACTIVE" e "SUSPENDED"

    @unit
    Esquema do Cenário: CA-11 — Cota de storage bloqueia anexos comuns mas nunca bloqueia PDFs médico-legais obrigatórios
      Dado um tenant com "max_storage_bytes = 10485760" e "storage_used_bytes = 10485760" (100% utilizado)
      Quando valido a gravação de um arquivo da categoria "<categoria>" com tamanho 524288 bytes
      Então o resultado da checagem de cota deve ser "<resultado>"

      Exemplos:
        | categoria                  | resultado |
        | PATIENT_ATTACHMENT         | bloqueado |
        | CLINIC_LOGO                | bloqueado |
        | CLINICAL_LEGAL_PDF         | permitido |
        | CLINICAL_PRESCRIPTION_PDF  | permitido |

  Regra: Administração SaaS (/internal/v1/tenants/{tenantId}/entitlements e cmd/admin-cli), idempotência e trilha dupla

    @http-contract @integration-db @security
    Cenário: CA-12 — PUT /internal/v1/tenants/{tenantId}/entitlements atualiza plano, limites, status e módulos com trilha dupla via odontobit_provisioner
      Dado um tenant ativo no PostgreSQL real e uma chamada autenticada com token OIDC válido de "ops@odontobit.com.br", "Idempotency-Key: ent-001" e "reason: Upgrade para Essencial com Financeiro"
      Quando envio PUT "/internal/v1/tenants/{tenantId}/entitlements" alterando plan_code para "ESSENCIAL", max_active_dentists para 3, status para "GRACE_PERIOD" e ativando "MOD-FIN"
      Então o status HTTP deve ser 200
      E "tenants" e "tenant_entitlements" devem refletir atomicamente os novos valores no PostgreSQL
      E "platform_admin_audit_logs" deve conter registro append-only com operator_email = "ops@odontobit.com.br" e reason informado
      E "audit_logs" do tenant deve conter registros append-only para "MODULE_TOGGLE", "TENANT_STATUS_CHANGE" e "PLAN_LIMITS_UPDATED" executados exclusivamente pelo pool "odontobit_provisioner"

    @http-contract @integration-db @security
    Esquema do Cenário: CA-13 — PUT /internal/v1/tenants/{tenantId}/entitlements rejeita chamadas inválidas sem mutação parcial
      Dado um tenant no PostgreSQL real com "MOD-FIN" ativo e "MOD-FISC" ativo
      Quando envio PUT "/internal/v1/tenants/{tenantId}/entitlements" no cenário de falha "<cenario>"
      Então o status HTTP deve ser <http_status> em "application/problem+json" com code "<codigo_erro>"
      E o estado de "tenants" e "tenant_entitlements" no PostgreSQL deve permanecer inalterado

      Exemplos:
        | cenario                           | http_status | codigo_erro                |
        | sem_token_oidc                    | 401         | AUTH_TOKEN_INVALID         |
        | service_account_nao_autorizada    | 403         | PERMISSION_DENIED          |
        | tenant_inexistente                | 404         | NOT_FOUND                  |
        | sem_idempotency_key               | 422         | VALIDATION_ERROR           |
        | reason_vazio                      | 422         | VALIDATION_ERROR           |
        | limite_negativo                   | 422         | VALIDATION_ERROR           |
        | status_assinatura_invalido        | 422         | VALIDATION_ERROR           |
        | modulo_desconhecido               | 422         | VALIDATION_ERROR           |
        | desativar_mod_fin_com_fisc_ativo  | 409         | MODULE_DEPENDENCY_CONFLICT |

    @http-contract @integration-db @security
    Cenário: CA-14 — Retentativa de PUT /internal/v1/tenants/{tenantId}/entitlements é idempotente via internal_idempotency_keys e rejeita payload divergente
      Dado que uma requisição PUT "/internal/v1/tenants/{tenantId}/entitlements" com "Idempotency-Key: ent-idem-001" já foi concluída com sucesso e persistida em "internal_idempotency_keys" pelo pool "odontobit_provisioner"
      Quando reenvio a mesma requisição com a mesma "Idempotency-Key: ent-idem-001" e em seguida envio outra requisição com "Idempotency-Key: ent-idem-001" alterando "plan_code" no payload
      Então a retentativa idêntica deve retornar status HTTP 200 com o mesmo resultado consolidado
      E não devem ser criados registros duplicados em "platform_admin_audit_logs" nem em "audit_logs"
      E a requisição com payload divergente deve retornar status HTTP 409 em "application/problem+json" com "code = IDEMPOTENCY_KEY_CONFLICT"

  Regra: Middleware RequireModule(code) e degradação graciosa imediata

    @http-contract @modular
    Cenário: CA-15 — RequireModule bloqueia rota de módulo desativado sem impactar módulos base
      Dado um tenant autenticado onde "MOD-FIN" acabou de ser desativado em "tenant_entitlements" e os módulos base "MOD-CORE", "MOD-PAC" e "MOD-AGE" permanecem ativos
      Quando o usuário envia uma requisição para a rota sintética protegida por "RequireModule(\"MOD-FIN\")" e em seguida envia GET para a rota de módulo base "/api/v1/modules"
      Então a rota financeira deve retornar status HTTP 403 em "application/problem+json" com "code = MODULE_DISABLED" e "module = MOD-FIN"
      E "GET /api/v1/modules" deve retornar status HTTP 200 sem erros de dependência financeira com "MOD-FIN" indicando effective_enabled = false

  Regra: Matriz mínima de segurança HTTP (ADR-0007)

    @http-contract @security
    Esquema do Cenário: CA-16 — Rotas /api/v1/* rejeitam requisições sem token ou com sessão revogada (401)
      Dado o servidor HTTP configurado com PostgreSQL real e middlewares de autenticação/sessão
      Quando envio GET "/api/v1/modules" com estado de credencial "<estado_credencial>"
      Então o status HTTP deve ser 401 em "application/problem+json"
      E o corpo deve conter "code = <codigo_erro>"

      Exemplos:
        | estado_credencial | codigo_erro        |
        | sem_token         | AUTH_TOKEN_INVALID |
        | sessao_revogada   | SESSION_REVOKED    |

    @http-contract @modular @security
    Esquema do Cenário: CA-17 — RequireModule e RequireModules retornam 403 MODULE_DISABLED quando algum módulo exigido está inativo
      Dado um usuário autenticado com sessão ativa em um tenant com estado de módulos "<estado_modulos>"
      Quando envio requisição autenticada para uma rota de contrato protegida por "<guard>"
      Então o status HTTP deve ser 403 em "application/problem+json"
      E o corpo deve conter "code = MODULE_DISABLED" e "module = <modulo_bloqueado>"

      Exemplos:
        | estado_modulos                      | guard                                  | modulo_bloqueado |
        | MOD-CORE=false (fixture de banco)   | GET /api/v1/modules (MOD-CORE)         | MOD-CORE         |
        | MOD-FIN=false                       | RequireModule("MOD-FIN")               | MOD-FIN          |
        | MOD-FIN=true, MOD-LOC-BR=false      | RequireModules("MOD-FIN","MOD-LOC-BR") | MOD-LOC-BR       |

    @http-contract @security
    Esquema do Cenário: CA-18 — Precedência de gates retorna 403 para PASSWORD_EXPIRED, LEGAL_ACCEPTANCE_REQUIRED e PERMISSION_DENIED
      Dado um usuário autenticado em tenant "ACTIVE" na condição "<condicao>"
      Quando envio requisição autenticada para "<rota>"
      Então o status HTTP deve ser 403 em "application/problem+json"
      E o corpo deve conter "code = <codigo_erro>"

      Exemplos:
        | condicao                  | rota                              | codigo_erro               |
        | senha_expirada            | GET /api/v1/modules               | PASSWORD_EXPIRED          |
        | termos_dpa_pendentes      | GET /api/v1/modules               | LEGAL_ACCEPTANCE_REQUIRED |
        | perfil_sem_permissao_rbac | POST /api/v1/_test/rbac-protected | PERMISSION_DENIED         |

    @http-contract @security
    Esquema do Cenário: CA-19 — Ciclo de assinatura aplica 403 TENANT_READ_ONLY, libera AllowInReadOnly e bloqueia PENDING_PAYMENT/SUSPENDED
      Dado um usuário autenticado com sessão ativa cujo tenant está no status "<status_tenant>"
      Quando envio "<metodo>" para a rota "<rota>" (AllowInReadOnly = <allow_readonly>)
      Então o status HTTP deve ser <http_status>
      E quando bloqueado o corpo RFC 9457 deve conter "code = <codigo_erro>"

      Exemplos:
        | status_tenant   | metodo | rota                            | allow_readonly | http_status | codigo_erro      |
        | ACTIVE          | GET    | /api/v1/modules                 | false          | 200         |                  |
        | GRACE_PERIOD    | GET    | /api/v1/modules                 | false          | 200         |                  |
        | GRACE_PERIOD    | POST   | /api/v1/_test/operational-write | false          | 200         |                  |
        | READ_ONLY       | GET    | /api/v1/modules                 | false          | 200         |                  |
        | READ_ONLY       | POST   | /api/v1/_test/readonly-export   | true           | 200         |                  |
        | READ_ONLY       | POST   | /api/v1/_test/operational-write | false          | 403         | TENANT_READ_ONLY |
        | SUSPENDED       | GET    | /api/v1/modules                 | false          | 403         | TENANT_SUSPENDED |
        | PENDING_PAYMENT | GET    | /api/v1/modules                 | false          | 403         | TENANT_SUSPENDED |

    @http-contract @security
    Cenário: CA-20 — Isolamento multi-tenant impede Tenant A de visualizar entitlements ou uso do Tenant B
      Dado dois tenants distintos no PostgreSQL real ("Tenant A" no plano "INDIVIDUAL" com "MOD-FIN" desligado e "Tenant B" no plano "CLINICA" com "MOD-FIN" ativo)
      Quando um usuário autenticado do "Tenant A" envia GET "/api/v1/modules" tentando injetar o identificador do "Tenant B" via query string ou header customizado
      Então o status HTTP deve ser 200
      E a resposta deve refletir exclusivamente o plano "INDIVIDUAL", o estado "MOD-FIN = false" e os contadores de uso do "Tenant A" sem qualquer dado do "Tenant B"

    @http-contract
    Cenário: CA-21 — Happy path de GET /api/v1/modules retorna entitlements, limites e uso aderentes ao OpenAPI 3.1
      Dado um usuário autenticado de tenant "ACTIVE" no plano "ESSENCIAL" com "MOD-FIN" e "MOD-LOC-BR" ativos
      Quando envio GET "/api/v1/modules" com ID Token válido e "X-Session-Id" ativo
      Então o status HTTP deve ser 200 aderente ao contrato em "docs/api/openapi.yaml"
      E o corpo deve conter "plan_code = ESSENCIAL", "tenant_status = ACTIVE", "plan_limits", "usage" (active_dentists, active_users, active_units, storage_used_bytes) e a lista de módulos com "code", "is_base", "contracted_enabled", "operational_enabled", "effective_enabled" e "dependencies"
      E "go run ./cmd/openapi-gen --check" deve concluir com saída 0 confirmando que "docs/api/openapi.yaml" não expõe "/internal/v1/tenants/{tenantId}/entitlements" nem rotas "/api/v1/_test/*"

    @http-contract
    Cenário: CA-22 — Mapeador HTTP converte violação de cota em RFC 9457 403 PLAN_LIMIT_EXCEEDED
      Dado um erro de domínio de cota excedida do "LimitChecker" com limit_key = "max_active_dentists", current_usage = 3 e max_allowed = 3
      Quando o mapeador HTTP do Huma v2 converte o erro em resposta
      Então o status HTTP deve ser 403 com Content-Type "application/problem+json"
      E o corpo deve conter "code = PLAN_LIMIT_EXCEEDED", "limit_key = max_active_dentists", "current_usage = 3" e "max_allowed = 3"

    @http-contract @security
    Cenário: CA-23 — Subcomandos de entitlements em cmd/admin-cli exigem --reason localmente e não vazam token
      Dado a CLI "cmd/admin-cli" configurada com "LOCAL_INTERNAL_TOKEN=segredo-ent-123" apontando para um servidor de teste
      Quando executo o subcomando "tenants entitlements" de atualização de entitlements sem "--reason" e em seguida com "--reason" válido e "--idempotency-key"
      Então a execução sem "--reason" deve falhar localmente com código de saída diferente de 0 sem chamar a API
      E a execução com "--reason" válido deve concluir com código de saída 0 sem imprimir "segredo-ent-123" em "stdout" ou "stderr"

    @http-contract @integration-db @modular
    Cenário: CA-24 — POST /internal/v1/tenants/provision valida grafo RF-MOD-002 e rejeita addon_modules inválidos com 409 sem criação parcial
      Dado o servidor API conectado ao PostgreSQL real com o validador de grafo RF-MOD-002 acoplado ao serviço de provisionamento
      Quando envio POST autenticado para "/internal/v1/tenants/provision" com "Idempotency-Key: onb-dep-err-01", "addon_modules = [MOD-FISC]" (sem "MOD-FIN") e "reason = teste grafo"
      Então o status HTTP deve ser 409 em "application/problem+json" com "code = MODULE_DEPENDENCY_CONFLICT" e "missing_dependencies" contendo "MOD-FIN"
      E nenhum registro parcial deve ser criado em "tenants", "units" ou "tenant_entitlements"
```

---

## 5. Definition of Done (DoD) e Evidência do Agente

### Verificação Automatizada
- [ ] Todos os cenários `CA-01..CA-24` implementados 1-para-1 como testes automatizados (ciclo *Contract → Red → Green* sem `t.Skip` nem enfraquecimento de asserções), incluindo testes de integração contra PostgreSQL real via `testcontainers-go` (RLS, `odontobit_provisioner` vs. `odontobit_app` e tabelas *append-only* `platform_admin_audit_logs`/`audit_logs`).
- [ ] Engine de entitlements, grafo de dependências (`RF-MOD-002`, acoplado também a `POST /internal/v1/tenants/provision`), proteção de módulos base, inclusão de `MOD-LOC-<ISO>`, `LimitChecker` com *grandfathering* e isenção de PDFs médico-legais, middleware `RequireModule`/`RequireModules`, `PUT /internal/v1/tenants/{tenantId}/entitlements` (`Hidden: true`), subcomandos do `cmd/admin-cli` e `GET /api/v1/modules` implementados.
- [ ] `docs/api/openapi.yaml` atualizado com `GET /api/v1/modules` e campos opcionais RFC 9457 em `ProblemDetail` (`MODULE_DISABLED`, `MODULE_DEPENDENCY_CONFLICT`, `PLAN_LIMIT_EXCEEDED`, `TENANT_READ_ONLY`, `TENANT_SUSPENDED`), **confirmando que `PUT /internal/v1/tenants/{tenantId}/entitlements` usa `Hidden: true` e não aparece no YAML cliente**.
- [ ] `services/api/`: `sqlc generate && sqlc vet`, `golangci-lint run` (incluindo `depguard`), `go test -race ./...` e `go run ./cmd/openapi-gen --check` passam com saída `0`.
- [ ] Zero credenciais/segredos logados e zero permissões concedidas a `odontobit_provisioner` sobre `patients`, prontuários ou tabelas financeiras (`RN-MOD-006`).
- [ ] `python3 .agents/skills/especificacao-odontobit/scripts/validar_especificacao.py --strict` passa com saída `0`.

### Evidência Obrigatória no Resumo do PR
- [ ] Resumo do diff de contrato (`docs/api/openapi.yaml` confirmando ausência de `/internal/v1/*` e eventuais queries `sqlc`).
- [ ] Tabela `CA-01..CA-24` → arquivo e nome exato do subteste (`Red` confirmado antes da implementação → `Green` ao final).
- [ ] Log resumido com saída `0` de `sqlc generate && sqlc vet`, `golangci-lint run`, `go test -race ./...` e `go run ./cmd/openapi-gen --check`.
- [ ] **Guia de Revisão Go (HITL)** conforme Seção 6 de [services/api/AGENTS.md](../../../services/api/AGENTS.md) (ordem de leitura, mapa de fluxo/pontos críticos de auditoria, paralelos Go ↔ Java/C# e separação de código gerado vs. escrito à mão).

---

## 6. Checklist de Validação Humana (HITL — 3 a 5 min)

- [ ] Conferir no diff que `PATCH /api/v1/modules/{code}` (`US-01-04`), Shell Flutter (`06-US-01-03a`) e rotas de localização/perfil (`07`/`08`) não foram antecipados nesta fatia.
- [ ] Revisar `docs/api/openapi.yaml` conferindo a tipagem forte de `GET /api/v1/modules` (módulos + `plan_limits` + `usage`), os códigos/campos RFC 9457 (`MODULE_DISABLED`, `MODULE_DEPENDENCY_CONFLICT`, `PLAN_LIMIT_EXCEEDED`) e a **ausência** de `PUT /internal/v1/tenants/{tenantId}/entitlements` (`Hidden: true`).
- [ ] Com o ambiente local ativo (`make up && make api-run`), executar via `cmd/admin-cli` uma alteração de módulo (ex.: desativar `MOD-FIN` com `--reason`) e uma tentativa inválida (ex.: desativar `MOD-CORE`), confirmando o bloqueio `409`, o reflexo imediato em `GET /api/v1/modules` e o registro em `platform_admin_audit_logs` + `audit_logs`.
- [ ] Conferir na tabela do PR e no Guia de Revisão Go que todos os 24 cenários (`CA-01..CA-24`) existem com asserções íntegras — especialmente a Matriz de Segurança HTTP (`CA-16..CA-22`), a isenção de PDFs médico-legais (`CA-11`), o `cmd/admin-cli` (`CA-23`) e o acoplamento do grafo ao provisionamento (`CA-24`).
