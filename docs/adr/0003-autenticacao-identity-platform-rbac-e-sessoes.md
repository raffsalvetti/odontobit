# ADR-0003 — Autenticação com Identity Platform, Custom Claims Enxutos e Validação Imediata de RBAC/Sessões

- **Status:** Aceito
- **Data:** 2026-12-03
- **Requisitos Relacionados:** `RF-MOD-003`, `RF-MOD-004`, `RN-MOD-004`, `RF-USR-003`, `RF-USR-004`, `RF-USR-005`, `RF-PER-001`, `RF-PER-002`, `RF-PER-003`, `RF-PER-004`, `RF-PER-005`, `RN-PER-001`, `RN-PER-002`, `RN-PER-003`, `RF-AUD-001`, `RF-AUD-002`, `RNF-SEG-004`, `MOD-CORE`, `EP-02`, `US-02-04`, `US-02-05`, `US-02-07`

---

## Contexto

O OdontoBit exige autenticação robusta, MFA opcional/evoluível, proteção contra força bruta e **efeito imediato** para:
- revogação remota de sessões (`RF-AUD-002`) e inativação de usuários (`RF-USR-005`);
- alteração de permissões RBAC (`RN-PER-002`);
- ativação ou desativação de módulos (`RF-MOD-003`).

Entretanto, o **Google Cloud Identity Platform / Firebase Auth** possui características específicas que precisam ser tratadas na arquitetura: emite ID Tokens (JWT) com validade fixa de 1 hora (e limite de 1.000 bytes para Custom Claims), **não rotaciona** o *refresh token* a cada renovação, aplica política de senha no nível do projeto e não possui expiração periódica nativa de senha — enquanto o **Cloud Run** é *stateless* com múltiplas instâncias simultâneas.

## Decisão

1. **Provedor de Identidade (IdP) e Transporte no MVP:** utilizar **Google Cloud Identity Platform / Firebase Auth** para credenciais, verificação de e-mail, MFA/TOTP e gestão de tokens no cliente Flutter Web, enviando `Authorization: Bearer <IdentityPlatform_ID_Token>` + header `X-Session-Id` em toda requisição autenticada.
2. **Custom Claims estritamente enxutos (< 200 bytes):**
   - Armazenar apenas identificadores estáveis do usuário no token:
     ```json
     {"tid":"<tenant_uuid>","uid":"<internal_user_uuid>"}
     ```
   - **Nunca** armazenar `session_id` (pois Custom Claims pertencem ao `firebase_uid` e sobrescreveriam sessões legítimas em outros dispositivos), nem a lista completa de permissões RBAC ou o mapa de módulos (evita estourar o limite de 1.000 bytes e elimina janela de defasagem de até 1 hora). O identificador da sessão ativa trafega exclusivamente no header `X-Session-Id`.
3. **Validação imediata no backend Go (Cloud Run) e *write-throttling* de sessão:**
   - Toda requisição autenticada passa por uma cadeia de middlewares (com **exceção de bootstrap** para `POST /api/v1/auth/sessions`, que valida o ID Token e o status `ACTIVE` do usuário — além de `tenants.status IN ('ACTIVE','GRACE_PERIOD','READ_ONLY')` — para **criar** a linha em `user_sessions` e devolver o `session_id` antes de o cliente possuir `X-Session-Id`):
     1. **Auth Middleware:** valida assinatura e expiração do ID Token via Firebase Admin SDK (`VerifyIDToken`), extraindo `firebase_uid`, `tid` e `uid` exclusivamente do JWT (nunca de body, query string ou headers customizados).
     2. **Session & AuthZ Context Middleware:** realiza uma consulta leve indexada no PostgreSQL (em tabela de contexto de acesso do usuário + sessões ativas + mapa de entitlements do tenant) verificando em uma única ida ao banco:
        - se o usuário está `ACTIVE` e qual é o `tenants.status` (`ACTIVE`/`GRACE_PERIOD` = operação normal; `READ_ONLY` = bloqueia mutações operacionais com `403 TENANT_READ_ONLY`, liberando via *allowlist* explícita `AllowInReadOnly` na operação Huma v2 todas as leituras `GET`/`HEAD`, gestão da própria sessão, troca obrigatória de senha e rotas `POST` de exportação legal de prontuários/relatórios/obrigações fiscais conforme `RN-MOD-004`; `PENDING_PAYMENT`/`SUSPENDED` = bloqueia acesso operacional com `403 TENANT_SUSPENDED`);
        - se a sessão corrente (`user_sessions`) não foi revogada remotamente (`revoked_at IS NULL`) e não expirou por inatividade (`RF-CLI-007`);
        - se a senha do usuário não expirou conforme a política opcional do tenant (`RF-USR-004`) — caso expirada, retorna `403 PASSWORD_EXPIRED`, liberando apenas troca de senha (`PUT /api/v1/auth/password`) e logout;
        - o conjunto efetivo de permissões RBAC (`module:resource:action` + `data_scope`) e os módulos ativos (`MOD-*`) do tenant.
     3. **Write-throttling de `last_seen_at`:** para evitar pressão de escrita/WAL no Cloud SQL, o backend atualiza `user_sessions.last_seen_at = now()` somente quando `now() - last_seen_at >= 2` a `5 minutos` (nunca a cada requisição HTTP), mantendo precisão adequada para o timeout de inatividade do consultório.
     4. **Module Entitlement Guard:** bloqueia qualquer rota cujo módulo esteja desativado retornando `403 MODULE_DISABLED` (`RF-MOD-004`).
     5. **RBAC Guard (*deny-by-default*):** exige permissão explícita na rota (`RN-PER-003`) e injeta o `data_scope` (`OWN` vs. `UNIT` vs. `TENANT`) no contexto da requisição.
