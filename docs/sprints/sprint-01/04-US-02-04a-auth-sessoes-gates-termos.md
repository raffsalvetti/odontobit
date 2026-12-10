# `US-02-04a` — Autenticação Identity Platform, Sessões, Gates de Conformidade e Aceite de Termos/DPA

- **Fatia:** `US-02-04a` (História-mãe: `US-02-04`, `US-01-01` | Épico: `EP-02`, `EP-01` | Sprint 1 — Ordem `04/09`)
- **Branch sugerida:** `feat/us-02-04a-auth-sessoes-gates`
- **Commit base:** `feat(auth): add Identity Platform auth, sessions, compliance gates and legal acceptances (US-02-04)`
- **Módulos:** `MOD-CORE`
- **Rastreabilidade:** `RF-USR-003`, `RF-USR-004`, `RF-CLI-007`, `RF-LOC-003`, `RF-MOD-004`, `RF-AUD-001`, `RF-AUD-002`, `RF-PAC-009`, `RN-MOD-004`, `RN-MOD-006`, `RN-LOC-005`, `RN-PER-002`, `RN-PER-003`, `RN-AUD-001`, `RNF-SEG-001`, `RNF-SEG-002`, `RNF-SEG-004`, `ADR-0002`, `ADR-0003`, `ADR-0004`, `ADR-0007`, `ADR-0008`, `ADR-0009`
- **Documentos de referência:**
  - [Padrão Global de Execução por Fatias](../README.md)
  - [Backlog MVP — Núcleo, Pacientes e Agenda](../../mvp/02-backlog-mvp-nucleo-e-clinica.md)
  - [Especificação Funcional — Núcleo, Clínica, Usuários e Auditoria](../../especificacao-funcional/02-nucleo-clinica-usuarios-auditoria.md)
  - [ADR-0003 — Autenticação com Identity Platform, RBAC e Sessões](../../adr/0003-autenticacao-identity-platform-rbac-e-sessoes.md)
  - [ADR-0007 — Estratégia de Testes Automatizados e ATDD](../../adr/0007-estrategia-testes-tdd-e-isolamento.md)
  - [ADR-0009 — Operação SaaS, Mailer, Rate Limiting e Perfis de Infra](../../adr/0009-operacao-saas-mailer-rate-limiting-e-infra-piloto.md)
  - [Contratos de API REST (MVP)](../../arquitetura/contratos-api-mvp.md)
  - [Modelagem de Dados do MVP](../../arquitetura/modelo-de-dados-mvp.md)
  - [AGENTS.md — Backend Go](../../../services/api/AGENTS.md)

### Recorte Exato do PR
- **Pré-requisitos assumidos:**
  - `02-US-01-06a` (`CountryPack`, `localization.Registry` e `ClientLocalizationMetadata`).
  - `03-US-01-01a` (migrations core com `tenants`, `units`, `clinic_profiles`, `roles`, `role_permissions`, `users`, `user_units`, `user_sessions`, `tenant_entitlements`, `tenant_legal_acceptances`, `audit_logs`, `rate_limit_buckets`, `WithTenantTx` e pacote `internal/platform/idp`).
