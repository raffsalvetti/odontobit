# ADR-0001 — Arquitetura Cloud GCP (Cloud Run + Cloud SQL em São Paulo) e Onboarding via Firebase

- **Status:** Aceito
- **Data:** 2026-12-03
- **Requisitos Relacionados:** `RF-MOD-001`, `RF-MOD-002`, `RNF-SEG-001`, `RNF-SEG-002`, `RNF-SEG-003`, `RNF-DIS-001`, `RNF-ARQ-001`, `MOD-CORE`, `EP-01`, `US-01-01`, `US-01-05`

---

## Contexto

O **OdontoBit** é um SaaS modular para consultórios e clínicas odontológicas no Brasil, manipulando dados pessoais sensíveis de saúde (LGPD / CFO) e dados financeiros/fiscais (Carnê-Leão, DMED, NFS-e). Precisamos definir a topologia de nuvem, o fluxo de captação/assinatura comercial na `apps/landing-page/` e a fronteira entre o pré-cadastro comercial e a operação do sistema principal (`apps/manager/` + `services/api/`), priorizando o ecossistema Google Cloud, baixa latência, conformidade LGPD e baixo custo fixo operacional no MVP.

## Decisão

1. **Região única de produção no Brasil (`southamerica-east1` — São Paulo):**
   - **Cloud SQL (PostgreSQL)**, **Cloud Run**, **Cloud Storage**, **Cloud Tasks** e **Firestore** serão provisionados em `southamerica-east1`, garantindo residência de dados sensíveis de saúde no território brasileiro (LGPD) e menor latência para as clínicas.
2. **Separação de responsabilidades entre Onboarding (Firebase) e Core Operacional (GCP):**
   - **`apps/landing-page/` + Firebase (Firestore + Cloud Functions):** responsável exclusivamente pela captação comercial, pré-cadastro do usuário master (titular/dono da clínica), seleção de plano/add-ons e orquestração do checkout com um adaptador agnóstico **`BillingProvider`** (Asaas ou Stripe como primeiros candidatos).
   - **`services/api/` (Monólito Modular em Go no Cloud Run) + Cloud SQL (PostgreSQL):** após confirmação do pagamento, o **PostgreSQL** torna-se a **única fonte da verdade** para o tenant, entitlements, usuários, RBAC, prontuários, agenda e financeiro. O Firestore não é consultado durante a operação normal do `apps/manager/`.
3. **Handoff assíncrono e idempotente via Cloud Tasks:**
   - Ao receber o webhook de pagamento aprovado, a Cloud Function registra o evento no Firestore e enfileira uma tarefa no **Cloud Tasks** (autenticada via **OIDC Service Account** + header `Idempotency-Key`) direcionada ao endpoint interno `POST /internal/v1/tenants/provision` no Cloud Run.
   - O Cloud Run provisiona de forma transacional e idempotente o tenant, a unidade padrão (`unit_id`), os entitlements do plano e o usuário master no PostgreSQL, grava os Custom Claims enxutos no Identity Platform e devolve o status de conclusão.
4. **Operação, CI/CD e Backups (`US-01-05` / `RNF-DIS-001`):**
   - Cloud SQL configurado com backups diários automatizados criptografados (AES-256) e **Point-in-Time Recovery (PITR)** atendendo às metas **RPO ≤ 15 min** e **RTO ≤ 2 horas**, além de segredos gerenciados exclusivamente via **Secret Manager** e telemetria no **Cloud Logging / Cloud Monitoring**.

```mermaid
flowchart LR
    LP["apps/landing-page<br/>(Firebase Hosting)"] --> FS["Firestore<br/>(Pré-cadastro / Leads)"]
    LP --> BP["BillingProvider<br/>(Asaas / Stripe)"]
    BP -- "Webhook Pagamento" --> CF["Cloud Functions"]
    CF --> FS
    CF -- "Enfileira (OIDC + Idempotency-Key)" --> CT["Cloud Tasks"]
    CT -- "POST /internal/v1/tenants/provision" --> CR["services/api (Go)<br/>Cloud Run"]
    CR --> PG["Cloud SQL (PostgreSQL)<br/>Única Fonte da Verdade"]
    CR --> IDP["Identity Platform<br/>(Custom Claims < 200B)"]
```

## Alternativas Consideradas

- **Opção A — Usar Firestore como banco principal do produto:** descartada devido à natureza fortemente relacional do domínio odontológico (agenda com prevenção de conflitos, odontograma, livro caixa com integridade transacional, Carnê-Leão, relatórios analíticos e isolamento estrito via PostgreSQL RLS).
- **Opção B — Chamar Cloud Run de forma síncrona direta no webhook de pagamento:** descartada por risco de timeout do gateway durante *cold starts* ou indisponibilidades momentâneas; Cloud Tasks oferece retentativa exponencial e *dead-letter* nativos sem broker dedicado.
- **Opção C — Hospedar produção em `us-central1` para reduzir custo inicial:** descartada por adicionar latência perceptível na agenda/prontuário e exigir justificativa adicional de transferência internacional de dados sensíveis de saúde sob a LGPD.

## Consequências

- **Positivas:** stack 100% coesa no ecossistema Google Cloud, escala automática com custo proporcional ao uso no Cloud Run, fronteira cristalina entre captação comercial e sistema clínico/financeiro, e residência de dados no Brasil.
- **Trade-offs / Atenções:** exige manter o contrato `POST /internal/v1/tenants/provision` estritamente idempotente e monitorar *cold start* do Cloud Run (com `min-instances=1` em produção quando o tráfego de clínicas crescer). O adaptador `BillingProvider` deverá ser concretizado antes do lançamento comercial da `apps/landing-page/`.
