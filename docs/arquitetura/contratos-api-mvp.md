# Contratos de API REST e Workflow OpenAPI 3.1 (MVP)

Este documento define o workflow **"Types-First"** com **Huma v2**, as convenções globais da API REST do `services/api/` e o mapa de recursos/endpoints do **MVP (`EP-01` a `EP-09`)**, em conformidade com [ADR-0001](../adr/0001-arquitetura-gcp-cloud-run-go-e-onboarding-firebase.md) a [ADR-0009](../adr/0009-operacao-saas-mailer-rate-limiting-e-infra-piloto.md).

---

## 1. Workflow "Types-First" com Huma v2 (`ADR-0004`)

O contrato canônico da API é o arquivo **`docs/api/openapi.yaml`** (OpenAPI 3.1), **gerado e versionado** a partir das declarações tipadas em Go do **Huma v2** (sem manutenção manual duplicada):

```mermaid
flowchart LR
    T["1. Definir/Editar structs e rotas<br/>no Huma v2 (Go)"] --> G["2. Rodar cmd/openapi-gen<br/>Gera docs/api/openapi.yaml (3.1)"]
    G --> R["3. Revisar diff do contrato<br/>em PR antes dos casos de uso"]
    R --> I["4. Implementar casos de uso<br/>(sqlc + RLS + testes)"]
    R --> D["5. Gerar cliente Dart em apps/manager<br/>(swagger_parser: Retrofit + Dio + Freezed)"]
```

### Regras do Workflow
1. **Revisão de contrato antes da lógica:** toda nova funcionalidade ou mudança de payload começa pela definição dos tipos Go e registro da operação no Huma v2, gerando o diff de `docs/api/openapi.yaml` para revisão antes da implementação dos casos de uso e telas Flutter.
2. **Geração de Cliente Dart (`swagger_parser`) + Fallback `Downgrade()`:** o `apps/manager/` gera clientes `Retrofit`/`Dio` e DTOs `Freezed` em `lib/generated/` diretamente a partir de `docs/api/openapi.yaml` (3.1) via `swagger_parser` (`ADR-0006`, 100% Dart, sem JVM/Docker). O `cmd/openapi-gen` mantém suporte opcional a `api.OpenAPI().DowngradeYAML()` (3.0.3) apenas como fallback para ferramentas externas que ainda exijam 3.0.3.
3. **Verificação de Drift no CI:** o pipeline executa `go run ./cmd/openapi-gen --check` e falha caso `docs/api/openapi.yaml` esteja desatualizado em relação ao código Go.

---

## 2. Convenções Globais da API REST

### 2.1. Prefixos de Rotas e Autenticação

| Prefixo | Público-Alvo | Autenticação |
| :--- | :--- | :--- |
| `/api/v1/*` | Aplicação `apps/manager/` | `Authorization: Bearer <IdentityPlatform_ID_Token>` + `X-Session-Id` (`ADR-0003`) |
| `/internal/v1/*` | Cloud Tasks, Cloud Functions (GCP) e `cmd/admin-cli` (`ADR-0009`) | Token **OIDC** de Service Account autorizada no Cloud Run IAM (inacessível publicamente; sem acesso a `patients`/prontuários — `RN-MOD-006`) |
| `/public/v1/*` | Validação pública (QR Code de documentos/recibos), descoberta de países (`apps/landing-page/`) e recuperação de senha (`apps/manager/`) | Sem login; rate-limited (`LayeredLimiter`); sem relaxar RLS — consulta apenas `document_verifications`, `localization.Registry` em memória ou resolução restrita de e-mail via pool de controle `odontobit_provisioner` (zero acesso a dados clínicos/financeiros), aplicando mutações de sessão/usuário sob `WithTenantTx` em `odontobit_app` (`RF-DOC-007`, `RF-LOC-003`, `RF-USR-004`, `ADR-0003`) |
| `/healthz`, `/readyz` | Cloud Run / Cloud Monitoring | Probes de saúde e conectividade com Cloud SQL (`US-01-05`) |

### 2.2. Headers Padronizados

- `Authorization: Bearer <jwt>` — ID Token do Identity Platform.
- `X-Session-Id: <uuid>` — Identificador da sessão registrada em `user_sessions` (permite revogação imediata por dispositivo — `RF-AUD-002`).
- `X-Unit-Id: <uuid>` — Unidade operacional selecionada (opcional no MVP; padrão = unidade default do tenant; preparado para `MOD-MULTI`).
- `Idempotency-Key: <string>` — Obrigatório em provisionamento interno (`POST /internal/v1/tenants/provision`), atualização administrativa de entitlements (`PUT /internal/v1/tenants/{tenantId}/entitlements`), envio de e-mail interno (`POST /internal/v1/tasks/send-email`), recebimentos financeiros (`POST /api/v1/financial/payments`) e emissão de documentos (`POST /api/v1/clinical/documents/*`). Reuso da mesma chave com payload divergente retorna `409 IDEMPOTENCY_KEY_CONFLICT`.
- `ETag: "v<int>"` / `If-Match: "v<int>"` — **Concorrência otimista (*lost updates*):** recursos mutáveis críticos (`clinic_profiles`, `units`/`tenants` na configuração regional `PUT /api/v1/clinic/localization`, `users`, `roles`, `patients`, `appointments`, `clinical_evolutions` em rascunho, `treatment_plans` e `financial_entries`) retornam o campo `version` no JSON **e** o header `ETag` (exposto via CORS junto a `X-Request-Id` e `Retry-After` em `Access-Control-Expose-Headers: ETag, X-Request-Id, Retry-After`); requisições `PATCH`/`PUT` sobre esses recursos exigem `If-Match` e retornam `412 PRECONDITION_FAILED` (`CONCURRENT_MODIFICATION`) em caso de divergência.
- `X-Request-Id: <uuid>` — Correlação de logs estruturados no Cloud Logging.

### 2.3. Formato de Erros (RFC 9457 — Problem Details)

Todas as respostas `4xx`/`5xx` seguem o padrão nativo do Huma v2 (`application/problem+json`) enriquecido com `code` de domínio:

```json
{
  "type": "https://api.odontobit.com/errors/module-disabled",
  "title": "Módulo desativado",
  "status": 403,
  "detail": "O módulo MOD-FIN não está ativo para esta clínica.",
  "code": "MODULE_DISABLED",
  "module": "MOD-FIN",
  "request_id": "0195c8a1-..."
}
```

#### Códigos de Erro Padronizados do MVP

