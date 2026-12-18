# `US-02-04b` — Fluxo Dedicado de Recuperação de Senha ("Esqueci minha senha")

- **Fatia:** `US-02-04b` (História-mãe: `US-02-04` *(critério 4)* | Épico: `EP-02` | Sprint 1 — Ordem `09/09`)
- **Branch sugerida:** `feat/us-02-04b-recuperacao-senha`
- **Commit base:** `feat(auth): add dedicated password reset flow with Identity Platform oobCode, Mailer and Manager UI (US-02-04)`
- **Módulos:** `MOD-CORE`
- **Pré-requisitos assumidos:** `03-US-01-01a` (schema núcleo `users`, `tenants`, `units`, `user_sessions`, `audit_logs`, `rate_limit_buckets`, `internal_idempotency_keys`, `LayeredLimiter`, `idp.AdminClient`, `tasks.Enqueuer` → `POST /internal/v1/tasks/send-email` → `mailer.Mailer` e pools isolados `odontobit_app` / `odontobit_provisioner`), `04-US-02-04a` (validador de política de senha NIST SP 800-63B + `tenants.password_policy_json`, revogação de `user_sessions` e auditoria de autenticação) e `06-US-01-03a` (shell modular Flutter, `GoRouter`, `/login`, `Dio`/RFC 9457, `swagger_parser` e `.arb` `pt_BR`).
- **Rastreabilidade:** `RF-USR-004`, `RF-AUD-001`, `RF-AUD-002`, `RF-LOC-001`, `RF-LOC-003`, `RN-MOD-004`, `RN-MOD-006`, `RN-AUD-001`, `RNF-SEG-001`, `RNF-SEG-002`, `RNF-SEG-004`, `RNF-USA-001`, `RNF-USA-003`, `US-02-04`, `US-02-06`, `ADR-0002`, `ADR-0003`, `ADR-0004`, `ADR-0006`, `ADR-0007`, `ADR-0008`, `ADR-0009`
- **Documentos de referência:**
  - [Padrão Global de Execução por Fatias](../README.md)
  - [Backlog MVP — Núcleo, Pacientes e Agenda (`US-02-04`, `US-02-06`)](../../mvp/02-backlog-mvp-nucleo-e-clinica.md)
  - [Especificação Funcional — Núcleo, Clínica, Usuários e Auditoria](../../especificacao-funcional/02-nucleo-clinica-usuarios-auditoria.md)
  - [ADR-0002 — Multi-Tenancy PostgreSQL + RLS](../../adr/0002-multi-tenancy-postgresql-rls.md)
  - [ADR-0003 — Autenticação com Identity Platform, RBAC e Sessões](../../adr/0003-autenticacao-identity-platform-rbac-e-sessoes.md)
  - [ADR-0006 — Frontend Flutter Web Modular](../../adr/0006-frontend-flutter-web-modular-riverpod-gorouter.md)
  - [ADR-0007 — Estratégia de Testes Automatizados e ATDD](../../adr/0007-estrategia-testes-tdd-e-isolamento.md)
  - [ADR-0009 — Operação SaaS, Mailer, Rate Limiting e Perfis de Infra](../../adr/0009-operacao-saas-mailer-rate-limiting-e-infra-piloto.md)
  - [Contratos de API REST (MVP)](../../arquitetura/contratos-api-mvp.md)
  - [Modelagem de Dados do MVP](../../arquitetura/modelo-de-dados-mvp.md)
  - [AGENTS.md — Backend Go](../../../services/api/AGENTS.md)
  - [AGENTS.md — Frontend Flutter](../../../apps/manager/AGENTS.md)

