# `US-01-01a` — Schema Núcleo Multi-Tenant + RLS, Provisionamento Idempotente e `admin-cli`

- **Fatia:** `US-01-01a` (História-mãe: `US-01-01` | Épico: `EP-01` | Sprint 1 — Ordem `03/09`)
- **Branch sugerida:** `feat/us-01-01a-schema-rls-provisionamento`
- **Commit base:** `feat(core): add core RLS schema, tenant provisioning and admin-cli (US-01-01)`
- **Módulos:** `MOD-CORE`
- **Pré-requisitos assumidos:** `01-US-01-05a` (scaffolding `services/api`, `00001_bootstrap_platform.sql`, `WithTenantTx`, interfaces `ratelimit.Limiter`, `tasks.Enqueuer`, `mailer.Mailer` e stack Docker local) e `02-US-01-06a` (`localization.Registry`, `MOD-LOC-BR`, *burst shield* em memória e rota `GET /public/v1/localization/countries`).
- **Rastreabilidade:** `RF-MOD-001`, `RN-MOD-005`, `RN-MOD-006`, `RF-LOC-001`, `RN-LOC-004`, `RF-USR-003`, `RF-PER-001`, `RF-PER-005`, `RN-AUD-001`, `RNF-SEG-001`, `RNF-SEG-002`, `RNF-SEG-004`, `RNF-LEG-001`, `US-01-01`, `US-01-05`, `ADR-0001`, `ADR-0002`, `ADR-0003`, `ADR-0004`, `ADR-0005`, `ADR-0007`, `ADR-0008`, `ADR-0009`
- **Documentos de referência:**
  - [Padrão Global de Execução por Fatias](../README.md)
  - [Backlog MVP — Núcleo e Clínica (`US-01-01`, `US-01-05`)](../../mvp/02-backlog-mvp-nucleo-e-clinica.md)
  - [Modelagem de Dados do MVP](../../arquitetura/modelo-de-dados-mvp.md)
  - [Contratos de API REST (MVP)](../../arquitetura/contratos-api-mvp.md)
  - [Ambiente de Desenvolvimento Local](../../arquitetura/ambiente-desenvolvimento-local.md)
  - [ADR-0001 — Cloud Run, Go e Onboarding via Firebase](../../adr/0001-arquitetura-gcp-cloud-run-go-e-onboarding-firebase.md)
  - [ADR-0002 — Multi-Tenancy PostgreSQL + RLS](../../adr/0002-multi-tenancy-postgresql-rls.md)
  - [ADR-0009 — Operação SaaS (`admin-cli`), `Mailer` e Rate Limiting](../../adr/0009-operacao-saas-mailer-rate-limiting-e-infra-piloto.md)
  - [AGENTS.md — Backend Go](../../../services/api/AGENTS.md)