| HTTP | `code` | Cenário |
| :-: | :--- | :--- |
| `400` | `PASSWORD_RESET_TOKEN_INVALID` | Código `oob_code` de redefinição de senha ausente, malformado, expirado, já consumido ou inelegível (`US-02-04`, `RF-USR-004`, `ADR-0003`). |
| `401` | `AUTH_TOKEN_INVALID` / `SESSION_REVOKED` | Token expirado/inválido ou sessão revogada remotamente (`RF-AUD-002`). |
| `403` | `MODULE_DISABLED` | Tentativa de acessar rota de módulo desativado no tenant (`RF-MOD-004`). |
| `403` | `PERMISSION_DENIED` | Perfil RBAC sem permissão ou acesso bloqueado por sigilo clínico (`RN-PER-003`, `RF-PER-005`). |
| `403` | `PASSWORD_EXPIRED` | Senha do usuário vencida conforme política opcional do tenant (`RF-USR-004`, `ADR-0003`); somente troca de senha e logout permanecem liberados. |
| `403` | `EMAIL_NOT_VERIFIED` | Tentativa de bootstrap em `POST /api/v1/auth/sessions` sem `email_verified = true` no ID Token do Identity Platform — aplica-se tanto a usuários `INVITED` quanto a usuários `ACTIVE` após troca de e-mail pendente de verificação (`ADR-0003`). |
| `403` | `LEGAL_ACCEPTANCE_REQUIRED` | Termos de Uso e/ou DPA vigentes pendentes de aceite pelo Administrador da Clínica (`RN-MOD-006`); bloqueia operação para todos os usuários do tenant, mantendo liberados apenas leitura de sessão/termos (`GET /api/v1/auth/me`, `GET/POST /api/v1/clinic/legal-acceptances`), logout e — em `READ_ONLY` — exportações legais `AllowInReadOnly`. |
| `403` | `PLAN_LIMIT_EXCEEDED` | Cota do plano comercial atingida (dentistas ativos, usuários ativos, unidades ou armazenamento — `RN-MOD-005`); inclui `limit_key`, `current_usage` e `max_allowed`. |
| `403` | `TENANT_READ_ONLY` | Assinatura em modo somente leitura por inadimplência pós-carência (`RN-MOD-004`); escrita bloqueada, mantendo `GET`/`HEAD`, gestão de sessão/senha, aceite de termos e rotas `POST` *allowlisted* (`AllowInReadOnly`) de exportação legal (`patients/{id}/export`, `patients/export-list`, `patients/{id}/evolutions/pdf`, `reports/*/export`, `tax-exports/*/validate` e `.../export`) liberadas. |
| `403` | `TENANT_SUSPENDED` | Tenant pendente de ativação (`PENDING_PAYMENT`) ou suspenso administrativamente (`SUSPENDED`). |
| `409` | `EMAIL_ALREADY_IN_USE_OTHER_TENANT` | Tentativa de provisionar ou convidar um e-mail/identidade `firebase_uid` já vinculado a outro tenant ativo no MVP (impede sobrescrita silenciosa de Custom Claims `{"tid","usr"}` — `ADR-0003`). |
| `409` | `MODULE_DEPENDENCY_CONFLICT` | Ativação sem dependência obrigatória ou desativação com dependente ativo (`RF-MOD-002`). |
| `409` | `DUPLICATE_NATIONAL_ID` | Documento de identificação (`national_id_type` + `national_id`) já existente em outro paciente do mesmo tenant (`RF-PAC-005`). |
| `409` | `APPOINTMENT_CONFLICT` | Sobreposição de horário para dentista, sala ou paciente sem permissão de encaixe (`RF-AGE-006`). |
| `409` | `EVOLUTION_IMMUTABLE` | Tentativa de editar/excluir evolução já assinada (`RF-CLN-005`). |
| `409` | `LAST_ADMIN_PROTECTED` | Tentativa de inativar ou remover permissão do último Administrador ativo (`RN-PER-001`). |
| `409` | `CURRENCY_MISMATCH` | Tentativa de liquidar ou transferir valores entre contas/lançamentos com `currency_code` distintos sem conversão explícita (`RN-LOC-005`). |
| `409` | `IDEMPOTENCY_KEY_CONFLICT` | Reuso da mesma `Idempotency-Key` com payload divergente (`request_hash` distinto) ou operação ainda em processamento concorrente (`IN_PROGRESS`). |
| `412` | `CONCURRENT_MODIFICATION` | Conflito de concorrência otimista (`If-Match` divergente da `version` atual do registro no PostgreSQL); cliente deve recarregar o recurso antes de reaplicar a edição. |
| `422` | `VALIDATION_ERROR` | Erro de schema/campos (inclui array `errors` com localização do campo). |
| `422` | `INVALID_COUNTRY_DOCUMENT` | Documento fiscal, civil, endereço ou licença profissional inválido segundo o `CountryPack` ativo (inclui `reason_code` estruturado traduzível — `RF-LOC-002`, `ADR-0008`). |
| `422` | `ALLERGY_CONFLICT_UNCONFIRMED` | Prescrição com princípio ativo em alerta de alergia sem confirmação explícita (`RN-DOC-003`). |
| `422` | `TAX_EXPORT_VALIDATION_FAILED` | Pendências fiscais antes da exportação regulatória do país (ex.: CPF/natureza no Carnê-Leão via `MOD-LOC-BR` — `RF-IR-002`). |
| `429` | `RATE_LIMIT_EXCEEDED` | Limite de requisições atingido em rota protegida por rate limiting distribuído (inclui header `Retry-After` — `RNF-SEG-004`, `ADR-0009`). |

### 2.4. Paginação, Filtros e Ordenação

- Listagens aceitam `limit` (padrão `20`, máximo `100`), `cursor` (para feeds/logs/buscas) ou `page` (para tabelas administrativas), `q` (busca textual) e `sort`.
- Envelope padrão de coleção:
  ```json
  { "items": [], "meta": { "limit": 20, "next_cursor": "...", "total": 142 } }
  ```

---

## 3. Contrato do Handoff Interno (Firebase → Cloud Tasks → Cloud Run)

### `POST /internal/v1/tenants/provision`

Acionado exclusivamente pelo **Cloud Tasks** após confirmação de pagamento no `BillingProvider` (`ADR-0001`, `US-01-01`) **ou** pela **`cmd/admin-cli`** do Superadmin via OIDC/IAM no piloto (`ADR-0009`, suportando `send_invite: true` para criar o master user em `INVITED` e disparar o link seguro de ativação por e-mail, além de `legal_acceptance` opcional quando já aceito na landing page).