### Recorte Exato do PR
- **Entra nesta fatia:**
  - **Backend Go (`services/api/` — sem novas migrations):**
    - Reutilização da interface `internal/platform/idp.ActionLinkAdminClient.GeneratePasswordResetLinkWithURL(ctx, email, continueURL)` já entregue na Onda 0 (mantendo `idp.AdminClient` intacta sem quebrar `fakeIDPClient` do provisionamento) e adição de contrato dedicado de recuperação de senha em `internal/platform/idp` (`VerifyPasswordResetCode(ctx, oobCode) (PasswordResetVerification, error)` retornando `Email` e `RequestType`, e `ConfirmPasswordReset(ctx, oobCode, newPassword) error` sobre a Identity Toolkit REST API `accounts:resetPassword` usando `net/http` stdlib — **zero novas dependências em `services/api/go.mod`** — + fake determinístico *in-memory*), bem como interface segregada **`PasswordResetService`** em `internal/platform/auth/types.go` (mesmo padrão de `LegalService`, sem alterar `AuthService` para preservar `spyAuthService` em `auth_regression_test.go`), além da injeção de `idp.ActionLinkAdminClient` (e cliente de reset), `tasks.Enqueuer` e `ManagerBaseURL string` em `coreauth.ServiceDeps` (reutilizando `idp.AuthClient.RevokeRefreshTokens` da `04-US-02-04a` e `APP_MANAGER_BASE_URL` já existente em `internal/platform/config/config.go` + `.env.example`, validando `APP_MANAGER_BASE_URL != ""` fora de `local`), estendendo `config.go` + `.env.example` com `FIREBASE_WEB_API_KEY` (com validação *fail-fast* de `FIREBASE_WEB_API_KEY` avaliada **após** as checagens `ErrUnsafeLocalCfg` quando `APP_ENV != "local"`, valor default não vazio quando `FIREBASE_AUTH_EMULATOR_HOST` estiver ativo em `APP_ENV=local`, pois a Identity Toolkit REST API no emulador exige `?key=<non-empty>`, e **atualização expressamente autorizada** de `baseProductionEnv()` em `services/api/internal/platform/config/config_test.go`). Todas as rotas públicas desta fatia devem ser registradas incondicionalmente em `platformhttp.NewServer` (tolerando dependências `nil` quando `cmd/openapi-gen` invoca `ServerOptions{}` e expondo limites configuráveis em `ServerOptions` para `CA-04`/`CA-10`), falhando fechado (`501`/`503`) em requisições reais quando `TaskEnqueuer == nil` fora de `APP_ENV=local` antes da `US-01-05b` (nunca retornar `202` silenciosamente sem enfileirar e-mail), e cada disparo de e-mail via `tasks.Enqueuer` deve usar `IdempotencyKey` único por solicitação (UUID).
    - Endpoint público Huma v2 `POST /public/v1/auth/password-reset` (exportado em `docs/api/openapi.yaml`):
      - Rate limiting via `LayeredLimiter` por IP/sub-rede **e** (no handler, após parse/validação do body JSON para preservar `422` em `CA-03` e **antes** de qualquer consulta ao banco) por hash `SHA-256` do e-mail normalizado (`429 RATE_LIMIT_EXCEEDED` + `Retry-After`).
      - Resolução restrita (*read-only*) de `(tenant_id, default_unit_id, user_id, full_name, role_code, firebase_uid, status, locale_efetivo)` no pool de controle `odontobit_provisioner` (mesmo padrão de `POST /internal/v1/audit/auth-events`, zero acesso a `user_sessions` ou tabelas clínicas/financeiras).
      - Para `users.status = 'ACTIVE'` e `tenants.status IN ('ACTIVE', 'GRACE_PERIOD', 'READ_ONLY')`: gera o código de uso único via `ActionLinkAdminClient.GeneratePasswordResetLinkWithURL`, **extrai o query param `oobCode` da URL do *action handler* retornada pelo Firebase Admin SDK / Auth Emulator** (`/__/auth/action?...` ou `/emulator/action?...`) e compõe explicitamente o link final `<APP_MANAGER_BASE_URL>/auth/reset-password?oobCode=<url.QueryEscape(oobCode)>` para o corpo do e-mail (garantindo funcionamento idêntico no Mailpit + Auth Emulator local e em produção), enfileira e-mail localizado (`coalesce(user.preferred_locale, unit.locale, tenant.default_locale)`) via `tasks.Enqueuer` → `POST /internal/v1/tasks/send-email` → `mailer.Mailer` (sem gravar link em logs ou `response_body_json`) e grava `PASSWORD_RESET_REQUESTED` em `audit_logs` sob `WithTenantTx(tenant_id)` no pool **`odontobit_app`** (mantendo `odontobit_provisioner` estritamente *read-only* nas rotas `/public/v1/*`).
      - Resposta **anti-enumeração** constante **`202 Accepted`** com corpo idêntico para e-mails existentes, inexistentes, usuários inativos/convidados ou tenants suspensos.
    - Endpoint público Huma v2 `POST /public/v1/auth/password-reset/confirm` (exportado em `docs/api/openapi.yaml`):
      - Rate limiting via `LayeredLimiter` por IP/sub-rede (`429 RATE_LIMIT_EXCEEDED` + `Retry-After`).
      - Recebe `oob_code` e `new_password` exclusivamente no corpo JSON (nunca em query string; evitar tags Huma `minLength:"1"`/`required` em `oob_code` que convertam código vazio em `422`, garantindo `400 PASSWORD_RESET_TOKEN_INVALID` conforme `contratos-api-mvp.md`), verifica `oob_code` via `VerifyPasswordResetCode` (validando `RequestType == "PASSWORD_RESET"` quando retornado pelo IdP) e usa o `Email` retornado em consulta *read-only* no pool `odontobit_provisioner` para carregar `(tenant_id, user_id, default_unit_id, full_name, role_code, firebase_uid, user.status, tenants.status, tenants.password_policy_json, locale_efetivo)` antes de validar a política de senha e abrir `WithTenantTx` — mapeando código ausente/inválido/expirado/usado, `USER_DISABLED`, usuário ausente no PostgreSQL ou conta/tenant inelegíveis para RFC 9457 `400 PASSWORD_RESET_TOKEN_INVALID`.
      - Valida `new_password` contra baseline NIST SP 800-63B + `tenants.password_policy_json` (reutilizando o validador de `04-US-02-04a`) **antes** de consumir o `oob_code` (`422 VALIDATION_ERROR` em senha fraca, preservando o link para nova tentativa e sem vazar senha/código em `log/slog`).
      - Consome atomicamente o `oob_code` via `ConfirmPasswordReset` (uso único garantido pelo Identity Platform — mapeando corrida simultânea `INVALID_OOB_CODE`/`EXPIRED_OOB_CODE` para `400 PASSWORD_RESET_TOKEN_INVALID` em vez de `500`) e chama `RevokeRefreshTokens(firebase_uid)`.
      - Executa sob `WithTenantTx(tenant_id)` no pool **`odontobit_app`** (RLS ativo): atualiza `users.password_changed_at = now()`, revoga **todas** as linhas ativas em `user_sessions` do usuário e grava evento `PASSWORD_RESET` em `audit_logs`.
      - Enfileira e-mail localizado de notificação de segurança (*"Sua senha foi redefinida"*) via `tasks.Enqueuer` → `POST /internal/v1/tasks/send-email` → `mailer.Mailer` e responde **`204 No Content`**.
    - Templates de e-mail transacional localizados (recuperação de senha e notificação de senha redefinida) na camada `internal/platform/mailer` (sem hardcode de país/idioma fixo no núcleo).
  - **Frontend Flutter (`apps/manager/` — cliente Dart regenerado via `swagger_parser` + `build_runner`):**
    - Ação localizada *"Esqueci minha senha"* na tela `/login` navegando para `/forgot-password` (sem acoplar ao fluxo de submit de login).
    - Rotas públicas no `GoRouter` (isentas de redirecionamento para `/login`, sem loop):
      - `/forgot-password`: formulário de e-mail consumindo `POST /public/v1/auth/password-reset` (via cliente `Retrofit` gerado em `lib/generated/`), exibindo confirmação genérica anti-enumeração em `202` e tratamento tipado de `429 RATE_LIMIT_EXCEEDED` (`Retry-After`).
      - `/auth/reset-password` (`?oobCode=...`): tela de definição da nova senha com confirmação de campo, enviando `oob_code` e `new_password` exclusivamente no corpo de `POST /public/v1/auth/password-reset/confirm`, tratando `400 PASSWORD_RESET_TOKEN_INVALID` (ou ausência de `oobCode` na URL) com CTA para `/forgot-password`, `422 VALIDATION_ERROR` mantendo o usuário no formulário e `204` com confirmação e CTA para `/login`.
    - Mapeamento tipado de `400 PASSWORD_RESET_TOKEN_INVALID` no interceptor Dio/RFC 9457, preservação de `<meta name="referrer" content="no-referrer">` em `apps/manager/web/index.html` e `Referrer-Policy: no-referrer` em `apps/manager/firebase.json` (já entregues na Onda 0) e 100% das strings externalizadas em `.arb` (`pt_BR`).