4. **Abstração de cache plugável para futura escala:**
   - O repositório de contexto de sessão/RBAC/entitlements será acessado atrás de uma interface Go (`AccessContextStore`). No MVP, a implementação lê diretamente do **PostgreSQL** (zero custo fixo extra e consistência imediata entre todas as instâncias do Cloud Run). Quando o volume justificar, uma implementação com **Cloud Memorystore (Redis/Valkey)** e invalidação por evento poderá ser plugada sem alterar os handlers ou regras de negócio.
5. **Revogação granular vs. global (cumprimento de `RNF-SEG-004` e `RF-AUD-002`):**
   - A validação por requisição em `user_sessions` elimina a janela de 1 hora do ID Token e entrega **revogação imediata *server-side* por sessão/dispositivo**, sem gerar escritas de rotação de *refresh token* no Cloud SQL (a renovação do token permanece integralmente na infraestrutura do Google Identity Platform).
   - **Revogação de uma sessão específica (`POST /api/v1/sessions/{id}/revoke` — `US-02-07`):** o backend marca **exclusivamente** `revoked_at = now()` na linha correspondente de `user_sessions` no PostgreSQL (efeito imediato na próxima requisição HTTP desse dispositivo via `X-Session-Id`), **sem** invocar `RevokeRefreshTokens(firebase_uid)` — preservando as demais sessões legítimas do mesmo usuário em outros dispositivos.
   - **Revogação global / inativação de usuário / troca de senha (`RF-USR-005`, `US-02-03`):** o backend marca `revoked_at = now()` em **todas** as sessões ativas do usuário em `user_sessions` **e** invoca `RevokeRefreshTokens(firebase_uid)` no Identity Platform, impedindo renovação de tokens em qualquer dispositivo.
6. **Modelo de identidade para múltiplas filiais (`MOD-MULTI`) e premissa de tenant no MVP:**
   - **Múltiplas clínicas filiais do mesmo grupo/dono (`MOD-MULTI`):** pertencem ao **mesmo `tenant_id`** como múltiplas unidades (`units`). Um único e-mail/`firebase_uid` pode gerenciar ou atuar em várias filiais por meio da tabela associativa **`user_units`** (`(tenant_id, user_id, unit_id)`), alternando a unidade operacional ativa via header `X-Unit-Id` (validado contra os vínculos autorizados do usuário e seu `data_scope`).
   - **Tenants distintos (clínicas independentes):** no MVP adota-se a premissa de **1 e-mail (`firebase_uid`) = 1 `tenant_id`** para manter os Custom Claims enxutos e o fluxo de login direto; contudo, a restrição de banco já será definida como `UNIQUE (tenant_id, firebase_uid)` (e não global), permitindo evoluir para seletor de tenant em releases futuras sem migração destrutiva.
