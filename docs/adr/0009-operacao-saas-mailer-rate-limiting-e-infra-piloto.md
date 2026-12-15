# ADR-0009 — Operação SaaS (`admin-cli`), E-mail Transacional (`Mailer`), Rate Limiting e Perfis de Infraestrutura (Piloto vs. Produção)

- **Status:** Aceito
- **Data:** 2026-12-04
- **Requisitos Relacionados:** `RF-MOD-001`, `RF-MOD-005`, `RN-MOD-004`, `RN-MOD-005`, `RN-MOD-006`, `RF-USR-003`, `RF-USR-004`, `RF-PAC-009`, `RNF-SEG-001`, `RNF-SEG-003`, `RNF-SEG-004`, `RNF-DIS-001`, `MOD-CORE`, `EP-01`, `US-01-01`, `US-01-02`, `US-01-05`, `US-02-03`, `US-02-04`

---

## Contexto

À medida que o projeto avança para a Sprint 1 e prepara o piloto com 5 a 10 consultórios, quatro necessidades operacionais transversais exigem decisão arquitetural explícita para evitar travamentos ou custos prematuros no GCP:

1. **Operação SaaS antes da `apps/landing-page/` + `BillingProvider`:** nas Sprints iniciais e no piloto, será necessário provisionar consultórios, ajustar planos/módulos/limites, transicionar `GRACE_PERIOD`/`READ_ONLY`/`SUSPENDED` e destravar convites sem executar SQL manual em produção — garantindo, ao mesmo tempo, **isolamento absoluto de sigilo clínico** (o operador SaaS nunca deve ter acesso a prontuários, pacientes ou lançamentos financeiros).
2. **E-mail transacional para convites (`RF-USR-003`) já na Sprint 2:** `ADR-0003` delega o envio do link temporário de definição de senha via Cloud Tasks a um provedor transacional, mas faltava definir a interface Go, o provedor padrão e o fluxo de entregabilidade.
3. **Rate limiting distribuído sem Redis no MVP (`RNF-SEG-004`):** `ADR-0003` descartou Cloud Memorystore no MVP para evitar custo fixo extra, enquanto o Cloud Run escala horizontalmente em múltiplas instâncias e expõe rotas `/public/v1/*` e `/api/v1/*` que exigem proteção real contra abuso.
4. **Custo de infraestrutura no Piloto vs. Produção Comercial:** provisionar Cloud SQL em High Availability (multi-zona) + Load Balancer + Cloud Armor em `southamerica-east1` desde o dia 1 gera custo fixo desproporcional antes de existir receita recorrente, embora o piloto ainda exija backups diários criptografados e PITR (`RPO ≤ 15 min`).

## Decisão

### 1. Backoffice Operacional via `services/api/cmd/admin-cli` + Sigilo Clínico Estrito (`RN-MOD-006`)

- Provisionar e operar tenants no piloto e em produção por meio do binário **`services/api/cmd/admin-cli`** (sem construir UI web dedicada de backoffice no MVP), consumindo exclusivamente as rotas `/internal/v1/*` do Cloud Run.
- **Autenticação e trilha:** a CLI autentica via **Google Cloud IAM / OIDC impersonation** de Service Account operacional dedicada (`odontobit-ops-cli`, exigindo conta corporativa com MFA). O backend extrai `operator_email` do token OIDC, exige justificativa obrigatória (`reason`) em toda mutação e grava evento *append-only* em `platform_admin_audit_logs`.
- **Provisionamento assistido (Piloto R1 concierge) e Fallback Operacional (`RF-MOD-001`):** durante o **Piloto R1**, 100% do onboarding ocorre em modelo **concierge via `cmd/admin-cli`** (`POST /internal/v1/tenants/provision` com `send_invite: true`, criando o usuário master em `INVITED` e disparando ativação via `Mailer` — antes da entrega do bloco **R1.5 Comercial** com `apps/landing-page/` + `BillingProvider`). Tanto no piloto quanto após a entrada da landing page, o `cmd/admin-cli` provê **fallback humano auditado** (`GET /internal/v1/provisioning-requests`, `POST /internal/v1/provisioning-requests/{idempotencyKey}/reconcile` e ajuste de status em `PUT /internal/v1/tenants/{tenantId}/entitlements`) para inspecionar, reconciliar ou destravar clientes em estado de provisionamento com erro (falha de pagamento ou etapa subsequente) ou suspensos, sempre com `--reason` obrigatório e sem acesso clínico.
- **Proibição técnica de acesso a dados clínicos (LGPD / CFO):** a role `odontobit_provisioner` (`NOSUPERUSER NOBYPASSRLS`, com policies RLS dedicadas apenas nas tabelas administrativas — `ADR-0002`) e as rotas administrativas `/internal/v1/tenants/*` possuem **acesso restrito exclusivamente a tabelas de controle administrativo** (`tenants` — incluindo o contador agregado `storage_used_bytes` —, `units`, `clinic_profiles`, `tenant_entitlements`, `tenant_legal_acceptances`, `roles`, `role_permissions`, `users`, `user_units`, `dentist_profiles`, `provisioning_requests`, `internal_idempotency_keys`, `platform_admin_audit_logs` e `INSERT`/`SELECT` em `audit_logs`). É tecnicamente proibido conceder `SELECT`/`INSERT`/`UPDATE`/`DELETE` a `odontobit_provisioner` sobre `api_idempotency_keys`, `patients`, tabelas de `MOD-CLIN`, `MOD-AGE` ou `MOD-FIN`. Workers de domínio assíncronos em escopo de tenant (como `POST /internal/v1/tasks/patient-exports/{exportId}` e o job de offboarding) executam no pool **`odontobit_app` + `WithTenantTx(tenant_id)`** (RLS ativo); no comando de offboarding (`POST /internal/v1/tenants/{tenantId}/offboarding-export`), a `admin-cli` **apenas enfileira** o job (sem nunca receber conteúdo ou Signed URL na resposta), sendo a entrega/download direcionada exclusivamente ao Administrador da Clínica autenticado / e-mail verificado do Controlador.
- **Importação inicial de pacientes (CSV) fora do MVP e sem privilégio de Superadmin:** no MVP o cadastro de pacientes ocorre manualmente via `apps/manager/`. Caso uma clínica piloto futuramente necessite de carga inicial via ferramenta de texto (CSV), essa ferramenta deverá operar como **cliente autenticado da própria clínica** contra `POST /api/v1/patients` (usando credencial/token temporário de escopo restrito do Administrador da Clínica, passando por `odontobit_app`, RLS, `CountryPack` e `audit_logs`), jamais via `admin-cli` / `/internal/v1/*`.