- **Entra nesta fatia:**
  - Cadeia determinística de middlewares HTTP de autenticação, sessão, gates transversais, módulo e RBAC em `services/api/internal/platform/` (`ADR-0003`):
    - `AuthMiddleware`: verificação de `Authorization: Bearer <ID_Token>` via adaptador plugável em `internal/platform/idp` (Identity Platform / Firebase Admin SDK, estendido nesta fatia com `VerifyIDToken`, `UpdatePassword` e `RevokeRefreshTokens`, compatível com Firebase Auth Emulator em `APP_ENV=local` e fake determinístico em testes), extraindo exclusivamente `firebase_uid`, `tid` e `uid` dos Custom Claims enxutos (`< 200B`) — rejeitando com `401 AUTH_TOKEN_INVALID`.
    - `AccessContextMiddleware` + interface `AccessContextStore` (implementação PostgreSQL direta no MVP sob `WithTenantTx`): validação imediata de `X-Session-Id` em `user_sessions` (rejeitando sessão ausente, revogada ou expirada por inatividade com `401 SESSION_REVOKED`, com *write-throttling* em `last_seen_at`), validação de `X-Unit-Id` contra `user_units`, carregamento de permissões efetivas (`roles` + `role_permissions`) e módulos efetivos (`tenant_entitlements`).
    - Gates transversais de segurança e conformidade na ordem estrita de precedência do `ADR-0003`: status de tenant (`PENDING_PAYMENT`/`SUSPENDED` → `403 TENANT_SUSPENDED`) e status de conta de usuário (`INACTIVE`/`SUSPENDED` → `403 PERMISSION_DENIED`), sessão ativa (`401 SESSION_REVOKED`), expiração opcional de senha (`403 PASSWORD_EXPIRED` — liberando apenas `GET /api/v1/auth/me`, `PUT /api/v1/auth/password` e `DELETE /api/v1/auth/sessions/current`), aceite pendente de Termos de Uso e DPA (`403 LEGAL_ACCEPTANCE_REQUIRED` — bloqueando todos os usuários do tenant e mantendo liberados `GET /api/v1/auth/me`, `GET/POST /api/v1/clinic/legal-acceptances`, logout e rotas `AllowInReadOnly` de exportação legal quando em `READ_ONLY`), e modo somente leitura (`403 TENANT_READ_ONLY` respeitando *allowlist* explícita `AllowInReadOnly` nos metadados Huma v2 — `RN-MOD-004`).
    - `RequireModule(code)` (`403 MODULE_DISABLED` — `RF-MOD-004`, estendendo `platformhttp.ProblemDetail` com `Module string \`json:"module,omitempty"\`` e base de módulo único evoluída com variante multi-módulo e filtragem RBAC na `05-US-01-02a`) e `RbacGuard` (*deny-by-default*, `403 PERMISSION_DENIED`, injetando `data_scope` e `can_view_clinical_data` no contexto — `RN-PER-002`, `RN-PER-003`).
  - Extensão de `internal/platform/config/config.go` e `.env.example` para configurar as versões e hashes SHA-256 vigentes de `TERMS_OF_USE` e `DPA` via `LEGAL_TERMS_VERSION`, `LEGAL_TERMS_SHA256`, `LEGAL_DPA_VERSION` e `LEGAL_DPA_SHA256` (com defaults determinísticos preenchidos em `LoadFromEnv` quando ausentes para preservar compatibilidade com os fixtures de `config_test.go`, validando formato SHA-256 hex de 64 caracteres em `Config.Validate()`, e reutilizando `firebase.google.com/go/v4` e `google.golang.org/api` já adicionadas ao `services/api/go.mod` na `03-US-01-01a`; **zero novas dependências em `go.mod`**).
  - *Nota de teste e registro OpenAPI:* rotas sintéticas `/api/v1/_test/*` usadas em `CA-11`, `CA-19`, `CA-20` e `CA-21` para provar middlewares de módulo, mutação e `AllowInReadOnly` devem ser registradas exclusivamente em arquivos `*_test.go`, nunca montadas em `cmd/api` nem exportadas por `cmd/openapi-gen`. Todas as rotas reais `/api/v1/*` desta fatia devem ser registradas incondicionalmente em `platformhttp.NewServer` (tolerando dependências `nil` quando `cmd/openapi-gen` invoca `ServerOptions{}`).
  - Endpoints Huma v2 em `/api/v1/auth/*`, `/api/v1/clinic/legal-acceptances` e `/internal/v1/audit/auth-events` (exportados em `docs/api/openapi.yaml`, exceto `/internal/v1/*` com `Hidden: true`):
    - `POST /api/v1/auth/sessions` (exceção de bootstrap sem `X-Session-Id`; `AllowInReadOnly: true`): exige `email_verified = true` no ID Token para qualquer usuário (`403 EMAIL_NOT_VERIFIED`), promove atomicamente `INVITED → ACTIVE` no 1º acesso (`activated_at`, `password_changed_at`, evento `USER_ACTIVATED`), cria sessão em `user_sessions`, registra `LOGIN` em `audit_logs` e retorna `session_id` + bootstrap completo (usuário, `tenant_status`, `password_expired`, `pending_legal_acceptances`, `plan_limits`, parâmetros regionais efetivos via `coalesce(unit, tenant)`, `user_preferred_locale`, `effective_ui_locale`, `localization` `ClientLocalizationMetadata` tipado no locale efetivo, `enabled_modules`, `permissions` e objeto `unit` com `id`, `name`, `clinic_name` e `inactivity_timeout_min`).
    - `GET /api/v1/auth/me`: retorna o mesmo shape atualizado de bootstrap de contexto da sessão (usuário, `tenant_status`, `password_expired`, `pending_legal_acceptances`, `plan_limits`, parâmetros regionais efetivos, `user_preferred_locale`, `effective_ui_locale`, `localization`, `enabled_modules`, `permissions` efetivas e objeto `unit`).
    - `DELETE /api/v1/auth/sessions/current` (`AllowInReadOnly: true`): encerra exclusivamente a sessão atual em `user_sessions` (sem derrubar outros dispositivos do usuário) e registra `LOGOUT` em `audit_logs`.
    - `PUT /api/v1/auth/password` (liberado em `PASSWORD_EXPIRED`; `AllowInReadOnly: true`): valida força contra baseline NIST SP 800-63B e `tenants.password_policy_json`, atualiza senha no Identity Platform, atualiza `users.password_changed_at = now()`, revoga demais sessões ativas em `user_sessions` + `RevokeRefreshTokens` no IdP e registra evento em `audit_logs`.
    - `GET /api/v1/clinic/legal-acceptances` e `POST /api/v1/clinic/legal-acceptances` (liberados em `LEGAL_ACCEPTANCE_REQUIRED`; `AllowInReadOnly: true`): consulta versões vigentes/histórico e grava aceite versionado *append-only* em `tenant_legal_acceptances` exclusivamente pelo Administrador da Clínica (`core:clinic:configure`), registrando auditoria.
    - `POST /internal/v1/audit/auth-events` (OIDC interno, pool `odontobit_provisioner`): persiste eventos `LOGIN_FAILED` e bloqueios por força bruta encaminhados do Cloud Audit Logs para e-mails cadastrados em `audit_logs`, sem vazar existência de e-mails inexistentes.
  - Proteção contra força bruta via `ratelimit.Limiter` (`429 RATE_LIMIT_EXCEEDED` + `Retry-After`) em `POST /api/v1/auth/sessions` e `PUT /api/v1/auth/password`.
- **Não entra nesta fatia:**
  - Migrations base do banco e `cmd/admin-cli` (entregues na `03-US-01-01a`).
  - Gestão dinâmica de módulos, grafo de dependências (`RF-MOD-002`) e cotas `403 PLAN_LIMIT_EXCEEDED` (entram na `05-US-01-02a`).
  - Telas Flutter de login, troca de senha, modal de aceite de Termos/DPA e bloqueio automático por inatividade na UI (entram na `06-US-01-03a`).
  - Fluxo público dedicado de recuperação de senha (*"Esqueci minha senha"*: `POST /public/v1/auth/password-reset` e `POST /public/v1/auth/password-reset/confirm`, critério 4 de `US-02-04` — entra na `09-US-02-04b`).
  - Painel de listagem/revogação remota de sessões de outros colaboradores (`GET /api/v1/sessions`, `POST /api/v1/sessions/{id}/revoke`, `POST /api/v1/sessions/revoke-all`) e consulta paginada de logs (`GET /api/v1/audit/logs`) (entram na Sprint 2 — `US-02-06` e `US-02-07`).

---

## 1. Objetivo