- **Headers obrigatórios:** `Authorization: Bearer <OIDC_Token>`, `Idempotency-Key: <onboarding_id>`
- **Request Body:**
  ```json
  {
    "onboarding_id": "onb_0195c8a1...",
    "billing_provider": "asaas",
    "billing_subscription_id": "sub_123456",
    "plan_code": "ESSENCIAL",
    "addon_modules": ["MOD-FIN"],
    "country_code": "BR",
    "default_locale": "pt-BR",
    "currency_code": "BRL",
    "timezone": "America/Sao_Paulo",
    "data_region": "southamerica-east1",
    "entity_type": "ORGANIZATION",
    "clinic": {
      "legal_name": "Clínica Sorriso Ltda",
      "trade_name": "Sorriso Odontologia",
      "tax_id_type": "CNPJ",
      "tax_id": "12345678000199"
    },
    "master_user": {
      "firebase_uid": "fb_uid_abc123",
      "full_name": "Dra. Ana Paula Silva",
      "email": "ana@sorriso.com.br",
      "national_id_type": "CPF",
      "national_id": "12345678901",
      "is_dentist": true,
      "license_authority": "CRO",
      "license_region": "SP",
      "license_number": "12345"
    }
  }
  ```
- **Comportamento idempotente e tolerante a falhas parciais (`PENDING` → `DB_PROVISIONED` → `COMPLETED`):**
  1. Se `Idempotency-Key` já consta em `provisioning_requests` com `status = 'COMPLETED'`, retorna `200 OK` com o mesmo payload de resultado (sem duplicar tenant nem usuário).
  2. Se consta como `DB_PROVISIONED` (falha anterior ao gravar Custom Claims no Identity Platform), reaplica de forma idempotente os Custom Claims (`{"tid","usr"}`), promove para `COMPLETED` e retorna `200 OK`.
  3. Caso contrário, executa em transação atômica: cria `tenants`, `units` (default), `clinic_profiles`, `tenant_entitlements` (validando grafo de dependências `RF-MOD-002` e ativando automaticamente o `MOD-LOC-<ISO>` correspondente ao `country_code` quando instalado — `RN-LOC-004`), `roles` padrão, `users` (perfil `ADMIN`), vínculo em `user_units`, `dentist_profiles` (se `is_dentist`) e registra `provisioning_requests` como `DB_PROVISIONED`. **Resiliência pós-pagamento:** a `apps/landing-page/` deve pré-validar documentos/campos usando `GET /public/v1/localization/countries` antes do checkout; caso ainda assim um campo cadastral secundário chegue incompleto após o pagamento, o provisionamento não bloqueia a criação do tenant/usuário (sinalizando pendência para complementação no primeiro acesso em `apps/manager/`). Após o commit, define Custom Claims enxutos (`{"tid","usr"}`) no Identity Platform e promove para `COMPLETED`.
  4. Retorna `201 Created` com `{ "tenant_id": "...", "unit_id": "...", "master_user_id": "...", "enabled_modules": [...] }`.

### `PUT /internal/v1/tenants/{tenantId}/entitlements`

Acionado pelo operador SaaS ou pelo webhook de upgrade/downgrade/inadimplência/reativação do `BillingProvider` (via Cloud Tasks + OIDC + `Idempotency-Key`) para atualizar plano, limites, módulos contratados e `tenant_status` (`PENDING_PAYMENT`/`ACTIVE`/`GRACE_PERIOD`/`READ_ONLY`/`SUSPENDED`) (`US-01-02`, `RF-MOD-001`, `RF-MOD-002`, `RF-MOD-005`, `RN-MOD-004`).
- Valida grafo de dependências obrigatórias (`409 MODULE_DEPENDENCY_CONFLICT`), preserva dados históricos ao desativar módulos, garante idempotência transacional via `internal_idempotency_keys` (`409 IDEMPOTENCY_KEY_CONFLICT` se payload divergente) e grava evento `MODULE_TOGGLE` / `TENANT_STATUS_CHANGE` em `audit_logs` + `platform_admin_audit_logs`.

### `POST /internal/v1/audit/auth-events`

Acionado de forma assíncrona via **Cloud Audit Logs (Identity Toolkit API) → Log Sink → Cloud Tasks** para registrar eventos `LOGIN_FAILED` e bloqueios por força bruta de usuários cadastrados na tabela imutável `audit_logs` (`ADR-0003`, `RF-AUD-001`, `US-02-06`). Tentativas com e-mails inexistentes ficam apenas no Cloud Logging.

### Demais Rotas Internas Operacionais (`cmd/admin-cli` e Workers Cloud Tasks — `ADR-0009`)

Todas autenticadas via OIDC IAM, com `reason` obrigatório nas mutações administrativas, registro *append-only* em `platform_admin_audit_logs` e **separação estrita de pools PostgreSQL (`ADR-0002`, `RN-MOD-006`)**: rotas administrativas usam `odontobit_provisioner` (zero acesso a prontuários/pacientes), enquanto workers de domínio em escopo de tenant usam `odontobit_app` + `WithTenantTx(tenant_id)` (RLS ativo):

| Método e Rota | Origem / Pool DB | Finalidade |
| :--- | :--- | :--- |
| `GET /internal/v1/tenants` e `GET /internal/v1/tenants/{tenantId}` | `cmd/admin-cli` (`odontobit_provisioner`) | Consulta exclusivamente metadados administrativos do tenant (plano, `plan_limits_json`, `billing_provider`, `billing_subscription_id`, `storage_used_bytes`, `status`, módulos, contagens agregadas de usuários, status de Termos/DPA). |
| `GET /internal/v1/provisioning-requests` e `POST /internal/v1/provisioning-requests/{idempotencyKey}/reconcile` | `cmd/admin-cli` (`odontobit_provisioner`) | **Fallback humano operacional (`RF-MOD-001`):** inspeciona e reconcilia solicitações de provisionamento travadas ou com falha pós-pagamento (`PENDING`/`DB_PROVISIONED`), ou destrava clientes em `PENDING_PAYMENT`/`SUSPENDED` com `--reason` obrigatório e registro em `platform_admin_audit_logs` (sem acesso clínico). |
| `POST /internal/v1/tenants/{tenantId}/users/{userId}/resend-invite` | `cmd/admin-cli` (`odontobit_provisioner`) | Reenvia convite seguro do usuário master/administrador ainda em `INVITED` (ou link de verificação pendente) para destravar onboarding assistido no piloto (`ADR-0003`, `ADR-0009`). |
| `POST /internal/v1/tenants/{tenantId}/offboarding-export` | `cmd/admin-cli` (`odontobit_provisioner` apenas enfileira) | Apenas valida o tenant/audita a solicitação e enfileira o worker de offboarding (`odontobit_app` + `WithTenantTx`), **sem jamais retornar conteúdo ou Signed URL ao Superadmin**; o pacote criptografado é disponibilizado exclusivamente ao Administrador da Clínica autenticado / e-mail verificado do Controlador (`RN-MOD-006`). |
| `POST /internal/v1/tasks/send-email` | Cloud Tasks (`odontobit_provisioner`) | Worker idempotente (`Idempotency-Key` persistida em `internal_idempotency_keys` com padrão *Claim/Lease* fora da transação de I/O) que envia e-mails transacionais via `internal/platform/mailer.Mailer` (Resend em produção / Mailpit local — `ADR-0009`). |
| `POST /internal/v1/tasks/patient-exports/{exportId}` | Cloud Tasks (`odontobit_app` + `WithTenantTx`) | Worker assíncrono em escopo de tenant (`tenant_id` no payload assinado) que monta o pacote ZIP do dossiê exportável do paciente (`RF-PAC-009`), grava em `tenants/{tenant_id}/exports/` no GCS e atualiza `patient_exports` sob RLS. |

