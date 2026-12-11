# ADR-0001 — Arquitetura Cloud GCP (Cloud Run + Cloud SQL em São Paulo) e Onboarding via Firebase

- **Status:** Aceito
- **Data:** 2026-12-03
- **Requisitos Relacionados:** `RF-MOD-001`, `RF-MOD-002`, `RF-MOD-005`, `RF-MOD-010`, `RN-MOD-004`, `RN-MOD-005`, `RN-MOD-006`, `RN-MOD-007`, `RF-LOC-001`, `RF-LOC-002`, `RNF-SEG-001`, `RNF-SEG-002`, `RNF-SEG-003`, `RNF-DIS-001`, `RNF-ARQ-001`, `MOD-CORE`, `MOD-LOC-BR`, `EP-01`, `US-01-01`, `US-01-02`, `US-01-05`, `US-01-06`, `US-17-06`

---

## Contexto

O **OdontoBit** é um SaaS modular **global-ready (multi-país)** para consultórios e clínicas odontológicas — com primeiro mercado e pacote regulatório no Brasil (`MOD-LOC-BR`, `ADR-0008`), mas preparado para receber cadastros e operar em qualquer nacionalidade via perfil `GENERIC` ou futuros pacotes `MOD-LOC-<ISO>`. Precisamos definir a topologia de nuvem, o fluxo de captação/assinatura comercial na `apps/landing-page/` e a fronteira entre o pré-cadastro comercial e a operação do sistema principal (`apps/manager/` + `services/api/`), priorizando o ecossistema Google Cloud, baixa latência, conformidade de privacidade/saúde e baixo custo fixo operacional no MVP.

## Decisão

1. **Região inicial no Brasil (`southamerica-east1` — São Paulo) com preparação multi-região (`data_region`):**
   - No MVP, **Cloud SQL (PostgreSQL)**, **Cloud Run**, **Cloud Storage**, **Cloud Tasks** e **Firestore** são provisionados em `southamerica-east1`, garantindo residência de dados em território brasileiro para tenants sob LGPD e baixo custo fixo inicial — sem impedir o cadastro e operação de tenants de qualquer outro país (`ADR-0008`).
   - Cada tenant armazena explicitamente `tenants.data_region` (ex.: `southamerica-east1`), preparando a arquitetura para expansão futura em *cells* regionais (com foco inicial nas Américas — ex.: América do Norte/Central — quando houver demanda comercial ou exigência local de residência de dados).
2. **Separação de responsabilidades entre Onboarding (Firebase) e Core Operacional (GCP):**
   - **`apps/landing-page/` + Firebase (Firestore + Cloud Functions):** responsável exclusivamente pela captação comercial, fluxo de **teste gratuito self-service de 7 dias sem cartão em 2 etapas** (`RF-MOD-010`, `RN-MOD-007` — Etapa 1 coleta apenas o e-mail e valida confirmação/anti-bot/domínio antes de criar qualquer tenant; Etapa 2 pós-confirmação coleta obrigatoriamente senha, nome completo, nome da clínica, WhatsApp e aceite de Termos/DPA, enfileirando o provisionamento em modo trial com cotas reduzidas e expiração automática para `READ_ONLY`), seleção de plano/add-ons e orquestração do checkout com um adaptador agnóstico **`BillingProvider`** (Asaas ou Stripe como primeiros candidatos).
   - **`services/api/` (Monólito Modular em Go no Cloud Run) + Cloud SQL (PostgreSQL):** após confirmação da Etapa 2 do trial ou do pagamento no checkout, o **PostgreSQL** torna-se a **única fonte da verdade** para o tenant, entitlements, usuários, RBAC, prontuários, agenda e financeiro. O Firestore não é consultado durante a operação normal do `apps/manager/`.