Entregar a fundação completa de autenticação, gestão do ciclo de vida da sessão, cadeia determinística de gates de conformidade (`TENANT_SUSPENDED`, `SESSION_REVOKED`, `PASSWORD_EXPIRED`, `LEGAL_ACCEPTANCE_REQUIRED`, `TENANT_READ_ONLY`), guardas `RequireModule` e `RbacGuard` (*deny-by-default*) e os endpoints `/api/v1/auth/*`, `/api/v1/clinic/legal-acceptances` e `/internal/v1/audit/auth-events`, assegurando validação imediata *server-side* no PostgreSQL com isolamento estrito via RLS e contrato OpenAPI 3.1 sem *drift*.

---

## 2. Regras de Negócio e Invariantes

- **Zero Trust e Custom Claims enxutos (`ADR-0003`, `RNF-SEG-001`):** `firebase_uid`, `tid` e `uid` vêm exclusivamente do ID Token validado (`VerifyIDToken`); nunca confiar em `tenant_id`, `user_id`, `role` ou `modules` vindos de body, query string ou headers. O único escopo aceito por header é `X-Unit-Id`, obrigatoriamente validado contra `user_units`.
- **Validação imediata *server-side* e *write-throttling* (`ADR-0003`, `RF-AUD-002`, `RF-CLI-007`, `RNF-SEG-004`):** toda rota protegida (exceto bootstrap `POST /api/v1/auth/sessions`) valida `X-Session-Id` em `user_sessions` (exigindo `revoked_at IS NULL`, `expires_at > now()` e inatividade dentro de `units.inactivity_timeout_min`). `user_sessions.last_seen_at` só é atualizado quando `now() - last_seen_at >= 2` a `5 minutos` (evitando pressão de WAL).
- **Ordem explícita de precedência dos gates (`ADR-0003`, `RN-MOD-004`, `RN-MOD-006`, `RF-USR-004`):** (1) tenant não `PENDING_PAYMENT`/`SUSPENDED` (`403 TENANT_SUSPENDED`) e conta de usuário ativa (`INACTIVE`/`SUSPENDED` → `403 PERMISSION_DENIED`) → (2) sessão ativa e dentro do timeout (`401 SESSION_REVOKED`) → (3) expiração opcional de senha (`403 PASSWORD_EXPIRED`) → (4) aceite de Termos de Uso e DPA pendente (`403 LEGAL_ACCEPTANCE_REQUIRED`, preservando rotas `AllowInReadOnly` de exportação legal quando em `READ_ONLY`) → (5) modo somente leitura (`403 TENANT_READ_ONLY`, liberando `GET`/`HEAD` e operações marcadas com `AllowInReadOnly: true`) → (6) `RequireModule` (`403 MODULE_DISABLED`) → (7) `RbacGuard` (*deny-by-default* `403 PERMISSION_DENIED` lido do PostgreSQL com efeito imediato — `RN-PER-002`, `RN-PER-003`).
- **Verificação de e-mail e promoção atômica `INVITED → ACTIVE` (`RF-USR-003`, `ADR-0003`):** `POST /api/v1/auth/sessions` exige `email_verified = true` no ID Token para **qualquer** usuário (inclusive `ACTIVE` pós-troca de e-mail), retornando `403 EMAIL_NOT_VERIFIED` caso contrário; quando `users.status = 'INVITED'`, promove atomicamente para `ACTIVE` gravando `activated_at = now()`, `password_changed_at = now()` e evento `USER_ACTIVATED` em `audit_logs`.
- **Bootstrap regional agnóstico (`RF-LOC-003`, `RN-LOC-005`, `ADR-0008`):** `POST /api/v1/auth/sessions` e `GET /api/v1/auth/me` resolvem parâmetros regionais por `coalesce(unit, tenant)` e serializam `localization` (`ClientLocalizationMetadata`) no locale efetivo `coalesce(user.preferred_locale, unit.locale, tenant.default_locale)` via `localization.Registry.Resolve(...)`.
- **Política de força de senha e revogação na troca (`RF-USR-004`, `ADR-0003`, `RNF-SEG-002`):** `PUT /api/v1/auth/password` valida baseline NIST SP 800-63B (mínimo 10 caracteres + complexidade) e `tenants.password_policy_json`, atualiza no IdP, grava `users.password_changed_at = now()`, revoga demais sessões em `user_sessions` + `RevokeRefreshTokens(firebase_uid)` no IdP, audita o evento e nunca grava senhas ou tokens em logs ou banco.
- **Aceite legal *append-only* exclusivo do Administrador (`RN-MOD-006`, `RN-AUD-001`):** `tenant_legal_acceptances` aceita apenas inserções validadas contra `document_version` e `document_sha256` vigentes configurados na plataforma, exigindo permissão `core:clinic:configure` (Administrador da Clínica) e gravando `accepted_by_user_id`, `ip_address` e `user_agent`.
- **Auditoria imutável e anti-enumeração (`RF-AUD-001`, `RN-AUD-001`, `ADR-0003`):** `LOGIN`, `USER_ACTIVATED`, `LOGOUT`, troca de senha, aceite de termos e `LOGIN_FAILED` (via `POST /internal/v1/audit/auth-events` para e-mails cadastrados) são gravados em `audit_logs`; tentativas com e-mails inexistentes não são persistidas em `audit_logs` nem vazam status de existência.

---

## 3. Casos de Borda Obrigatórios