### Recorte Exato do PR
- **Entra nesta fatia:**
  - Migration reversível `services/api/migrations/00002_core_multi_tenant_foundation.sql` (sobre `00001_bootstrap_platform.sql`):
    - Criação das 21 tabelas canônicas de `MOD-CORE` definidas em [modelo-de-dados-mvp.md](../../arquitetura/modelo-de-dados-mvp.md) §4.1: `tenants`, `provisioning_requests`, `tenant_sequences`, `tenant_legal_acceptances`, `tenant_entitlements`, `units`, `clinic_profiles`, `clinic_rooms`, `clinic_holidays`, `roles`, `role_permissions`, `users`, `user_units`, `dentist_profiles`, `user_sessions`, `api_idempotency_keys`, `internal_idempotency_keys`, `document_verifications`, `audit_logs`, `platform_admin_audit_logs` e `rate_limit_buckets` (`UNLOGGED TABLE`).
    - PKs/UKs compostas `(tenant_id, id)` com FKs intratenant, coluna `version INT NOT NULL DEFAULT 1` em **`tenants`, `units`, `clinic_profiles`, `roles` e `users`**, colunas `logo_size_bytes BIGINT NOT NULL DEFAULT 0 CHECK (logo_size_bytes >= 0)` e `logo_mono_size_bytes BIGINT NOT NULL DEFAULT 0 CHECK (logo_mono_size_bytes >= 0)` em `clinic_profiles` (consolidando 100% do schema canônico de [modelo-de-dados-mvp.md](../../arquitetura/modelo-de-dados-mvp.md) §4.1 na `00002`, eliminando migrations incrementais nas fatias `07` e `08`), `UNIQUE (tenant_id, firebase_uid)` e `UNIQUE (tenant_id, email)` em `users`, além dos índices críticos (`user_sessions` parcial `WHERE revoked_at IS NULL`, `audit_logs (tenant_id, timestamp_utc DESC)` e `(tenant_id, entity_type, entity_id)`, `internal_idempotency_keys (expires_at)` e `rate_limit_buckets (expires_at)`).
    - Triggers *append-only* (`BEFORE UPDATE OR DELETE`) + `REVOKE UPDATE, DELETE` em `audit_logs` (`RN-AUD-001`), `platform_admin_audit_logs` (`RN-MOD-006`), `tenant_legal_acceptances` (`RN-MOD-006`) e `document_verifications` (`ADR-0002`, `ADR-0005`).
    - RLS `ENABLE` + `FORCE ROW LEVEL SECURITY` *fail-closed* via `app_current_tenant_id()` para `odontobit_app` (`NOSUPERUSER NOBYPASSRLS`) — incluindo policy `FOR SELECT, UPDATE` (`USING/WITH CHECK (id = app_current_tenant_id())`) em `tenants` (necessária para alternância regional na `07-US-01-06b` e `entity_type`/`storage_used_bytes` na `08-US-02-01a`, sem jamais permitir alteração de `status`/`plan_code`/`plan_limits_json` em rotas `/api/v1/*`) e policy especial em `document_verifications` (`FOR SELECT TO odontobit_app USING (true)` para validação pública de QR Code sem relaxar RLS das demais tabelas + `FOR INSERT TO odontobit_app WITH CHECK (tenant_id = app_current_tenant_id())`, conforme `ADR-0002`) — e policies dedicadas `TO odontobit_provisioner` (`NOSUPERUSER NOBYPASSRLS`) estritamente limitadas às tabelas administrativas/controle (`tenants`, `units`, `clinic_profiles`, `tenant_entitlements`, `tenant_legal_acceptances`, `roles`, `role_permissions`, `users`, `user_units`, `dentist_profiles`, `audit_logs`), além de acesso exclusivo a `provisioning_requests`, `internal_idempotency_keys` e `platform_admin_audit_logs`, com `REVOKE ALL` / `ALTER DEFAULT PRIVILEGES` impedindo acesso de `odontobit_provisioner` a `tenant_sequences`, `user_sessions`, `clinic_rooms`, `clinic_holidays`, `api_idempotency_keys`, `document_verifications`, `rate_limit_buckets` e quaisquer tabelas clínicas/de negócio futuras (`patients`, `MOD-CLIN`, `MOD-AGE`, `MOD-FIN` — `RN-MOD-006`, `ADR-0002`), e impedindo acesso de `odontobit_app` a `provisioning_requests`, `internal_idempotency_keys` e `platform_admin_audit_logs`.
  - **Dependências Go justificadas (`AGENTS.md` §5, `ADR-0001`, `ADR-0003`, `ADR-0009`) e configuração (`internal/platform/config`):**
    - Adição justificada em `services/api/go.mod` de `firebase.google.com/go/v4` (adaptador Identity Platform / Firebase Auth Emulator em `internal/platform/idp`) e `google.golang.org/api` (`idtoken` para verificação/emissão OIDC IAM nas rotas `/internal/v1/*` e `cmd/admin-cli`). O binário `cmd/admin-cli` utiliza exclusivamente `flag` da biblioteca padrão Go (sem adicionar `cobra`).
    - Extensão de `services/api/internal/platform/config/config.go` e `.env.example` com `INTERNAL_OIDC_AUDIENCE`, `INTERNAL_ALLOWED_SERVICE_ACCOUNTS` e validação obrigatória de `DATABASE_URL_PROVISIONER` em `Config.Validate()` (**atualização expressamente autorizada** dos fixtures `localEnv` e `baseProductionEnv` em `services/api/internal/platform/config/config_test.go` para incluir `DATABASE_URL_PROVISIONER`, preservando todas as asserções de `01-US-01-05a` e adicionando caso negativo para `DATABASE_URL_PROVISIONER` ausente).
  - Camada `internal/platform/db` e `internal/platform/ratelimit` + queries `sqlc`:
    - `NewProvisionerPool` para o `pgxpool` isolado de `odontobit_provisioner` (usado exclusivamente por `/internal/v1/*`, nunca exposto a módulos `/api/v1/*`).
    - Validação de `WithTenantTx` (`SET LOCAL app.tenant_id`) sobre as tabelas reais do núcleo e helper atômico `NextTenantSequence` (`INSERT INTO tenant_sequences ... ON CONFLICT (tenant_id, sequence_key) DO UPDATE SET current_value = tenant_sequences.current_value + 1, updated_at = now() RETURNING current_value`) via `odontobit_app` sob RLS.
    - Camada distribuída `PostgresLimiter` sobre `UNLOGGED TABLE rate_limit_buckets` + `PruneExpired` + composição `LayeredLimiter` (*burst shield* em memória → `rate_limit_buckets`), concluindo o item diferido da `02-US-01-06a` e protegendo `GET /public/v1/localization/countries`.
  - Serviço de provisionamento idempotente (`internal/modules/core/provisioning/` + interface `internal/platform/idp.AdminClient` com adaptador Firebase Admin SDK e fake *in-memory*):
    - Máquina de estados `PENDING` → `DB_PROVISIONED` → `COMPLETED` em `provisioning_requests` (`ADR-0001`).
    - Criação atômica de `tenants` (`country_code`, `default_locale`, `currency_code`, `data_region`, `entity_type`, `plan_code`, `plan_limits_json`, `storage_used_bytes = 0`), unidade padrão `units` (`is_default = true`, `timezone`), `clinic_profiles` (com resiliência pós-pagamento para campos secundários), `tenant_entitlements` (módulos base `MOD-CORE`, `MOD-PAC`, `MOD-AGE`, plano/add-ons solicitados e ativação automática do `MOD-LOC-<ISO>` instalado para `country_code` ou fallback `GENERIC`), perfis RBAC padrão (`ADMIN`, `DENTIST`, `RECEPTIONIST`, `ASSISTANT`, `FINANCIAL` com `can_view_clinical_data = false` para recepção/financeiro) **e seed inicial canônico de `role_permissions`** (garantindo que `ADMIN` nasça com todas as permissões de `MOD-CORE` — `core:clinic:{view,edit,configure}`, `core:rooms:{view,create,edit,delete}`, `core:users:{view,create,edit,delete}`, `core:roles:{view,create,edit,delete}`, `core:sessions:{view,revoke}`, `core:audit:view`, `core:modules:configure` — e permissões operacionais base de `MOD-PAC`/`MOD-AGE`/`MOD-CLIN`/`MOD-FIN` para os demais perfis respeitando sigilo clínico sem `MOD-CLIN` para `RECEPTIONIST` e `FINANCIAL`), primeiro usuário Administrador (`users` + `user_units` + `dentist_profiles` quando `is_dentist = true`), aceite opcional em `tenant_legal_acceptances` e trilha *append-only* em `platform_admin_audit_logs`.
    - Suporte a `send_invite: true` criando/reconciliando o usuário master no IdP, persistindo em `users.status = 'INVITED'` (`invite_sent_at = now()`) e enfileirando o link temporário de definição de senha via `tasks.Enqueuer` → `POST /internal/v1/tasks/send-email` → `mailer.Mailer` (sem senhas em texto claro — `RF-USR-003`, `ADR-0009`).
    - Gravação idempotente dos Custom Claims enxutos `{"tid","uid"}` (< 200 bytes — `ADR-0003`) no IdP após o commit e promoção `DB_PROVISIONED` → `COMPLETED`.
  - Endpoints internos `/internal/v1/*` protegidos por middleware de autenticação interna (OIDC/IAM do Google Cloud em `staging`/`production` e `INTERNAL_AUTH_MODE=local-static-token` exclusivamente em `APP_ENV=local`) montados sobre o pool `odontobit_provisioner` e registrados no Huma v2 com `Hidden: true` (validação + RFC 9457 sem expor rotas internas IAM no cliente Dart gerado a partir de `docs/api/openapi.yaml`):
    - `POST /internal/v1/tenants/provision` (`Idempotency-Key` obrigatório)
    - `GET /internal/v1/tenants` e `GET /internal/v1/tenants/{tenantId}` (metadados administrativos sem dados clínicos/financeiros, auditados em `platform_admin_audit_logs`)
    - `POST /internal/v1/tasks/send-email` (`Idempotency-Key` obrigatório, worker idempotente persistido em `internal_idempotency_keys` com padrão *Claim/Lease* `IN_PROGRESS`/`locked_until` → `COMPLETED`/`FAILED` fora da transação de I/O externo via `Mailer`, sem persistir links sensíveis de definição de senha em `response_body_json`)
  - Binário `services/api/cmd/admin-cli` (OIDC/IAM em nuvem e token estático em `APP_ENV=local`, escrevendo saída via `io.Writer` injetável — `fmt.Fprintf`/`json.NewEncoder` — em conformidade com a regra `forbidigo` de `.golangci.yml`) com subcomandos `tenants provision`, `tenants list`, `tenants get <tenant-id>` e alvo `make dev-seed` no `Makefile` executando provisionamento local idempotente com convite visível no Mailpit (`http://localhost:8025`).
  - Atualização de `services/api/cmd/openapi-gen/main_test.go` acrescentando asserção negativa explícita garantindo que nenhuma rota `/internal/v1/` conste no YAML gerado por `cmd/openapi-gen` nem no `srv.API.OpenAPI().YAML()` com as rotas internas registradas (`Hidden: true`).
  - Suíte `@integration-db` com `testcontainers-go` validando `goose up/down/up`, isolamento RLS *fail-closed* (sem GUC, GUC vazia `''` e Tenant A vs. Tenant B), privilégio mínimo de `odontobit_provisioner`, triggers *append-only*, concorrência em `tenant_sequences` e `rate_limit_buckets` `UNLOGGED`.
