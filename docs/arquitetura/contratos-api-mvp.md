# Contratos de API REST e Workflow OpenAPI 3.1 (MVP)

Este documento define o workflow **"Types-First"** com **Huma v2**, as convenções globais da API REST do `services/api/` e o mapa de recursos/endpoints do **MVP (`EP-01` a `EP-09`)**, em conformidade com [ADR-0001](../adr/0001-arquitetura-gcp-cloud-run-go-e-onboarding-firebase.md) a [ADR-0007](../adr/0007-estrategia-testes-tdd-e-isolamento.md).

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
| `/internal/v1/*` | Cloud Tasks / Cloud Functions (GCP) | Token **OIDC** de Service Account autorizada no Cloud Run IAM (inacessível publicamente) |
| `/public/v1/*` | Validação pública (QR Code de documentos/recibos) | Sem login; rate-limited; expõe apenas metadados mínimos de autenticidade (`RF-DOC-007`) |
| `/healthz`, `/readyz` | Cloud Run / Cloud Monitoring | Probes de saúde e conectividade com Cloud SQL (`US-01-05`) |

### 2.2. Headers Padronizados

- `Authorization: Bearer <jwt>` — ID Token do Identity Platform.
- `X-Session-Id: <uuid>` — Identificador da sessão registrada em `user_sessions` (permite revogação imediata por dispositivo — `RF-AUD-002`).
- `X-Unit-Id: <uuid>` — Unidade operacional selecionada (opcional no MVP; padrão = unidade default do tenant; preparado para `MOD-MULTI`).
- `Idempotency-Key: <string>` — Obrigatório em provisionamento interno (`POST /internal/v1/tenants/provision`), recebimentos financeiros (`POST /api/v1/financial/payments`) e emissão de documentos (`POST /api/v1/clinical/documents/*`).
- `X-Request-Id: <uuid>` — Correlação de logs estruturados no Cloud Logging.

### 2.3. Formato de Erros (RFC 9457 — Problem Details)

Todas as respostas `4xx`/`5xx` seguem o padrão nativo do Huma v2 (`application/problem+json`) enriquecido com `code` de domínio:

```json
{
  "type": "https://api.odontobit.com.br/errors/module-disabled",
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
| `401` | `AUTH_TOKEN_INVALID` / `SESSION_REVOKED` | Token expirado/inválido ou sessão revogada remotamente (`RF-AUD-002`). |
| `403` | `MODULE_DISABLED` | Tentativa de acessar rota de módulo desativado no tenant (`RF-MOD-004`). |
| `403` | `PERMISSION_DENIED` | Perfil RBAC sem permissão ou acesso bloqueado por sigilo clínico (`RN-PER-003`, `RF-PER-005`). |
| `403` | `PASSWORD_EXPIRED` | Senha do usuário vencida conforme política opcional do tenant (`RF-USR-004`, `ADR-0003`); somente troca de senha e logout permanecem liberados. |
| `403` | `TENANT_READ_ONLY` | Assinatura em modo somente leitura por inadimplência pós-carência (`RN-MOD-004`); escrita bloqueada, mantendo `GET` e exportação de prontuários/documentos liberados. |
| `403` | `TENANT_SUSPENDED` | Tenant pendente de ativação (`PENDING_PAYMENT`) ou suspenso administrativamente (`SUSPENDED`). |
| `409` | `MODULE_DEPENDENCY_CONFLICT` | Ativação sem dependência obrigatória ou desativação com dependente ativo (`RF-MOD-002`). |
| `409` | `DUPLICATE_CPF` | CPF já existente em outro paciente do mesmo tenant (`RF-PAC-005`). |
| `409` | `APPOINTMENT_CONFLICT` | Sobreposição de horário para dentista, sala ou paciente sem permissão de encaixe (`RF-AGE-006`). |
| `409` | `EVOLUTION_IMMUTABLE` | Tentativa de editar/excluir evolução já assinada (`RF-CLN-005`). |
| `409` | `LAST_ADMIN_PROTECTED` | Tentativa de inativar ou remover permissão do último Administrador ativo (`RN-PER-001`). |
| `422` | `VALIDATION_ERROR` | Erro de schema/campos (inclui array `errors` com localização do campo). |
| `422` | `ALLERGY_CONFLICT_UNCONFIRMED` | Prescrição com princípio ativo em alerta de alergia sem confirmação explícita (`RN-DOC-003`). |
| `422` | `CARNE_LEAO_VALIDATION_FAILED` | Pendências de CPF ou natureza fiscal antes da exportação do Carnê-Leão (`RF-IR-002`). |

### 2.4. Paginação, Filtros e Ordenação

- Listagens aceitam `limit` (padrão `20`, máximo `100`), `cursor` (para feeds/logs/buscas) ou `page` (para tabelas administrativas), `q` (busca textual) e `sort`.
- Envelope padrão de coleção:
  ```json
  { "items": [], "meta": { "limit": 20, "next_cursor": "...", "total": 142 } }
  ```

---

## 3. Contrato do Handoff Interno (Firebase → Cloud Tasks → Cloud Run)

### `POST /internal/v1/tenants/provision`

Acionado exclusivamente pelo **Cloud Tasks** após confirmação de pagamento no `BillingProvider` (`ADR-0001`, `US-01-01`).

- **Headers obrigatórios:** `Authorization: Bearer <OIDC_Token>`, `Idempotency-Key: <onboarding_id>`
- **Request Body:**
  ```json
  {
    "onboarding_id": "onb_0195c8a1...",
    "billing_provider": "asaas",
    "billing_subscription_id": "sub_123456",
    "plan_code": "CONSULTORIO",
    "addon_modules": ["MOD-FIN"],
    "person_type": "PJ",
    "clinic": {
      "legal_name": "Clínica Sorriso Ltda",
      "trade_name": "Sorriso Odontologia",
      "cpf_cnpj": "12345678000199"
    },
    "master_user": {
      "firebase_uid": "fb_uid_abc123",
      "full_name": "Dra. Ana Paula Silva",
      "email": "ana@sorriso.com.br",
      "cpf": "12345678901",
      "is_dentist": true,
      "cro_number": "12345",
      "cro_uf": "SP"
    }
  }
  ```
- **Comportamento idempotente e tolerante a falhas parciais (`PENDING` → `DB_PROVISIONED` → `COMPLETED`):**
  1. Se `Idempotency-Key` já consta em `provisioning_requests` com `status = 'COMPLETED'`, retorna `200 OK` com o mesmo payload de resultado (sem duplicar tenant nem usuário).
  2. Se consta como `DB_PROVISIONED` (falha anterior ao gravar Custom Claims no Identity Platform), reaplica de forma idempotente os Custom Claims (`{"tid","uid"}`), promove para `COMPLETED` e retorna `200 OK`.
  3. Caso contrário, executa em transação atômica: cria `tenants`, `units` (default), `clinic_profiles`, `tenant_entitlements` (validando grafo de dependências `RF-MOD-002`), `roles` padrão, `users` (perfil `ADMIN`), vínculo em `user_units`, `dentist_profiles` (se `is_dentist`) e registra `provisioning_requests` como `DB_PROVISIONED`. Após o commit, define Custom Claims enxutos (`{"tid","uid"}`) no Identity Platform e promove para `COMPLETED`.
  4. Retorna `201 Created` com `{ "tenant_id": "...", "unit_id": "...", "master_user_id": "...", "enabled_modules": [...] }`.

### `PUT /internal/v1/tenants/{tenantId}/entitlements`

Acionado pelo operador SaaS ou pelo webhook de upgrade/downgrade/inadimplência/reativação do `BillingProvider` (via Cloud Tasks + OIDC + `Idempotency-Key`) para atualizar plano, limites, módulos contratados e `tenant_status` (`PENDING_PAYMENT`/`ACTIVE`/`GRACE_PERIOD`/`READ_ONLY`/`SUSPENDED`) (`US-01-02`, `RF-MOD-001`, `RF-MOD-002`, `RF-MOD-005`, `RN-MOD-004`).
- Valida grafo de dependências obrigatórias (`409 MODULE_DEPENDENCY_CONFLICT`), preserva dados históricos ao desativar módulos e grava evento `MODULE_TOGGLE` / `TENANT_STATUS_CHANGE` em `audit_logs`.

### `POST /internal/v1/audit/auth-events`

Acionado de forma assíncrona via **Cloud Audit Logs (Identity Toolkit API) → Log Sink → Cloud Tasks** para registrar eventos `LOGIN_FAILED` e bloqueios por força bruta de usuários cadastrados na tabela imutável `audit_logs` (`ADR-0003`, `RF-AUD-001`, `US-02-06`). Tentativas com e-mails inexistentes ficam apenas no Cloud Logging.

---

## 4. Mapa de Recursos e Endpoints do MVP

### 4.1. Sessão, Bootstrap, Clínica, Usuários, RBAC e Módulos (`MOD-CORE` — `EP-01`, `EP-02`)

| Método e Rota | Módulo | Permissão RBAC | Escopo / História |
| :--- | :---: | :--- | :--- |
| `POST /api/v1/auth/sessions` | `MOD-CORE` | *(autenticado — bootstrap sem `X-Session-Id`)* | Cria sessão em `user_sessions`, registra `LOGIN` em `audit_logs` e retorna `session_id` + bootstrap (perfil, `tenant_status`, `enabled_modules`, `permissions`, unidade). (`US-02-04`, `US-02-06`, `ADR-0003`) |
| `DELETE /api/v1/auth/sessions/current` | `MOD-CORE` | *(autenticado)* | Encerra sessão atual e registra `LOGOUT`. (`US-02-04`) |
| `GET /api/v1/auth/me` | `MOD-CORE` | *(autenticado)* | Retorna contexto atualizado de usuário, `tenant_status`, `enabled_modules` e permissões efetivas. (`US-01-03`) |
| `PUT /api/v1/auth/password` | `MOD-CORE` | *(autenticado — liberado mesmo em `PASSWORD_EXPIRED`)* | Valida força contra `tenants.password_policy_json`, atualiza senha no Identity Platform, grava `users.password_changed_at`, revoga demais sessões e audita evento. (`US-02-04`, `RF-USR-004`, `ADR-0003`) |
| `GET /api/v1/sessions` | `MOD-CORE` | `core:sessions:view` *(ou próprias)* | Lista sessões ativas (próprias ou de toda a clínica para Admin). (`US-02-07`) |
| `POST /api/v1/sessions/{id}/revoke` | `MOD-CORE` | `core:sessions:revoke` *(ou própria)* | Revoga **somente** a sessão `{id}` no PostgreSQL (`revoked_at = now()`, sem derrubar outros dispositivos do usuário). (`US-02-07`, `ADR-0003`) |
| `POST /api/v1/sessions/revoke-all` | `MOD-CORE` | `core:sessions:revoke` *(ou próprias)* | Encerra todas as sessões ativas do usuário alvo no PostgreSQL **e** invoca `RevokeRefreshTokens` no IdP. (`US-02-07`, `RF-USR-005`) |
| `GET /api/v1/modules` | `MOD-CORE` | *(autenticado)* | Lista módulos do plano e status operacional efetivo. (`US-01-02`, `US-01-04`) |
| `PATCH /api/v1/modules/{code}` | `MOD-CORE` | `core:modules:configure` | Alterna ativação operacional (`RF-MOD-006`) validando dependências (`RF-MOD-002`). (`US-01-04`) |
| `GET / PUT /api/v1/clinic/profile` | `MOD-CORE` | `core:clinic:view` / `edit` | Consulta e atualiza dados institucionais PF/PJ, CRO-CL, CNES, endereço e rodapé. (`US-02-01`) |
| `POST /api/v1/clinic/logo/upload-url` | `MOD-CORE` | `core:clinic:edit` | Emite Signed URL temporária no GCS para upload de logomarca/monocromática. (`US-02-01`, `ADR-0005`) |
| `GET / PUT /api/v1/clinic/settings` | `MOD-CORE` | `core:clinic:view` / `configure` | Jornada de funcionamento, slot padrão, duração default, timeout de inatividade e política configurável de força/expiração opcional de senha (`RF-CLI-007`, `RF-USR-004`). (`US-02-02`, `US-02-04`) |
| `GET / POST / PATCH /api/v1/clinic/rooms` | `MOD-CORE` | `core:rooms:*` | CRUD de salas/cadeiras odontológicas. (`US-02-02`) |
| `GET / POST / DELETE /api/v1/clinic/holidays` | `MOD-CORE` | `core:clinic:configure` | Gestão de feriados e recessos. (`US-02-02`) |
| `GET / POST / PATCH /api/v1/users` | `MOD-CORE` | `core:users:*` | CRUD de usuários, convite seguro, dados de dentista (CRO) e soft delete (`deactivate`). (`US-02-03`) |
| `GET / POST / PATCH / DELETE /api/v1/roles` | `MOD-CORE` | `core:roles:*` | Gestão de perfis RBAC, matriz de permissões e escopo (`OWN/UNIT/TENANT`). (`US-02-05`) |
| `GET /api/v1/audit/logs` | `MOD-CORE` | `core:audit:view` | Consulta paginada e filtrada do log imutável de acessos e eventos críticos. (`US-02-06`) |

### 4.2. Pacientes e Conformidade LGPD (`MOD-PAC` — `EP-03`)

| Método e Rota | Módulo | Permissão RBAC | Escopo / História |
| :--- | :---: | :--- | :--- |
| `GET / POST /api/v1/patients` | `MOD-PAC` | `patients:records:view` / `create` | Busca incremental (`q`, CPF, telefone, prontuário) e cadastro completo/rápido com checagem de duplicidade. (`US-03-01`, `US-03-04`) |
| `GET / PATCH /api/v1/patients/{id}` | `MOD-PAC` | `patients:records:view` / `edit` | Ficha 360° (adaptada aos módulos ativos e permissões) e inativação (*soft delete*). (`US-03-01`) |
| `GET / POST / PATCH / DELETE /api/v1/patients/{id}/guardians` | `MOD-PAC` | `patients:records:edit` | Responsáveis legais e pagador financeiro padrão. (`US-03-02`) |
| `GET / POST / PATCH /api/v1/patients/{id}/alerts` | `MOD-PAC` | `patients:alerts:*` | Alertas clínicos (alergias/comorbidades) e administrativos. (`US-03-03`) |
| `GET / POST / DELETE /api/v1/patients/{id}/attachments` | `MOD-PAC` | `patients:attachments:*` | Listagem, upload em 2 fases (*Presign* Signed URL → confirmação com validação MIME/SHA-256), download via Signed URL e remoção lógica (`ADR-0005`). (`US-03-05`) |
| `GET / POST /api/v1/patients/{id}/consents` | `MOD-PAC` | `patients:records:edit` | Registro versionado de consentimentos LGPD (`opt-in`/`opt-out`). (`US-03-05`) |
| `GET /api/v1/patients/{id}/timeline` | `MOD-PAC` | `patients:records:view` | Linha do tempo cronológica filtrada por módulos ativos e sigilo clínico. (`US-03-05`) |

### 4.3. Agenda e Ciclo de Consultas (`MOD-AGE` — `EP-04`)

| Método e Rota | Módulo | Permissão RBAC | Escopo / História |
| :--- | :---: | :--- | :--- |
| `GET / PUT /api/v1/agenda/schedules/{dentistId}` | `MOD-AGE` | `agenda:schedules:*` | Escala semanal de atendimento por dentista. (`US-04-01`) |
| `GET / POST / DELETE /api/v1/agenda/blocks` | `MOD-AGE` | `agenda:blocks:*` | Bloqueios por dentista, sala ou globais. (`US-04-01`) |
| `GET /api/v1/agenda/calendar` | `MOD-AGE` | `agenda:appointments:view` | Visão individual (`dentist_id`) ou global lado a lado (`dentist_ids[]`/`room_ids[]`), respeitando escopo `OWN`. (`US-04-02`, `US-04-03`) |
| `POST / PATCH /api/v1/appointments` | `MOD-AGE` | `agenda:appointments:create` / `edit` | Agendamento rápido/completo, drag-and-drop/redimensionamento com validação atômica de conflito e encaixe autorizado. (`US-04-04`) |
| `POST /api/v1/appointments/{id}/transition` | `MOD-AGE` | `agenda:appointments:edit` | Transições da máquina de estados (`CONFIRM`, `CHECK_IN`, `START`, `FINISH`, `NO_SHOW`, `CANCEL`, `RESCHEDULE`) + checkout adaptativo. (`US-04-05`, `US-04-06`) |
| `GET /api/v1/agenda/waiting-room` | `MOD-AGE` | `agenda:appointments:view` | Painel em tempo real de pacientes `Aguardando` com tempo decorrido desde check-in. (`US-04-05`) |

### 4.4. Catálogo de Serviços e Tabela Particular (`MOD-SERV` — `EP-05`)

| Método e Rota | Módulo | Permissão RBAC | Escopo / História |
| :--- | :---: | :--- | :--- |
| `GET /api/v1/services/tuss-reference` | `MOD-SERV` | `services:catalog:view` | Consulta à tabela TUSS oficial versionada para importação/habilitação. (`US-05-02`) |
| `GET / POST / PATCH /api/v1/services/items` | `MOD-SERV` | `services:catalog:*` | CRUD de consultas, procedimentos, exames e pacotes com escopo anatômico e duração. (`US-05-01`) |
| `GET / PUT /api/v1/services/price-tables/default/items` | `MOD-SERV` | `services:prices:*` | Consulta e atualização de valores de venda e preço mínimo da tabela particular vigente. (`US-05-03`) |

### 4.5. Prontuário, Odontograma, Orçamentos e Documentos (`MOD-CLIN` — `EP-06`, `EP-07`)

| Método e Rota | Módulo | Permissão RBAC | Escopo / História |
| :--- | :---: | :--- | :--- |
| `GET / POST / PATCH /api/v1/clinical/anamnesis/templates` | `MOD-CLIN` | `clinical:anamnesis:configure` | Modelos configuráveis de anamnese e regras de alerta automático. (`US-06-01`) |
| `GET / POST /api/v1/patients/{id}/anamneses` | `MOD-CLIN` | `clinical:anamnesis:*` | Preenchimento e histórico versionado de anamnese (sincroniza `patient_alerts`). (`US-06-01`) |
| `GET / POST /api/v1/patients/{id}/odontogram` | `MOD-CLIN` | `clinical:odontogram:*` | Leitura do estado atual/histórico e registro de marcações FDI (dente/faces/estado). (`US-06-03`) |
| `GET / POST / PATCH /api/v1/patients/{id}/evolutions` | `MOD-CLIN` | `clinical:evolutions:*` | Rascunho e listagem de evoluções clínicas (bloqueia edição se assinada). (`US-06-02`) |
| `POST /api/v1/clinical/evolutions/{id}/sign` | `MOD-CLIN` | `clinical:evolutions:approve` *(CRO ativo)* | Assina e trava definitivamente a evolução. (`US-06-02`) |
| `POST /api/v1/clinical/evolutions/{id}/addenda` | `MOD-CLIN` | `clinical:evolutions:create` *(CRO ativo)* | Inclui adendo/retificação imutável em evolução já assinada. (`US-06-02`) |
| `GET / POST / PATCH /api/v1/patients/{id}/treatment-plans` | `MOD-CLIN` | `clinical:plans:*` | Criação, edição e geração de PDF de planos de tratamento/orçamentos. (`US-06-04`) |
| `POST /api/v1/clinical/treatment-plans/{id}/approve` | `MOD-CLIN` | `clinical:plans:approve` | Aprova orçamento; se `MOD-FIN` ativo, opcionalmente gera lançamentos em `financial_entries`. (`US-06-04`) |
| `GET / POST / PATCH /api/v1/clinical/kits` | `MOD-CLIN` | `clinical:documents:configure` | Kits favoritos de receitas e de solicitações de exames. (`US-07-01`, `US-07-04`) |
| `GET / POST / PATCH /api/v1/clinical/document-templates` | `MOD-CLIN` | `clinical:documents:configure` | Templates de declarações/encaminhamentos com variáveis dinâmicas. (`US-07-05`) |
| `POST /api/v1/clinical/documents/prescriptions` | `MOD-CLIN` | `clinical:documents:create` *(CRO ativo)* | Emite receita simples ou controle especial 2 vias (checa alergias + gera PDF no GCS). (`US-07-01`, `US-07-02`) |
| `POST /api/v1/clinical/documents/certificates` | `MOD-CLIN` | `clinical:documents:create` *(CRO ativo)* | Emite atestado odontológico com controle ético de CID-10. (`US-07-03`) |
| `POST /api/v1/clinical/documents/exam-requests` | `MOD-CLIN` | `clinical:documents:create` *(CRO ativo)* | Emite solicitação estruturada de exames e cria acompanhamento em `exam_requests`. (`US-07-04`) |
| `GET / PATCH /api/v1/patients/{id}/exam-requests` | `MOD-CLIN` | `clinical:documents:view` / `edit` | Atualiza status (`REQUESTED` → `RESULT_ATTACHED` → `EVALUATED`) e vincula resultados. (`US-07-04`) |
| `POST /api/v1/clinical/documents/declarations` | `MOD-CLIN` | `clinical:declarations:create` | Emite declaração de comparecimento ou genérica (acessível à recepção se autorizada). (`US-07-05`) |
| `GET /api/v1/patients/{id}/documents` e `.../documents/{docId}/download-url` | `MOD-CLIN` | `clinical:documents:view` / `print` | Histórico imutável de documentos emitidos e Signed URL do PDF original (ou 2ª via). (`US-07-05`) |
| `GET /public/v1/documents/verify/{verificationCode}` | *(público)* | *(nenhuma)* | Consulta `document_verifications` (sem relaxar RLS) e valida autenticidade de documentos clínicos e recibos financeiros (clínica, profissional/CRO, data e hash SHA-256) sem expor dados sigilosos. (`US-07-05`, `ADR-0002`, `ADR-0005`) |

### 4.6. Financeiro Básico, Livro Caixa e Carnê-Leão (`MOD-FIN` — `EP-08`, Opcional)

| Método e Rota | Módulo | Permissão RBAC | Escopo / História |
| :--- | :---: | :--- | :--- |
| `GET / POST / PATCH /api/v1/financial/accounts` | `MOD-FIN` | `financial:accounts:*` | Contas/caixas e saldo atual em tempo real. (`US-08-01`) |
| `GET / POST /api/v1/financial/transfers` | `MOD-FIN` | `financial:accounts:edit` | Transferências internas entre contas (`financial_account_transfers`), excluídas do Carnê-Leão (`RN-IR-001`). (`US-08-01`) |
| `GET / POST / PATCH /api/v1/financial/categories` | `MOD-FIN` | `financial:categories:*` | Plano de contas odontológico + mapeamento de naturezas dedutíveis Carnê-Leão. (`US-08-01`) |
| `GET / POST / PATCH /api/v1/financial/entries` | `MOD-FIN` | `financial:entries:*` | Contas a receber (à vista/parceladas) e contas a pagar/recorrentes. (`US-08-02`, `US-08-03`) |
| `POST /api/v1/financial/payments` | `MOD-FIN` | `financial:payments:create` | Registra recebimento/pagamento (suporta pagamento misto) com `Idempotency-Key`. (`US-08-02`) |
| `POST /api/v1/financial/payments/{id}/reverse` | `MOD-FIN` | `financial:payments:reverse` | Estorno auditado com justificativa obrigatória (`RF-FIN-008`). (`US-08-02`) |
| `POST /api/v1/financial/payments/{id}/receipt` | `MOD-FIN` | `financial:receipts:create` | Gera/obtém PDF imutável do Recibo Odontológico numerado. (`US-08-02`) |
| `GET /api/v1/financial/cashbook` | `MOD-FIN` | `financial:cashbook:view` | Livro Caixa cronológico (regime de caixa) com saldo acumulado + exportação PDF/CSV. (`US-08-04`) |
| `POST /api/v1/financial/carne-leao/validate` | `MOD-FIN` | `financial:tax:export` | Validador pré-exportação de competência (CPFs de pagador/beneficiário e naturezas). (`US-08-05`) |
| `POST /api/v1/financial/carne-leao/export` | `MOD-FIN` | `financial:tax:export` | Gera arquivo CSV/TXT no layout oficial do Carnê-Leão Web + relatório conferência PDF/CSV. (`US-08-05`) |

### 4.7. Dashboard e Relatórios Essenciais (`MOD-REL` — `EP-09`)

| Método e Rota | Módulo | Permissão RBAC | Escopo / História |
| :--- | :---: | :--- | :--- |
| `GET /api/v1/reports/dashboard` | `MOD-REL` | `reports:dashboard:view` | Retorna exclusivamente os KPIs dos módulos ativos e permitidos ao perfil/escopo do usuário. (`US-09-01`) |
| `GET /api/v1/reports/{reportKey}` | `MOD-REL` | `reports:<domain>:view` | Executa os 4 relatórios do MVP (`agenda-noshow`, `clinical-production`, `financial-cashbook`, `core-access-logs`), validando o módulo dono de cada relatório. (`US-09-02`) |
| `POST /api/v1/reports/{reportKey}/export` | `MOD-REL` | `reports:<domain>:export` | Exporta relatório filtrado em PDF ou CSV (UTF-8) e registra a exportação em auditoria. (`US-09-02`) |