1. **Primeiro acesso `INVITED → ACTIVE` vs. `email_verified = false`:** usuário `INVITED` com `email_verified = true` é promovido atomicamente (`CA-02`); tanto `INVITED` quanto `ACTIVE` com `email_verified = false` recebem `403 EMAIL_NOT_VERIFIED` sem criar sessão (`CA-03`).
2. **Write-throttling de `last_seen_at`:** requisições dentro da janela de throttling não executam `UPDATE` em `user_sessions`; requisições após a janela atualizam `last_seen_at` (`CA-05`).
3. **Logout isolado por dispositivo vs. expiração por inatividade:** `DELETE /api/v1/auth/sessions/current` revoga apenas a sessão corrente sem afetar outra sessão ativa do mesmo usuário e sem chamar `RevokeRefreshTokens` (`CA-06`); sessão acima de `units.inactivity_timeout_min` ou com `expires_at` vencido falha com `401 SESSION_REVOKED` (`CA-07`).
4. **Senha fraca e privacidade em logs:** `PUT /api/v1/auth/password` rejeita violações do baseline NIST / `tenants.password_policy_json` com `422 VALIDATION_ERROR` sem chamar o IdP e sem vazar a senha em `log/slog` (`CA-08`); troca válida atualiza `password_changed_at`, revoga demais sessões e audita (`CA-09`).
5. **Expiração opcional de senha e precedência estrita de gates:** com `PASSWORD_EXPIRED`, apenas `GET /api/v1/auth/me`, `PUT /api/v1/auth/password` e `DELETE /api/v1/auth/sessions/current` permanecem liberadas (`CA-10`); quando múltiplos gates incidem simultaneamente, a precedência `TENANT_SUSPENDED > SESSION_REVOKED > PASSWORD_EXPIRED > LEGAL_ACCEPTANCE_REQUIRED > TENANT_READ_ONLY` é respeitada, preservando rotas `AllowInReadOnly` de exportação legal quando `READ_ONLY` + termos pendentes (`CA-11`).
6. **Aceite de Termos/DPA inválido ou por não-Administrador:** versão/hash divergente dos documentos vigentes retorna `422 VALIDATION_ERROR` (`CA-14`); perfil sem `core:clinic:configure` (ex.: Recepcionista) recebe `403 PERMISSION_DENIED` (`CA-20`); aceite válido grava *append-only* com IP/User-Agent e audita (`CA-13`).
7. **Zero Trust em headers/claims e `X-Unit-Id` não autorizado:** `tenant_id`/`user_id`/`role`/`modules` injetados pelo cliente são ignorados em favor dos Custom Claims do JWT e do PostgreSQL (`CA-04`); `X-Unit-Id` sem vínculo em `user_units` ou pertencente a outro tenant retorna `403 PERMISSION_DENIED` (`CA-15`).
8. **Força bruta (`ratelimit.Limiter`) e `LOGIN_FAILED` anti-enumeração:** rajadas em `POST /api/v1/auth/sessions` e `PUT /api/v1/auth/password` retornam `429 RATE_LIMIT_EXCEEDED` com `Retry-After` (`CA-16`); `POST /internal/v1/audit/auth-events` grava `LOGIN_FAILED` apenas para e-mails existentes sem vazar enumeração para desconhecidos (`CA-17`).
9. **Matriz mínima de segurança HTTP (`ADR-0007`):** `401` sem token/sessão revogada (`CA-18`), `403 MODULE_DISABLED` (`CA-19`), `403 PERMISSION_DENIED` com efeito imediato no PostgreSQL e `403 LEGAL_ACCEPTANCE_REQUIRED` (`CA-20`), `403 TENANT_SUSPENDED` e `403 TENANT_READ_ONLY` com liberação `AllowInReadOnly` (`CA-21`), isolamento Tenant A vs. Tenant B em sessão e aceites legais (`CA-22`, `CA-23`) e conformidade OpenAPI 3.1 (`CA-24`).

---

## 4. Critérios de Aceite (Gherkin)

