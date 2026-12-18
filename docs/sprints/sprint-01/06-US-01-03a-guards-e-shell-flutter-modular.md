# `US-01-03a` — Shell Flutter Modular, `GoRouter` Guards, Gates de Sessão e Degradação ON/OFF

- **Fatia:** `US-01-03a` (História-mãe: `US-01-03` | Épico: `EP-01` | Sprint 1 — Ordem `06/09`)
- **Branch sugerida:** `feat/us-01-03a-guards-shell-flutter`
- **Commit base:** `feat(manager): add modular Flutter shell, GoRouter guards, session gates and ON/OFF degradation (US-01-03)`
- **Módulos:** `MOD-CORE`
- **Pré-requisitos:** `04-US-02-04a` (auth, sessões, gates e Termos/DPA na API), `05-US-01-02a` (entitlements + `RequireModule` na API) e `docs/api/openapi.yaml` atualizado
- **Rastreabilidade:** `RF-MOD-003`, `RF-MOD-004`, `RN-MOD-001`, `RN-MOD-004`, `RN-MOD-006`, `RF-LOC-001`, `RF-LOC-003`, `RF-CLI-007`, `RF-USR-004`, `RF-PER-005`, `RN-PER-003`, `RF-AUD-002`, `RF-PAC-009`, `RNF-ARQ-001`, `RNF-USA-001`, `RNF-USA-003`, `RNF-SEG-004`, `RNF-DIS-002`, `US-01-03`, `US-02-04`, `ADR-0003`, `ADR-0006`, `ADR-0007`, `ADR-0008`
- **Documentos de referência:**
  - [Padrão Global de Execução por Fatias](../README.md)
  - [ADR-0003 — Identity Platform, RBAC e Sessões](../../adr/0003-autenticacao-identity-platform-rbac-e-sessoes.md)
  - [ADR-0006 — Frontend Flutter Web Modular](../../adr/0006-frontend-flutter-web-modular-riverpod-gorouter.md)
  - [ADR-0007 — Estratégia de Testes Automatizados e ATDD](../../adr/0007-estrategia-testes-tdd-e-isolamento.md)
  - [ADR-0008 — Arquitetura Global-Ready e Módulos de Localização](../../adr/0008-arquitetura-global-ready-e-modulos-de-localizacao.md)
  - [Contratos de API REST (MVP)](../../arquitetura/contratos-api-mvp.md)
  - [AGENTS.md — Frontend Flutter](../../../apps/manager/AGENTS.md)

