# AGENTS.md — Landing Page, Onboarding e Webhooks de Billing (`apps/landing-page`)

Regras específicas da aplicação institucional, captação comercial e Cloud Functions de onboarding/billing do **OdontoBit**. Complementa o [AGENTS.md raiz](../../AGENTS.md).

## 1. Documentos Obrigatórios de Referência

Antes de criar páginas comerciais, fluxos de pré-cadastro ou Cloud Functions de webhook, consulte:
- [ADR-0001 — GCP, Cloud Run e Onboarding via Firebase](../../docs/adr/0001-arquitetura-gcp-cloud-run-go-e-onboarding-firebase.md)
- [ADR-0003 — Identity Platform, RBAC e Sessões](../../docs/adr/0003-autenticacao-identity-platform-rbac-e-sessoes.md)
- [ADR-0007 — Estratégia de Testes Automatizados e ATDD](../../docs/adr/0007-estrategia-testes-tdd-e-isolamento.md)
- [ADR-0008 — Arquitetura Global-Ready e Módulos de Localização (`MOD-LOC-<ISO>`)](../../docs/adr/0008-arquitetura-global-ready-e-modulos-de-localizacao.md)
- [Visão Geral e Arquitetura Modular](../../docs/especificacao-funcional/01-visao-geral-e-arquitetura-modular.md)
- [Contratos de API REST (MVP)](../../docs/arquitetura/contratos-api-mvp.md)
- [Skill de Engenharia Flutter (`apps/*`)](../../.agents/skills/engenharia-flutter-odontobit/SKILL.md) — arquitetura Dart 3, portabilidade, testes e `auditar_flutter.py` para toda interface Flutter neste app.
- [Skill de Design Frontend (`apps/*`)](../../.agents/skills/design-frontend-odontobit/SKILL.md) — identidade visual, tokens Material 3, responsividade, acessibilidade e padrões visuais da landing page.

## 2. Fronteira de Responsabilidades (`ADR-0001`)

- **Escopo exclusivo:** site institucional, apresentação de planos/módulos, pré-cadastro internacional do titular da clínica — detectando automaticamente país/idioma/moeda/fuso a partir do idioma do navegador com opção de modificação manual, consumindo `GET /public/v1/localization/countries` para pré-validação antes do checkout (todos os `MOD-LOC-<ISO>` instalados são inclusos automaticamente em todos os planos, com fallback `GENERIC` — `ADR-0008`, `RF-LOC-005`, `RN-LOC-004`) —, checkout via adaptador agnóstico **`BillingProvider`** (ex.: Asaas, Stripe ou outro gateway multi-moeda) e Cloud Functions de recepção de webhooks de pagamento/assinatura.
- **Região:** deploy dos recursos Firebase/Cloud Functions e Firestore na região **`southamerica-east1`** (São Paulo — residência LGPD).
- **Fronteira rígida com o Core:** o **Firestore** serve exclusivamente ao pré-cadastro comercial, controle idempotente de eventos de webhook e funil de onboarding. **Nunca** armazene dados clínicos, prontuários, permissões RBAC operacionais ou lançamentos financeiros da clínica no Firestore — após a confirmação do pagamento, o **PostgreSQL** (`services/api/`) é a única fonte da verdade.

## 3. Regras Inegociáveis para Webhooks de Billing e Handoff

1. **Validação Criptográfica Obrigatória:**
   - 100% dos endpoints de webhook do `BillingProvider` **devem validar a assinatura criptográfica** (HMAC/token assinado) usando segredos armazenados no **Google Secret Manager** antes de ler ou persistir qualquer payload. Rejeite assinaturas ausentes ou inválidas com `401`/`403` sem vazar detalhes internos.
2. **Idempotência Estrita por `event_id`:**
   - Todo evento de webhook deve registrar seu `event_id` de forma atômica em coleção de controle no Firestore antes de enfileirar efeitos colaterais. Entregas duplicadas do mesmo `event_id` devem ser reconhecidas e descartadas com `200 OK` sem duplicar tenants, tarefas ou cobranças.
3. **Handoff Assíncrono via Cloud Tasks (Nunca Chamada Síncrona Direta):**
   - **Nunca** chame o `services/api/` (Cloud Run) de forma síncrona direta a partir do webhook de pagamento (risco de timeout em *cold starts*).
   - Enfileire sempre uma tarefa no **Cloud Tasks** autenticada via **OIDC Service Account** + header **`Idempotency-Key`** (`onboarding_id` ou `event_id`) direcionada a:
     - `POST /internal/v1/tenants/provision` (pagamento inicial aprovado);
     - `PUT /internal/v1/tenants/{tenantId}/entitlements` (upgrade, downgrade, carência, inadimplência, suspensão e reativação).
4. **Mapeamento do Ciclo de Vida da Assinatura (`RN-MOD-004`):**
   - Traduza os eventos do `BillingProvider` para os estados canônicos do OdontoBit: `PENDING_PAYMENT`, `ACTIVE`, `GRACE_PERIOD`, `READ_ONLY` (inadimplência pós-carência — bloqueia escrita preservando leitura e exportação legal de prontuários) e `SUSPENDED`.
   - Mantenha a integração isolada atrás de uma interface **`BillingProvider`** para permitir trocar ou suportar mais de um gateway sem alterar o fluxo de handoff.

## 4. Segurança, Privacidade (LGPD) e Dependências

- **Segredos:** nunca commite chaves de API, webhook secrets ou credenciais no repositório; utilize exclusivamente **Secret Manager** / variáveis de ambiente gerenciadas.
- **Logs limpos:** nunca logue payloads brutos contendo CPF/CNPJ completos, dados de cartão, tokens ou segredos de webhook.
- **Restrição de dependências:** não adicione novas bibliotecas em `package.json` sem justificativa explícita na descrição da tarefa.

## 5. Fluxo *Test-First* e Verificação Obrigatória (`ADR-0007`)

Antes de concluir qualquer alteração em Cloud Functions ou código da `apps/landing-page/`:
1. **Testes mínimos obrigatórios para webhooks/onboarding:**
   - rejeição de webhook com assinatura criptográfica inválida ou ausente;
   - idempotência no reenvio do mesmo `event_id` (sem duplicar enfileiramento no Cloud Tasks);
   - geração correta de payload + `Idempotency-Key` para `POST /internal/v1/tenants/provision` e `PUT /internal/v1/tenants/{tenantId}/entitlements` (incluindo transição para `GRACE_PERIOD`, `READ_ONLY` e `SUSPENDED`).
2. **Qualidade:** execute lint, build e testes automatizados configurados no projeto assim que o scaffolding inicial de `apps/landing-page/` for criado. Quando houver código Flutter no diretório, execute também `dart format --output=none --set-exit-if-changed .`, `flutter analyze --fatal-infos`, `flutter test` e `python3 .agents/skills/engenharia-flutter-odontobit/scripts/auditar_flutter.py --all --strict` na raiz do repositório.