```gherkin
# language: pt
Funcionalidade: Autenticação Identity Platform, sessões imediatas, gates de conformidade e aceite de Termos/DPA
  Como plataforma segura e multi-tenant do OdontoBit
  Quero autenticar usuários via Identity Platform com validação imediata de sessão, gates de conformidade, RBAC deny-by-default e aceite versionado de Termos/DPA
  Para proteger o acesso a dados sensíveis da clínica com efeito imediato e rastreabilidade completa

  Regra: Bootstrap de sessão, ativação de convite (INVITED -> ACTIVE) e consulta /auth/me

    @http-contract @integration-db
    Cenário: CA-01 — POST /api/v1/auth/sessions cria sessão e retorna bootstrap regional e de segurança completo
      Dado um tenant "ACTIVE" com país "BR", moeda "BRL", "MOD-LOC-BR" habilitado e unidade padrão com locale "pt-BR"
      E um usuário "ACTIVE" com ID Token válido contendo "email_verified = true" e Custom Claims {"tid", "uid"}
      Quando o usuário envia POST para "/api/v1/auth/sessions" sem cabeçalho "X-Session-Id"
      Então o status HTTP deve ser 201
      E o corpo deve conter "session_id", "user", "tenant_status = ACTIVE", "password_expired = false", "pending_legal_acceptances", "plan_limits", "country_code = BR", "locale = pt-BR", "user_preferred_locale", "effective_ui_locale = pt-BR", "currency_code = BRL", "timezone", "localization" (ClientLocalizationMetadata tipado), "enabled_modules", "permissions" e "unit" (contendo "id", "name", "clinic_name" e "inactivity_timeout_min")
      E deve existir uma linha ativa em "user_sessions" e um registro "LOGIN" em "audit_logs" para a sessão criada

    @http-contract @integration-db @security
    Cenário: CA-02 — Primeiro acesso verificado promove usuário INVITED para ACTIVE atomicamente
      Dado um tenant "ACTIVE" e um usuário com status "INVITED", "activated_at" nulo e ID Token válido com "email_verified = true"
      Quando o usuário envia POST para "/api/v1/auth/sessions"
      Então o status HTTP deve ser 201 com "session_id" válido
      E o registro do usuário em "users" deve estar com status "ACTIVE", "activated_at" preenchido e "password_changed_at" preenchido
      E "audit_logs" deve conter os eventos "USER_ACTIVATED" e "LOGIN" para o usuário

    @http-contract @security
    Esquema do Cenário: CA-03 — Bootstrap exige email_verified = true para usuários INVITED e ACTIVE
      Dado um tenant "ACTIVE" e um usuário com status "<status_inicial>" cujo ID Token possui "email_verified = false"
      Quando o usuário envia POST para "/api/v1/auth/sessions"
      Então o status HTTP deve ser 403 em "application/problem+json" com "code = EMAIL_NOT_VERIFIED"
      E nenhuma sessão deve ser criada em "user_sessions" e o status do usuário deve permanecer "<status_inicial>"

      Exemplos:
        | status_inicial |
        | INVITED        |
        | ACTIVE         |

    @http-contract @integration-db @security
    Cenário: CA-04 — GET /api/v1/auth/me retorna contexto do JWT/PostgreSQL (ignorando spoofing) e ClientLocalizationMetadata no locale efetivo
      Dado um usuário "ACTIVE" autenticado do Tenant A com sessão ativa e "preferred_locale = en-US" em um tenant "BR" com "MOD-LOC-BR" habilitado
      Quando o usuário envia GET para "/api/v1/auth/me?tenant_id=0195c8a1-0000-7000-8000-999999999999&role=ADMIN" com "Authorization: Bearer <token>" e "X-Session-Id" válidos
      Então o status HTTP deve ser 200
      E o corpo deve refletir estritamente o "tid" e "uid" do ID Token (ignorando "tenant_id" e "role" da query string), retornando "user", "tenant_status", "password_expired", "pending_legal_acceptances", "plan_limits", "unit" (com "id", "name", "clinic_name" e "inactivity_timeout_min"), "enabled_modules", "permissions" lidas do PostgreSQL, "user_preferred_locale = en-US", "effective_ui_locale = en-US" e "localization" resolvido para o locale efetivo "en-US" (com fallback determinístico do CountryPack quando aplicável)

    @integration-db @http-contract
    Esquema do Cenário: CA-05 — Write-throttling de user_sessions.last_seen_at evita escritas excessivas no Cloud SQL
      Dado uma sessão ativa em "user_sessions" cujo "last_seen_at" foi gravado há <idade_segundos> segundos com janela de throttling de 180 segundos
      Quando o usuário envia GET para "/api/v1/auth/me" com a sessão válida
      Então o status HTTP deve ser 200
      E o campo "user_sessions.last_seen_at" deve ter comportamento "<esperado>"

      Exemplos:
        | idade_segundos | esperado     |
        | 30             | inalterado   |
        | 360            | atualizado   |

  Regra: Logout, expiração por inatividade e troca de senha com política configurável por tenant

    @http-contract @integration-db @security
    Cenário: CA-06 — DELETE /api/v1/auth/sessions/current revoga somente a sessão atual e grava LOGOUT
      Dado um usuário "ACTIVE" com duas sessões ativas distintas ("sessao-A" e "sessao-B") em "user_sessions"
      Quando o usuário envia DELETE para "/api/v1/auth/sessions/current" com "X-Session-Id: sessao-A"
      Então o status HTTP deve ser 204
      E apenas "sessao-A" deve ter "revoked_at" preenchido em "user_sessions", mantendo "sessao-B" ativa e sem invocar "RevokeRefreshTokens" no Identity Platform
      E "audit_logs" deve conter um registro "LOGOUT" vinculado à "sessao-A"

    @http-contract @security
    Esquema do Cenário: CA-07 — Sessão expirada por inatividade ou por expires_at retorna 401 SESSION_REVOKED
      Dado uma unidade com "inactivity_timeout_min = 30" e uma sessão do usuário em condição "<condicao>"
      Quando o usuário envia GET para "/api/v1/auth/me" com essa sessão
      Então o status HTTP deve ser 401 em "application/problem+json" com "code = SESSION_REVOKED"

      Exemplos:
        | condicao                              |
        | last_seen_at_ha_45_minutos            |
        | expires_at_no_passado                 |

    @unit @http-contract @security
    Esquema do Cenário: CA-08 — PUT /api/v1/auth/password rejeita senha fora da política sem chamar IdP nem vazar em logs
      Dado um tenant com "password_policy_json" exigindo mínimo de 10 caracteres, dígito e caractere especial
      E um logger "log/slog" capturando a saída em memória
      Quando o usuário autenticado envia PUT para "/api/v1/auth/password" com "new_password = <senha_invalida>"
      Então o status HTTP deve ser 422 em "application/problem+json" com "code = VALIDATION_ERROR"
      E o adaptador do Identity Platform não deve ter sido invocado
      E a saída do logger não deve conter "<senha_invalida>"

      Exemplos:
        | senha_invalida       |
        | Ab1!short            |
        | SenhaForteSemNumero! |
        | SenhaForte1234       |

    @http-contract @integration-db @security
    Cenário: CA-09 — PUT /api/v1/auth/password válido atualiza senha, renova password_changed_at, revoga demais sessões e audita
      Dado um usuário com senha vencida ("PASSWORD_EXPIRED") possuindo duas sessões ativas ("sessao-atual" e "sessao-outro-dispositivo")
      Quando o usuário envia PUT para "/api/v1/auth/password" com "X-Session-Id: sessao-atual" e uma nova senha compatível com "tenants.password_policy_json"
      Então o status HTTP deve ser 204
      E o Identity Platform deve registrar a atualização de senha e "RevokeRefreshTokens" para o "firebase_uid"
      E "users.password_changed_at" deve ser atualizado para o instante atual, liberando o gate "PASSWORD_EXPIRED"
      E "sessao-outro-dispositivo" deve ter "revoked_at" preenchido em "user_sessions" enquanto "sessao-atual" permanece válida
      E "audit_logs" deve conter o evento "PASSWORD_CHANGED" sem armazenar a senha em claro

  Regra: Ordem de precedência dos gates de conformidade e aceite versionado de Termos/DPA

    @http-contract @security
    Esquema do Cenário: CA-10 — Gate PASSWORD_EXPIRED bloqueia rotas operacionais e libera apenas me, password e logout
      Dado um tenant com "password_expiration_days = 90" e um usuário com "password_changed_at" há 120 dias
      Quando o usuário envia "<metodo>" para "<rota>" com token e sessão válidos
      Então o status HTTP deve ser <status> e o código RFC 9457 (quando erro) deve ser "<codigo>"

      Exemplos:
        | metodo | rota                                | status | codigo           |
        | GET    | /api/v1/clinic/legal-acceptances    | 403    | PASSWORD_EXPIRED |
        | GET    | /api/v1/auth/me                     | 200    |                  |
        | DELETE | /api/v1/auth/sessions/current       | 204    |                  |

    @http-contract @security
    Esquema do Cenário: CA-11 — Precedência determinística dos gates transversais conforme ADR-0003
      Dado um usuário com as condições simultâneas "<condicoes>"
      Quando envia "<metodo>" para "<rota>"
      Então o status HTTP deve ser <status> e o código RFC 9457 (quando erro) deve ser "<codigo>"

      Exemplos:
        | condicoes                                                | metodo | rota                                 | status | codigo                    |
        | tenant_SUSPENDED + sessao_revogada                       | GET    | /api/v1/auth/me                      | 403    | TENANT_SUSPENDED          |
        | sessao_revogada + senha_expirada                         | GET    | /api/v1/auth/me                      | 401    | SESSION_REVOKED           |
        | senha_expirada + termos_pendentes                        | GET    | /api/v1/clinic/legal-acceptances     | 403    | PASSWORD_EXPIRED          |
        | termos_pendentes + tenant_READ_ONLY                      | POST   | /api/v1/_test/operational-mutation   | 403    | LEGAL_ACCEPTANCE_REQUIRED |
        | termos_pendentes + tenant_READ_ONLY                      | POST   | /api/v1/_test/legal-export-allowlist | 200    |                           |
        | termos_pendentes + tenant_ACTIVE                         | DELETE | /api/v1/auth/sessions/current        | 204    |                           |

    @http-contract @integration-db @security
    Cenário: CA-12 — GET /api/v1/clinic/legal-acceptances lista documentos vigentes, pendências e histórico mesmo sob gate
      Dado um tenant em "READ_ONLY" com aceite pendente da versão vigente de "TERMS_OF_USE" e "DPA"
      Quando um usuário com permissão "core:clinic:view" envia GET para "/api/v1/clinic/legal-acceptances"
      Então o status HTTP deve ser 200
      E o corpo deve retornar os documentos vigentes ("TERMS_OF_USE" e "DPA") com "document_version", "document_sha256", lista de pendências e histórico atual de "tenant_legal_acceptances"

    @http-contract @integration-db @security
    Cenário: CA-13 — POST /api/v1/clinic/legal-acceptances grava aceite append-only do Administrador e audita
      Dado um tenant com aceite pendente da versão vigente de "TERMS_OF_USE" ("v1.0") e "DPA" ("v1.0")
      Quando o Administrador da Clínica ("core:clinic:configure") envia POST para "/api/v1/clinic/legal-acceptances" com as versões e hashes SHA-256 vigentes
      Então o status HTTP deve ser 201
      E "tenant_legal_acceptances" deve conter os registros com "accepted_by_user_id", "accepted_at", "ip_address", "user_agent" e "document_sha256"
      E "audit_logs" deve registrar o evento "LEGAL_ACCEPTED" sem permitir mutação posterior na tabela append-only

    @http-contract @security
    Esquema do Cenário: CA-14 — POST /api/v1/clinic/legal-acceptances rejeita versão ou SHA-256 divergentes
      Dado um tenant com versão vigente "v1.0" e hash SHA-256 oficial para "TERMS_OF_USE"
      Quando o Administrador envia POST para "/api/v1/clinic/legal-acceptances" com "document_version = <versao>" e "document_sha256 = <hash>"
      Então o status HTTP deve ser 422 em "application/problem+json" com "code = VALIDATION_ERROR"
      E nenhum registro novo deve ser inserido em "tenant_legal_acceptances"

      Exemplos:
        | versao | hash                                                             |
        | v0.9   | aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa |
        | v1.0   | 0000000000000000000000000000000000000000000000000000000000000000 |

  Regra: Zero Trust em claims/headers, proteção contra força bruta e auditoria de LOGIN_FAILED

    @http-contract @security
    Esquema do Cenário: CA-15 — Zero Trust rejeita X-Unit-Id não vinculado em user_units ou pertencente a outro tenant
      Dado um usuário autenticado vinculado exclusivamente à unidade "unit-A1" do Tenant A
      Quando o usuário envia GET para "/api/v1/auth/me" com cabeçalho "X-Unit-Id" apontando para "<unidade_alvo>"
      Então o status HTTP deve ser 403 em "application/problem+json" com "code = PERMISSION_DENIED"

      Exemplos:
        | unidade_alvo                       |
        | unidade_nao_vinculada_do_tenant_A  |
        | unidade_pertencente_ao_tenant_B    |

    @http-contract @security
    Esquema do Cenário: CA-16 — ratelimit.Limiter bloqueia rajadas abusivas em auth/sessions e auth/password com 429
      Dado o "ratelimit.Limiter" configurado com limite de teste baixo para "<rota>"
      Quando um cliente envia requisições consecutivas excedendo o limite em "<metodo>" "<rota>"
      Então a requisição excedente deve retornar status HTTP 429 em "application/problem+json"
      E o corpo deve conter "code = RATE_LIMIT_EXCEEDED" e a resposta deve incluir o cabeçalho "Retry-After"

      Exemplos:
        | metodo | rota                  |
        | POST   | /api/v1/auth/sessions |
        | PUT    | /api/v1/auth/password |

    @http-contract @integration-db @security
    Esquema do Cenário: CA-17 — POST /internal/v1/audit/auth-events exige OIDC interno e audita LOGIN_FAILED sem vazar enumeração
      Dado um tenant "ACTIVE" com o usuário cadastrado "dra.ana@clinica.local" e autenticação interna OIDC configurada
      Quando uma chamada com credencial "<credencial>" envia POST para "/internal/v1/audit/auth-events" com "email = <email>" e motivo "INVALID_PASSWORD"
      Então o status HTTP deve ser <status>
      E o número de eventos "LOGIN_FAILED" persistidos em "audit_logs" para esse evento deve ser <registros_audit>

      Exemplos:
        | credencial                     | email                      | status | registros_audit |
        | oidc_sa_autorizada             | dra.ana@clinica.local      | 202    | 1               |
        | oidc_sa_autorizada             | inexistente@externo.local  | 202    | 0               |
        | sem_token_oidc                 | dra.ana@clinica.local      | 401    | 0               |
        | service_account_nao_autorizada | dra.ana@clinica.local      | 403    | 0               |

  Regra: Matriz mínima de segurança HTTP (ADR-0007)

    @http-contract @security
    Esquema do Cenário: CA-18 — Matriz ADR-0007 (1/6): requisições sem token, com token inválido ou sessão revogada retornam 401
      Dado os endpoints protegidos "/api/v1/auth/sessions", "/api/v1/auth/me", "/api/v1/auth/password", "/api/v1/auth/sessions/current" e "/api/v1/clinic/legal-acceptances"
      Quando uma requisição "<metodo>" para "<rota>" é enviada com credencial no estado "<estado_credencial>"
      Então o status HTTP deve ser 401 em "application/problem+json" com "code = <codigo>"

      Exemplos:
        | metodo | rota                              | estado_credencial          | codigo             |
        | POST   | /api/v1/auth/sessions             | sem_authorization          | AUTH_TOKEN_INVALID |
        | POST   | /api/v1/auth/sessions             | token_invalido_ou_expirado | AUTH_TOKEN_INVALID |
        | GET    | /api/v1/auth/me                   | sem_authorization          | AUTH_TOKEN_INVALID |
        | GET    | /api/v1/auth/me                   | token_invalido_ou_expirado | AUTH_TOKEN_INVALID |
        | GET    | /api/v1/auth/me                   | sem_header_x_session_id    | SESSION_REVOKED    |
        | GET    | /api/v1/auth/me                   | sessao_revogada_no_banco   | SESSION_REVOKED    |
        | PUT    | /api/v1/auth/password             | sem_authorization          | AUTH_TOKEN_INVALID |
        | PUT    | /api/v1/auth/password             | sessao_revogada_no_banco   | SESSION_REVOKED    |
        | DELETE | /api/v1/auth/sessions/current     | sem_authorization          | AUTH_TOKEN_INVALID |
        | DELETE | /api/v1/auth/sessions/current     | sessao_revogada_no_banco   | SESSION_REVOKED    |
        | GET    | /api/v1/clinic/legal-acceptances  | sem_authorization          | AUTH_TOKEN_INVALID |
        | GET    | /api/v1/clinic/legal-acceptances  | sessao_revogada_no_banco   | SESSION_REVOKED    |
        | POST   | /api/v1/clinic/legal-acceptances  | sem_authorization          | AUTH_TOKEN_INVALID |
        | POST   | /api/v1/clinic/legal-acceptances  | sessao_revogada_no_banco   | SESSION_REVOKED    |

    @http-contract @modular
    Cenário: CA-19 — Matriz ADR-0007 (2/6): RequireModule bloqueia rota de módulo desativado com 403 MODULE_DISABLED
      Dado um tenant "ACTIVE" com o módulo "MOD-FIN" desativado em "tenant_entitlements" e um usuário Administrador autenticado
      Quando o usuário envia requisição para uma rota protegida registrada sob o módulo "MOD-FIN"
      Então o status HTTP deve ser 403 em "application/problem+json"
      E o corpo deve conter "code = MODULE_DISABLED" e "module = MOD-FIN"

    @http-contract @security
    Esquema do Cenário: CA-20 — Matriz ADR-0007 (3/6): RbacGuard deny-by-default (efeito imediato) e gate de Termos retornam 403
      Dado um tenant "ACTIVE" e um usuário autenticado no cenário de autorização "<cenario_authz>"
      Quando o usuário envia "<metodo>" para "<rota>"
      Então o status HTTP deve ser 403 em "application/problem+json" com "code = <codigo>"

      Exemplos:
        | cenario_authz                                          | metodo | rota                               | codigo                    |
        | usuario_status_INACTIVE                                | GET    | /api/v1/auth/me                    | PERMISSION_DENIED         |
        | usuario_status_SUSPENDED                               | POST   | /api/v1/auth/sessions              | PERMISSION_DENIED         |
        | recepcionista_sem_core_clinic_configure                | POST   | /api/v1/clinic/legal-acceptances   | PERMISSION_DENIED         |
        | permissao_removida_imediatamente_em_role_permissions   | GET    | /api/v1/clinic/legal-acceptances   | PERMISSION_DENIED         |
        | termos_dpa_pendentes_em_rota_operacional               | POST   | /api/v1/_test/operational-mutation | LEGAL_ACCEPTANCE_REQUIRED |

    @http-contract @security
    Esquema do Cenário: CA-21 — Matriz ADR-0007 (4/6): TENANT_SUSPENDED bloqueia acesso e TENANT_READ_ONLY respeita allowlist AllowInReadOnly
      Dado um tenant no status "<status_tenant>" com usuário Administrador autenticado e Termos/DPA aceitos
      Quando o usuário envia "<metodo>" para "<rota>"
      Então o status HTTP deve ser <status> e o código RFC 9457 (quando erro) deve ser "<codigo>"

      Exemplos:
        | status_tenant   | metodo | rota                                 | status | codigo           |
        | PENDING_PAYMENT | POST   | /api/v1/auth/sessions                | 403    | TENANT_SUSPENDED |
        | SUSPENDED       | GET    | /api/v1/auth/me                      | 403    | TENANT_SUSPENDED |
        | READ_ONLY       | POST   | /api/v1/_test/operational-mutation   | 403    | TENANT_READ_ONLY |
        | READ_ONLY       | POST   | /api/v1/auth/sessions                | 201    |                  |
        | READ_ONLY       | GET    | /api/v1/auth/me                      | 200    |                  |
        | READ_ONLY       | DELETE | /api/v1/auth/sessions/current        | 204    |                  |
        | READ_ONLY       | PUT    | /api/v1/auth/password                | 204    |                  |
        | READ_ONLY       | POST   | /api/v1/clinic/legal-acceptances     | 201    |                  |
        | READ_ONLY       | POST   | /api/v1/_test/legal-export-allowlist | 200    |                  |

    @http-contract @integration-db @security
    Cenário: CA-22 — Matriz ADR-0007 (5/6 — sessão): isolamento multi-tenant bloqueia uso de X-Session-Id de outro tenant
      Dado dois tenants distintos ("Tenant A" e "Tenant B") com usuários e sessões ativas em "user_sessions"
      Quando um usuário autenticado do "Tenant A" envia GET "/api/v1/auth/me" usando o "X-Session-Id" pertencente ao "Tenant B"
      Então o status HTTP deve ser 401 em "application/problem+json" com "code = SESSION_REVOKED" sem vazar metadados do "Tenant B"

    @http-contract @integration-db @security
    Cenário: CA-23 — Matriz ADR-0007 (5/6 — dados): GET /api/v1/clinic/legal-acceptances isola aceites entre tenants via RLS
      Dado dois tenants distintos ("Tenant A" e "Tenant B") com aceites legais próprios registrados em "tenant_legal_acceptances"
      Quando um usuário autenticado do "Tenant A" consulta GET "/api/v1/clinic/legal-acceptances" com sua própria sessão válida
      Então o status HTTP deve ser 200
      E a lista de histórico retornada deve conter exclusivamente registros do "Tenant A" sem qualquer registro do "Tenant B"

    @http-contract
    Cenário: CA-24 — Matriz ADR-0007 (6/6): contrato OpenAPI 3.1 sem drift e validação 422 para payloads inválidos
      Dado os endpoints de autenticação e aceites legais registrados no Huma v2 e exportados em "docs/api/openapi.yaml"
      Quando uma requisição POST com payload inválido (campos obrigatórios ausentes) é enviada para "/api/v1/clinic/legal-acceptances"
      Então o status HTTP deve ser 422 em "application/problem+json" com "code = VALIDATION_ERROR"
      E o arquivo "docs/api/openapi.yaml" deve passar sem drift em "go run ./cmd/openapi-gen --check" contendo os schemas tipados das rotas "/api/v1/auth/*" e "/api/v1/clinic/legal-acceptances" e sem expor "/internal/v1/audit/auth-events" nem rotas "_test/*"
```