3. **Handoff assíncrono, idempotente e resiliente a falhas parciais via Cloud Tasks:**
   - Ao receber o webhook de pagamento aprovado, a Cloud Function **valida obrigatoriamente a assinatura criptográfica** do `BillingProvider`, registra o `event_id` de forma **idempotente** no Firestore (descartando entregas duplicadas) e enfileira uma tarefa no **Cloud Tasks** (autenticada via **OIDC Service Account** + header `Idempotency-Key`) direcionada ao endpoint interno `POST /internal/v1/tenants/provision` no Cloud Run.
   - Como o provisionamento envolve dois sistemas externos sem transação distribuída 2PC (**PostgreSQL** e **Identity Platform**), a tabela `provisioning_requests` controla a máquina de estados **`PENDING` → `DB_PROVISIONED` → `COMPLETED`**:
     1. Em transação SQL atômica, o Cloud Run provisiona `tenants`, unidade padrão (`unit_id`), `clinic_profiles`, `tenant_entitlements`, `roles`, usuário master (`users` + `user_units` + `dentist_profiles`) e registra `provisioning_requests.status = 'DB_PROVISIONED'`.
     2. Em seguida, grava os Custom Claims enxutos (`{"tid","uid"}`) no Identity Platform (chamada idempotente) e só então atualiza `provisioning_requests.status = 'COMPLETED'`.
     3. Se ocorrer falha entre o `COMMIT` e o Identity Platform, a retentativa do Cloud Tasks com a mesma `Idempotency-Key` detecta `DB_PROVISIONED`, reaplica apenas os Custom Claims pendentes e promove para `COMPLETED` — evitando retorno prematuro de `200 OK` com usuário master quebrado.
   - **Ciclo de vida da assinatura (upgrade, downgrade, carência, modo somente leitura, suspensão e reativação):** webhooks subsequentes do `BillingProvider` (também validados criptograficamente e deduplicados por `event_id`) passam via Cloud Tasks + OIDC + `Idempotency-Key` para `PUT /internal/v1/tenants/{tenantId}/entitlements` (`US-01-02`, `RF-MOD-001`, `RF-MOD-002`, `RF-MOD-005`, `RN-MOD-004`), atualizando o plano, os módulos contratados e o status do tenant (`PENDING_PAYMENT`, `ACTIVE`, `GRACE_PERIOD`, `READ_ONLY`, `SUSPENDED`) com validação do grafo de dependências e preservação dos dados históricos. No estado `READ_ONLY` (inadimplência pós-carência), o sistema bloqueia escrita preservando consulta e exportação legal de prontuários. Tarefas que esgotarem as retentativas exponenciais disparam alerta operacional imediato no Cloud Monitoring para reconciliação.
   - **Provisionamento assistido no Piloto (`ADR-0009`):** enquanto `apps/landing-page/` e o adaptador `BillingProvider` não estiverem em produção (e também para operações comerciais assistidas), o provisionamento e a gestão de entitlements podem ser acionados via **`services/api/cmd/admin-cli`** autenticada por IAM/OIDC contra os mesmos endpoints `/internal/v1/*` (com suporte a `send_invite: true` para criar o usuário master em `INVITED` e disparar o convite seguro por e-mail).
4. **Rede Privada, Perfis de Infraestrutura (Piloto vs. Produção Comercial), CI/CD e Backups (`US-01-05` / `RNF-DIS-001` / `ADR-0009`):**
   - Comunicação **Cloud Run ↔ Cloud SQL** feita exclusivamente via **Private IP (Direct VPC Egress / Cloud SQL Auth Proxy)**, sem exposição de IP público no banco de dados.
   - **Perfis de ambiente na mesma definição IaC (`ADR-0009`):** no perfil **Piloto/Staging**, o Cloud SQL roda em instância **zonal econômica** mantendo obrigatórios os **backups diários automatizados criptografados (AES-256) e Point-in-Time Recovery (PITR)** (`RPO ≤ 15 min` e `RTO ≤ 2 horas`); no perfil **Produção Comercial**, promove-se via parâmetro IaC para **High Availability (regional / multi-zona)** com failover automático, `min-instances >= 1` no Cloud Run e Cloud Armor na borda para sustentar o SLA alvo **≥ 99,5%** em horário comercial. Segredos permanecem exclusivamente no **Secret Manager** e telemetria no **Cloud Logging / Cloud Monitoring**.

```mermaid
flowchart LR
    LP["apps/landing-page<br/>(Firebase Hosting)"] --> FS["Firestore<br/>(Pré-cadastro / Leads)"]
    LP --> BP["BillingProvider<br/>(Asaas / Stripe)"]
    BP -- "Webhook Pagamento" --> CF["Cloud Functions"]
    CF --> FS
    CF -- "Enfileira (OIDC + Idempotency-Key)" --> CT["Cloud Tasks"]
    CT -- "POST /internal/v1/tenants/provision<br/>PUT /internal/v1/tenants/{id}/entitlements" --> CR["services/api (Go)<br/>Cloud Run"]
    CR --> PG["Cloud SQL (Zonal no Piloto / HA em Prod)<br/>Private IP · Única Fonte da Verdade"]
    CR --> IDP["Identity Platform<br/>(Custom Claims < 200B)"]
```

## Alternativas Consideradas

- **Opção A — Usar Firestore como banco principal do produto:** descartada devido à natureza fortemente relacional do domínio odontológico (agenda com prevenção de conflitos, odontograma, livro caixa com integridade transacional, Carnê-Leão, relatórios analíticos e isolamento estrito via PostgreSQL RLS).
- **Opção B — Chamar Cloud Run de forma síncrona direta no webhook de pagamento:** descartada por risco de timeout do gateway durante *cold starts* ou indisponibilidades momentâneas; Cloud Tasks oferece retentativa exponencial e *dead-letter* nativos sem broker dedicado.
- **Opção C — Hospedar produção em `us-central1` para reduzir custo inicial:** descartada por adicionar latência perceptível na agenda/prontuário e exigir justificativa adicional de transferência internacional de dados sensíveis de saúde sob a LGPD.

## Consequências

- **Positivas:** stack 100% coesa no ecossistema Google Cloud, escala automática com custo proporcional ao uso no Cloud Run, fronteira cristalina entre captação comercial e sistema clínico/financeiro, e residência de dados no Brasil.
- **Trade-offs / Atenções:** exige manter `POST /internal/v1/tenants/provision` e `PUT /internal/v1/tenants/{tenantId}/entitlements` estritamente idempotentes com estados intermediários (`DB_PROVISIONED` → `COMPLETED`), monitorar alertas de falhas esgotadas no Cloud Tasks e *cold start* do Cloud Run (com `min-instances=1` em produção quando o tráfego de clínicas crescer). O adaptador `BillingProvider` deverá ser concretizado antes do lançamento comercial da `apps/landing-page/`.