---

## 4. Mapa de Recursos e Endpoints do MVP

### 4.1. Sessão, Bootstrap, Clínica, Usuários, RBAC e Módulos (`MOD-CORE` — `EP-01`, `EP-02`)

| Método e Rota | Módulo | Permissão RBAC | Escopo / História |
| :--- | :---: | :--- | :--- |
| `GET /public/v1/localization/countries` | *(público)* | *(nenhuma)* | Lista países/pacotes disponíveis (`GENERIC` + `MOD-LOC-<ISO>` instalados) e metadados de pré-validação/máscaras para detecção automática por idioma e escolha manual na `apps/landing-page/` (`US-01-06`, `RF-LOC-003`, `RF-LOC-005`, `ADR-0008`). |
| `GET /public/v1/legal/documents/{type}/{version}` | *(público)* | *(nenhuma)* | Retorna texto versionado (Markdown/HTML) e `sha256` oficial dos Termos de Uso / DPA referenciados por `LegalDocumentSpec.content_url`, garantindo que o Manager exiba o texto exato aceito em `403 LEGAL_ACCEPTANCE_REQUIRED` (`RN-MOD-006`). |
| `POST /public/v1/auth/invite/confirm` | `MOD-CORE` | *(público — rate-limited por IP; payload no body)* | Ativação de convite para usuário `INVITED`: valida `oob_code` emitido com `ActionCodeSettings` apontando para o Manager (`/auth/activate-invite`), aplica obrigatoriamente `tenants.password_policy_json` antes de consumir o código, define a senha no Identity Platform e registra auditoria — eliminando bypass via página genérica `/__/auth/action` do Firebase (`RF-USR-004`, `ADR-0003`). |
| `POST /api/v1/auth/sessions` | `MOD-CORE` | *(autenticado — bootstrap sem `X-Session-Id`; **`AllowInReadOnly: true`**)* | Aceita `users.status IN ('ACTIVE','INVITED')`, exige `email_verified = true` no ID Token (`403 EMAIL_NOT_VERIFIED` caso contrário), promove `INVITED → ACTIVE` no 1º acesso, cria sessão em `user_sessions`, registra `LOGIN` (`USER_ACTIVATED` se 1º acesso) em `audit_logs` e retorna `session_id` + bootstrap (perfil, `tenant_status`, `pending_legal_acceptances`, `plan_limits`, `country_code`, `locale`, `currency_code`, `timezone` efetivos por `coalesce(unit, tenant)`, `localization` tipado, `enabled_modules`, `permissions`, unidade). (`US-01-06`, `US-02-03`, `US-02-04`, `US-02-06`, `ADR-0003`, `ADR-0008`) |
| `DELETE /api/v1/auth/sessions/current` | `MOD-CORE` | *(autenticado; **`AllowInReadOnly: true`**)* | Encerra sessão atual e registra `LOGOUT`. (`US-02-04`) |
| `GET /api/v1/auth/me` | `MOD-CORE` | *(autenticado)* | Retorna contexto atualizado de usuário, `tenant_status`, `pending_legal_acceptances`, `plan_limits`, parâmetros regionais efetivos (`coalesce(unit, tenant)`), `localization` (`ClientLocalizationMetadata` tipado no idioma efetivo), `enabled_modules` e permissões efetivas. (`US-01-03`, `US-01-06`, `ADR-0008`) |
| `PATCH /api/v1/auth/me` | `MOD-CORE` | *(autenticado)* | Atualiza preferência pessoal de idioma da interface (`users.preferred_locale` em `BCP 47` ou `null` para herdar da unidade/clínica), desacoplada do `CountryPack` da clínica (`RN-LOC-004`), retornando `ClientLocalizationMetadata` atualizado. (`US-01-06`, `ADR-0008`) |
| `GET / POST /api/v1/clinic/legal-acceptances` | `MOD-CORE` | `core:clinic:view` / `configure` *(liberado em `LEGAL_ACCEPTANCE_REQUIRED`; **`AllowInReadOnly: true`**)* | Consulta documentos legais vigentes/histórico de aceites e registra aceite versionado (*append-only*) de Termos de Uso e DPA pelo Administrador da Clínica (`RN-MOD-006`). (`US-01-01`) |
| `PUT /api/v1/auth/password` | `MOD-CORE` | *(autenticado — liberado em `PASSWORD_EXPIRED`; **`AllowInReadOnly: true`**)* | Valida força contra `tenants.password_policy_json`, atualiza senha no Identity Platform, grava `users.password_changed_at`, revoga demais sessões e audita evento. (`US-02-04`, `RF-USR-004`, `ADR-0003`) |
| `POST /public/v1/auth/password-reset` | `MOD-CORE` | *(público — rate-limited IP + hash de e-mail; anti-enumeração `202`)* | Inicia fluxo separado de recuperação de senha: para usuário `ACTIVE` em tenant `ACTIVE`/`GRACE_PERIOD`/`READ_ONLY`, gera link de uso único com expiração no Identity Platform (`PasswordResetLinkWithSettings` apontando para `/auth/reset-password`), enfileira e-mail localizado via `TaskEnqueuer` → `Mailer` e registra `PASSWORD_RESET_REQUESTED` em `audit_logs`; responde sempre `202 Accepted` sem revelar existência do e-mail. (`US-02-04`, `RF-USR-004`, `RF-AUD-001`, `ADR-0003`, `ADR-0009`) |
| `POST /public/v1/auth/password-reset/confirm` | `MOD-CORE` | *(público — rate-limited por IP; payload no body)* | Verifica `oob_code` no Identity Platform (`400 PASSWORD_RESET_TOKEN_INVALID` se inválido/expirado/usado), valida `new_password` contra baseline NIST SP 800-63B + `tenants.password_policy_json` (`422 VALIDATION_ERROR` **antes** de consumir o código), consome atomicamente o `oob_code` no Identity Platform + `RevokeRefreshTokens`, atualiza `users.password_changed_at`, revoga todas as `user_sessions` sob `WithTenantTx`, registra `PASSWORD_RESET` em `audit_logs` e enfileira e-mail de notificação de segurança (`204 No Content`). (`US-02-04`, `RF-USR-004`, `RF-AUD-001`, `ADR-0003`, `ADR-0009`) |
| `GET /api/v1/sessions` | `MOD-CORE` | `core:sessions:view` *(ou próprias)* | Lista sessões ativas (próprias ou de toda a clínica para Admin). (`US-02-07`) |
| `POST /api/v1/sessions/{id}/revoke` | `MOD-CORE` | `core:sessions:revoke` *(ou própria; **`AllowInReadOnly: true`** para própria)* | Revoga **somente** a sessão `{id}` no PostgreSQL (`revoked_at = now()`, sem derrubar outros dispositivos do usuário). (`US-02-07`, `ADR-0003`) |
| `POST /api/v1/sessions/revoke-all` | `MOD-CORE` | `core:sessions:revoke` *(ou próprias; **`AllowInReadOnly: true`** para próprias)* | Encerra todas as sessões ativas do usuário alvo no PostgreSQL **e** invoca `RevokeRefreshTokens` no IdP. (`US-02-07`, `RF-USR-005`) |
| `GET /api/v1/modules` | `MOD-CORE` | *(autenticado)* | Lista módulos do plano e status operacional efetivo. (`US-01-02`, `US-01-04`) |
| `PATCH /api/v1/modules/{code}` | `MOD-CORE` | `core:modules:configure` | Alterna ativação operacional (`RF-MOD-006`) validando dependências (`RF-MOD-002`). (`US-01-04`) |
| `GET / PUT /api/v1/clinic/profile` | `MOD-CORE` | `core:clinic:view` / `edit` | Consulta e atualiza dados institucionais (`If-Match`/`version` no `PUT` → `412 CONCURRENT_MODIFICATION`; `entity_type`, `tax_id`, registros sanitários, endereço internacional, `country_metadata_json` validado/normalizado pelo `CountryPack` e rodapé). (`US-02-01`, `ADR-0008`) |
| `GET / PUT /api/v1/clinic/localization` | `MOD-CORE` | `core:clinic:view` / `configure` | Consulta pacotes instalados e permite ao Administrador alternar localização regional da clínica/unidade (`If-Match`/`version` no `PUT` → `412 CONCURRENT_MODIFICATION`; `country_code`, `locale`, `currency_code`, `timezone` — ativando o respectivo `MOD-LOC-<ISO>` ou `GENERIC`, preservando histórico e auditando em `audit_logs`). (`US-01-06`, `US-02-01`, `RF-LOC-005`, `RN-LOC-004`, `RN-LOC-005`) |
| `GET /api/v1/localization/postal-lookup` | `MOD-CORE` | *(autenticado — rate-limited `429`)* | Consulta endereço postal e metadados locais (`?postal_code={code}`, ex.: logradouro, bairro, cidade, UF e `ibge_city_code` via CEP no `MOD-LOC-BR`) delegando ao `PostalLookupProvider` do `CountryPack` efetivo (`coalesce(unit, tenant)`); retorna `422 INVALID_COUNTRY_DOCUMENT` se código malformado, `404` se inexistente e `501` quando o `CountryPack` ativo (`GENERIC`) não implementa `PostalLookupProvider` (degradação graciosa para preenchimento manual em indisponibilidade externa; em `APP_ENV=local` utiliza adaptador stub determinístico). (`US-02-01` parte `b`, `US-03-01`, `RF-CLI-004`, `RF-PAC-001`, `ADR-0008`) |
| `POST /api/v1/clinic/logo/upload-url` | `MOD-CORE` | `core:clinic:edit` | Fase 1 do upload de logomarca (`PRIMARY` \| `MONOCHROME`): valida MIME (`image/png` \| `image/jpeg`, sem `SVG`), tamanho máximo (`2 MiB`) e cota `max_storage_bytes` (delta líquido usando `logo_size_bytes`/`logo_mono_size_bytes`) e emite Signed URL temporária no GCS para `staging/{tenant_id}/{upload_id}` acompanhada de **`required_headers`** (incluindo `Content-Type` e `x-goog-content-length-range`). (`US-02-01`, `RN-MOD-005`, `ADR-0005`) |
| `POST /api/v1/clinic/logo/confirm` | `MOD-CORE` | `core:clinic:edit` | Fase 2 do upload de logomarca (`If-Match`/`version` → `412 CONCURRENT_MODIFICATION`): valida existência em `staging/`, *magic bytes*/MIME real (`image/png` \| `image/jpeg`, rejeitando `SVG`), decodificação íntegra e dimensões máximas contra *image bombs* (com recorte e redimensionamento automático a partir de `US-02-01b` — Sprint 3), revalida cota `max_storage_bytes` (`403 PLAN_LIMIT_EXCEEDED`), promove ativo para `tenants/{tenant_id}/branding/`, atualiza `logo_gcs_path`/`logo_size_bytes` (ou `logo_mono_*`), ajusta `storage_used_bytes` pelo delta líquido e audita. (`US-02-01`, `RN-MOD-005`, `ADR-0005`) |
| `GET / PUT /api/v1/clinic/settings` | `MOD-CORE` | `core:clinic:view` / `configure` | Jornada de funcionamento, slot padrão, duração default, timeout de inatividade e política configurável de força/expiração opcional de senha (`RF-CLI-007`, `RF-USR-004`). (`US-02-02`, `US-02-04`) |
| `GET / POST / PATCH /api/v1/clinic/rooms` | `MOD-CORE` | `core:rooms:*` | CRUD de salas/cadeiras odontológicas. (`US-02-02`) |
| `GET / POST / DELETE /api/v1/clinic/holidays` | `MOD-CORE` | `core:clinic:configure` | Gestão de feriados e recessos. (`US-02-02`) |
| `GET / POST / PATCH /api/v1/users` | `MOD-CORE` | `core:users:*` | CRUD de usuários (`If-Match`/`version` no `PATCH`), convite seguro (`INVITED`), validação de cota de usuários/dentistas (`403 PLAN_LIMIT_EXCEEDED` — `RN-MOD-005`), sincronização de troca de e-mail com Identity Platform (reenviando convite ou link de verificação), licença profissional de dentista e soft delete (`deactivate`). (`US-02-03`) |
| `POST /api/v1/users/{id}/resend-invite` | `MOD-CORE` | `core:users:edit` | Reenvia link temporário de ativação para usuário em `INVITED` (ou link de verificação para `ACTIVE` com troca de e-mail pendente), sujeito a rate limiting (`429 RATE_LIMIT_EXCEEDED`). (`US-02-03`, `ADR-0003`, `ADR-0009`) |
| `GET / POST / PATCH / DELETE /api/v1/roles` | `MOD-CORE` | `core:roles:*` | Gestão de perfis RBAC (`If-Match`/`version` no `PATCH`), matriz de permissões e escopo (`OWN/UNIT/TENANT`). (`US-02-05`) |
| `GET /api/v1/audit/logs` | `MOD-CORE` | `core:audit:view` | Consulta paginada e filtrada do log imutável de acessos e eventos críticos. (`US-02-06`) |

