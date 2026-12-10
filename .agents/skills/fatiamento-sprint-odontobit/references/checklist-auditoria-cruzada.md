# Checklist de Auditoria Cruzada (Consolidação do Maestro)

Após todos os subagentes concluírem suas fatias individuais, revise as **Observações de interface** e os mapeamentos **`AC-N → CA-NN`** retornados por cada um e audite os 7 vetores abaixo diretamente nos arquivos criados antes de rodar os validadores.

---

## 1. Fronteiras de Rotas e Seções *Não entra*
- [ ] Nenhuma rota (`/api/v1/*`, `/public/v1/*`, `/internal/v1/*`) aparece em **Entra nesta fatia** de duas fatias diferentes.
- [ ] Todo item listado em **Não entra nesta fatia** com referência a outra fatia/sprint aponta para a **fatia e sprint exatas** onde ele realmente entra (ex.: evitar que a fatia `03` jogue uma rota interna para "Sprint 2" quando a fatia `04` já a incluiu na Sprint 1).
- [ ] Rotas `/internal/v1/*` registradas no Huma v2 estão explicitamente marcadas com `Hidden: true` para não vazarem para `docs/api/openapi.yaml` nem para o cliente Dart gerado.

## 2. Nomenclatura Canônica de Componentes, Tabelas e Colunas
- [ ] Middlewares, guards e helpers compartilhados usam o **mesmo nome canônico** em todas as fatias (ex.: evitar `ModuleGuard` em uma fatia e `RequireModule` na outra; deixar clara qual fatia cria a base e qual a estende).
- [ ] Nomes de tabelas e colunas coincidem 100% com `docs/arquitetura/modelo-de-dados-mvp.md` (ex.: `tenant_entitlements`, `clinic_profiles.technical_director_user_id`, `tenants.storage_used_bytes`).
- [ ] Códigos RFC 9457 (`SESSION_REVOKED`, `PASSWORD_EXPIRED`, `LEGAL_ACCEPTANCE_REQUIRED`, `TENANT_READ_ONLY`, `TENANT_SUSPENDED`, `MODULE_DISABLED`, `PERMISSION_DENIED`, `PLAN_LIMIT_EXCEEDED`, `CONCURRENT_MODIFICATION`, `RATE_LIMIT_EXCEEDED`, `INVALID_COUNTRY_DOCUMENT`) são idênticos entre fatias backend e frontend.

## 3. Contratos de Payload Produtor (Go) ↔ Consumidor (Flutter)
- [ ] Todo campo que uma fatia Flutter espera consumir de um endpoint (ex.: `unit.inactivity_timeout_min` e `unit.clinic_name` no bootstrap de `/api/v1/auth/sessions` e `/api/v1/auth/me`) está **explicitamente especificado** na fatia backend que produz esse endpoint.
- [ ] Headers esperados pelo cliente (`Authorization: Bearer`, `X-Session-Id`, `X-Unit-Id`, `If-Match`, `Idempotency-Key`, `ETag`, `Retry-After`) batem exatamente com a especificação dos handlers backend.

## 4. Sequenciamento Determinístico de Migrations (`goose`)
- [ ] Nenhuma fatia contém cláusulas vagas como *"migration incremental, se necessário"*.
- [ ] Cada migration nova tem nome/número sequencial explícito (`0000N_<slug>.sql`) em continuidade com `services/api/migrations/` e com as fatias anteriores da mesma sprint, sem colisão de numeração.
- [ ] Toda migration exige validação de reversibilidade (`goose up → down → up`) em `@integration-db`.

## 5. Fidelidade Semântica a `RF-*`/`RN-*`/`RNF-*` e Invariantes (`AGENTS.md` §4)
- [ ] Conferir se alguma `RN-*` foi invertida ou trocada de número (ex.: `RN-CLI-001` vs. `RN-CLI-003`, `RN-LOC-004` vs. `RN-LOC-005`) consultando `docs/especificacao-funcional/`.
- [ ] Confirmar cobertura das invariantes aplicáveis:
  - Zero hardcode de país no núcleo (`depguard` / `CountryPack` / `.arb`);
  - Modo `READ_ONLY` preservando `GET` e rotas `AllowInReadOnly` (exportações legais);
  - Concorrência otimista (`If-Match` → `412`) e `tenant_sequences` atômica;
  - *Grandfathering* em downgrade e isenção de PDFs médico-legais na cota de storage;
  - Segregação de `odontobit_provisioner` sem acesso a `patients`/clínico/financeiro;
  - Matriz mínima de 6 cenários HTTP (`ADR-0007`) em toda fatia com rotas `/api/v1/*`.

## 6. Sincronia com Documentos Canônicos (`docs/arquitetura/`)
- [ ] Identificar qualquer sub-endpoint, coluna ou contrato refinado pelas fatias que ainda não esteja explícito em `docs/arquitetura/contratos-api-mvp.md` ou `docs/arquitetura/modelo-de-dados-mvp.md`.
- [ ] **Não editar `docs/arquitetura/` silenciosamente:** reportar esses deltas ao usuário no resumo final para aprovação explícita.

## 7. Conservação de Escopo (Matriz RTM Anti-Limbo e Diferimentos Formais)
- [ ] **100% das `US-*` da Sprint cobertas:** toda `US-*` alocada à Sprint `N` em `docs/mvp/01-escopo-e-roadmap-mvp.md` possui ao menos uma fatia correspondente em `docs/sprints/sprint-NN/`.
- [ ] **100% dos critérios `AC-1..AC-K` mapeados em `docs/sprints/sprint-NN/README.md`:** a seção `## Matriz de Cobertura de Critérios (RTM Anti-Limbo)` contém todas as linhas `| História | Critério | Status | Fatias / Cenários na Sprint | Destino / Observação |` usando exclusivamente status `COBERTO`, `PARCIAL` ou `DIFERIDO`.
- [ ] **Zero limbos de diferimento:** todo item `PARCIAL` ou `DIFERIDO` declara destino explícito e, quando cria corte de história (`US-XX-YYb` → `Sprint M`), a parte `b` foi registrada na linha da `Sprint M` em `docs/mvp/01-escopo-e-roadmap-mvp.md`, na `US-*` em `docs/mvp/02..03-*.md` e na seção `## Diferimentos Formais` de `docs/sprints/sprint-NN/README.md`.
- [ ] **Conservação de `RF-*`/`RN-*`/`RNF-*`:** 100% dos requisitos da linha `Rastreabilidade:` de cada `US-*` da Sprint constam nas fatias correspondentes (ou documentados nos Diferimentos Formais do `README.md`).
- [ ] **Zero itens órfãos em *Não entra nesta fatia*:** todo bullet de *Não entra* em todas as fatias aponta para um destino explícito e válido (`NN-US-XX-YY[a-z]`, `Sprint M`, `US-XX-YYb`/`EP-NN`, `Pós-MVP` ou `apps/landing-page`).
- [ ] **Verificação semântica intra-frase (contexto limpo):** nenhum critério composto marcado como `COBERTO` deixou sub-cláusula para trás (validado pelo subagente `research` *read-only* na Etapa 5).