- **Não entra nesta fatia:**
  - Endpoints `/api/v1/auth/*`, rota interna `POST /internal/v1/audit/auth-events`, middlewares de JWT/sessão/gates (`PASSWORD_EXPIRED`, `LEGAL_ACCEPTANCE_REQUIRED`, `TENANT_READ_ONLY`, `TENANT_SUSPENDED`) e `GET/POST /api/v1/clinic/legal-acceptances` (entram na `04-US-02-04a`).
  - Gestão dinâmica de módulos (`PUT /internal/v1/tenants/{tenantId}/entitlements`, `GET /api/v1/modules`), grafo de dependências `MODULE_DEPENDENCY_CONFLICT` em alterações e validação de cotas `403 PLAN_LIMIT_EXCEEDED` (entram na `05-US-01-02a`).
  - Shell Flutter e guards de UI (entram na `06-US-01-03a`).
  - Endpoints `GET/PUT /api/v1/clinic/localization` (`07-US-01-06b`) e `GET/PUT /api/v1/clinic/profile` (`08-US-02-01a`).
  - Rotas internas `resend-invite`, `offboarding-export` e `tasks/patient-exports` (entram nas Sprints 2 e 3).

---

## 1. Objetivo

Estabelecer o schema relacional do núcleo multi-tenant (`MOD-CORE`) com PostgreSQL RLS *fail-closed*, triggers *append-only*, sequências atômicas por tenant, rate limiting distribuído em tabela `UNLOGGED`, provisionamento idempotente de clínicas (handoff Cloud Tasks e modo assistido `send_invite: true`) e o binário operacional `cmd/admin-cli` com `make dev-seed` local — garantindo isolamento rigoroso entre clínicas e proibição técnica de acesso do suporte SaaS a dados clínicos ou financeiros.

---

## 2. Regras de Negócio e Invariantes

- **Isolamento multi-tenant *fail-closed* (`RNF-SEG-001`, `ADR-0002`):** todas as tabelas de domínio em escopo de tenant possuem `ENABLE` + `FORCE ROW LEVEL SECURITY` usando `app_current_tenant_id()` (`NULLIF(current_setting('app.tenant_id', true), '')::uuid`); consultas/mutações de `odontobit_app` sem `WithTenantTx` (ou com GUC vazia `''`) retornam `0` linhas em `SELECT` e falham em `INSERT`/`UPDATE`/`DELETE` sem erro de cast UUID.
- **Privilégio mínimo e sigilo clínico de `odontobit_provisioner` (`RN-MOD-006`, `ADR-0002`, `ADR-0009`):** `odontobit_provisioner` opera como `NOSUPERUSER NOBYPASSRLS` em um `pgxpool` segregado (`NewProvisionerPool`) com `GRANT` e policies dedicadas apenas às tabelas administrativas listadas na `ADR-0002` (incluindo `internal_idempotency_keys`), sem nenhum privilégio sobre `tenant_sequences`, `user_sessions`, `clinic_rooms`, `clinic_holidays`, `api_idempotency_keys`, `document_verifications`, `rate_limit_buckets` ou futuras tabelas de pacientes/clínico/agenda/financeiro (protegido via `REVOKE ALL` + `ALTER DEFAULT PRIVILEGES`). `odontobit_app` não possui acesso a `provisioning_requests`, `internal_idempotency_keys` nem `platform_admin_audit_logs`.
- **Imutabilidade legal *append-only* (`RN-AUD-001`, `RN-MOD-006`, `RNF-LEG-001`, `ADR-0002`, `ADR-0005`):** `audit_logs`, `platform_admin_audit_logs`, `tenant_legal_acceptances` e `document_verifications` possuem `REVOKE UPDATE, DELETE` **e** trigger `BEFORE UPDATE OR DELETE` levantando exceção.
- **Sequências atômicas por tenant (`modelo-de-dados-mvp.md` §1):** contadores de `tenant_sequences` nunca são inicializados por `odontobit_provisioner` nem calculados via `MAX() + 1`; são criados e incrementados sob demanda via `INSERT ... ON CONFLICT DO UPDATE RETURNING` no pool `odontobit_app` dentro de `WithTenantTx`.
- **Rate limiting distribuído sem Redis (`RNF-SEG-004`, `ADR-0009`):** `rate_limit_buckets` é `UNLOGGED TABLE` (zero WAL) acessada atomicamente por `PostgresLimiter` atrás da interface `ratelimit.Limiter`, composta com o *burst shield* local em `LayeredLimiter` e rotina `PruneExpired`.
- **Provisionamento idempotente e tolerante a falhas parciais (`RF-MOD-001`, `RN-MOD-005`, `ADR-0001`, `ADR-0003`):** controlado por `provisioning_requests` (`PENDING` → `DB_PROVISIONED` → `COMPLETED`) com `Idempotency-Key` obrigatória; cria `tenants` com `storage_used_bytes = 0` e `plan_limits_json`, unidade default, `clinic_profiles` (sem bloquear por campos secundários incompletos pós-pagamento), `tenant_entitlements`, 5 perfis RBAC padrão (`RF-PER-001`, `RF-PER-005` — `can_view_clinical_data = false` para recepção/financeiro), usuário master e Custom Claims enxutos `{"tid","uid"}` (< 200 bytes) no IdP.
- **Núcleo agnóstico e ativação automática de `MOD-LOC-<ISO>` (`RF-LOC-001`, `RN-LOC-004`, `ADR-0008`):** o provisionamento aceita qualquer `country_code`/`default_locale`/`currency_code`/`timezone` válidos, ativa automaticamente o `MOD-LOC-<ISO>` correspondente quando registrado no `localization.Registry` (ex.: `MOD-LOC-BR` para `BR`) e opera normalmente em `GENERIC` quando não houver pacote para o país (ex.: `BO`), sem literais de país hardcoded fora de `internal/modules/loc/br`.
- **Onboarding assistido sem senhas em texto claro (`RF-USR-003`, `RNF-SEG-002`, `ADR-0009`):** quando `send_invite: true`, o usuário master nasce em `users.status = 'INVITED'` (`invite_sent_at = now()`) e o link temporário de definição de senha é despachado de forma idempotente via `tasks.Enqueuer` → `POST /internal/v1/tasks/send-email` → `mailer.Mailer`, com deduplicação persistente em `internal_idempotency_keys` (padrão *Claim/Lease* fora da transação de I/O externo, detectando divergência de `request_hash` com `409 IDEMPOTENCY_KEY_CONFLICT` e sem nunca gravar o link sensível em `response_body_json`).
- **Trilha imutável e justificativa obrigatória (`RN-MOD-006`, `ADR-0009`):** toda operação administrativa via `/internal/v1/*` / `cmd/admin-cli` grava evento *append-only* em `platform_admin_audit_logs` com `operator_email` (extraído do JWT OIDC em nuvem ou padronizado como `local-dev@odontobit.local` em `INTERNAL_AUTH_MODE=local-static-token`), e toda mutação administrativa exige `reason` não vazio.