7. **Convite seguro (`RF-USR-003`) e auditoria de falhas de login (`RF-AUD-001`):**
   - Ao criar um usuário (`POST /api/v1/users`), o backend cria/reconcilia de forma idempotente a identidade no Identity Platform (por e-mail/`firebase_uid`), grava os Custom Claims enxutos (`{"tid","uid"}`), persiste o usuário em status `INVITED` no PostgreSQL e **enfileira via Cloud Tasks** o envio do link temporário de definição de senha (`PasswordResetLinkWithSettings`) pelo provedor de e-mail transacional — evitando usuários órfãos ou perda de convite em falhas transitórias de e-mail.
   - Como tentativas de login com senha incorreta ocorrem diretamente no Identity Platform (e *Blocking Functions* como `beforeSignIn` **não** são disparadas quando as credenciais falham), o registro de `LOGIN_FAILED` e bloqueios por força bruta em `audit_logs` (`US-02-06`) é garantido via **Cloud Audit Logs (Identity Toolkit API) → Log Sink → Cloud Tasks → `POST /internal/v1/audit/auth-events`**, sem expor credenciais ao backend Go. Tentativas contra e-mails existentes são vinculadas ao respectivo `tenant_id` em `audit_logs`; tentativas contra e-mails inexistentes (sem `tenant_id` associado) permanecem registradas no Cloud Logging para monitoramento anti-enumeração e alertas de segurança.
8. **Política configurável de força e expiração opcional de senha por clínica (`RF-USR-004`):**
   - **Baseline global + regras por tenant:** habilita-se política de senha forte padrão no Identity Platform (alinhada ao NIST SP 800-63B — mínimo de 10 caracteres + complexidade) complementada por `tenants.password_policy_json`, validada pelo backend Go no endpoint `PUT /api/v1/auth/password` (que aplica a alteração no Identity Platform via Admin SDK, atualiza `users.password_changed_at = now()`, grava evento em `audit_logs` e revoga as demais sessões do usuário).
   - **Expiração opcional controlada no PostgreSQL:** configurável por clínica em `tenants.password_expiration_days` (padrão `NULL` = desabilitado, em linha com NIST SP 800-63B). Quando ativo e `now() > users.password_changed_at + make_interval(days => password_expiration_days)`, o middleware bloqueia rotas operacionais com `403 PASSWORD_EXPIRED` até que o usuário conclua a troca via `PUT /api/v1/auth/password`.

## Alternativas Consideradas

- **Opção A — Provisionar Cloud Memorystore (Redis/Valkey) já no MVP:** descartada por adicionar custo fixo mensal e complexidade de rede/VPC antes de existir gargalo real de leitura no Cloud SQL.
- **Opção B — Cache em memória local por instância do Cloud Run com TTL de 30s:** descartada por violar o requisito de efeito imediato (`RN-PER-002`, `RF-AUD-002`) em ambientes multi-instância.
- **Opção C — Construir autenticação própria do zero no Go (senhas, reset, MFA):** descartada para evitar reinventar fluxos críticos de segurança e aproveitar integração nativa com Firebase Hosting/Auth e ecossistema GCP.
- **Opção D — Token Exchange com emissão de JWT curto e *Refresh Token Rotation* próprio no backend Go:** descartada no MVP por adicionar gestão de chaves de assinatura no Secret Manager, maior pressão de escritas/*row locks* no Cloud SQL a cada refresh e complexidade de concorrência no interceptor Flutter Web (múltiplas abas/requisições), sem ganho prático de revogação sobre `user_sessions`. Como a validação fica encapsulada no middleware de autenticação, essa opção (ou *Firebase Session Cookies `HttpOnly`*) pode ser adotada futuramente sem alterar os casos de uso de domínio.

## Consequências

- **Positivas:** segurança delegada a um IdP enterprise do Google com custo mínimo de infra e menor pressão de escrita no PostgreSQL, Custom Claims mínimos (< 200 bytes), revogação e alterações de RBAC/módulos com consistência imediata em Cloud Run *stateless*, atendimento completo a `RF-USR-004` (força e expiração opcional por tenant) sem precisar de Identity Platform Multi-Tenancy, e caminho limpo para Memorystore sem refatoração.
- **Trade-offs / Atenções:** adiciona 1 consulta indexada leve ao PostgreSQL por requisição (mitigada mantendo índices em `(tenant_id, user_id)`, *write-throttling* em `last_seen_at` e execução na mesma conexão/transação RLS quando oportuno). O uso de `Bearer` via Firebase Auth SDK na Web exige política estrita de **CSP (Content Security Policy)** e sanitização rigorosa contra XSS no Firebase Hosting (`RNF-SEG-004`); o frontend Flutter deve enviar `X-Session-Id` criado no login e tratar `403 PASSWORD_EXPIRED` redirecionando para a tela de troca de senha.