- **Não entra nesta fatia:**
  - Novas tabelas ou migrations PostgreSQL (reutiliza integralmente o schema de `00002_core_multi_tenant_foundation.sql` entregue na `03-US-01-01a`).
  - Troca de senha autenticada (`PUT /api/v1/auth/password`) e gate `PASSWORD_EXPIRED` (entregues em `04-US-02-04a` e `06-US-01-03a`).
  - Ativação de convite de usuário `INVITED` via endpoint dedicado `POST /public/v1/auth/invite/confirm` (respeitando `tenants.password_policy_json` via `/auth/activate-invite`, sem reutilizar `/auth/reset-password`, que é estrito a usuários `ACTIVE`), reenvio administrativo de convite (`POST /api/v1/users/{id}/resend-invite`) e tela de consulta de `audit_logs` (UI de gestão de equipe e logs entram na Sprint 2 — `US-02-03` e `US-02-06`).
  - Adaptador `Mailer` de produção Resend com Secret Manager e SPF/DKIM/DMARC (diferido formalmente para `US-01-05b` na Sprint 5).

---

## 1. Objetivo

Entregar o fluxo ponta a ponta de recuperação de senha (*"Esqueci minha senha"*) completamente desacoplado do fluxo de login — combinando geração/consumo de token `oob_code` de expiração curta e uso único gerenciado pelo Identity Platform com orquestração no backend Go (anti-enumeração, rate limiting distribuído, `Mailer` localizado, política de senha por tenant, revogação imediata de sessões sob RLS e auditoria `RF-AUD-001`) e telas dedicadas no Flutter Web (`/forgot-password` e `/auth/reset-password`), fechando integralmente o critério 4 de `US-02-04` na Sprint 1.

---

## 2. Regras de Negócio e Invariantes