---

## 3. Casos de Borda Obrigatórios

1. **Reversibilidade completa da migration `00002`:** `goose up → down → up` sobre `00001_bootstrap_platform.sql` limpa e recria todas as 21 tabelas, policies, triggers e grants sem sobras nem erros → `CA-01`.
2. **GUC `app.tenant_id` ausente ou redefinida para string vazia `''`:** `odontobit_app` não sofre erro de cast UUID e falha fechado (`0` linhas em `SELECT`, e `INSERT` rejeitado com SQLSTATE `42501` — `permission denied` por privilégio mínimo em `tenants` sem `GRANT INSERT` e violação de política RLS nas demais tabelas) → `CA-02`.
3. **Vazamento ou escrita cruzada Tenant A ↔ Tenant B:** `WithTenantTx(Tenant A)` nunca enxerga nem consegue inserir/alterar registros do Tenant B → `CA-03`.
4. **Tentativa de `UPDATE` ou `DELETE` nas 4 tabelas *append-only* (`audit_logs`, `platform_admin_audit_logs`, `tenant_legal_acceptances`, `document_verifications`):** bloqueada por `REVOKE` e por trigger `BEFORE UPDATE OR DELETE` → `CA-04`.
5. **Escalação de privilégio entre `odontobit_provisioner` e `odontobit_app` (incluindo futuras tabelas clínicas):** `odontobit_provisioner` recebe `permission denied` em `tenant_sequences`, `user_sessions`, `api_idempotency_keys`, `rate_limit_buckets` e em nova tabela simulando `patients`; `odontobit_app` recebe `permission denied` em `provisioning_requests`, `internal_idempotency_keys` e `platform_admin_audit_logs` → `CA-05`.
6. **Concorrência alta na inicialização/incremento de `tenant_sequences`:** 20 goroutines simultâneas na mesma chave do Tenant A geram `1..20` sem duplicidade nem `unique_violation`, isoladas do Tenant B → `CA-06`.
7. **Rate limiting distribuído multi-instância e expiração de janelas em `rate_limit_buckets`:** duas instâncias compartilhando o mesmo PostgreSQL somam contadores na mesma janela e retornam `429 RATE_LIMIT_EXCEEDED` + `Retry-After` ao estourar o teto; `PruneExpired` remove apenas janelas expiradas → `CA-07`, `CA-08`.
8. **Provisionamento para país sem pacote dedicado (`GENERIC`) e payload pós-pagamento incompleto:** país `BO` (`es-BO`/`BOB`) provisiona sem `MOD-LOC-BR`, e campos secundários ausentes da clínica não bloqueiam a criação pós-pagamento → `CA-10`.
9. **Retry idempotente em `COMPLETED`, conflito de payload e recuperação de falha parcial no IdP (`DB_PROVISIONED` → `COMPLETED`):** retry com mesma `Idempotency-Key` e mesmo payload retorna `200 OK` sem duplicar tenant/usuário; mesma chave com payload divergente retorna `409 IDEMPOTENCY_KEY_CONFLICT`; retry em `DB_PROVISIONED` completa Custom Claims pendentes → `CA-12`, `CA-13`.
10. **Duplicação de entrega e conflito de payload no worker `POST /internal/v1/tasks/send-email`:** retentativa com a mesma `Idempotency-Key` e mesmo payload lê `internal_idempotency_keys` (`COMPLETED`) sem enviar e-mail duplicado e sem persistir link sensível em `response_body_json`; reuso da mesma chave com payload diferente retorna `409 IDEMPOTENCY_KEY_CONFLICT` → `CA-14`.
11. **Acesso não autorizado ou incompleto em `/internal/v1/*`:** ausência de token/token inválido → `401 AUTH_TOKEN_INVALID`; Service Account não autorizada → `403 PERMISSION_DENIED`; ausência de `Idempotency-Key` ou `reason` de operador → `422 VALIDATION_ERROR` → `CA-15`, `CA-16`.
12. **`cmd/admin-cli` sem `--reason` e vazamento de token em saída:** CLI falha localmente antes da rede quando `--reason` é omitido e nunca imprime o token Bearer em `stdout`/`stderr` → `CA-18`, `CA-19`.
13. **Ausência de vazamento de `/internal/v1/*` no contrato cliente e isolamento estático (checks estáticos no DoD):** `go run ./cmd/openapi-gen --check` valida que rotas internas com `Hidden: true` não contaminam `docs/api/openapi.yaml`, e `golangci-lint run` (`depguard`) confirma zero imports diretos de `internal/modules/loc/...` fora de `cmd/api` → verificado no DoD (Seção 5).

