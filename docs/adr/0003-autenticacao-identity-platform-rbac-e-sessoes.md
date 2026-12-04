# ADR-0003 — Autenticação com Identity Platform, Custom Claims Enxutos e Validação Imediata de RBAC/Sessões

- **Status:** Aceito
- **Data:** 2026-12-03
- **Requisitos Relacionados:** `RF-MOD-003`, `RF-MOD-004`, `RF-USR-003`, `RF-USR-004`, `RF-USR-005`, `RF-PER-001`, `RF-PER-002`, `RF-PER-003`, `RF-PER-004`, `RF-PER-005`, `RN-PER-001`, `RN-PER-002`, `RN-PER-003`, `RF-AUD-001`, `RF-AUD-002`, `RNF-SEG-004`, `MOD-CORE`, `EP-02`, `US-02-04`, `US-02-05`, `US-02-07`

---

## Contexto

O OdontoBit exige autenticação robusta, MFA opcional/evoluível, proteção contra força bruta e **efeito imediato** para:
- revogação remota de sessões (`RF-AUD-002`) e inativação de usuários (`RF-USR-005`);
- alteração de permissões RBAC (`RN-PER-002`);
- ativação ou desativação de módulos (`RF-MOD-003`).

Entretanto, o **Google Cloud Identity Platform / Firebase Auth** emite JWTs (ID Tokens) com validade padrão de 1 hora (e limite de 1.000 bytes para Custom Claims), e o **Cloud Run** é *stateless* com múltiplas instâncias simultâneas.

## Decisão

1. **Provedor de Identidade (IdP):** utilizar **Google Cloud Identity Platform / Firebase Auth** para credenciais, troca segura de senha, verificação de e-mail, MFA/TOTP e gestão de tokens no cliente Flutter Web.
2. **Custom Claims estritamente enxutos (< 200 bytes):**
   - Armazenar apenas identificadores estáveis no token:
     ```json
     {"tid":"<tenant_uuid>","uid":"<internal_user_uuid>","sid":"<session_hint_opt>"}
     ```
   - **Nunca** armazenar a lista completa de permissões RBAC ou o mapa de módulos nos Custom Claims (evita estourar o limite de 1.000 bytes e elimina janela de defasagem de até 1 hora).
3. **Validação imediata no backend Go (Cloud Run):**
   - Toda requisição autenticada passa por uma cadeia de middlewares:
     1. **Auth Middleware:** valida assinatura e expiração do ID Token via Firebase Admin SDK (`VerifyIDToken`), extraindo `firebase_uid`, `tid` e `uid`.
     2. **Session & AuthZ Context Middleware:** realiza uma consulta leve indexada no PostgreSQL (em tabela de contexto de acesso do usuário + sessões ativas + mapa de entitlements do tenant) verificando em uma única ida ao banco:
        - se o usuário e o tenant estão `ACTIVE`;
        - se a sessão corrente (`user_sessions`) não foi revogada remotamente (`revoked_at IS NULL`) e não expirou por inatividade;
        - o conjunto efetivo de permissões RBAC (`module:resource:action` + `data_scope`) e os módulos ativos (`MOD-*`) do tenant.
     3. **Module Entitlement Guard:** bloqueia qualquer rota cujo módulo esteja desativado retornando `403 MODULE_DISABLED` (`RF-MOD-004`).
     4. **RBAC Guard (*deny-by-default*):** exige permissão explícita na rota (`RN-PER-003`) e injeta o `data_scope` (`OWN` vs. `UNIT` vs. `TENANT`) no contexto da requisição.
4. **Abstração de cache plugável para futura escala:**
   - O repositório de contexto de sessão/RBAC/entitlements será acessado atrás de uma interface Go (`AccessContextStore`). No MVP, a implementação lê diretamente do **PostgreSQL** (zero custo fixo extra e consistência imediata entre todas as instâncias do Cloud Run). Quando o volume justificar, uma implementação com **Cloud Memorystore (Redis/Valkey)** e invalidação por evento poderá ser plugada sem alterar os handlers ou regras de negócio.