### 4.2. Pacientes e Conformidade LGPD (`MOD-PAC` — `EP-03`)

| Método e Rota | Módulo | Permissão RBAC | Escopo / História |
| :--- | :---: | :--- | :--- |
| `GET / POST / PATCH /api/v1/patients` | `MOD-PAC` | `patients:records:view` / `create` | Busca incremental (`q`, `national_id`, telefone, prontuário, `external_legacy_code`) e cadastro completo/rápido (inclusive `PASSPORT`/estrangeiros) com checagem de duplicidade. (`US-01-06`, `US-03-01`, `US-03-04`) |
| `POST /api/v1/patients/merge` | `MOD-PAC` | `patients:records:merge` *(Admin)* | Mesclagem segura e auditada de prontuários duplicados (`source_patient_id → target_patient_id`), preservando histórico clínico/financeiro e marcando `merged_into_patient_id` (`RF-PAC-005`). (`US-03-04`) |
| `POST /api/v1/patients/export-list` | `MOD-PAC` | `patients:records:export` *(**`AllowInReadOnly: true`**; rate-limited)* | Exportação CSV da listagem cadastral filtrada de pacientes com sanitização contra *CSV Formula Injection* e registro `PATIENT_LIST_EXPORT` em `audit_logs` desde o MVP (`RF-PAC-010`, `RN-PAC-004`). (`US-03-04`) |
| `GET / PATCH /api/v1/patients/{id}` | `MOD-PAC` | `patients:records:view` / `edit` | Ficha 360° (adaptada aos módulos ativos e permissões; retorna `ETag`/`version` e exige `If-Match` no `PATCH` → `412 CONCURRENT_MODIFICATION`) e inativação (*soft delete*). (`US-03-01`) |
| `GET / POST / PATCH / DELETE /api/v1/patients/{id}/guardians` | `MOD-PAC` | `patients:records:edit` | Responsáveis legais e pagador financeiro padrão. (`US-03-02`) |
| `GET / POST / PATCH /api/v1/patients/{id}/alerts` | `MOD-PAC` | `patients:alerts:*` | Alertas clínicos (alergias/comorbidades) e administrativos. (`US-03-03`) |
| `GET / POST /api/v1/patients/{id}/attachment-folders` e `PATCH / DELETE /api/v1/patients/{id}/attachment-folders/{folderId}` | `MOD-PAC` | `patients:attachments:view` / `create` / `edit` / `delete` | Pastas **multi-nível** opcionais na galeria de anexos/fotos do paciente (`parent_folder_id`, validação anti-ciclo); `DELETE` de pasta com arquivos exige confirmação explícita em cascata conforme dupla confirmação (`RF-PAC-006`, `RN-PAC-003`). (`US-03-05`) |
| `GET / POST / DELETE /api/v1/patients/{id}/attachments` | `MOD-PAC` | `patients:attachments:*` | Listagem (filtrável por `folder_id` e busca por nome), upload em 2 fases (*Presign* Signed URL validando cota `max_storage_bytes` → `403 PLAN_LIMIT_EXCEEDED` → confirmação com validação MIME/SHA-256), download via Signed URL e remoção lógica (`ADR-0005`, `RN-MOD-005`). (`US-03-05`) |
| `GET / POST /api/v1/patients/{id}/consents` | `MOD-PAC` | `patients:records:edit` | Registro versionado de consentimentos LGPD (`opt-in`/`opt-out`). (`US-03-05`) |
| `GET /api/v1/patients/{id}/timeline` | `MOD-PAC` | `patients:records:view` | Linha do tempo cronológica filtrada por módulos ativos e sigilo clínico. (`US-03-05`) |
| `POST /api/v1/patients/{id}/export` e `GET /api/v1/patients/{id}/exports/{exportId}` | `MOD-PAC` | `patients:records:export` *(checa sigilo clínico para incluir `MOD-CLIN`; **`AllowInReadOnly: true`**)* | Solicita geração assíncrona (ZIP no GCS com Signed URL temporária) e obtém o dossiê exportável do prontuário do paciente (ficha, responsáveis, alertas, consentimentos, consultas e, se autorizado/ativo, anamneses, odontograma, evoluções + adendos, documentos PDF e anexos — `RF-PAC-009`, `RNF-SEG-003`, `RN-MOD-004`). (`US-03-05`) |