---

## 4. Critérios de Aceite (Gherkin)

```gherkin
# language: pt
Funcionalidade: Schema núcleo multi-tenant com RLS, provisionamento idempotente e admin-cli
  Como Administrador SaaS e plataforma OdontoBit
  Quero manter o schema núcleo MOD-CORE com RLS fail-closed, sequências atômicas, rate limit distribuído, provisionamento idempotente e admin-cli
  Para operar e isolar clínicas com segurança desde o piloto sem SQL manual nem exposição de dados clínicos ao suporte

  Regra: Schema núcleo MOD-CORE, reversibilidade de migrations e isolamento RLS fail-closed

    @integration-db
    Cenário: CA-01 — Migration 00002 é reversível (goose up -> down -> up) e cria o schema núcleo MOD-CORE com RLS e UNLOGGED
      Dado um PostgreSQL 16 real inicializado com as roles "odontobit_migrator", "odontobit_app" e "odontobit_provisioner" e a migration "00001_bootstrap_platform.sql"
      Quando executo "goose up" aplicando "00002_core_multi_tenant_foundation.sql", depois "goose down" até a versão 1 e novamente "goose up"
      Então todas as etapas devem concluir sem erros
      E todas as 21 tabelas canônicas de "MOD-CORE" devem existir com "ENABLE" e "FORCE ROW LEVEL SECURITY" nas tabelas de escopo de tenant
      E "tenants", "units", "clinic_profiles", "roles" e "users" devem possuir "version INT NOT NULL DEFAULT 1", e "clinic_profiles" deve possuir "logo_size_bytes" e "logo_mono_size_bytes" com "CHECK >= 0"
      E "document_verifications" deve permitir "SELECT" público por "odontobit_app" e "INSERT" restrito a "tenant_id = app_current_tenant_id()"
      E "rate_limit_buckets" deve possuir "relpersistence = 'u'" (UNLOGGED)

    @integration-db @security
    Esquema do Cenário: CA-02 — Consultas e escritas de odontobit_app sem app.tenant_id válido falham fechadas (fail-closed)
      Dado um PostgreSQL real migrado contendo 1 tenant provisionado com unidade, perfil da clínica, role, usuário e log de auditoria
      Quando a role "odontobit_app" executa SELECT e tentativa de INSERT na tabela "<tabela>" com "app.tenant_id" em estado "<estado_guc>"
      Então o SELECT deve retornar 0 linhas sem erro de conversão UUID
      E o INSERT deve ser rejeitado pelo PostgreSQL com SQLSTATE "42501" (privilégio mínimo sem GRANT INSERT em "tenants" e violação de política RLS nas demais tabelas)

      Exemplos:
        | tabela           | estado_guc  |
        | tenants          | nao_definida |
        | tenants          | string_vazia |
        | units            | nao_definida |
        | units            | string_vazia |
        | clinic_profiles  | string_vazia |
        | users            | nao_definida |
        | users            | string_vazia |
        | audit_logs       | nao_definida |
        | tenant_sequences | string_vazia |

    @integration-db @security
    Cenário: CA-03 — Isolamento estrito Tenant A vs. Tenant B via WithTenantTx em odontobit_app
      Dado um PostgreSQL real com dois tenants provisionados ("Tenant A" e "Tenant B") contendo unidades, usuários, perfis e logs de auditoria distintos
      Quando executo "WithTenantTx" no pool "odontobit_app" para o "Tenant A" consultando "tenants", "units", "clinic_profiles", "roles", "users" e "audit_logs" e tentando inserir uma unidade com "tenant_id" do "Tenant B"
      Então todas as consultas devem retornar exclusivamente registros pertencentes ao "Tenant A"
      E a tentativa de inserir registro com "tenant_id" do "Tenant B" deve ser rejeitada pela política RLS WITH CHECK

  Regra: Imutabilidade legal (append-only) e privilégio mínimo de odontobit_provisioner

    @integration-db @security
    Esquema do Cenário: CA-04 — Tabelas append-only rejeitam UPDATE e DELETE por REVOKE (runtime) e por trigger (owner odontobit_migrator)
      Dado um PostgreSQL real migrado contendo 1 registro válido inserido na tabela "<tabela>"
      Quando a role de runtime ("odontobit_app" ou "odontobit_provisioner") e também a role dona "odontobit_migrator" tentam executar "<operacao>" sobre o registro na tabela "<tabela>"
      Então a tentativa da role de runtime deve ser rejeitada por "REVOKE" ("permission denied") e a tentativa de "odontobit_migrator" deve ser rejeitada pela exceção do trigger append-only
      E o registro original deve permanecer intacto na tabela "<tabela>"

      Exemplos:
        | tabela                    | operacao |
        | audit_logs                | UPDATE   |
        | audit_logs                | DELETE   |
        | platform_admin_audit_logs | UPDATE   |
        | platform_admin_audit_logs | DELETE   |
        | tenant_legal_acceptances  | UPDATE   |
        | tenant_legal_acceptances  | DELETE   |
        | document_verifications    | UPDATE   |
        | document_verifications    | DELETE   |

    @integration-db @security
    Esquema do Cenário: CA-05 — Segregação estrita de privilégios impede escalação entre odontobit_provisioner e odontobit_app
      Dado um PostgreSQL real migrado com as roles "odontobit_app" e "odontobit_provisioner" (ambas NOSUPERUSER NOBYPASSRLS) e uma tabela adicional "patients_probe" criada por "odontobit_migrator" simulando tabela clínica futura
      Quando a role "<role>" tenta executar SELECT na tabela "<tabela>"
      Então o PostgreSQL deve rejeitar a consulta com erro "permission denied"

      Exemplos:
        | role                  | tabela                    |
        | odontobit_provisioner | tenant_sequences          |
        | odontobit_provisioner | user_sessions             |
        | odontobit_provisioner | clinic_rooms              |
        | odontobit_provisioner | clinic_holidays           |
        | odontobit_provisioner | api_idempotency_keys      |
        | odontobit_provisioner | document_verifications    |
        | odontobit_provisioner | rate_limit_buckets        |
        | odontobit_provisioner | patients_probe            |
        | odontobit_app         | provisioning_requests     |
        | odontobit_app         | internal_idempotency_keys |
        | odontobit_app         | platform_admin_audit_logs |

  Regra: Sequências atômicas por tenant e rate limiting distribuído em UNLOGGED TABLE

    @integration-db
    Cenário: CA-06 — NextTenantSequence inicializa sob demanda e incrementa atomicamente sob concorrência sem colisão nem vazamento entre tenants
      Dado um PostgreSQL real com "Tenant A" e "Tenant B" provisionados e nenhuma linha prévia em "tenant_sequences"
      Quando 20 goroutines concorrentes invocam "NextTenantSequence" para a chave "patient_record" no "Tenant A" dentro de "WithTenantTx" (pool "odontobit_app") enquanto 1 chamada executa para o "Tenant B"
      Então as 20 chamadas do "Tenant A" devem retornar todos os valores inteiros únicos de 1 a 20 sem erro "unique_violation"
      E a chamada do "Tenant B" deve retornar o valor 1 de forma independente

    @integration-db @security
    Cenário: CA-07 — PostgresLimiter compartilha contadores entre instâncias via rate_limit_buckets e limpa janelas expiradas
      Dado um PostgreSQL real migrado com duas instâncias independentes de "PostgresLimiter" configuradas com limite 3 e janela de 60 segundos, mais 1 bucket previamente expirado em "rate_limit_buckets"
      Quando as duas instâncias alternam 4 chamadas "Allow" para a chave "public:countries:203.0.113.10" e em seguida executo "PruneExpired"
      Então as 3 primeiras chamadas devem retornar "Allowed = true" e a 4ª deve retornar "Allowed = false" com "RetryAfter > 0"
      E "PruneExpired" deve remover apenas o bucket expirado preservando o bucket da janela ativa

    @http-contract @security
    Cenário: CA-08 — LayeredLimiter plugado em GET /public/v1/localization/countries aplica limite distribuído entre duas instâncias da API
      Dado duas instâncias HTTP independentes do servidor API compartilhando o mesmo PostgreSQL com "LayeredLimiter" configurado com limite distribuído 2 por 60 segundos
      Quando o IP "203.0.113.50" envia 1 requisição GET para "/public/v1/localization/countries" na instância 1, 1 requisição na instância 2 e uma 3ª requisição na instância 1
      Então a 3ª requisição deve retornar status HTTP 429 em "application/problem+json"
      E o corpo deve conter "code = RATE_LIMIT_EXCEEDED" e o cabeçalho "Retry-After" deve estar presente

  Regra: Provisionamento idempotente de tenant, localização inicial e convite seguro

    @http-contract @integration-db
    Cenário: CA-09 — POST /internal/v1/tenants/provision (fluxo checkout BR) cria tenant completo, ativa MOD-LOC-BR, grava Custom Claims e audita
      Dado o servidor API conectado ao PostgreSQL real, "MOD-LOC-BR" registrado no "localization.Registry" e um fake IdP pronto para aceitar Custom Claims
      Quando envio POST para "/internal/v1/tenants/provision" autenticado como operador autorizado com "Idempotency-Key: onb-br-001", "country_code = BR", "default_locale = pt-BR", "currency_code = BRL", "timezone = America/Sao_Paulo", "plan_code = CONSULTORIO", "addon_modules = [MOD-FIN]", "send_invite = false", "master_user.is_dentist = true" e "reason = onboarding checkout"
      Então o status HTTP deve ser 201 com "tenant_id", "unit_id", "master_user_id" e "enabled_modules" contendo "MOD-CORE", "MOD-PAC", "MOD-AGE", "MOD-FIN" e "MOD-LOC-BR"
      E o banco deve conter o tenant com "storage_used_bytes = 0" e "plan_limits_json" populado, 1 unidade padrão, "clinic_profiles", 5 perfis RBAC padrão (com "can_view_clinical_data = false" para "RECEPTIONIST" e "FINANCIAL"), o seed inicial de "role_permissions" (incluindo "core:clinic:view", "core:clinic:edit", "core:clinic:configure" e "core:modules:configure" para "ADMIN", e zero permissões de "MOD-CLIN" para "RECEPTIONIST" e "FINANCIAL"), o usuário master em status "ACTIVE" com vínculo em "user_units" e "dentist_profiles"
      E o fake IdP deve ter recebido Custom Claims enxutos contendo exclusivamente "tid" e "uid" (< 200 bytes)
      E "provisioning_requests" deve estar em "COMPLETED" e "platform_admin_audit_logs" deve conter o evento "TENANT_PROVISION"

    @http-contract @integration-db @modular
    Cenário: CA-10 — Provisionamento de país sem pacote dedicado opera em GENERIC e tolera campos secundários incompletos pós-pagamento
      Dado o servidor API conectado ao PostgreSQL real com apenas "GENERIC" e "MOD-LOC-BR" registrados
      Quando envio POST para "/internal/v1/tenants/provision" autenticado com "Idempotency-Key: onb-bo-001", "country_code = BO", "default_locale = es-BO", "currency_code = BOB", "timezone = America/La_Paz", "send_invite = false", "reason = onboarding Bolivia" e "clinic" sem "tax_id" nem endereço preenchidos
      Então o status HTTP deve ser 201
      E "enabled_modules" não deve conter "MOD-LOC-BR"
      E o tenant deve ser persistido com "country_code = BO", "default_locale = es-BO" e "currency_code = BOB" sem bloquear a criação pós-pagamento

    @http-contract @integration-db @security
    Cenário: CA-11 — Provisionamento assistido com send_invite=true cria usuário em INVITED, enfileira convite seguro via Mailer e persiste aceite legal opcional
      Dado o servidor API com "tasks/inline", fake IdP e captura do "Mailer" em memória
      Quando envio POST para "/internal/v1/tenants/provision" autenticado com "Idempotency-Key: onb-invite-001", "send_invite = true", "master_user.email = dra.ana@clinica.local", "legal_acceptance" preenchido (versão "2026-12" de "TERMS_OF_USE" e "DPA") e "reason = onboarding piloto assistido"
      Então o status HTTP deve ser 201
      E o usuário master deve ser persistido em "users" com "status = INVITED" e "invite_sent_at" não nulo
      E "tenant_legal_acceptances" deve registrar os aceites imutáveis recebidos no payload
      E o "Mailer" deve receber exatamente 1 e-mail para "dra.ana@clinica.local" contendo o link seguro de definição de senha gerado pelo IdP e nenhuma senha em texto claro

    @http-contract @integration-db
    Esquema do Cenário: CA-12 — Reenvio de POST /internal/v1/tenants/provision com mesma Idempotency-Key é idempotente e rejeita payload divergente com 409
      Dado um tenant já provisionado com "Idempotency-Key: onb-idem-001" em estado "COMPLETED"
      Quando envio novamente POST para "/internal/v1/tenants/provision" com a mesma "Idempotency-Key: onb-idem-001" e payload "<tipo_payload>"
      Então o status HTTP deve ser <status>
      E quando "<tipo_payload>" for "identico" deve retornar exatamente os mesmos "tenant_id", "unit_id" e "master_user_id" sem duplicar linhas em "tenants", "units" ou "users"
      E quando "<tipo_payload>" for "divergente" o corpo em "application/problem+json" deve conter "code = IDEMPOTENCY_KEY_CONFLICT"

      Exemplos:
        | tipo_payload | status |
        | identico     | 200    |
        | divergente   | 409    |

    @http-contract @integration-db
    Cenário: CA-13 — Retry de POST /internal/v1/tenants/provision recupera falha parcial no IdP (DB_PROVISIONED -> COMPLETED) sem duplicidade
      Dado um registro em "provisioning_requests" com "Idempotency-Key: onb-partial-001" em estado "DB_PROVISIONED" (banco já commitado após falha simulada anterior do IdP) e o fake IdP agora saudável
      Quando reenvio POST para "/internal/v1/tenants/provision" com a mesma "Idempotency-Key: onb-partial-001"
      Então o status HTTP deve ser 200
      E o fake IdP deve receber os Custom Claims "{"tid","uid"}" correspondentes ao tenant já criado
      E "provisioning_requests" deve transicionar para "COMPLETED" mantendo exatamente 1 tenant e 1 usuário master no banco

    @http-contract @integration-db @security
    Cenário: CA-14 — Worker interno POST /internal/v1/tasks/send-email é idempotente via internal_idempotency_keys e rejeita conflito de payload
      Dado o worker interno "/internal/v1/tasks/send-email" conectado ao PostgreSQL real (pool "odontobit_provisioner") e ao fake "Mailer"
      Quando envio duas requisições POST idênticas para "/internal/v1/tasks/send-email" autenticadas com a mesma "Idempotency-Key: mail-invite-001" para "dra.ana@clinica.local" e em seguida uma 3ª requisição com a mesma "Idempotency-Key: mail-invite-001" e destinatário diferente
      Então as duas primeiras requisições devem responder 200 sem erro com apenas 1 registro em "internal_idempotency_keys" (status = "COMPLETED" e "response_body_json" sem o link temporário de senha)
      E o "Mailer" deve registrar exatamente 1 envio de e-mail para "dra.ana@clinica.local"
      E a 3ª requisição com payload divergente deve retornar status HTTP 409 em "application/problem+json" com "code = IDEMPOTENCY_KEY_CONFLICT"

  Regra: Segurança das rotas /internal/v1/*, consulta administrativa sem vazamento clínico e admin-cli

    @http-contract @security
    Esquema do Cenário: CA-15 — Autenticação interna bloqueia chamadas sem token, inválidas ou de Service Account não autorizada em /internal/v1/*
      Dado o servidor API configurado com verificador OIDC/IAM interno exigindo Service Account autorizada
      Quando envio uma requisição "<metodo>" para "<rota>" com credencial "<cenario_auth>"
      Então o status HTTP deve ser <status> em "application/problem+json"
      E o corpo deve conter "code = <codigo>"

      Exemplos:
        | metodo | rota                          | cenario_auth                   | status | codigo             |
        | GET    | /internal/v1/tenants          | sem_header_authorization       | 401    | AUTH_TOKEN_INVALID |
        | GET    | /internal/v1/tenants          | token_invalido_ou_expirado     | 401    | AUTH_TOKEN_INVALID |
        | GET    | /internal/v1/tenants          | service_account_nao_autorizada | 403    | PERMISSION_DENIED  |
        | POST   | /internal/v1/tenants/provision | sem_header_authorization       | 401    | AUTH_TOKEN_INVALID |
        | POST   | /internal/v1/tasks/send-email | service_account_nao_autorizada | 403    | PERMISSION_DENIED  |

    @http-contract @security
    Esquema do Cenário: CA-16 — POST /internal/v1/tenants/provision exige Idempotency-Key e justificativa reason de operador
      Dado o servidor API autenticado como operador interno autorizado "ops@odontobit.com"
      Quando envio POST para "/internal/v1/tenants/provision" omitindo "<campo_ausente>"
      Então o status HTTP deve ser 422 em "application/problem+json"
      E o corpo deve conter "code = VALIDATION_ERROR" indicando o campo "<campo_ausente>"

      Exemplos:
        | campo_ausente   |
        | Idempotency-Key |
        | reason          |

    @http-contract @integration-db @security
    Cenário: CA-17 — GET /internal/v1/tenants e GET /internal/v1/tenants/{tenantId} retornam apenas metadados administrativos e gravam auditoria
      Dado um tenant provisionado com plano "CONSULTORIO", "storage_used_bytes = 0", 1 unidade, 1 usuário master e 1 registro em "tenant_legal_acceptances"
      Quando envio GET autenticado como "ops@odontobit.com" para "/internal/v1/tenants" (listagem paginada) e em seguida GET para "/internal/v1/tenants/{tenantId}"
      Então ambas as chamadas devem retornar status HTTP 200 contendo "plan_code", "plan_limits", "storage_used_bytes = 0", "status", "country_code", "default_locale", "currency_code", "enabled_modules", contagens agregadas de usuários/unidades e status de aceites legais
      E nenhuma das respostas deve expor dados clínicos, cadastrais de pacientes ou lançamentos financeiros
      E "platform_admin_audit_logs" deve conter registros append-only de ambas as consultas com "operator_email = ops@odontobit.com"
      E uma consulta GET para "/internal/v1/tenants/{tenantId_inexistente}" deve retornar status HTTP 404 em "application/problem+json" com "code = NOT_FOUND"

    @http-contract @security
    Cenário: CA-18 — cmd/admin-cli executa provisionamento local (fluxo dev-seed) com Idempotency-Key determinístico sem vazar token
      Dado o servidor API de teste com autenticação interna local "LOCAL_INTERNAL_TOKEN=segredo-local-123" e fake IdP/Mailer ativos
      Quando executo "admin-cli tenants provision --country BR --locale pt-BR --currency BRL --timezone America/Sao_Paulo --plan CONSULTORIO --send-invite --email admin@clinica.local --reason dev-seed --idempotency-key dev-seed-local-01"
      Então o comando deve encerrar com código de saída 0 imprimindo "tenant_id", "unit_id" e "master_user_id"
      E nem "stdout" nem "stderr" devem conter "segredo-local-123"

    @unit @security
    Cenário: CA-19 — cmd/admin-cli recusa tenants provision sem flag --reason antes de chamar a API
      Dado a CLI "cmd/admin-cli" apontando para um servidor HTTP de teste que falha se receber qualquer requisição
      Quando executo "admin-cli tenants provision --country BR --locale pt-BR --currency BRL --email admin@clinica.local" sem a flag "--reason"
      Então o comando deve encerrar com código de saída diferente de 0 informando que "--reason" é obrigatório
      E nenhuma requisição HTTP deve ser enviada ao servidor
```