5. **Revogação granular vs. global:**
   - **Revogação de uma sessão específica (`POST /api/v1/sessions/{id}/revoke` — `US-02-07`):** o backend marca **exclusivamente** `revoked_at = now()` na linha correspondente de `user_sessions` no PostgreSQL (efeito imediato na próxima requisição HTTP desse dispositivo via `X-Session-Id`), **sem** invocar `RevokeRefreshTokens(firebase_uid)` — preservando as demais sessões legítimas do mesmo usuário em outros dispositivos.
   - **Revogação global / inativação de usuário / troca de senha (`RF-USR-005`, `US-02-03`):** o backend marca `revoked_at = now()` em **todas** as sessões ativas do usuário em `user_sessions` **e** invoca `RevokeRefreshTokens(firebase_uid)` no Identity Platform, impedindo renovação de tokens em qualquer dispositivo.
6. **Modelo de identidade para múltiplas filiais (`MOD-MULTI`) e premissa de tenant no MVP:**
   - **Múltiplas clínicas filiais do mesmo grupo/dono (`MOD-MULTI`):** pertencem ao **mesmo `tenant_id`** como múltiplas unidades (`units`). Um único e-mail/`firebase_uid` pode gerenciar ou atuar em várias filiais por meio da tabela associativa **`user_units`** (`(tenant_id, user_id, unit_id)`), alternando a unidade operacional ativa via header `X-Unit-Id` (validado contra os vínculos autorizados do usuário e seu `data_scope`).
   - **Tenants distintos (clínicas independentes):** no MVP adota-se a premissa de **1 e-mail (`firebase_uid`) = 1 `tenant_id`** para manter os Custom Claims enxutos e o fluxo de login direto; contudo, a restrição de banco já será definida como `UNIQUE (tenant_id, firebase_uid)` (e não global), permitindo evoluir para seletor de tenant em releases futuras sem migração destrutiva.
7. **Convite seguro (`RF-USR-003`) e auditoria de falhas de login (`RF-AUD-001`):**
   - Ao criar um usuário (`POST /api/v1/users`), o backend cria a identidade no Identity Platform, grava os Custom Claims enxutos (`{"tid","uid"}`) e gera um link temporário de definição de senha (`PasswordResetLinkWithSettings`) entregue via provedor de e-mail transacional.
   - Como tentativas de login com senha incorreta ocorrem diretamente no Identity Platform, o registro de `LOGIN_FAILED` em `audit_logs` (`US-02-06`) é garantido via **Cloud Audit Logs / Blocking Function (`beforeSignIn`)** do Identity Platform encaminhada de forma assíncrona ao endpoint interno `POST /internal/v1/audit/auth-events` (via Cloud Tasks), garantindo rastreabilidade de força bruta sem expor credenciais ao backend Go.

## Alternativas Consideradas

- **Opção A — Provisionar Cloud Memorystore (Redis/Valkey) já no MVP:** descartada por adicionar custo fixo mensal e complexidade de rede/VPC antes de existir gargalo real de leitura no Cloud SQL.
- **Opção B — Cache em memória local por instância do Cloud Run com TTL de 30s:** descartada por violar o requisito de efeito imediato (`RN-PER-002`, `RF-AUD-002`) em ambientes multi-instância.
- **Opção C — Construir autenticação própria do zero no Go (senhas, reset, MFA):** descartada para evitar reinventar fluxos críticos de segurança e aproveitar integração nativa com Firebase Hosting/Auth e ecossistema GCP.

## Consequências

- **Positivas:** segurança delegada a um IdP enterprise do Google, Custom Claims mínimos (< 200 bytes), revogação e alterações de RBAC/módulos com consistência imediata em Cloud Run *stateless*, e caminho limpo para Memorystore sem refatoração.
- **Trade-offs / Atenções:** adiciona 1 consulta indexada leve ao PostgreSQL por requisição (mitigada mantendo índices em `(tenant_id, user_id)` e executando-a na mesma conexão/transação RLS quando oportuno). O frontend Flutter deve enviar um identificador de sessão (`X-Session-Id`) criado no login para permitir revogação granular por dispositivo no painel de sessões ativas.