### 4.3. Agenda e Ciclo de Consultas (`MOD-AGE` — `EP-04`)

| Método e Rota | Módulo | Permissão RBAC | Escopo / História |
| :--- | :---: | :--- | :--- |
| `GET / PUT /api/v1/agenda/schedules/{dentistId}` | `MOD-AGE` | `agenda:schedules:*` | Escala semanal de atendimento por dentista. (`US-04-01`) |
| `GET / POST / DELETE /api/v1/agenda/blocks` | `MOD-AGE` | `agenda:blocks:*` | Bloqueios (`BLOCK`), compromissos administrativos bloqueantes (`COMMITMENT`, `is_blocking = true`) e lembretes internos não-bloqueantes (`COMMITMENT`, `is_blocking = false`, `title` opcional com sugestão na UI) por dentista, sala ou globais (`RF-AGE-004`, `RN-AGE-003`). (`US-04-01`) |
| `GET /api/v1/agenda/calendar` | `MOD-AGE` | `agenda:appointments:view` | Visão individual (`dentist_id`) ou global lado a lado (`dentist_ids[]`/`room_ids[]`), respeitando escopo `OWN`. (`US-04-02`, `US-04-03`) |
| `POST / PATCH /api/v1/appointments` | `MOD-AGE` | `agenda:appointments:create` / `edit` | Agendamento rápido/completo, drag-and-drop/redimensionamento (`If-Match`/`version` no `PATCH` → `412 CONCURRENT_MODIFICATION`) com validação atômica de conflito e encaixe autorizado. (`US-04-04`) |
| `POST /api/v1/appointments/{id}/transition` | `MOD-AGE` | `agenda:appointments:edit` | Transições da máquina de estados (`If-Match`/`version` obrigatório; `CONFIRM`, `CHECK_IN`, `START`, `FINISH`, `NO_SHOW`, `CANCEL`, `RESCHEDULE`) + checkout adaptativo. (`US-04-05`, `US-04-06`) |
| `GET /api/v1/agenda/waiting-room` | `MOD-AGE` | `agenda:appointments:view` | Painel em tempo real de pacientes `Aguardando` com tempo decorrido desde check-in. (`US-04-05`) |