- **Anti-enumeração estrita (`US-02-04`, `RNF-SEG-004`, `ADR-0003`):** `POST /public/v1/auth/password-reset` retorna sempre **`202 Accepted`** com corpo idêntico para e-mails cadastrados, inexistentes, usuários `INVITED`/`INACTIVE`/`SUSPENDED` ou tenants `PENDING_PAYMENT`/`SUSPENDED`. O rate limit por hash do e-mail é avaliado **antes** de consultar o PostgreSQL para nunca diferenciar e-mails existentes de inexistentes.
- **Token de uso único e expiração gerenciados pelo Identity Platform (`US-02-04` item 4, `ADR-0003`):** o código `oob_code` é gerado via `ActionLinkAdminClient.GeneratePasswordResetLinkWithURL`, verificado via `VerifyPasswordResetCode` e consumido atomicamente via `ConfirmPasswordReset`. Tentativa de reuso, código expirado, malformado ou pertencente a usuário/tenant inelegível retorna `400 PASSWORD_RESET_TOKEN_INVALID`.
- **Política de senha do tenant verificada antes do consumo (`RF-USR-004`, `RNF-SEG-002`, `ADR-0003`):** `POST /public/v1/auth/password-reset/confirm` valida `new_password` contra baseline NIST SP 800-63B + `tenants.password_policy_json` **antes** de invocar `ConfirmPasswordReset`; falhas retornam `422 VALIDATION_ERROR` preservando o `oob_code` válido para a próxima tentativa do usuário.
- **Compatibilidade com `READ_ONLY` e `GRACE_PERIOD` (`RN-MOD-004`, `ADR-0003`):** usuários `ACTIVE` de tenants em `ACTIVE`, `GRACE_PERIOD` ou `READ_ONLY` mantêm direito à recuperação de senha (garantindo acesso a consultas e exportação legal de prontuários em `READ_ONLY`); tenants `PENDING_PAYMENT`/`SUSPENDED` e usuários não `ACTIVE` são silenciosamente ignorados na solicitação (`202`) e rejeitados na confirmação (`400 PASSWORD_RESET_TOKEN_INVALID`).
- **Segregação de pools e isolamento RLS (`RNF-SEG-001`, `RN-MOD-006`, `ADR-0002`):** o pool `odontobit_provisioner` é usado exclusivamente para lookup *read-only* de controle por e-mail (`users`/`tenants`/`units`), sem nunca receber privilégio sobre `user_sessions`, `rate_limit_buckets` ou tabelas clínicas. A gravação de `PASSWORD_RESET_REQUESTED` e `PASSWORD_RESET` em `audit_logs`, a atualização de `users.password_changed_at = now()` e a revogação de **todas** as linhas ativas em `user_sessions` executam obrigatoriamente via `odontobit_app` sob `WithTenantTx(tenant_id)`.
- **Revogação global pós-redefinição e auditoria imutável (`RF-AUD-001`, `RF-AUD-002`, `RN-AUD-001`, `ADR-0003`):** toda confirmação bem-sucedida invoca `RevokeRefreshTokens(firebase_uid)`, marca `revoked_at = now()` em todas as `user_sessions` ativas do usuário, atualiza `users.password_changed_at = now()` (eliminando eventual bloqueio `PASSWORD_EXPIRED`), grava `PASSWORD_RESET` em `audit_logs` e enfileira notificação de segurança por e-mail via `Mailer`.
- **Higiene de segredos e privacidade em logs/URLs (`RNF-SEG-002`, `ADR-0009`):** `oob_code`, links de redefinição e `new_password` jamais podem ser gravados em `log/slog`, `audit_logs` ou `internal_idempotency_keys.response_body_json`. A chamada `POST /public/v1/auth/password-reset/confirm` trafega `oob_code` exclusivamente no body JSON (nunca em query string), e a UI configura `Referrer-Policy: no-referrer`.
- **Zero hardcode de país e 100% i18n/l10n (`RF-LOC-001`, `RF-LOC-003`, `RNF-USA-003`, `ADR-0008`):** os e-mails transacionais usam o locale efetivo `coalesce(user.preferred_locale, unit.locale, tenant.default_locale)` e 100% das telas Flutter (`/forgot-password`, `/auth/reset-password` e link em `/login`) usam `.arb` (`pt_BR`) sem literais fixos de país/moeda.

---

## 3. Casos de Borda Obrigatórios

1. **Solicitação elegível em `ACTIVE`, `GRACE_PERIOD` e `READ_ONLY`:** gera link `ActionLinkAdminClient.GeneratePasswordResetLinkWithURL` para `/auth/reset-password`, enfileira e-mail localizado no locale efetivo via `Mailer` e audita `PASSWORD_RESET_REQUESTED` retornando `202` → `CA-01`.
2. **Anti-enumeração em cenários inelegíveis:** e-mail inexistente, usuário `INVITED`/`INACTIVE`/`SUSPENDED` ou tenant `PENDING_PAYMENT`/`SUSPENDED` retornam o mesmo `202 Accepted` sem chamar o IdP nem enfileirar e-mail → `CA-02`.
3. **E-mail ausente ou malformado na solicitação:** retorna `422 VALIDATION_ERROR` em `application/problem+json` → `CA-03`.
4. **Rate limiting por IP e por hash de e-mail (antes do banco):** rajadas por IP ou por e-mail (existente ou inexistente) retornam `429 RATE_LIMIT_EXCEEDED` com `Retry-After` sem vazar existência → `CA-04`.
5. **Privacidade do link sensível em logs e idempotência:** link com `oobCode` não aparece em `log/slog`, `audit_logs` nem `internal_idempotency_keys.response_body_json` → `CA-05`.
6. **Confirmação completa com revogação global, `password_changed_at` e notificação:** `204 No Content`, consumo atômico de `oob_code` + `RevokeRefreshTokens`, revogação de todas as `user_sessions` ativas, limpeza de `PASSWORD_EXPIRED`, evento `PASSWORD_RESET` em `audit_logs` e e-mail de alerta via `Mailer` → `CA-06`.
7. **Token inválido, expirado, reutilizado ou conta/tenant inelegível na confirmação:** retorna `400 PASSWORD_RESET_TOKEN_INVALID` sem alterar senha nem sessões → `CA-07`.
8. **Senha fraca na confirmação antes de consumir o `oob_code`:** rejeitada com `422 VALIDATION_ERROR` contra `tenants.password_policy_json` / NIST **sem** consumir o código e sem vazar senha/código em `log/slog` → `CA-08`.
9. **Isolamento multi-tenant na revogação de sessões (`WithTenantTx`):** redefinir senha no Tenant A revoga apenas sessões do usuário no Tenant A sem afetar o Tenant B e sem ampliar privilégios de `odontobit_provisioner` → `CA-09`.
10. **Rate limiting por IP na confirmação:** rajadas em `POST /public/v1/auth/password-reset/confirm` retornam `429 RATE_LIMIT_EXCEEDED` + `Retry-After` → `CA-10`.
11. **Contrato OpenAPI 3.1 sem drift:** `go run ./cmd/openapi-gen --check` contempla as duas rotas públicas com `oob_code` no body JSON → `CA-11`.
12. **Rotas públicas no `GoRouter` sem loop e desacoplamento do `/login`:** `/forgot-password` e `/auth/reset-password` acessíveis sem autenticação; `/login` apenas navega para `/forgot-password` → `CA-12`, `CA-13`.
13. **UX de solicitação (`/forgot-password`) e confirmação (`/auth/reset-password`) na UI:** mensagem genérica anti-enumeração em `202`, tratamento de `429`, envio de `oob_code` no body, sucesso `204` com CTA para `/login`, e tratamento de `oobCode` ausente / `400 PASSWORD_RESET_TOKEN_INVALID` / `422 VALIDATION_ERROR` → `CA-14`, `CA-15`, `CA-16`.
14. **Responsividade extrema (`360px` vs. `1280px`) e i18n `.arb`:** sem overflow de layout e sem strings/países hardcoded → `CA-17`.
15. **Guardrails estáticos (verificação estática no DoD — Seção 5):** zero novas migrations, `golangci-lint run`, `flutter analyze --fatal-infos`, `avoid_print: error` e zero edição manual em `apps/manager/lib/generated/`.