---

## 5. Definition of Done (DoD) e Evidência do Agente

### Verificação Automatizada
- [ ] Todos os cenários `CA-01..CA-24` implementados 1-para-1 como testes automatizados (ciclo *Contract → Red → Green* sem `t.Skip` nem enfraquecimento de asserções), utilizando PostgreSQL real via `testcontainers-go` para validação de RLS, `user_sessions`, `tenant_legal_acceptances` e `audit_logs`.
- [ ] Cadeia de middlewares (`AuthMiddleware`, `AccessContextMiddleware` + `AccessContextStore`, `RequireModule`, `RbacGuard`) e *allowlist* `AllowInReadOnly` implementados sem confiar em claims/headers de autorização do cliente e sem hardcode de país.
- [ ] Endpoints `POST /api/v1/auth/sessions`, `GET /api/v1/auth/me`, `DELETE /api/v1/auth/sessions/current`, `PUT /api/v1/auth/password` e `GET/POST /api/v1/clinic/legal-acceptances` implementados e exportados em `docs/api/openapi.yaml`; `POST /internal/v1/audit/auth-events` implementado no Huma v2 com `Hidden: true` (ausente de `docs/api/openapi.yaml`).
- [ ] `services/api/`: `sqlc generate && sqlc vet`, `golangci-lint run`, `go test -race ./...` e `go run ./cmd/openapi-gen --check` passam com saída `0`.
- [ ] `python3 .agents/skills/especificacao-odontobit/scripts/validar_especificacao.py --strict` passa com saída `0`.