---

## 5. Definition of Done (DoD) e Evidência do Agente

### Verificação Automatizada
- [ ] Todos os cenários `CA-01..CA-19` implementados 1-para-1 como testes automatizados (ciclo *Contract → Red → Green* sem `t.Skip` nem enfraquecimento de asserções).
- [ ] Migration `services/api/migrations/00002_core_multi_tenant_foundation.sql` aplicada, revertida e reaplicada com sucesso (`goose up → down → up`) em PostgreSQL 16 real (`testcontainers-go`).
- [ ] `services/api/`: `sqlc generate && sqlc vet`, `golangci-lint run` (incluindo `depguard` sem violações), `go test -race ./...` e `go run ./cmd/openapi-gen --check` passam com saída `0`.
- [ ] Verificado por teste automatizado (`services/api/cmd/openapi-gen/main_test.go` e sobre `srv.API.OpenAPI().YAML()`) que rotas internas `/internal/v1/*` usam `Hidden: true` no Huma v2 e **não** vazam para `docs/api/openapi.yaml`.
- [ ] `make dev-seed` adicionado ao `Makefile` e validado localmente contra `docker compose` (`postgres` + `firebase-auth-emulator` + `mailpit`), sendo reexecutável de forma idempotente.
- [ ] `python3 .agents/skills/especificacao-odontobit/scripts/validar_especificacao.py --strict` passa com saída `0`.