---

## 4. Critérios de Aceite (Gherkin)

```gherkin
# language: pt
Funcionalidade: Fluxo dedicado de recuperação de senha ("Esqueci minha senha")
  Como usuário do OdontoBit que esqueceu sua senha
  Quero solicitar um link seguro de uso único por e-mail e definir uma nova senha forte em um fluxo separado do login
  Para recuperar o acesso à clínica com segurança, revogando sessões anteriores e mantendo trilha de auditoria completa

  Regra: Solicitação de recuperação de senha (POST /public/v1/auth/password-reset) — anti-enumeração, elegibilidade, rate limiting e Mailer localizado

    @http-contract @integration-db @security
    Esquema do Cenário: CA-01 — Solicitação para usuário ACTIVE em tenant elegível gera link IdP, enfileira e-mail localizado e audita retornando 202
      Dado um tenant em status "<status_tenant>" com "default_locale = pt-BR" e um usuário "ACTIVE" com e-mail "dra.ana@clinica.local" e "preferred_locale = <locale_usuario>"
      Quando um cliente não autenticado envia POST para "/public/v1/auth/password-reset" com "email = dra.ana@clinica.local"
      Então o status HTTP deve ser 202 com mensagem genérica de confirmação
      E "idp.ActionLinkAdminClient.GeneratePasswordResetLinkWithURL" deve ser invocado para "dra.ana@clinica.local", e o backend deve extrair o "oobCode" da URL de ação retornada compondo "<APP_MANAGER_BASE_URL>/auth/reset-password?oobCode=..." no corpo do e-mail
      E um e-mail de recuperação no locale "<locale_esperado>" deve ser enfileirado via "tasks.Enqueuer" e entregue ao "mailer.Mailer"
      E "audit_logs" deve conter um evento "PASSWORD_RESET_REQUESTED" gravado via "WithTenantTx" ("odontobit_app") para o usuário e tenant

      Exemplos:
        | status_tenant | locale_usuario | locale_esperado |
        | ACTIVE        | en-US          | en-US           |
        | GRACE_PERIOD  |                | pt-BR           |
        | READ_ONLY     | pt-BR          | pt-BR           |

    @http-contract @integration-db @security
    Esquema do Cenário: CA-02 — Anti-enumeração retorna 202 idêntico sem gerar link nem e-mail para contas ou tenants inelegíveis
      Dado o cenário de conta "<cenario_conta>" para o e-mail "<email>"
      Quando um cliente não autenticado envia POST para "/public/v1/auth/password-reset" com "email = <email>"
      Então o status HTTP deve ser 202 com corpo JSON idêntico ao de uma solicitação elegível
      E "idp.ActionLinkAdminClient.GeneratePasswordResetLinkWithURL" não deve ser invocado e nenhum e-mail deve ser enfileirado
      E o número de eventos "PASSWORD_RESET_REQUESTED" gravados em "audit_logs" deve ser 0

      Exemplos:
        | cenario_conta               | email                       |
        | email_inexistente           | desconhecido@externo.local  |
        | usuario_INVITED             | convidado@clinica.local     |
        | usuario_INACTIVE            | inativo@clinica.local       |
        | usuario_SUSPENDED           | suspenso.user@clinica.local |
        | tenant_PENDING_PAYMENT      | pendente@clinica.local      |
        | tenant_SUSPENDED            | suspenso@clinica.local      |

    @http-contract
    Esquema do Cenário: CA-03 — POST /public/v1/auth/password-reset rejeita payload com e-mail ausente ou inválido com 422
      Dado o endpoint público "POST /public/v1/auth/password-reset"
      Quando um cliente envia payload com "email = <email_invalido>"
      Então o status HTTP deve ser 422 em "application/problem+json" com "code = VALIDATION_ERROR"

      Exemplos:
        | email_invalido |
        |                |
        | nao-e-um-email |

    @http-contract @security
    Esquema do Cenário: CA-04 — LayeredLimiter bloqueia rajadas por IP e por hash de e-mail antes do banco com 429
      Dado o "LayeredLimiter" configurado com limite baixo para "POST /public/v1/auth/password-reset"
      Quando um cliente dispara rajada excedendo o limite no modo "<dimensao>"
      Então a requisição excedente deve retornar status HTTP 429 em "application/problem+json"
      E o corpo deve conter "code = RATE_LIMIT_EXCEEDED" e a resposta deve incluir o cabeçalho "Retry-After"

      Exemplos:
        | dimensao              |
        | por_ip                |
        | por_email_existente   |
        | por_email_inexistente |

    @http-contract @integration-db @security
    Cenário: CA-05 — Link de redefinição contendo oobCode nunca vaza em log/slog, audit_logs ou internal_idempotency_keys
      Dado um usuário "ACTIVE" com "idp.ActionLinkAdminClient.GeneratePasswordResetLinkWithURL" gerando link contendo "oobCode=SECRET-OOB-998877"
      E um logger "log/slog" capturando a saída em memória
      Quando o cliente envia POST para "/public/v1/auth/password-reset" e o worker "POST /internal/v1/tasks/send-email" conclui o envio
      Então o status HTTP da solicitação deve ser 202
      E o valor "SECRET-OOB-998877" não deve aparecer na saída do logger, em "audit_logs" nem em "internal_idempotency_keys.response_body_json"

  Regra: Confirmação da redefinição (POST /public/v1/auth/password-reset/confirm) — uso único, política do tenant, revogação total e RLS

    @http-contract @integration-db @security
    Esquema do Cenário: CA-06 — Confirmação válida (ACTIVE, GRACE_PERIOD e READ_ONLY) consome oob_code, atualiza password_changed_at, revoga todas as sessões, audita e envia alerta
      Dado um tenant "<status_tenant>" com "password_expiration_days = 90" e um usuário "ACTIVE" com senha vencida ("password_changed_at" há 120 dias) e duas sessões ativas ("sess-1" e "sess-2") em "user_sessions"
      E um "oob_code = valid-oob-001" ativo no Identity Platform associado ao e-mail do usuário
      Quando o cliente envia POST para "/public/v1/auth/password-reset/confirm" com "oob_code = valid-oob-001" e uma "new_password" compatível com "tenants.password_policy_json" no body JSON
      Então o status HTTP deve ser 204
      E o Identity Platform deve consumir "valid-oob-001" via "ConfirmPasswordReset" e executar "RevokeRefreshTokens" para o "firebase_uid"
      E "users.password_changed_at" deve ser atualizado para o instante atual e ambas "sess-1" e "sess-2" devem ter "revoked_at" preenchido em "user_sessions"
      E "audit_logs" deve conter o evento "PASSWORD_RESET" sem senha nem "oob_code" e um e-mail de notificação de segurança deve ser enfileirado via "Mailer"

      Exemplos:
        | status_tenant |
        | ACTIVE        |
        | GRACE_PERIOD  |
        | READ_ONLY     |

    @http-contract @security
    Esquema do Cenário: CA-07 — oob_code inválido, expirado, já consumido ou conta/tenant inelegível retorna 400 PASSWORD_RESET_TOKEN_INVALID
      Dado um "oob_code" na condição "<condicao>" no Identity Platform / PostgreSQL
      Quando o cliente envia POST para "/public/v1/auth/password-reset/confirm" com esse "oob_code" e uma nova senha forte
      Então o status HTTP deve ser 400 em "application/problem+json" com "code = PASSWORD_RESET_TOKEN_INVALID"
      E "ConfirmPasswordReset" não deve atualizar a senha do usuário nem revogar sessões indevidamente

      Exemplos:
        | condicao                  |
        | vazio                     |
        | malformado                |
        | expirado                  |
        | ja_consumido              |
        | usuario_INVITED           |
        | usuario_inativo           |
        | usuario_SUSPENDED         |
        | usuario_inexistente_no_pg |
        | tenant_PENDING_PAYMENT    |
        | tenant_suspenso           |

    @http-contract @security
    Esquema do Cenário: CA-08 — Senha fraca contra tenants.password_policy_json retorna 422 antes de consumir o oob_code sem vazar segredos
      Dado um tenant com "password_policy_json" exigindo mínimo de 10 caracteres, dígito e caractere especial e um "oob_code = valid-oob-keep" ativo
      E um logger "log/slog" capturando a saída em memória
      Quando o cliente envia POST para "/public/v1/auth/password-reset/confirm" com "oob_code = valid-oob-keep" e "new_password = <senha_fraca>"
      Então o status HTTP deve ser 422 em "application/problem+json" com "code = VALIDATION_ERROR"
      E "ConfirmPasswordReset" não deve ter sido invocado, mantendo "valid-oob-keep" reutilizável
      E nem "<senha_fraca>" nem "valid-oob-keep" devem aparecer na saída do logger

      Exemplos:
        | senha_fraca          |
        | Ab1!short            |
        | SenhaForteSemNumero! |
        | SenhaForte1234       |

    @http-contract @integration-db @security
    Cenário: CA-09 — Revogação de sessões na confirmação respeita isolamento multi-tenant via WithTenantTx (odontobit_app)
      Dado dois tenants distintos ("Tenant A" e "Tenant B") com usuários ativos e sessões abertas em "user_sessions"
      E um "oob_code" válido pertencente ao usuário do "Tenant A"
      Quando o usuário do "Tenant A" confirma a redefinição via POST "/public/v1/auth/password-reset/confirm"
      Então o status HTTP deve ser 204
      E todas as sessões ativas do usuário no "Tenant A" devem ter "revoked_at" preenchido
      E todas as sessões ativas do usuário no "Tenant B" devem permanecer inalteradas com "revoked_at" nulo

    @http-contract @security
    Cenário: CA-10 — LayeredLimiter bloqueia rajadas por IP em POST /public/v1/auth/password-reset/confirm com 429
      Dado o "LayeredLimiter" configurado com limite baixo por IP para "POST /public/v1/auth/password-reset/confirm"
      Quando um cliente envia tentativas consecutivas excedendo o limite
      Então a requisição excedente deve retornar status HTTP 429 em "application/problem+json"
      E o corpo deve conter "code = RATE_LIMIT_EXCEEDED" e incluir o cabeçalho "Retry-After"

    @http-contract
    Cenário: CA-11 — Contrato OpenAPI 3.1 sem drift expõe os endpoints públicos de recuperação de senha com oob_code no body
      Dado os endpoints "POST /public/v1/auth/password-reset" e "POST /public/v1/auth/password-reset/confirm" registrados no Huma v2
      Quando a checagem "go run ./cmd/openapi-gen --check" é executada sobre "docs/api/openapi.yaml"
      Então a verificação deve concluir com saída 0 sem drift
      E "docs/api/openapi.yaml" deve definir ambas as rotas com "oob_code" exclusivamente no schema de request body e sem expor rotas "/internal/v1/*"

  Regra: Fluxo dedicado no Frontend Flutter (apps/manager/) — GoRouter, /forgot-password e /auth/reset-password

    @unit @security
    Esquema do Cenário: CA-12 — GoRouter libera rotas públicas de recuperação sem loop mantendo rotas protegidas bloqueadas
      Dado um usuário não autenticado no "GoRouter" do "apps/manager/"
      Quando o redirect guard avalia a navegação para "<rota_alvo>"
      Então o destino resolvido deve ser "<destino>"

      Exemplos:
        | rota_alvo                                | destino                                  |
        | /forgot-password                         | /forgot-password                         |
        | /auth/reset-password?oobCode=abc-123     | /auth/reset-password?oobCode=abc-123     |
        | /dashboard                               | /login                                   |

    @widget
    Cenário: CA-13 — Tela /login exibe link localizado "Esqueci minha senha" e navega para /forgot-password sem disparar login
      Dado a tela "/login" renderizada sob "AppLocalizations" ("pt_BR") com mocks de autenticação
      Quando o usuário aciona o link "Esqueci minha senha"
      Então o aplicativo deve navegar para "/forgot-password"
      E nenhuma chamada ao fluxo de autenticação ou "POST /api/v1/auth/sessions" deve ser disparada

    @widget @security
    Esquema do Cenário: CA-14 — Tela /forgot-password consome POST /public/v1/auth/password-reset e trata 202 anti-enumeração e 429
      Dado o usuário na tela "/forgot-password" e o cliente gerado retornando HTTP <status> para "POST /public/v1/auth/password-reset"
      Quando o usuário preenche "dra.ana@clinica.local" e submete o formulário
      Então o aplicativo deve exibir feedback localizado do tipo "<feedback>" sem revelar se o e-mail existe na base

      Exemplos:
        | status | feedback                  |
        | 202    | confirmacao_generica      |
        | 429    | limite_temporario_excedido |

    @widget @security
    Cenário: CA-15 — Tela /auth/reset-password envia oob_code e new_password no body e conclui com CTA para /login
      Dado o usuário abrindo "/auth/reset-password?oobCode=valid-oob-ui" com o cliente gerado respondendo HTTP 204 para "POST /public/v1/auth/password-reset/confirm"
      Quando o usuário informa "NovaSenha@2026" nos campos de nova senha e confirmação e submete o formulário
      Então o aplicativo deve chamar "POST /public/v1/auth/password-reset/confirm" enviando "oob_code = valid-oob-ui" e "new_password = NovaSenha@2026" no corpo JSON
      E deve exibir confirmação localizada de senha redefinida com ação para retornar a "/login"

    @widget @security
    Esquema do Cenário: CA-16 — Tela /auth/reset-password trata ausência de oobCode, 400 PASSWORD_RESET_TOKEN_INVALID e 422 VALIDATION_ERROR
      Dado a rota "/auth/reset-password" no cenário "<cenario_erro>"
      Quando a tela é renderizada ou o formulário é submetido
      Então o comportamento exibido deve ser "<comportamento_esperado>"

      Exemplos:
        | cenario_erro       | comportamento_esperado                                                      |
        | sem_oob_code       | exibir_link_invalido_com_cta_para_forgot_password                           |
        | 400_token_invalido | exibir_link_expirado_ou_usado_com_cta_para_forgot_password                  |
        | 422_senha_fraca    | manter_formulario_exibindo_erro_de_politica_de_senha_localizado             |

    @widget
    Esquema do Cenário: CA-17 — Telas /forgot-password e /auth/reset-password são responsivas (360px vs. 1280px) e 100% i18n (.arb)
      Dado as telas de recuperação de senha renderizadas sob "AppLocalizations" ("pt_BR") em viewport de largura <largura> px e altura 800 px
      Quando o layout é construído
      Então nenhum erro de overflow deve ocorrer
      E 100% dos textos visíveis devem vir dos arquivos ".arb" sem literais fixos de país ou moeda

      Exemplos:
        | largura |
        | 360     |
        | 1280    |

    @unit @security
    Cenário: CA-18 — Configuração fail-fast de FIREBASE_WEB_API_KEY/APP_MANAGER_BASE_URL e cliente HTTP accounts:resetPassword funcionam deterministicamente
      Dado a função "config.LoadFromEnv" e o adaptador "idp" conectado a um servidor HTTP de teste "httptest.Server" simulando a Identity Toolkit REST API "accounts:resetPassword"
      Quando valido a configuração em "production" sem "FIREBASE_WEB_API_KEY", em "local" com "FIREBASE_AUTH_EMULATOR_HOST" (default não vazio) e com "APP_MANAGER_BASE_URL" terminando em barra, e executo "VerifyPasswordResetCode" e "ConfirmPasswordReset" no adaptador HTTP real
      Então "config.LoadFromEnv" deve falhar fora de "local" sem "FIREBASE_WEB_API_KEY", preencher chave default não vazia sob o emulador em "local" e normalizar "APP_MANAGER_BASE_URL" sem barra final
      E o adaptador HTTP deve rotear corretamente entre emulador e produção enviando "oobCode"/"newPassword" no corpo JSON e mapeando "INVALID_OOB_CODE" e "EXPIRED_OOB_CODE" para o erro tipado de token inválido
```