### 4.4. Catálogo de Serviços e Tabela Particular (`MOD-SERV` — `EP-05`)

| Método e Rota | Módulo | Permissão RBAC | Escopo / História |
| :--- | :---: | :--- | :--- |
| `GET /api/v1/services/reference-catalog` | `MOD-SERV` | `services:catalog:view` | Consulta a catálogos oficiais versionados do país (ex.: `?system=TUSS` quando `MOD-LOC-BR` ativo) para importação/habilitação. (`US-05-02`, `ADR-0008`) |
| `GET / POST / PATCH /api/v1/services/items` | `MOD-SERV` | `services:catalog:*` | CRUD de consultas, procedimentos, exames e pacotes com escopo anatômico e duração. (`US-05-01`) |
| `GET / PUT /api/v1/services/price-tables/default/items` | `MOD-SERV` | `services:prices:*` | Consulta e atualização de valores de venda e preço mínimo da tabela particular vigente. (`US-05-03`) |

### 4.5. Prontuário, Odontograma, Orçamentos e Documentos (`MOD-CLIN` — `EP-06`, `EP-07`)

| Método e Rota | Módulo | Permissão RBAC | Escopo / História |
| :--- | :---: | :--- | :--- |
| `GET / POST / PATCH /api/v1/clinical/anamnesis/templates` | `MOD-CLIN` | `clinical:anamnesis:configure` | Modelos configuráveis de anamnese e regras de alerta automático. (`US-06-01`) |
| `GET / POST /api/v1/patients/{id}/anamneses` | `MOD-CLIN` | `clinical:anamnesis:*` | Preenchimento e histórico versionado de anamnese (sincroniza `patient_alerts`). (`US-06-01`) |
| `GET / POST /api/v1/patients/{id}/odontogram` | `MOD-CLIN` | `clinical:odontogram:*` | Leitura do estado atual/histórico (com filtros *Aberto* = `PLANNED`, *Finalizado* = `COMPLETED`+`PRE_EXISTING`, *Anotações* = `NOTE`) e registro de anotações no modelo genérico de odontograma (permanente/decídua/mista, múltiplos alvos anatômicos e anotações rápidas `entry_state = NOTE` com `condition_or_procedure` opcional). (`US-06-03`) |
| `GET / POST / PATCH /api/v1/patients/{id}/evolutions` | `MOD-CLIN` | `clinical:evolutions:*` | Rascunho (`If-Match`/`version` no `PATCH`) e listagem de evoluções clínicas (bloqueia edição se assinada), incluindo lançamento rápido de procedimento avulso (quando `MOD-FIN` ativo, gera lançamento financeiro editável em `financial_entries` — `RF-CLN-004`). (`US-06-02` parte `a`) |
| `POST /api/v1/clinical/evolutions/{id}/sign` | `MOD-CLIN` | `clinical:evolutions:approve` *(licença ativa)* | Assina e trava definitivamente a evolução. (`US-06-02` parte `a`) |
| `POST /api/v1/clinical/evolutions/{id}/addenda` | `MOD-CLIN` | `clinical:evolutions:create` *(licença ativa)* | Inclui adendo/retificação imutável em evolução já assinada. (`US-06-02` parte `a`) |
| `POST /api/v1/patients/{id}/evolutions/pdf` | `MOD-CLIN` | `clinical:evolutions:print` *(**`AllowInReadOnly: true`**)* | Emissão/impressão de **extrato PDF efêmero sob demanda** de evoluções filtradas e respectivos adendos (sem gravar artefato em `clinical_documents`/bucket WORM; auditado em `audit_logs` — `RF-CLN-005`, `ADR-0005`). (`US-06-02` parte `b`) |
| `GET / POST / PATCH /api/v1/patients/{id}/treatment-plans` | `MOD-CLIN` | `clinical:plans:*` | Criação, edição (`If-Match`/`version` no `PATCH`) e geração de PDF de planos de tratamento/orçamentos. (`US-06-04`) |
| `POST /api/v1/clinical/treatment-plans/{id}/approve` | `MOD-CLIN` | `clinical:plans:approve` | Aprova orçamento; se `MOD-FIN` ativo, opcionalmente gera lançamentos em `financial_entries`. (`US-06-04`) |
| `GET / POST / PATCH /api/v1/clinical/kits` | `MOD-CLIN` | `clinical:documents:configure` | Kits favoritos de receitas e de solicitações de exames. (`US-07-01`, `US-07-04`) |
| `GET / POST / PATCH /api/v1/clinical/document-templates` | `MOD-CLIN` | `clinical:documents:configure` | Templates de declarações/encaminhamentos com variáveis dinâmicas. (`US-07-05`) |
| `POST /api/v1/clinical/documents/prescriptions` | `MOD-CLIN` | `clinical:documents:create` *(licença ativa)* | Emite receita simples ou controle especial 2 vias (checa alergias + gera PDF no GCS). (`US-07-01`, `US-07-02`) |
| `POST /api/v1/clinical/documents/certificates` | `MOD-CLIN` | `clinical:documents:create` *(licença ativa)* | Emite atestado odontológico com controle ético de CID-10. (`US-07-03`) |
| `POST /api/v1/clinical/documents/exam-requests` | `MOD-CLIN` | `clinical:documents:create` *(licença ativa)* | Emite solicitação estruturada de exames e cria acompanhamento em `exam_requests`. (`US-07-04`) |
| `GET / PATCH /api/v1/patients/{id}/exam-requests` | `MOD-CLIN` | `clinical:documents:view` / `edit` | Atualiza status (`REQUESTED` → `RESULT_ATTACHED` → `EVALUATED`) e vincula resultados. (`US-07-04`) |
| `POST /api/v1/clinical/documents/declarations` | `MOD-CLIN` | `clinical:declarations:create` | Emite declaração de comparecimento, genérica ou **TCLE básico** (`doc_type = TCLE`, com suporte a arquivamento de versão assinada no prontuário — `RF-DOC-006`). (`US-07-05`) |
| `GET /api/v1/patients/{id}/documents` e `.../documents/{docId}/download-url` | `MOD-CLIN` | `clinical:documents:view` / `print` | Histórico imutável de documentos emitidos e Signed URL do PDF original (ou 2ª via), registrando `DOCUMENT_DOWNLOAD` em `audit_logs`. (`US-07-05`) |
| `GET /public/v1/documents/verify/{verificationCode}` | *(público)* | *(nenhuma)* | Consulta via função `SECURITY DEFINER` sobre `document_verifications` + `document_verification_events` (sem relaxar RLS) e valida autenticidade e status (`VALID` / `REVOKED` / `SUPERSEDED`) de documentos clínicos e recibos financeiros (clínica, profissional/licença, data e hash SHA-256) sem expor dados sigilosos. (`US-07-05`, `RF-FIN-008`, `ADR-0002`, `ADR-0005`) |