### Evidência Obrigatória no Resumo do PR
- [ ] Resumo do diff de contrato: tabelas, policies RLS, triggers *append-only*, grants de `odontobit_app`/`odontobit_provisioner` em `00002_core_multi_tenant_foundation.sql` e confirmação de que `docs/api/openapi.yaml` permanece limpo de rotas internas.
- [ ] Tabela `CA-01..CA-19` → arquivo e nome exato do subteste (`Red` confirmado → `Green`).
- [ ] Log resumido com saída `0` de `sqlc generate && sqlc vet`, `golangci-lint run`, `go test -race ./...` e `go run ./cmd/openapi-gen --check`.
- [ ] **Guia de Revisão Go (HITL)** conforme Seção 6 de [services/api/AGENTS.md](../../../services/api/AGENTS.md) (ordem de leitura, pontos críticos de auditoria de RLS/grants/idempotência, explicação de trechos idiomáticos Go com paralelos em Java/C# e separação entre código gerado e escrito à mão).

---

## 6. Checklist de Validação Humana (HITL — 3 a 5 min)

- [ ] Revisar `services/api/migrations/00002_core_multi_tenant_foundation.sql` confirmando: (a) todas as 21 tabelas canônicas de `MOD-CORE` (incluindo `internal_idempotency_keys`), (b) `ENABLE` + `FORCE ROW LEVEL SECURITY` via `app_current_tenant_id()`, (c) 4 triggers *append-only* + `REVOKE UPDATE, DELETE` e (d) segregação estrita (`odontobit_provisioner` sem acesso a `api_idempotency_keys`, `tenant_sequences`, `user_sessions`, `rate_limit_buckets` nem futuras tabelas clínicas via `ALTER DEFAULT PRIVILEGES`, e `odontobit_app` sem acesso a `provisioning_requests`, `internal_idempotency_keys` e `platform_admin_audit_logs`).
- [ ] Conferir no diff do PR que **nenhum** endpoint `/api/v1/auth/*`, middleware de gates (`04-US-02-04a`), rota `PUT /internal/v1/tenants/{tenantId}/entitlements` (`05-US-01-02a`) ou código Flutter (`06-US-01-03a`) entrou fora do recorte.
- [ ] Com o ambiente local ativo (`make up && make db-migrate && make api-run`), executar `make dev-seed` duas vezes seguidas e confirmar: (a) 1ª execução cria o tenant (`201`) e entrega o link de convite no Mailpit (`http://localhost:8025`), (b) 2ª execução retorna idempotente (`200`) sem duplicar tenant/e-mail, e (c) `go run ./cmd/admin-cli tenants list` exibe apenas metadados administrativos.
- [ ] Conferir na tabela de rastreabilidade do PR e no **Guia de Revisão Go (HITL)** que todos os `CA-01..CA-19` têm testes reais em PostgreSQL (`testcontainers-go`) sem mocks de RLS ou asserções frouxas.