---

## 5. Definition of Done (DoD) e Evidência do Agente

### Verificação Automatizada
- [ ] Todos os cenários `CA-01..CA-18` implementados 1-para-1 como testes automatizados (ciclo *Contract → Red → Green* sem `t.Skip`/`skip: true` nem enfraquecimento de asserções), usando PostgreSQL real via `testcontainers-go` nos testes `@integration-db` e `flutter_test` nos testes `@widget`/`@unit`.
- [ ] Zero novas migrations adicionadas em `services/api/migrations/`; privilégio mínimo de `odontobit_provisioner` preservado (sem acesso a `user_sessions`, `rate_limit_buckets` ou tabelas clínicas).
- [ ] `services/api/`: `sqlc generate && sqlc vet`, `golangci-lint run`, `go test -race ./...` e `go run ./cmd/openapi-gen --check` passam com saída `0`.
- [ ] `apps/manager/`: `<meta name="referrer" content="no-referrer">` preservado em `apps/manager/web/index.html`; cliente Dart regenerado exclusivamente em `lib/generated/` via `dart run swagger_parser && dart run build_runner build --delete-conflicting-outputs` (sem edições manuais); `dart format --output=none --set-exit-if-changed .`, `flutter analyze --fatal-infos` e `flutter test` passam com saída `0`; `avoid_print: error` mantido ativo.
- [ ] `python3 .agents/skills/especificacao-odontobit/scripts/validar_especificacao.py --strict` passa com saída `0`.