### 4.6. Financeiro Básico e Livro Caixa (`MOD-FIN` — `EP-08`, Opcional)

| Método e Rota | Módulo | Permissão RBAC | Escopo / História |
| :--- | :---: | :--- | :--- |
| `GET / POST / PATCH /api/v1/financial/accounts` | `MOD-FIN` | `financial:accounts:*` | Contas/caixas multi-moeda e saldo atual em tempo real. (`US-08-01`) |
| `GET / POST /api/v1/financial/transfers` | `MOD-FIN` | `financial:accounts:edit` | Transferências internas entre contas de mesma moeda (`financial_account_transfers`, `409 CURRENCY_MISMATCH` se moedas distintas), excluídas de exportações fiscais (`RN-IR-001`, `RN-LOC-005`). (`US-08-01`) |
| `GET / POST / PATCH /api/v1/financial/categories` | `MOD-FIN` | `financial:categories:*` | Plano de contas odontológico + `tax_metadata_json` preparado para validação via `CountryPack` ativo. (`US-08-01`) |
| `GET / POST / PATCH /api/v1/financial/entries` | `MOD-FIN` | `financial:entries:*` | Contas a receber (à vista/parceladas, geradas de orçamentos/procedimentos avulsos ou **receitas avulsas sem paciente `patient_id IS NULL`**) e contas a pagar/recorrentes (`If-Match`/`version` no `PATCH`, `RN-FIN-002`). (`US-08-02`, `US-08-03`) |
| `POST /api/v1/financial/payments` | `MOD-FIN` | `financial:payments:create` | Registra recebimento/pagamento (suporta pagamento misto; define `fiscal_receipt_status = NOT_APPLICABLE` automaticamente quando `patient_id IS NULL` — `RN-FIN-002`) com `Idempotency-Key`. (`US-08-02`) |
| `POST /api/v1/financial/payments/{id}/reverse` | `MOD-FIN` | `financial:payments:reverse` | Estorno contábil auditado com justificativa obrigatória: gera contra-lançamento negativo `REVERSAL` na data do estorno e registra evento `REVOKED` em `document_verification_events` (`RF-FIN-008`). (`US-08-02`) |
| `POST /api/v1/financial/payments/{id}/receipt` | `MOD-FIN` | `financial:receipts:create` | Gera/obtém PDF imutável do Recibo/Comprovante Odontológico numerado (na moeda/idioma do pagamento; no `MOD-LOC-BR` PF rotulado como comprovante interno não-fiscal perante Receita Saúde) e permite atualizar `fiscal_receipt_status`/`fiscal_receipt_ref`. (`US-08-02`) |
| `GET /api/v1/financial/cashbook` | `MOD-FIN` | `financial:cashbook:view` | Livro Caixa cronológico (regime de caixa, agrupado por moeda quando aplicável) com saldo acumulado + exportação PDF/CSV. (`US-08-04`) |
| `GET / POST /api/v1/financial/cashbook/saved-filters` e `DELETE /api/v1/financial/cashbook/saved-filters/{id}` | `MOD-FIN` | `financial:cashbook:view` | Filtros favoritos salvos pelo próprio usuário (`owner_user_id`) para consultas recorrentes no Livro Caixa (`RF-FIN-003`). (`US-08-04`) |

> **Evolução Release 2 (`EP-12` — `US-12-04`):** os endpoints agnósticos de exportação fiscal (`GET /api/v1/financial/tax-exports`, `POST /api/v1/financial/tax-exports/{exportType}/validate` e `POST /api/v1/financial/tax-exports/{exportType}/export`, com `AllowInReadOnly: true` — ex.: `br-carne-leao` e `br-dmed` via `MOD-LOC-BR`, `ADR-0008`, `RN-LOC-002`) entram na Release 2, fora do MVP.

### 4.7. Dashboard e Relatórios Essenciais (`MOD-REL` — `EP-09`)

| Método e Rota | Módulo | Permissão RBAC | Escopo / História |
| :--- | :---: | :--- | :--- |
| `GET /api/v1/reports/dashboard` | `MOD-REL` | `reports:dashboard:view` | Retorna exclusivamente os KPIs dos módulos ativos e permitidos ao perfil/escopo do usuário. (`US-09-01`) |
| `GET /api/v1/reports/{reportKey}` | `MOD-REL` | `reports:<domain>:view` | Executa os relatórios essenciais do MVP (`patients-attended-by-date`, `agenda-noshow`, `clinical-production`, `financial-cashbook`, `core-access-logs`), validando o módulo dono de cada relatório. (`US-09-02`) |
| `POST /api/v1/reports/{reportKey}/export` | `MOD-REL` | `reports:<domain>:export` *(**`AllowInReadOnly: true`**)* | Exporta relatório filtrado em PDF ou CSV (UTF-8) e registra a exportação em auditoria. (`US-09-02`) |