### Recorte Exato do PR
- **Entra nesta fatia:**
  - Estrutura *feature-first* em `apps/manager/` espelhando os módulos (`MOD-*`) conforme `ADR-0006`:
    - `lib/app/` (bootstrap em `main.dart`, tema responsivo, configuração `l10n` com `.arb` `pt_BR` externalizado e zero hardcode de país/moeda, `GoRouter` com guards declarativos e `AdaptiveAppShell`).
    - `lib/core/` (integração Firebase Auth SDK + Emulator com **`Persistence.SESSION`** obrigatória na Web para estações compartilhadas, `sessionBootstrapProvider` persistindo `X-Session-Id` em `sessionStorage`, `ClinicClock` com pacote **`timezone`** para fuso IANA da unidade, `entitlementsProvider`, `permissionsProvider`, `localizationProvider`, cliente HTTP `Dio` autenticado + interceptors de autenticação/sessão/RFC 9457 com 1 retry de `getIdToken(true)` em `401 AUTH_TOKEN_INVALID` antes de descartar rascunhos — e factory/instância `Dio` limpa sem interceptor de autenticação para uploads diretos a Signed URLs externas na `08-US-02-01a`, abstração segura de rascunhos locais em armazenamento de sessão sem `dart:html` em `core/`/`features/`, `InactivityLockController` sensível a `visibilitychange` + revogação server-side ao travar tratando `inactivity_timeout_min <= 0` como desabilitado e tolerando `401 SESSION_REVOKED`/ausência de `X-Session-Id` no botão de logout em `/locked`, e widgets `ModuleGate`, `PermissionGate` e `ReadOnlyActionGuard`).
    - `lib/generated/` (cliente `Retrofit`/`Dio` + DTOs `Freezed` gerados automaticamente a partir de `docs/api/openapi.yaml` via `swagger_parser` + `build_runner`, sem edições manuais; caso `swagger_parser` encontre incompatibilidade com recursos OpenAPI 3.1 emitidos pelo Huma v2 — como `type: [array, "null"]` ou `$schema` — acionar o fallback previsto na `ADR-0006` e em `contratos-api-mvp.md` §1 usando `cmd/openapi-gen --downgrade-30` como entrada de codegen sem alterar o contrato canônico `docs/api/openapi.yaml`).
    - `lib/features/{clinic,patients,agenda,services,clinical,financial,reports}/` com registro de rotas (incluindo o hub placeholder `/exports/legal` marcado com `allowInReadOnly: true` para exportações legais `RF-PAC-009` em `READ_ONLY`) e telas *placeholder* seguras por módulo (`MOD-CORE`, `MOD-PAC`, `MOD-AGE`, `MOD-SERV`, `MOD-CLIN`, `MOD-FIN`, `MOD-REL`).
    - **Evolução do esqueleto modular pós-Onda 0 (`ADR-0006`):** evolução direta da base limpa em `apps/manager/` (`lib/main.dart`, `lib/app/odontobit_app.dart`, `lib/core/config/app_config.dart` com `formatEtag(version) => '"v$version"'` e defaults seguros de `FirebaseOptions` quando `useFirebaseEmulator == true` para manter `make web-run` funcional com as `--dart-define` atuais, e `test/app/odontobit_app_test.dart`, após remoção do protótipo legado no PR #8), mantendo `dart format .`, `flutter analyze --fatal-infos` global e `flutter test` verdes no CI.
  - Atualização justificada de `apps/manager/pubspec.yaml` com as dependências canônicas de `ADR-0006` e `ADR-0007` (`flutter_riverpod`, `go_router`, `dio`, `retrofit`, `freezed_annotation`, `json_annotation`, `firebase_core`, `firebase_auth`, `intl`, `timezone`, `uuid` e `web` atrás de *conditional import* `if (dart.library.js_interop)` em `lib/core/` para `sessionStorage` sem `dart:html`, mantendo `flutter_localizations` já presente; `flutter: generate: true` para `l10n.yaml`; e `dev_dependencies`: `swagger_parser`, `build_runner`, `freezed`, `json_serializable`, `retrofit_generator`, `mocktail`), `l10n.yaml` definindo explicitamente `arb-dir: lib/app/l10n`, `output-dir: lib/generated/l10n` (coberto pelo `exclude: "lib/generated/**"` já configurado em `analysis_options.yaml`) e `format: true`, `swagger_parser.yaml`, manutenção de `avoid_print: error` em `analysis_options.yaml` (mantendo `custom_lint`/`riverpod_lint` opcional/fora do gate inicial caso gere conflito de analyzer, removendo o TODO ambíguo) e evolução do job `manager` no CI (`.github/workflows/ci.yml`, já sem `continue-on-error: true`, adicionando `flutter gen-l10n` antes de `dart format --output=none --set-exit-if-changed .`, `flutter analyze --fatal-infos` global e `flutter test`).
  - Camada de sessão (com `Clock` e `AuthTokenProvider` injetáveis para determinismo dos testes `CA-02`, `CA-14` e `CA-15`), tela de login (Firebase Auth SDK / Emulator + bootstrap `POST /api/v1/auth/sessions` + refresh `GET /api/v1/auth/me`) e reação determinística aos gates RFC 9457:
    - `401 AUTH_TOKEN_INVALID` / `401 SESSION_REVOKED` (limpeza de sessão, `X-Session-Id` e rascunhos locais + redirect `/login`);
    - `403 EMAIL_NOT_VERIFIED` no bootstrap;
    - `403 PASSWORD_EXPIRED` (tela `/auth/change-password` consumindo `PUT /api/v1/auth/password`, reautenticando no SDK Firebase via `signInWithEmailAndPassword(email, newPassword)` para renovar o ID Token pós-`RevokeRefreshTokens` do backend mantendo o `X-Session-Id` preservado e recarregando `GET /api/v1/auth/me`);
    - `403 LEGAL_ACCEPTANCE_REQUIRED` (tela `/legal-acceptance` lendo pendências de `sessionBootstrapProvider`, condicionando `GET /api/v1/clinic/legal-acceptances` + `GET /public/v1/legal/documents/{documentType}/{version}` via `LegalDocumentSpec.content_url` a usuários com `core:clinic:configure` ou `core:clinic:view` para evitar `403` em perfis customizados sem `core:clinic:view`, e `POST /api/v1/clinic/legal-acceptances` para aceite pelo Administrador, ou aviso bloqueante para não-administradores);
    - `403 TENANT_SUSPENDED` / status `SUSPENDED` ou `PENDING_PAYMENT` (tela bloqueante `/suspended`);
    - `tenant_status == READ_ONLY` / `403 TENANT_READ_ONLY` (banner persistente, desabilitação de ações de mutação na UI, preservando leituras e ações de exportação legal `RF-PAC-009`) e `GRACE_PERIOD` (banner persistente de carência mantendo operação liberada);
    - `403 MODULE_DISABLED` e `403 PERMISSION_DENIED` (atualização reativa de `entitlementsProvider`/`permissionsProvider` via `GET /api/v1/auth/me` + redirect para rota segura em `MODULE_DISABLED`, alinhado a `ADR-0006`);
    - mapeamento tipado de `403 PLAN_LIMIT_EXCEEDED`, `412 CONCURRENT_MODIFICATION` e `429 RATE_LIMIT_EXCEEDED` (`Retry-After`).
  - Bloqueio automático de tela por inatividade configurada (`RF-CLI-007`, `US-02-04` item 5), limpando rascunhos locais (segregados por chave composta `tenant_id + user_id` e também limpos no logout explícito `DELETE /api/v1/auth/sessions/current`) e exigindo reautenticação no IdP + novo bootstrap `POST /api/v1/auth/sessions` (nova `session_id`, pois o backend revoga sessões inativas com `401 SESSION_REVOKED`) em `/locked` para retomar.
  - Proteção em camadas e **Degradação Graciosa no Shell Flutter** (`RF-MOD-003`, `RF-MOD-004`, `RNF-ARQ-001`, `RNF-USA-002`): `NavigationRail` (desktop/tablet) / `Drawer` (`360px`) envolvido em `SelectionArea` com `Shortcuts`/`Actions` base (`Ctrl+K`, `Esc`) + `AppBar` com clínica/unidade, dashboard adaptativo e suíte automatizada (`@unit`, `@widget @modular`, `@widget @security`) comparando renderização e navegação com `MOD-FIN` e `MOD-SERV` **ativos vs. desativados** + atualização reativa de entitlements sem reinstalação/reload completo.
- **Não entra nesta fatia:**
  - Endpoints novos ou alterações de schema na API Go (consome exclusivamente o contrato já entregue em `04-US-02-04a` e `05-US-01-02a`).
  - Telas funcionais de negócio de Pacientes, Agenda, Serviços, Prontuário e Financeiro (entram nas Sprints 3–8).
  - Tela de alternância regional da clínica (`PUT /api/v1/clinic/localization`, entra na `07-US-01-06b`).
  - Tela de cadastro institucional da clínica e upload de logomarca (`08-US-02-01a`).
  - Fluxo e telas dedicadas de recuperação de senha (*"Esqueci minha senha"*: rotas `/forgot-password` e `/auth/reset-password`, critério 4 de `US-02-04` — entram na `09-US-02-04b`).
  - Tela de ocultação operacional de módulos pelo Administrador (`PATCH /api/v1/modules/{code}`, Sprint 2 — `US-01-04`).
  - Suíte E2E do fluxo clínico completo *Cadastrar Paciente → Agendar → Atender → Finalizar Consulta* com `MOD-FIN` e `MOD-SERV` desativados (`US-01-03` critério 3 — formalmente diferida para o hardening modular da Sprint 8 após entrega de `EP-03`, `EP-04` e `EP-06`, conforme RTM de [sprint-01/README.md](README.md)).

---

## 1. Objetivo

Entregar a fundação modular do frontend Flutter Web (`apps/manager/`) — com cliente OpenAPI gerado via `swagger_parser`, i18n/l10n agnóstico de país, fluxo completo de sessão e gates RFC 9457, bloqueio por inatividade e proteção em camadas (`Riverpod` + `GoRouter` + `ModuleGate`) — garantindo degradação graciosa determinística com módulos opcionais (`MOD-FIN`, `MOD-SERV`) ativos ou desativados e validação automatizada *test-first*.

---

## 2. Regras de Negócio e Invariantes

- **Proteção em camadas e degradação graciosa em tempo real (`RF-MOD-003`, `RF-MOD-004`, `RN-MOD-001`, `RNF-ARQ-001`):** menus, rotas, abas, botões de ação e cards do dashboard de módulos desativados **não** podem ser renderizados nem acessados por URL direta (*deep link*). A ausência de `MOD-FIN` ou `MOD-SERV` nunca impede o uso ou navegação de `MOD-CORE`, `MOD-PAC` e `MOD-AGE`; alterações de entitlements refletem imediatamente via atualização de `sessionBootstrapProvider` (`GET /api/v1/auth/me`) sem reinstalação nem reload completo da página.
- **Autorização e sigilo clínico na interface (`RN-PER-003`, `RF-PER-005`):** a UI espelha as permissões RBAC (`permissionsProvider`) ocultando controles e bloqueando rotas não autorizadas (incluindo sigilo clínico de `MOD-CLIN` para perfis administrativos como Recepcionista/Financeiro), mantendo o backend Go como autoridade definitiva (*deny-by-default*).
- **Precedência determinística de gates (`ADR-0003`, `ADR-0006`, `RN-MOD-004`, `RN-MOD-006`):** o resolvedor de redirecionamento do `GoRouter` avalia exatamente nesta ordem (sem loops de redirect): (1) não autenticado → `/login`; (2) tela bloqueada por inatividade → `/locked`; (3) tenant `PENDING_PAYMENT`/`SUSPENDED` → `/suspended`; (4) `PASSWORD_EXPIRED` → `/auth/change-password`; (5) `LEGAL_ACCEPTANCE_REQUIRED` → `/legal-acceptance` (preservando acesso às rotas de exportação legal quando o tenant também estiver em `READ_ONLY`); (6) módulo da rota desativado → rota segura (`/dashboard`); (7) permissão RBAC ausente → rota segura / acesso negado.
- **Modo `READ_ONLY` preservando exportação legal (`RN-MOD-004`, `RF-PAC-009`):** em `READ_ONLY`, a UI exibe banner persistente e desabilita controles de mutação operacional (`ReadOnlyActionGuard`), mas **mantém plenamente acessíveis** todas as telas de leitura, a gestão da própria sessão/senha e os gatilhos de exportação legal de prontuários, relatórios e obrigações fiscais. Em `GRACE_PERIOD`, exibe banner informativo mantendo a operação liberada.
- **Bloqueio por inatividade e higiene LGPD de rascunhos (`RF-CLI-007`, `RNF-SEG-004`, `RNF-DIS-002`, `ADR-0006`):** rascunhos locais em armazenamento de sessão (nunca `localStorage`/`IndexedDB` em texto claro) são segregados por `tenant_id + user_id` e apagados imediatamente em `401`, no **logout explícito** (`DELETE /api/v1/auth/sessions/current`) e ao exceder o timeout de inatividade configurado pelo tenant; em `/locked`, retomar a operação exige reautenticação no IdP + novo bootstrap `POST /api/v1/auth/sessions` (obtendo nova `X-Session-Id`), nunca apenas limpar uma flag local.
- **Cliente OpenAPI gerado sem edição manual (`ADR-0006`, `contratos-api-mvp.md` §1):** toda chamada HTTP à API passa exclusivamente pelos clientes `Retrofit`/DTOs `Freezed` em `lib/generated/` compartilhando a instância central do `Dio` com interceptors de `Authorization: Bearer`, `X-Session-Id`, `X-Unit-Id`, `Idempotency-Key` e decodificação RFC 9457 (`If-Match` **não** é anexado pelo interceptor — é enviado explicitamente via `@Header('If-Match')` formatado por `formatEtag(version)` → `"v<int>"` nas mutações versionadas, sem duplicação).
- **Zero hardcode de país e 100% i18n/l10n (`RF-LOC-001`, `RF-LOC-003`, `RNF-USA-003`, `ADR-0008`):** 100% dos textos visíveis residem em arquivos `.arb` (`pt_BR` no MVP) e formatações regionais/moeda usam `intl` parametrizado pelo DTO `localization` recebido no bootstrap — proibido fixar `BR`, `BRL`, `R$`, `CPF`, `CNPJ`, `CRO` ou `CEP` no código do núcleo Flutter.
- **Fronteiras modulares e portabilidade (`ADR-0006`, `apps/manager/AGENTS.md` §2–§4):** nenhuma feature em `lib/features/<mod>/` pode importar diretamente outra feature opcional; `lib/core/` e `lib/features/` ficam livres de `dart:html` direto e livres de `print()` (`avoid_print: error`).

---

## 3. Casos de Borda Obrigatórios

1. **Login com bootstrap válido, renovação/anexação de headers no interceptor Dio e `formatEtag`:** `Authorization: Bearer`, `X-Session-Id`, `X-Unit-Id` e `Idempotency-Key` anexados automaticamente pelo interceptor com renovação de ID Token próximo da expiração, e `If-Match` enviado explicitamente via `@Header('If-Match')` com `formatEtag(version)` (`"v3"`) sem duplicação pelo interceptor → `CA-01`, `CA-02`.
2. **Bootstrap rejeitado por e-mail não verificado (`403 EMAIL_NOT_VERIFIED`):** usuário não entra no shell e recebe orientação localizada → `CA-03`.
3. **Precedência simultânea de gates no `GoRouter` sem loops de redirecionamento:** `SUSPENDED` prevalece sobre `PASSWORD_EXPIRED`; `PASSWORD_EXPIRED` prevalece sobre `LEGAL_ACCEPTANCE_REQUIRED`; e `READ_ONLY` + `LEGAL_ACCEPTANCE_REQUIRED` preserva navegação à rota de exportação legal → `CA-04`.
4. **Revogação remota ou expiração de token (`401 SESSION_REVOKED` / `401 AUTH_TOKEN_INVALID`):** `401 AUTH_TOKEN_INVALID` tenta 1 renovação automática via `getIdToken(true)` + retry preservando sessão/rascunhos quando bem-sucedido; em falha do retry ou em `401 SESSION_REVOKED`, estado da sessão, `X-Session-Id` e rascunhos locais são limpos imediatamente com redirect para `/login` → `CA-05`.
5. **Troca obrigatória de senha vencida (`403 PASSWORD_EXPIRED`):** tentativa de contornar via URL direta volta para `/auth/change-password`; conclusão via `PUT /api/v1/auth/password` reautentica no IdP (obtendo ID Token novo após `RevokeRefreshTokens` do backend, preservando `X-Session-Id`), recarrega `GET /api/v1/auth/me` e libera o shell → `CA-06`, `CA-07`.
6. **Aceite de Termos/DPA (`403 LEGAL_ACCEPTANCE_REQUIRED`) diferenciado por perfil:** Administrador (`core:clinic:configure`) visualiza documentos e conclui aceite via `POST /api/v1/clinic/legal-acceptances`; não-administrador vê aviso bloqueante sem botão de aceite (ambos com logout liberado) → `CA-08`, `CA-09`.
7. **Ciclo de assinatura na UI (`SUSPENDED`/`PENDING_PAYMENT`, `READ_ONLY`, `GRACE_PERIOD`):** bloqueio total em `SUSPENDED`/`PENDING_PAYMENT`; banner persistente + mutações desabilitadas preservando leituras e exportação legal em `READ_ONLY`; banner informativo com escrita liberada em `GRACE_PERIOD` → `CA-10`, `CA-11`, `CA-12`.
8. **Erros RFC 9457 operacionais (`403 PLAN_LIMIT_EXCEEDED`, `412 CONCURRENT_MODIFICATION`, `429 RATE_LIMIT_EXCEEDED`):** convertidos em exceções tipadas preservando metadados (`limit_key`, `current_usage`, `max_allowed`, `Retry-After`) sem expor tokens ou dados sensíveis em logs → `CA-13`.
9. **Bloqueio por inatividade (`RF-CLI-007`), retomada de `/locked`, logout explícito e segregação de rascunhos:** atingir o timeout limpa rascunhos locais e exibe `/locked` (`CA-14`), e a retomada exige reautenticação + novo `POST /api/v1/auth/sessions` (`CA-24`); logout explícito apaga rascunhos e troca de usuário na mesma aba isola rascunhos por `tenant_id + user_id` (`CA-23`); interação anterior ao limite reinicia o contador sem bloquear (`CA-15`).
10. **Degradação modular ON vs. OFF, *deep link* bloqueado e refresh reativo:** `MOD-FIN` e `MOD-SERV` ativos vs. desativados sem erros nem vazamento visual; acesso direto por URL (`/financeiro`, `/servicos`) redirecionado pelo `GoRouter` guard; reação a `403 MODULE_DISABLED` / refresh de `GET /api/v1/auth/me` ocultando o módulo na mesma sessão → `CA-16`, `CA-17`, `CA-18`, `CA-20`.
11. **Sigilo clínico / RBAC na UI (`RF-PER-005`, `RN-PER-003`):** perfil administrativo (Recepcionista sem `clinical:*`) bloqueado em `/prontuario` pelo `GoRouter` guard e sem elementos clínicos visíveis → `CA-19`.
12. **Responsividade extrema (`360px` vs. `1280px`) e i18n/l10n sem hardcode de país:** `Drawer` em `360px` e `NavigationRail` em `1280px` sem overflow; textos 100% via `.arb` e moeda/região dirigidas por `localization` (`GENERIC`/`BOB` vs. `MOD-LOC-BR`/`BRL`) → `CA-21`, `CA-22`.
13. **Guardrails estáticos de arquitetura e higiene (checks estáticos no DoD — Seção 5):** estrutura modular limpa pós-Onda 0 (sem diretórios legados), `flutter analyze --fatal-infos` global, zero `dart:html` em `lib/core/`/`lib/features/`, zero import cruzado entre features opcionais, zero edição manual em `lib/generated/` e `avoid_print: error` mantido ativo.

---

## 4. Critérios de Aceite (Gherkin)

```gherkin
# language: pt
Funcionalidade: Shell Flutter modular, GoRouter guards, gates de sessão e degradação graciosa ON/OFF
  Como usuário da clínica usando o OdontoBit Manager
  Quero uma interface modular protegida por guards de sessão, assinatura, módulos e RBAC
  Para operar com segurança e sem erros independentemente dos módulos contratados ou do país da clínica

  Regra: Login, bootstrap da sessão e cabeçalhos do interceptor Dio (ADR-0003, ADR-0006)

    @widget @security
    Cenário: CA-01 — Login autenticado executa bootstrap da sessão e renderiza o shell modular
      Dado um usuário ativo autenticado via Firebase Auth com ID Token válido
      E o endpoint "POST /api/v1/auth/sessions" retornando "session_id", "user", "tenant_status = ACTIVE", "password_expired = false", "pending_legal_acceptances" vazio, "unit" com nome da clínica/unidade e "inactivity_timeout_min = 15", "enabled_modules" contendo "MOD-CORE", "MOD-PAC" e "MOD-AGE", permissões válidas e metadados "localization"
      Quando o usuário submete suas credenciais na tela de login
      Então o aplicativo armazena "session_id" e o contexto no "sessionBootstrapProvider"
      E navega para "/dashboard" exibindo o shell com o nome da clínica na AppBar

    @unit @security
    Cenário: CA-02 — Interceptor Dio anexa headers obrigatórios, renova ID Token e preserva If-Match explícito sem duplicação
      Dado uma sessão ativa com ID Token próximo de expirar, "X-Session-Id = sess-01", "X-Unit-Id = unit-01" e uma requisição mutável marcada como operação crítica com "@Header('If-Match')" formatado por "formatEtag(3)"
      Quando o cliente HTTP envia a requisição através do interceptor Dio
      Então o interceptor Dio renova o ID Token antes do envio
      E anexa os cabeçalhos "Authorization: Bearer <novo_token>", "X-Session-Id: sess-01", "X-Unit-Id: unit-01" e "Idempotency-Key" em formato UUID válido
      E preserva o cabeçalho explícito "If-Match: \"v3\"" sem injetar nem duplicar "If-Match" no interceptor

    @widget @security
    Cenário: CA-03 — Bootstrap rejeitado com 403 EMAIL_NOT_VERIFIED impede entrada no shell
      Dado um usuário autenticado no IdP cujo "POST /api/v1/auth/sessions" responde HTTP 403 com RFC 9457 "code = EMAIL_NOT_VERIFIED"
      Quando o fluxo de login executa o bootstrap da sessão
      Então o aplicativo permanece fora do shell operacional
      E exibe mensagem localizada orientando a verificação do endereço de e-mail antes do acesso

  Regra: Precedência e reação determinística aos gates de sessão, conformidade e assinatura (RFC 9457)

    @unit @security
    Esquema do Cenário: CA-04 — Resolvedor de redirecionamento do GoRouter aplica precedência determinística sem loops
      Dado um estado de sessão com autenticação "<auth>", bloqueio "<locked>", status do tenant "<tenant_status>", senha expirada "<pwd_exp>", aceite legal pendente "<legal_pending>" e rota alvo "<rota_alvo>"
      Quando o redirect guard do GoRouter avalia a navegação
      Então o destino resolvido deve ser "<destino>"

      Exemplos:
        | auth | locked | tenant_status | pwd_exp | legal_pending | rota_alvo                   | destino               |
        | nao  | nao    | ACTIVE        | nao     | nao           | /dashboard                  | /login                |
        | sim  | sim    | ACTIVE        | nao     | nao           | /dashboard                  | /locked               |
        | sim  | nao    | SUSPENDED     | sim     | sim           | /dashboard                  | /suspended            |
        | sim  | nao    | ACTIVE        | sim     | sim           | /dashboard                  | /auth/change-password |
        | sim  | nao    | ACTIVE        | nao     | sim           | /dashboard                  | /legal-acceptance     |
        | sim  | nao    | READ_ONLY     | nao     | sim           | /exports/legal              | /exports/legal        |
        | sim  | nao    | ACTIVE        | sim     | nao           | /auth/change-password       | /auth/change-password |

    @unit @security
    Esquema do Cenário: CA-05 — Resposta 401 aplica 1 retry em AUTH_TOKEN_INVALID e limpa sessão, X-Session-Id e rascunhos em falha definitiva ou SESSION_REVOKED
      Dado uma sessão autenticada ativa com "X-Session-Id = sess-99" e um rascunho local armazenado na sessão
      Quando uma requisição autenticada recebe HTTP 401 com RFC 9457 "code = <codigo>" e o retry único de "getIdToken(true)" tem desfecho "<desfecho_retry>"
      Então o interceptor aplica a ação "<acao_esperada>" sobre sessão, "X-Session-Id", rascunhos locais e navegação para "/login"

      Exemplos:
        | codigo             | desfecho_retry | acao_esperada                                                                                                 |
        | SESSION_REVOKED    | nao_aplicavel  | limpa sessão, remove X-Session-Id e rascunhos imediatamente redirecionando para /login com mensagem localizada |
        | AUTH_TOKEN_INVALID | sucesso        | renova o ID Token com getIdToken(true), repete a requisição uma vez e preserva sessão e rascunhos locais       |
        | AUTH_TOKEN_INVALID | falha          | após falha do retry único, limpa sessão, remove X-Session-Id e rascunhos redirecionando para /login            |

    @widget @security
    Cenário: CA-06 — 403 PASSWORD_EXPIRED bloqueia o shell e redireciona para troca obrigatória de senha
      Dado uma sessão ativa que recebe HTTP 403 com RFC 9457 "code = PASSWORD_EXPIRED"
      Quando o usuário tenta navegar para "/dashboard" ou "/pacientes"
      Então o GoRouter guard redireciona para "/auth/change-password"
      E a tela exibe exclusivamente o formulário de troca obrigatória de senha e a ação de logout

    @widget @security
    Cenário: CA-07 — Conclusão da troca obrigatória de senha consome PUT /api/v1/auth/password, reautentica no IdP e libera o shell
      Dado um usuário redirecionado para "/auth/change-password" por "PASSWORD_EXPIRED"
      E o endpoint "PUT /api/v1/auth/password" respondendo HTTP 204 (revogando refresh tokens no IdP mas preservando o "X-Session-Id" corrente) seguido de reautenticação no IdP e "GET /api/v1/auth/me" sem pendência de senha
      Quando o usuário informa uma nova senha válida e confirma o envio
      Então o aplicativo chama "PUT /api/v1/auth/password", reautentica no IdP com a nova senha mantendo o "X-Session-Id" preservado, recarrega "GET /api/v1/auth/me" e redireciona para "/dashboard"

    @widget @security
    Esquema do Cenário: CA-08 — Tela de bloqueio LEGAL_ACCEPTANCE_REQUIRED adapta ações ao perfil do usuário
      Dado um usuário autenticado com perfil "<perfil>" e permissão administrativa "<pode_configurar>" cujo tenant possui Termos/DPA pendentes (403 LEGAL_ACCEPTANCE_REQUIRED)
      Quando o usuário tenta acessar "/dashboard"
      Então o GoRouter guard redireciona para "/legal-acceptance" mantendo o botão de logout visível
      E a presença do formulário de aceite dos documentos carregados via "GET /api/v1/clinic/legal-acceptances" e "GET /public/v1/legal/documents/{documentType}/{version}" ("content_url") — consultado apenas quando autorizado, sem disparar 403 em perfis sem "core:clinic:view" — deve ser "<exibe_aceite>"
      E a presença do aviso orientando acionar o Administrador da Clínica deve ser "<exibe_aviso>"

      Exemplos:
        | perfil        | pode_configurar | exibe_aceite | exibe_aviso |
        | Administrador | sim             | sim          | nao         |
        | Recepcionista | nao             | nao          | sim         |

    @widget @security
    Cenário: CA-09 — Aceite de Termos/DPA pelo Administrador envia POST /api/v1/clinic/legal-acceptances e libera o shell
      Dado um Administrador da Clínica na tela "/legal-acceptance" com Termos de Uso e DPA vigentes e seu conteúdo oficial carregados via "GET /api/v1/clinic/legal-acceptances" e "GET /public/v1/legal/documents/{documentType}/{version}"
      E "POST /api/v1/clinic/legal-acceptances" respondendo HTTP 201 seguido de "GET /api/v1/auth/me" com "pending_legal_acceptances" vazio
      Quando o Administrador marca a concordância explícita e confirma o aceite
      Então o aplicativo envia "POST /api/v1/clinic/legal-acceptances", invalida "sessionBootstrapProvider" e navega para "/dashboard"

    @widget @security
    Esquema do Cenário: CA-10 — Tenant em SUSPENDED ou PENDING_PAYMENT bloqueia acesso ao shell operacional
      Dado uma sessão cujo bootstrap retorna "tenant_status = <status>" (ou recebe HTTP 403 "code = TENANT_SUSPENDED")
      Quando o usuário tenta acessar "/dashboard"
      Então o GoRouter guard redireciona para "/suspended"
      E nenhum menu operacional do shell é renderizado na árvore de widgets

      Exemplos:
        | status          |
        | SUSPENDED       |
        | PENDING_PAYMENT |

    @widget @security
    Cenário: CA-11 — Modo READ_ONLY exibe banner persistente, desabilita mutações e preserva leituras e exportação legal
      Dado uma sessão autenticada cujo tenant transita para "tenant_status = READ_ONLY" (ou recebe HTTP 403 "code = TENANT_READ_ONLY")
      Quando o shell é renderizado em uma tela com ações de leitura, mutação operacional e exportação legal
      Então um banner persistente de modo somente leitura deve estar visível no topo do shell
      E os botões protegidos por "ReadOnlyActionGuard" devem estar desabilitados
      E as navegações de leitura e o gatilho de exportação legal ("RF-PAC-009") devem permanecer habilitados

    @widget @security
    Cenário: CA-12 — Modo GRACE_PERIOD exibe banner persistente de carência mantendo escrita habilitada
      Dado uma sessão autenticada com "tenant_status = GRACE_PERIOD"
      Quando o shell é renderizado
      Então um banner persistente informativo de período de carência deve estar visível
      E as ações de leitura e escrita operacional devem permanecer habilitadas

    @unit
    Esquema do Cenário: CA-13 — Interceptor Dio converte erros RFC 9457 operacionais em exceções tipadas sem vazar segredos
      Dado o interceptor Dio configurado com logger seguro (sem impressão de Authorization ou payload sensível)
      Quando uma chamada à API retorna HTTP <http_status> em "application/problem+json" com "code = <code_rfc>" e metadados "<detalhe_esperado>"
      Então o interceptor deve lançar a exceção tipada "<tipo_excecao>" preservando "<detalhe_esperado>"
      E nenhum token JWT ou segredo de cabeçalho deve aparecer nos registros de erro

      Exemplos:
        | http_status | code_rfc                | detalhe_esperado                     | tipo_excecao                  |
        | 403         | PLAN_LIMIT_EXCEEDED     | limit_key/current_usage/max_allowed  | PlanLimitExceededException    |
        | 412         | CONCURRENT_MODIFICATION | ETag/version divergente              | ConcurrentModificationFailure |
        | 429         | RATE_LIMIT_EXCEEDED     | Retry-After em segundos              | RateLimitExceededException    |

  Regra: Bloqueio automático de tela por inatividade e limpeza segura de rascunhos (RF-CLI-007, RNF-SEG-004, RNF-DIS-002)

    @widget @security
    Cenário: CA-14 — Inatividade acima do timeout configurado bloqueia a tela e apaga rascunhos locais
      Dado uma sessão ativa no shell com "unit.inactivity_timeout_min = 5" e um rascunho local armazenado para o usuário atual
      Quando o relógio de teste avança 5 minutos sem qualquer interação do usuário
      Então os rascunhos locais sensíveis devem ser apagados imediatamente
      E o GoRouter deve ocultar o conteúdo do shell exibindo a tela "/locked" com opção de reautenticação e logout

    @widget @security
    Cenário: CA-24 — Retomada a partir de /locked exige reautenticação no IdP e novo bootstrap POST /api/v1/auth/sessions
      Dado o usuário retido na tela "/locked" após expiração da sessão anterior ("X-Session-Id = sess-old")
      E o endpoint "POST /api/v1/auth/sessions" respondendo HTTP 201 com uma nova "session_id = sess-new"
      Quando o usuário se reautentica em "/locked" via IdP
      Então o aplicativo deve invocar "POST /api/v1/auth/sessions", substituir "X-Session-Id" para "sess-new" e desbloquear o shell retornando à rota segura sem reutilizar "sess-old"

    @unit @security
    Cenário: CA-15 — Interação do usuário antes do vencimento reinicia o temporizador de inatividade
      Dado o "InactivityLockController" configurado para 5 minutos com um rascunho local ativo
      Quando uma interação de ponteiro ou teclado é registrada aos 4 minutos e o relógio avança mais 3 minutos
      Então a sessão deve permanecer desbloqueada
      E o rascunho local deve permanecer preservado

  Regra: Proteção em camadas, ModuleGate, GoRouter guards e degradação graciosa ON/OFF (RF-MOD-003, RF-MOD-004, RN-MOD-001, RNF-ARQ-001)

    @widget @modular
    Cenário: CA-16 — Shell e dashboard com MOD-FIN e MOD-SERV ativos renderizam menus e cards correspondentes
      Dado uma sessão de Administrador com "enabled_modules" contendo "MOD-CORE", "MOD-PAC", "MOD-AGE", "MOD-CLIN", "MOD-SERV", "MOD-FIN" e "MOD-REL"
      Quando o shell principal e o dashboard adaptativo são renderizados
      Então os itens de navegação e cards de "MOD-CORE", "MOD-PAC", "MOD-AGE", "MOD-SERV" e "MOD-FIN" devem estar presentes na árvore de widgets sem exceções

    @widget @modular
    Cenário: CA-17 — Shell e dashboard com MOD-FIN e MOD-SERV desativados ocultam integralmente seus elementos sem erros
      Dado uma sessão de Administrador com "enabled_modules" contendo apenas "MOD-CORE", "MOD-PAC" e "MOD-AGE" (com "MOD-FIN" e "MOD-SERV" desativados)
      Quando o shell principal e o dashboard adaptativo são renderizados e o usuário navega entre Pacientes e Agenda
      Então nenhum item de menu, aba, botão de ação ou card pertencente a "MOD-FIN" ou "MOD-SERV" deve existir na árvore de widgets
      E a navegação entre "MOD-CORE", "MOD-PAC" e "MOD-AGE" deve funcionar sem qualquer exceção

    @widget @modular @security
    Esquema do Cenário: CA-18 — Acesso direto por URL a rota de módulo desativado é bloqueado pelo GoRouter guard
      Dado uma sessão autenticada cujo módulo "<modulo>" está desativado em "entitlementsProvider"
      Quando o usuário navega diretamente para a URL "<rota>"
      Então o GoRouter redirect guard deve impedir a montagem da tela de "<modulo>"
      E deve redirecionar para "/dashboard"

      Exemplos:
        | modulo   | rota        |
        | MOD-FIN  | /financeiro |
        | MOD-SERV | /servicos   |

    @widget @security
    Cenário: CA-19 — Perfil sem permissão RBAC ou sem acesso por sigilo clínico é bloqueado em rotas e controles de MOD-CLIN
      Dado uma sessão de Recepcionista com "MOD-CLIN" ativo no tenant, porém sem permissões "clinical:*"
      Quando o shell é renderizado e ocorre tentativa de acesso direto à URL "/prontuario"
      Então o GoRouter guard deve bloquear o acesso a "/prontuario" redirecionando para rota segura
      E nenhum menu ou botão clínico protegido por "PermissionGate" deve ser renderizado na interface

    @widget @modular
    Cenário: CA-20 — Desativação de módulo em tempo real atualiza entitlements e oculta elementos sem reload completo
      Dado uma sessão ativa inicialmente com "MOD-FIN" habilitado e o usuário na rota "/financeiro"
      Quando uma requisição retorna HTTP 403 "code = MODULE_DISABLED" (ou "GET /api/v1/auth/me" retorna "MOD-FIN" removido)
      Então "entitlementsProvider" é atualizado reativamente na mesma sessão sem logout nem reload da página
      E o usuário é redirecionado para "/dashboard" com menus e cards de "MOD-FIN" imediatamente removidos da árvore de widgets

  Regra: Responsividade do shell e i18n/l10n agnóstico de país (RNF-USA-001, RNF-USA-003, RF-LOC-001, RF-LOC-003)

    @widget
    Esquema do Cenário: CA-21 — Shell alterna entre NavigationRail e Drawer conforme a largura da tela sem overflow
      Dado uma sessão autenticada com módulos base ativos
      Quando o "AdaptiveAppShell" é renderizado em uma viewport de largura <largura> px e altura 800 px
      Então o componente de navegação primária renderizado deve ser "<componente>"
      E nenhum erro de overflow de layout deve ocorrer

      Exemplos:
        | largura | componente     |
        | 1280    | NavigationRail |
        | 360     | Drawer         |

    @widget
    Cenário: CA-22 — Shell externaliza 100% dos textos via l10n (.arb) e aplica contexto regional do DTO localization sem hardcode de país
      Dado uma sessão autenticada cujo bootstrap retorna "country_code = BO", "locale = pt-BR", "currency_code = BOB" e "localization.is_generic_fallback = true"
      Quando o shell e o cabeçalho regional são renderizados sob "AppLocalizations"
      Então todos os rótulos visíveis devem vir dos arquivos ".arb" em "pt_BR"
      E o contexto regional exibido deve refletir "BOB" e o pacote "GENERIC" sem qualquer literal fixo de "BRL", "R$", "CPF", "CNPJ" ou "CRO"

    @unit @security
    Cenário: CA-23 — Logout explícito revoga sessão na API e limpa rascunhos; armazenamento local segrega chaves por tenant_id e user_id
      Dado um armazenamento de rascunhos com entrada ativa do "Usuário A" ("tenant-1", "user-A") em sessão autenticada
      Quando o "Usuário A" aciona logout explícito (chamando "DELETE /api/v1/auth/sessions/current")
      Então os rascunhos do "Usuário A" e o cabeçalho "X-Session-Id" devem ser apagados imediatamente redirecionando para "/login"
      E uma consulta de rascunhos gravados para ("tenant-1", "user-B") ou ("tenant-2", "user-A") nunca deve expor entradas de outro par "(tenant_id, user_id)"
```

---

## 5. Definition of Done (DoD) e Evidência do Agente

### Verificação Automatizada
- [ ] Todos os cenários `CA-01..CA-24` implementados 1-para-1 como testes automatizados em `apps/manager/test/` (`test("CA-XX ...", ...)` e `testWidgets("CA-XX ...", ...)`, ciclo *Contract → Red → Green* sem `skip: true` nem enfraquecimento de asserções).
- [ ] Cliente Dart tipado (`Retrofit` + `Dio` + `Freezed`) regenerado exclusivamente em `apps/manager/lib/generated/` a partir de `docs/api/openapi.yaml` via:
  ```bash
  dart run swagger_parser
  dart run build_runner build --delete-conflicting-outputs
  ```
- [ ] Estrutura modular *feature-first* (`lib/app/`, `lib/core/`, `lib/generated/`, `lib/features/{clinic,patients,agenda,services,clinical,financial,reports}/`, incluindo rota `/exports/legal` com `allowInReadOnly: true`) implementada sobre o esqueleto limpo pós-Onda 0 (`OdontoBitApp`, `formatEtag`, `odontobit_app_test.dart` evoluídos, sem diretórios legados).
- [ ] Regras estáticas verificadas:
  - `flutter gen-l10n` e `dart format --output=none --set-exit-if-changed .` passam com saída `0`;
  - `flutter analyze --fatal-infos` (global) passa com saída `0`;
  - `flutter test` passa com saída `0` (com `package:web` isolado atrás de *conditional import* `if (dart.library.js_interop)`);
  - `avoid_print: error` mantido habilitado em `apps/manager/analysis_options.yaml`;
  - zero import de `dart:html` em `lib/core/` e `lib/features/`; zero import direto entre features opcionais em `lib/features/`; zero literais fixos de `BRL`/`R$`/`CPF`/`CNPJ`/`CRO` no núcleo `lib/app/` e `lib/core/`.
- [ ] Job `manager` no CI (`.github/workflows/ci.yml`, já sem `continue-on-error: true`) atualizado incluindo `flutter gen-l10n` antes de `dart format --output=none --set-exit-if-changed .`, `flutter analyze --fatal-infos` (global) e `flutter test` como gate obrigatório (`ADR-0007`).
- [ ] `python3 .agents/skills/especificacao-odontobit/scripts/validar_especificacao.py --strict` passa com saída `0`.

### Evidência Obrigatória no Resumo do PR
- [ ] Resumo dos arquivos gerados em `apps/manager/lib/generated/` (confirmando aderência a `docs/api/openapi.yaml` sem alterações manuais, indicando eventual uso de `--downgrade-30` se necessário) e justificativa explícita das dependências adicionadas ao `apps/manager/pubspec.yaml` (`ADR-0006`, `ADR-0007`, incluindo `timezone`).
- [ ] Tabela `CA-01..CA-24` → arquivo e nome exato do teste em `apps/manager/test/` (confirmando *Red* antes da lógica e *Green* ao final).
- [ ] Log resumido de `flutter gen-l10n`, `dart format --output=none --set-exit-if-changed .`, `flutter analyze --fatal-infos` e `flutter test` com saída `0`.

---

## 6. Checklist de Validação Humana (HITL — 3 a 5 min)

- [ ] Conferir que nenhum arquivo em `services/api/` foi modificado e que a estrutura modular *feature-first* em `apps/manager/` permanece limpa sobre o esqueleto pós-Onda 0 (sem diretórios legados).
- [ ] Subir o ambiente local (`docker compose up` + API Go + `flutter run -d chrome` em `apps/manager/`), autenticar via Firebase Auth Emulator e confirmar no navegador:
  1. login + renderização do shell com `NavigationRail` em desktop e `Drawer` em largura `360px`;
  2. tentativa de abrir `/financeiro` diretamente na barra de endereço com `MOD-FIN` desativado redireciona para `/dashboard` sem erro nem menu financeiro visível;
  3. com o tenant em `READ_ONLY`, o banner persistente aparece, botões de escrita ficam desabilitados e leituras/exportação legal continuam acessíveis.
- [ ] Inspecionar `apps/manager/lib/app/` e `apps/manager/lib/core/` confirmando que 100% dos textos estão em `.arb` (`pt_BR`) e que não há literais de país/moeda (`BR`, `BRL`, `R$`, `CPF`, `CRO`) nem `dart:html` ou `print()`.
- [ ] Conferir na tabela de evidências do PR que todos os `CA-01..CA-24` possuem teste correspondente sem `skip: true` nem asserções relaxadas.