### Evidência Obrigatória no Resumo do PR
- [ ] Resumo do diff de contrato em `docs/api/openapi.yaml` (rotas `POST /public/v1/auth/password-reset` e `POST /public/v1/auth/password-reset/confirm`, código `400 PASSWORD_RESET_TOKEN_INVALID`) e arquivos regenerados em `apps/manager/lib/generated/`.
- [ ] Tabela `CA-01..CA-18` → arquivo e nome exato do teste em `services/api/` e `apps/manager/test/` (confirmando *Red* antes da lógica e *Green* ao final).
- [ ] Log resumido dos comandos Go, Flutter e validador de especificação com saída `0`.
- [ ] **Guia de Revisão Go (HITL)** conforme Seção 6 de [services/api/AGENTS.md](../../../services/api/AGENTS.md).

---

## 6. Checklist de Validação Humana (HITL — 3 a 5 min)

- [ ] Conferir no diff que **nenhuma** migration nova foi criada e que `odontobit_provisioner` continua sem privilégio sobre `user_sessions` ou tabelas clínicas.
- [ ] Conferir que `POST /public/v1/auth/password-reset` retorna `202` idêntico para e-mail existente e inexistente e que nenhum link/código `oob_code` ou senha aparece nos logs da API.
- [ ] Com o ambiente local ativo (`docker compose up -d postgres firebase-auth-emulator mailpit && make api-run` + `flutter run -d chrome`):
  1. abrir `/login`, clicar em *"Esqueci minha senha"* → solicitar redefinição para um usuário local → abrir o e-mail no **Mailpit** (`http://localhost:8025`);
  2. clicar no link `/auth/reset-password?oobCode=...`, tentar uma senha fraca (confirmar `422` mantendo o link funcional) e depois definir uma senha forte (confirmar `204`, e-mail de notificação no Mailpit e revogação imediata da sessão antiga);
  3. tentar reutilizar o mesmo link `/auth/reset-password?oobCode=...` e confirmar `400 PASSWORD_RESET_TOKEN_INVALID` com botão para solicitar novo link.
- [ ] Conferir na tabela de rastreabilidade do PR que todos os `CA-01..CA-18` possuem teste correspondente sem `t.Skip`/`skip: true` e revisar o **Guia de Revisão Go (HITL)**.