### Evidência Obrigatória no Resumo do PR
- [ ] Resumo do diff de contrato em `docs/api/openapi.yaml` (rotas `/api/v1/auth/*`, `/api/v1/clinic/legal-acceptances`, DTOs de bootstrap com `ClientLocalizationMetadata` e campo opcional `module` em `ProblemDetail`, confirmando ausência de `/internal/v1/audit/auth-events`).
- [ ] Tabela `CA-01..CA-24` → arquivo e nome exato do subteste (`Red` confirmado antes da lógica → `Green` ao final).
- [ ] Saída verde de `sqlc generate && sqlc vet`, `golangci-lint run`, `go test -race ./...` e `go run ./cmd/openapi-gen --check`.
- [ ] **Guia de Revisão Go (HITL)** conforme Seção 6 de [services/api/AGENTS.md](../../../services/api/AGENTS.md).

---

## 6. Checklist de Validação Humana (HITL — 3 a 5 min)

- [ ] Conferir no diff que nenhum arquivo de gestão dinâmica de módulos/limites (`05-US-01-02a`), telas Flutter (`06-US-01-03a`) ou painel de sessões de terceiros (Sprint 2) entrou fora do recorte.
- [ ] Revisar a ordem exata da cadeia de middlewares (`AuthMiddleware` → `AccessContextMiddleware` com precedência dos 5 gates → `RequireModule` → `RbacGuard`) confirmando que rotas `AllowInReadOnly` de exportação legal não ficam bloqueadas por `LEGAL_ACCEPTANCE_REQUIRED` quando em `READ_ONLY`.
- [ ] Com o ambiente local ativo (`docker compose up -d postgres firebase-auth-emulator mailpit && make api-run`), obter um ID Token no Firebase Auth Emulator e executar `POST /api/v1/auth/sessions`, `GET /api/v1/auth/me`, `POST /api/v1/clinic/legal-acceptances` e `DELETE /api/v1/auth/sessions/current`, confirmando `401 SESSION_REVOKED` imediato após logout.
- [ ] Conferir na tabela de rastreabilidade do PR que todos os 24 cenários `CA-01..CA-24` possuem teste correspondente sem `t.Skip` nem asserções frouxas, e validar o **Guia de Revisão Go (HITL)** entregue no PR.