### 2. Abstração de E-mail Transacional (`internal/platform/mailer`) com Resend no MVP

- Todo envio transacional no `services/api/` ocorre atrás da interface **`internal/platform/mailer.Mailer`** com templates localizados conforme `locale` efetivo do destinatário/tenant:
  - **Produção / Staging / Piloto:** adaptador **Resend** (API HTTP nativa, baixo acoplamento, sem dependência de servidor SMTP gerenciado e plano inicial econômico), com credencial armazenada exclusivamente no Secret Manager.
  - **Desenvolvimento Local:** adaptador SMTP apontando para **Mailpit** (`localhost:1025` / UI `localhost:8025` — ver [Ambiente de Desenvolvimento Local](../arquitetura/ambiente-desenvolvimento-local.md)).
- **Resiliência e entregabilidade:**
  - Todo disparo de e-mail transacional (convites `RF-USR-003`, reenvio de convite, recuperação de senha e notificação de senha redefinida `RF-USR-004`, notificações de exportação pronta) é enfileirado via `TaskEnqueuer` (**Cloud Tasks** em produção → `POST /internal/v1/tasks/send-email`, com deduplicação persistente por `Idempotency-Key` em `internal_idempotency_keys` usando padrão *Claim/Lease* `IN_PROGRESS`/`locked_until` → `COMPLETED`/`FAILED` fora da transação de I/O externo, sem jamais armazenar links sensíveis de definição/redefinição de senha em `response_body_json`).
  - Subdomínio dedicado (ex.: `mail.odontobit.com.br`) com registros **SPF, DKIM e DMARC** configurados e validados antes do piloto.

### 3. Rate Limiting Distribuído em Camadas (`internal/platform/ratelimit`)

- Proteger rotas sensíveis atrás da interface **`internal/platform/ratelimit.Limiter`** em duas camadas complementares sem exigir Redis no MVP:
  1. **Camada Distribuída (PostgreSQL `UNLOGGED TABLE rate_limit_buckets`):** contadores por janela fixa/deslizante atualizados atomicamente (`INSERT ... ON CONFLICT DO UPDATE`), sem geração de WAL (baixo overhead no Cloud SQL), aplicados prioritariamente às rotas críticas:
     - `/public/v1/documents/verify/{verificationCode}` e `/public/v1/localization/countries` (por IP / sub-rede);
     - `POST /public/v1/auth/password-reset` (por IP / sub-rede e por hash do e-mail normalizado avaliado antes da consulta ao banco) e `POST /public/v1/auth/password-reset/confirm` (por IP / sub-rede);
     - `POST /api/v1/users/{id}/resend-invite` (por `tenant_id` + `user_id`);
     - `POST /api/v1/patients/{id}/export` e `POST /api/v1/reports/{reportKey}/export` (por `tenant_id` + `user_id`).
  2. **Camada Local (*Burst Shield*):** limiter em memória por instância do Cloud Run para absorver rajadas abusivas antes de atingir o banco, retornando **`429 RATE_LIMIT_EXCEEDED`** (RFC 9457 + header `Retry-After`).
- **Autenticação:** força bruta em login permanece protegida nativamente pelo **Identity Platform** (`ADR-0003`), complementada pelo `ratelimit.Limiter` nas rotas `/public/v1/auth/password-reset*` e `/api/v1/auth/*`.
- **Evolução para escala:** ao ativar o perfil **Produção Comercial**, habilita-se **Cloud Armor** na borda (Load Balancer) e, se o volume justificar, uma implementação Memorystore/Redis da mesma interface `ratelimit.Limiter` sem alterar handlers.

### 4. Perfis de Infraestrutura GCP: Piloto/Staging vs. Produção Comercial (`ADR-0001`)

- A infraestrutura como código (IaC) mantém a **mesma arquitetura lógica** em `southamerica-east1` com um parâmetro de perfil de ambiente (`infra_profile`):

| Componente | Perfil **Piloto / Staging** *(econômico)* | Perfil **Produção Comercial** *(SLA ≥ 99,5%)* |
| :--- | :--- | :--- |
| **Cloud SQL (PostgreSQL)** | Instância **zonal** enxuta (`db-g1-small` ou `db-custom-1-3840`) + **backups diários AES-256 + PITR** (`RPO ≤ 15 min` preservado) | **High Availability (regional / multi-zona)** com failover automático + backups diários + PITR |
| **Rede Cloud Run ↔ Cloud SQL** | Private IP / Cloud SQL Auth Proxy (sem IP público no banco) | Private IP (Direct VPC Egress) + VPC privada dedicada |
| **Cloud Run (`services/api`)** | `256–512 MiB`, `min-instances=0` (staging) ou `1` em horário comercial (piloto) | `512 MiB+`, `min-instances >= 1` contínuo |
| **Borda / WAF / Rate Limit** | Limiter `UNLOGGED` Postgres + burst shield local (opcionalmente Cloudflare proxy DNS) | Global External Load Balancer + **Cloud Armor** |
| **Gatilho de Promoção** | Validação com 5–10 consultórios piloto *(staging mínimo antecipado já na Sprint 4/5 com `min-instances=0`)* | Lançamento comercial pago (R1.5+ / > 15 clínicas ativas ou primeiro contrato com SLA formal) |

### 5. Migrations Zero-Downtime, Observabilidade Econômica e Limpeza de Tabelas Efêmeras

- **Migrations em VPC privada e *Expand-and-Contract*:** em staging e produção, `goose up` executa via **Cloud Run Job** dedicado conectado à VPC privada antes da promoção de tráfego da nova revisão. Toda evolução de schema segue *Expand-and-Contract* (nunca remover ou renomear coluna/tabela na mesma release em que a revisão anterior ainda está recebendo tráfego).
- **Observabilidade no Piloto (custo zero/mínimo):** backend Go emite logs JSON estruturados (`slog`) correlacionados por `request_id`/`trace_id` (Cloud Logging + Cloud Trace via OTel) com middleware obrigatório de `Recoverer` e access log HTTP; `apps/manager/` captura `FlutterError.onError` e `PlatformDispatcher.onError` (Cloud Error Reporting / Sentry free tier).
- **Pruning de tabelas efêmeras e reconciliação:** rotina periódica (Cloud Scheduler / endpoint interno) limpa janelas expiradas em `rate_limit_buckets`, `*_idempotency_keys` e `user_sessions`, e reconcilia `tenants.storage_used_bytes`.

## Alternativas Consideradas

- **Opção A — Construir painel web de Backoffice Superadmin já no MVP:** descartada por consumir múltiplas sprints de UI/autenticação dedicada antes da validação do produto clínico; `cmd/admin-cli` sobre `/internal/v1/*` reutiliza DTOs Go, herda IAM/OIDC do GCP e atende 100% da operação do piloto.
- **Opção B — Provisionar Cloud Memorystore (Redis) + Cloud Armor + Cloud SQL HA desde o dia 1 do piloto:** descartada por elevar o custo fixo mensal em `southamerica-east1` para centenas de dólares antes de haver receita recorrente, sem ganho proporcional para 5–10 consultórios.
- **Opção C — Usar apenas rate limiting em memória no Cloud Run sem estado compartilhado:** descartada porque múltiplas instâncias efêmeras fragmentam contadores em `/public/v1/*` e `/resend-invite`, enfraquecendo a proteção contra abuso (`RNF-SEG-004`).
- **Opção D — Usar SMTP direto (Gmail/Workspace) para e-mails transacionais:** descartada por limites rígidos de envio, risco de bloqueio de conta e baixa observabilidade de *bounces*; Resend via API HTTP + Cloud Tasks garante entregabilidade, telemetria e troca indolor atrás da interface `Mailer`.

## Consequências

- **Positivas:** operação segura de clínicas piloto sem depender da landing page e sem SQL manual em produção; garantia técnica (no nível de grants PostgreSQL) de que o suporte SaaS não acessa prontuários; envio confiável de convites já na Sprint 2; proteção distribuída contra abuso sem custo fixo de Redis; e redução expressiva da fatura inicial de GCP no piloto mantendo `RPO ≤ 15 min` via PITR e promoção transparente via flag de IaC para HA multi-zona.
- **Trade-offs / Atenções:** no perfil Piloto zonal, uma falha rara de zona no GCP pode gerar indisponibilidade temporária até restauração (RTO ≤ 2h coberto por PITR, porém sem failover automático instantâneo de HA); a tabela `UNLOGGED` `rate_limit_buckets` é esvaziada em eventual reinício abrupto do PostgreSQL (comportamento aceitável para contadores efêmeros de janela curta) e deve ter rotina periódica de limpeza de janelas expiradas.
