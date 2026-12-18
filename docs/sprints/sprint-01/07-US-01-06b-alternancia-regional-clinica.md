# `US-01-06b` — Alternância Regional Autenticada da Clínica, Preferência Pessoal de Idioma e UI no Manager

- **Fatia:** `US-01-06b` (História-mãe: `US-01-06` | Épico: `EP-01` | Sprint 1 — Ordem `07/09`)
- **Branch sugerida:** `feat/us-01-06b-alternancia-regional`
- **Commit base:** `feat(localization): add authenticated clinic regional switching and Manager UI (US-01-06)`
- **Módulos:** `MOD-CORE`, `MOD-LOC-BR`
- **Rastreabilidade:** `RF-LOC-001`, `RF-LOC-002`, `RF-LOC-003`, `RF-LOC-005`, `RN-LOC-001`, `RN-LOC-002`, `RN-LOC-004`, `RN-LOC-005`, `RF-MOD-003`, `RF-MOD-004`, `RF-MOD-005`, `RN-MOD-003`, `RN-MOD-004`, `RN-MOD-006`, `RF-CLI-004`, `RF-CLI-007`, `RF-USR-001`, `RF-USR-004`, `RN-CLI-001`, `RN-PER-003`, `RF-AUD-004`, `RN-AUD-001`, `RNF-SEG-001`, `RNF-SEG-004`, `RNF-USA-001`, `RNF-USA-003`, `RNF-ARQ-001`, `ADR-0002`, `ADR-0003`, `ADR-0004`, `ADR-0006`, `ADR-0007`, `ADR-0008`
- **Pré-requisitos assumidos:** `02-US-01-06a` (`CountryPack`, `GENERIC`, `MOD-LOC-BR` base), `03-US-01-01a` (schema/RLS), `04-US-02-04a` (auth/gates/RBAC), `05-US-01-02a` (entitlements) e `06-US-01-03a` (shell modular Flutter).
- **Documentos de referência:**
  - [Padrão Global de Execução por Fatias](../README.md)
  - [02-US-01-06a — Motor Núcleo de Localização](02-US-01-06a-country-pack-nucleo.md)
  - [ADR-0006 — Frontend Flutter Web Modular](../../adr/0006-frontend-flutter-web-modular-riverpod-gorouter.md)
  - [ADR-0007 — Estratégia de Testes Automatizados e ATDD](../../adr/0007-estrategia-testes-tdd-e-isolamento.md)
  - [ADR-0008 — Arquitetura Global-Ready e Módulos de Localização](../../adr/0008-arquitetura-global-ready-e-modulos-de-localizacao.md)
  - [Guia e Template de Módulos de Localização](../../arquitetura/guia-modulos-localizacao.md)
  - [Contratos de API REST (MVP)](../../arquitetura/contratos-api-mvp.md)
  - [Modelagem de Dados do MVP](../../arquitetura/modelo-de-dados-mvp.md)
  - [AGENTS.md — Backend Go](../../../services/api/AGENTS.md)
  - [AGENTS.md — Frontend Flutter](../../../apps/manager/AGENTS.md)

### Recorte Exato do PR
- **Entra nesta fatia:**
  - Endpoints autenticados Huma v2 no backend Go (`services/api/internal/modules/core/`), exportados em `docs/api/openapi.yaml` (OpenAPI 3.1):
    - `GET /api/v1/clinic/localization`: protegido por `MOD-CORE` + `core:clinic:view`; resolve parâmetros regionais efetivos via `coalesce(unit, tenant)` (`country_code`, `locale`, `currency_code`, `timezone`), expõe `data_region` (somente leitura), pacote ativo (`MOD-LOC-BR` ou `GENERIC` com `is_generic_fallback`), lista de países/pacotes instalados inclusos em todos os planos (`RN-LOC-004`), `user_preferred_locale`, `effective_ui_locale`, `version`/`ETag: "v<units.version>"` (da unidade ativa resolvida por `X-Unit-Id` ou unidade padrão) e `ClientLocalizationMetadata` tipado no idioma efetivo.
    - `PUT /api/v1/clinic/localization`: protegido por `MOD-CORE` + `core:clinic:configure` (Administrador da Clínica); exige concorrência otimista (`If-Match: "v<units.version>"` → `412 CONCURRENT_MODIFICATION`, reutilizando `units.version` e `tenants.version` entregues na `03-US-01-01a`), validação estrita de `ISO 3166-1 alpha-2` (exportando `IsValidISO3166Alpha2` em `internal/platform/localization/iso3166.go`), `BCP 47` (promovendo `golang.org/x/text` já presente no `go.mod` para `language.Parse`, rejeitando explicitamente string vazia, underscore `_` e `language.Und`), `ISO 4217` (via `currency.MinorUnits`), `IANA timezone` (importando `_ "time/tzdata"` em `cmd/api/main.go` e nos `*_test.go` relevantes — compatível com `revive: blank-imports` em `.golangci.yml`, ou com diretiva `//nolint:revive` justificada se embutido no pacote validador — para validação determinística sem depender do `tzdata` do SO) e confirmação explícita do impacto (`confirm_impact: true`), retornando `huma.Error422UnprocessableEntity` com `code: "VALIDATION_ERROR"` e referência explícita ao campo inválido (nunca `*localization.ValidationError`, que o `server.go` mapeia para `INVALID_COUNTRY_DOCUMENT`); atualiza atomicamente a unidade ativa (`units` + incremento de `units.version`, e, quando a unidade ativa for a unidade padrão `is_default = true`, sincroniza os defaults do `tenants` + `tenants.version` na mesma transação para manter `coalesce(unit, tenant)` consistente); **após atualizar `units` e `tenants` na mesma `WithTenantTx`**, sincroniza automaticamente `tenant_entitlements` via query `sqlc` dedicada (`clinic_localization.sql`, distinta de `UpsertTenantEntitlement` SaaS em `entitlements.sql`, usando `INSERT ... ON CONFLICT (tenant_id, module_code) DO UPDATE` restrito a códigos `MOD-LOC-<ISO>` registrados no `localization.Registry` e restaurando `operational_enabled = true`) ativando o pacote do novo país (inclusive para tenants originalmente provisionados em `GENERIC` sem linha prévia) e só desativando operacionalmente (`operational_enabled = false`, preservando `contracted_enabled = true`) o pacote anterior quando **nenhuma outra unidade ativa do tenant continuar resolvendo para aquele país** via `coalesce(nullif(u.country_code, ''), t.country_code)` (`RN-LOC-005`); preserva integralmente registros históricos, `data_region` e moedas anteriores; e registra diff completo antes/depois em `audit_logs` (todas as novas rotas registradas incondicionalmente em `platformhttp.NewServer`, tolerando serviço `nil` em `cmd/openapi-gen`).
    - `PATCH /api/v1/auth/me` (escopo *self-service* para `users.preferred_locale`, aceitando tag `BCP 47` válida ou `null` para herdar a configuração da unidade/clínica, retornando `huma.Error422UnprocessableEntity` com `code: "VALIDATION_ERROR"` em tag inválida): protegido por `RequireModule(api, "MOD-CORE", logger)` e acessível a qualquer usuário autenticado com sessão ativa (sem exigir `core:clinic:configure`), desacoplado da configuração regional da clínica (`RN-LOC-004`), retornando o `SessionBootstrap` completo atualizado (mesmo schema de `GET /api/v1/auth/me` da `04-US-02-04a`, contendo `user_preferred_locale`, `effective_ui_locale` e `ClientLocalizationMetadata`) sem trocar o `CountryPack` da clínica nem afetar outros usuários.
    - Helper reutilizável de domínio `localization.ValidateDocumentOnChange` (em `services/api/internal/platform/localization/`, comparando tipo e valor normalizados/canônicos — ex.: `"52998224725"` vs. `"529.982.247-25"` — e projetado com callback validador ou par `ValidatePersonDocumentOnChange` / `ValidateClinicTaxIDOnChange` contemplando `entity_type` para reuso direto na `08-US-02-01a`) garantindo que edições posteriores de campos não-documentais em cadastros antigos não sejam bloqueadas pela nova regra de país — revalidando o documento apenas quando a tupla identificadora do documento for modificada (`RN-LOC-004`).
  - Regeneração do cliente OpenAPI tipado em `apps/manager/lib/generated/` (`swagger_parser` + `build_runner`).
  - Tela e estado reativo no `apps/manager/` (*Configurações → Localização e Idioma*, em `lib/features/clinic/localization/`):
    - Consumo de `GET/PUT /api/v1/clinic/localization` com modal de confirmação explícita exibindo os impactos da troca regional (regras de validação/máscaras, moeda aplicada apenas a novos lançamentos, preservação integral do histórico/documentos e manutenção de `data_region`).
    - Atualização reativa de `localizationProvider` / `sessionBootstrapProvider` (Riverpod) após a confirmação sem exigir novo login nem recarregar o aplicativo, refletindo imediatamente a alternância `BR` ↔ `BO`/`GENERIC`.
    - Seletor separado de idioma pessoal da interface (*Meu Idioma da Interface* → `PATCH /api/v1/auth/me`) disponível para **qualquer perfil autenticado** (carregado via `sessionBootstrapProvider` e condicionando a chamada `GET /api/v1/clinic/localization` à permissão `core:clinic:view` para que perfis customizados sem `core:clinic:view` possam usar o seletor pessoal sem receber `403` — atenção: a role padrão `ASSISTANT` no `roles_seed.go` inclui `core:clinic:view`, logo `CA-12` e `CA-20` devem usar fixture RBAC explícita sem `core:clinic:view`), com `localeResolutionCallback` no `MaterialApp` degradando para `pt_BR` no MVP quando `es-BO`/`en-US` forem selecionados.
    - Respeito a RBAC (`core:clinic:configure`), modo `READ_ONLY` e tratamento de `412 CONCURRENT_MODIFICATION`, com 100% das strings externalizadas em `.arb` (`pt_BR`) e resolução de `label_key` + `fallback_label`.
    - **Consolidação dos indicadores regionais no menu do avatar (`AdaptiveAppShell`):** remover a faixa horizontal fixa de contexto regional abaixo da `AppBar` (ganhando espaço vertical na área operacional) e mover os indicadores de país/região, moeda (`ISO 4217`), fuso horário IANA, região de dados (`data_region`) e pacote de localização ativo (`MOD-LOC-<ISO>` ou `GENERIC`) para um item dedicado **"Informações do Sistema"** dentro do **menu do avatar do usuário na `AppBar`** (junto com atalho para *Localização e Idioma* e *Sair*, preservando acessibilidade/keys), atualizando o teste `CA-22` de `06-US-01-03a` em `modular_degradation_and_shell_test.dart` para abrir o menu do avatar → *"Informações do Sistema"* e validar os mesmos indicadores dinâmicos sem hardcode de país.
- **Não entra nesta fatia:**
  - Novas tabelas ou migrations PostgreSQL (reutiliza integralmente `units.version` e `tenants.version` consolidados em `00002_core_multi_tenant_foundation.sql` na `03-US-01-01a`).
  - Motor núcleo `CountryPack`, `GENERIC`, `MOD-LOC-BR` base e `GET /public/v1/localization/countries` (já entregues na `02-US-01-06a`).
  - Detecção automática de idioma e seleção manual de país no pré-cadastro da `apps/landing-page/` (trilha dedicada da `apps/landing-page/`, fora do escopo de `apps/manager/`, que consumirá `GET /public/v1/localization/countries` já entregue na `02-US-01-06a`).
  - Capacidades ISP futuras (`MetadataSchemaValidator` na Sprint 2 — `US-02-03` para `dentist_profiles`, estendido depois a `EP-05`/`EP-08`; `PostalLookupProvider` na Sprint 3 — `US-02-01b`; `DentalNotationProvider` e `ControlledPrescriptionProvider` na Sprint 6 — `EP-06`/`EP-07`; `AmountSpeller` na Sprint 7 — `EP-08`; e `TaxExportProvider` na Release 2 — `EP-12`).
  - Formulário institucional da clínica, endereço completo e upload de logomarca (`08-US-02-01a`).
  - CRUD administrativo completo de usuários em `/api/v1/users` (entra na Sprint 2 — `US-02-03`).

---

## 1. Objetivo

Permitir que o Administrador da Clínica consulte e alterne de forma segura, auditável e prospectiva a localização regional da clínica ou unidade (`GET/PUT /api/v1/clinic/localization`, estilo configurações regionais de sistema operacional) e que qualquer usuário personalize seu idioma de interface (`users.preferred_locale`) sem afetar o `CountryPack` da clínica, refletindo a alternância `BR` ↔ `BO`/`GENERIC` de forma reativa no `apps/manager/` sem exigir novo login.

---

## 2. Regras de Negócio e Invariantes

- **Resolução efetiva `coalesce(unit, tenant)` (`RN-LOC-005`, `RF-LOC-003`):** os parâmetros regionais efetivos são resolvidos por `effectiveCountry = coalesce(unit.country_code, tenant.country_code)`, `effectiveLocale = coalesce(unit.locale, tenant.default_locale)`, `effectiveCurrency = coalesce(unit.currency_code, tenant.currency_code)` e `unit.timezone`; o idioma de renderização da UI e de `ClientLocalizationMetadata` usa `effectiveUILocale = coalesce(user.preferred_locale, unit.locale, tenant.default_locale)`.
- **Inclusão automática em todos os planos e fallback `GENERIC` (`RF-LOC-005`, `RN-LOC-001`, `RN-LOC-004`, `RN-LOC-005`):** todos os `MOD-LOC-<ISO>` instalados no `localization.Registry` são inclusos automaticamente em todos os planos. Ao alternar para um país com pacote instalado (ex.: `BR`), `PUT /api/v1/clinic/localization` executa `UPSERT` dedicado (`INSERT ... ON CONFLICT (tenant_id, module_code) DO UPDATE SET contracted_enabled = true, operational_enabled = true`) habilitando automaticamente `MOD-LOC-BR` em `tenant_entitlements` (mesmo para tenants provisionados originalmente em `GENERIC` sem linha prévia ou com `operational_enabled = false` anterior); ao alternar para um país sem pacote instalado (ex.: `BO`), após atualizar `units`/`tenants`, desativa operacionalmente (`operational_enabled = false`, mantendo `contracted_enabled = true`) o pacote anterior em `tenant_entitlements` **apenas se nenhuma outra unidade ativa do tenant continuar resolvendo para aquele país** (preservando metadados e evitando derrubar outras filiais multi-país) e o `Registry.Resolve` degrada automaticamente para `GENERIC` (`is_generic_fallback = true`).
- **Mudança prospectiva com preservação histórica e `data_region` imutável (`RN-LOC-004`, `RN-LOC-005`, `RN-CLI-001`, `RF-MOD-005`, `ADR-0008`):** alternar país, idioma, moeda ou fuso **nunca** apaga nem sobrescreve registros históricos (`clinic_profiles.tax_id`, `country_metadata_json`, `users.national_id`, documentos emitidos), **nunca** migra `tenants.data_region` nem reduz retenção legal, e preserva a moeda original de contas e lançamentos anteriores.
- **Edição não-bloqueante de cadastros antigos (`RN-LOC-004`, `RN-LOC-005`):** após trocar o país da clínica, edições posteriores de campos não-documentais em registros antigos **não** devem ser bloqueadas pela regra do novo `CountryPack`; o documento só é revalidado quando `(doc_type, doc_value)` for alterado (`localization.ValidateDocumentOnChange`).
- **Desacoplamento de idioma pessoal (`RN-LOC-004`, `RF-USR-001`):** alterar `users.preferred_locale` via `PATCH /api/v1/auth/me` afeta exclusivamente a interface e o `ClientLocalizationMetadata` daquele usuário (com degradação determinística para `DefaultLocale` do pack caso o locale não seja traduzido pelo pack), sem alterar `country_code`, `currency_code`, `timezone`, `MOD-LOC-<ISO>` nem outros usuários do tenant.
- **Concorrência otimista, confirmação explícita e auditoria imutável (`contratos-api-mvp.md` §2.2, `RN-MOD-003`, `RF-AUD-004`, `RN-AUD-001`):** `PUT /api/v1/clinic/localization` exige header `If-Match: "v<n>"` (`412 CONCURRENT_MODIFICATION` se divergente ou ausente), exige `confirm_impact: true` (`422 VALIDATION_ERROR` caso contrário) e grava registro *append-only* em `audit_logs` com snapshot completo `before_state_json` e `after_state_json` dentro da mesma transação `WithTenantTx`.
- **Zero Trust, isolamento multi-tenant e ciclo de assinatura (`ADR-0002`, `ADR-0003`, `RN-MOD-004`, `RN-MOD-006`, `RN-PER-003`, `RNF-SEG-001`):** `tenant_id` e `user_id` vêm exclusivamente do token validado; `X-Unit-Id` é obrigatoriamente validado contra `user_units` sob RLS; em `READ_ONLY`, `GET /api/v1/clinic/localization` permanece liberado enquanto mutações (`PUT`/`PATCH`) retornam `403 TENANT_READ_ONLY`; em `SUSPENDED`/`PENDING_PAYMENT`, todas as rotas retornam `403 TENANT_SUSPENDED`.
- **Zero hardcode de país na UI e i18n estrutural (`RF-LOC-001`, `RNF-USA-003`, `ADR-0006`, `ADR-0008`):** a tela *Configurações → Localização e Idioma* consome exclusivamente DTOs tipados de `lib/generated/`, externaliza 100% dos textos em `.arb` (`pt_BR`) e resolve rótulos dinâmicos do pacote via `label_key` com fallback para `fallback_label`.

---

## 3. Casos de Borda Obrigatórios

1. **Override por unidade (`X-Unit-Id`) sobre o padrão do tenant (`coalesce(unit, tenant)`):** unidade em `BO` sob tenant em `BR` resolve `BO`/`BOB`/`GENERIC` sem afetar a unidade padrão → `CA-01`, `CA-02`.
2. **Alternância `BR` (`MOD-LOC-BR`) → `BO` (`GENERIC`) preservando histórico e `data_region`:** `clinic_profiles.tax_id`, `country_metadata_json`, `users.national_id` e `tenants.data_region` permanecem intactos e o diff completo entra em `audit_logs` → `CA-03`.
3. **Alternância `BO` (`GENERIC`) → `BR` em plano básico sem upgrade:** `MOD-LOC-BR` é ativado automaticamente em `tenant_entitlements` (incluso em todos os planos) e auditado → `CA-04`.
4. **Edição de cadastro antigo após troca de país:** alterar campos não-documentais mantendo documento legado é permitido sem revalidação; alterar o documento dispara validação sob o novo `CountryPack` → `CA-05`.
5. **Códigos regionais inválidos e falta de confirmação explícita:** `country_code` fora da `ISO 3166-1`, `locale` fora da `BCP 47`, `currency_code` inexistente na `ISO 4217` (`ZZZ`), `timezone` fora da `IANA` (`Mars/Phobos`) ou `confirm_impact = false` retornam `422 VALIDATION_ERROR` → `CA-06`.
6. **Idioma pessoal (`users.preferred_locale`) isolado do `CountryPack` da clínica e reset para herança:** usuário sem permissão administrativa altera `preferred_locale` sem alterar o país da clínica nem outros usuários (`CA-07`); enviar `null` restaura a herança da clínica (`CA-08`); tag `BCP 47` inválida retorna `422` (`CA-09`).
7. **Sem token ou sessão revogada (`ADR-0007` item 1):** `401 AUTH_TOKEN_INVALID` / `SESSION_REVOKED` em `GET`/`PUT /api/v1/clinic/localization` e `PATCH /api/v1/auth/me` → `CA-10`.
8. **Módulo `MOD-CORE` desabilitado no guard (`ADR-0007` item 2):** `403 MODULE_DISABLED` com `module = MOD-CORE` → `CA-11`.
9. **RBAC, senha expirada e Termos/DPA pendentes (`ADR-0007` item 3):** `403 PERMISSION_DENIED` (Recepcionista tentando `PUT` ou Auxiliar sem `core:clinic:view` tentando `GET`), `403 PASSWORD_EXPIRED` e `403 LEGAL_ACCEPTANCE_REQUIRED` → `CA-12`.
10. **Ciclo de assinatura `READ_ONLY` vs. `SUSPENDED`/`PENDING_PAYMENT` (`ADR-0007` item 4):** `READ_ONLY` libera `GET /api/v1/clinic/localization` (`200`) e bloqueia `PUT`/`PATCH` (`403 TENANT_READ_ONLY`); `SUSPENDED` e `PENDING_PAYMENT` bloqueiam tudo (`403 TENANT_SUSPENDED`) → `CA-13`.
11. **Isolamento multi-tenant via `X-Unit-Id` (`ADR-0007` item 5):** Tenant A informando `X-Unit-Id` do Tenant B recebe `403`/`404` sem vazamento nem mutação → `CA-14`.
12. **Concorrência otimista (`If-Match` divergente ou ausente — `ADR-0007` item 6):** retorna `412 CONCURRENT_MODIFICATION` preservando a versão vigente → `CA-15`.
13. **Reatividade da UI Flutter (`BR` ↔ `BO`/`GENERIC`), cancelamento do modal, seletor pessoal (inclusive para perfis sem `core:clinic:view`), RBAC/`READ_ONLY`, conflito `412` e indicadores regionais em "Informações do Sistema" no menu do avatar:** cobertos por `CA-16` a `CA-22`.
14. **Isolamento estático (`depguard`), OpenAPI 3.1 sem *drift*, cliente Dart gerado e zero hardcode de país na UI (checks estáticos no DoD):** `golangci-lint run`, `cmd/openapi-gen --check`, `flutter analyze --fatal-infos` e auditoria de strings em `.arb` → verificados no DoD (Seção 5).

---

## 4. Critérios de Aceite (Gherkin)

```gherkin
# language: pt
Funcionalidade: Alternância regional autenticada da clínica, preferência pessoal de idioma e UI no Manager
  Como Administrador da Clínica ou usuário autenticado do OdontoBit
  Quero alternar a configuração regional da clínica com confirmação explícita e personalizar meu idioma de interface de forma independente
  Para operar globalmente com MOD-LOC-BR ou GENERIC preservando o histórico, a auditoria e a reatividade da interface

  Regra: Consulta de localização efetiva (coalesce(unit, tenant)) e pacotes disponíveis

    @http-contract @integration-db
    Cenário: CA-01 — GET /api/v1/clinic/localization retorna parâmetros efetivos, pacote ativo, pacotes inclusos e ETag
      Dado um tenant ativo com country_code "BR", default_locale "pt-BR", currency_code "BRL", data_region "southamerica-east1", MOD-LOC-BR habilitado e unidade padrão herdando o tenant com timezone "America/Sao_Paulo" e version 1
      E um Administrador autenticado sem preferred_locale definido
      Quando o Administrador envia GET para "/api/v1/clinic/localization"
      Então o status HTTP deve ser 200 com cabeçalho ETag "\"v1\""
      E o corpo deve conter version 1, country_code "BR", locale "pt-BR", currency_code "BRL", timezone "America/Sao_Paulo" e data_region "southamerica-east1"
      E o bloco active_pack deve indicar country_code "BR", module_code "MOD-LOC-BR" e is_generic_fallback false
      E available_packages deve listar "BR" ("MOD-LOC-BR", incluso no plano) e "GENERIC"
      E o bloco localization deve conter ClientLocalizationMetadata tipado no idioma "pt-BR"

    @http-contract @integration-db @modular
    Cenário: CA-02 — Resolução coalesce(unit, tenant) prioriza override da unidade via X-Unit-Id e preserva MOD-LOC-BR quando outra unidade permanece BR
      Dado um tenant ativo em "BR" ("BRL", "pt-BR") com unidade padrão BR e uma segunda unidade autorizada em user_units com country_code "BR"
      Quando o Administrador altera a segunda unidade via PUT "/api/v1/clinic/localization" com X-Unit-Id para "BO" ("es-BO", "BOB", "America/La_Paz", confirm_impact true) e em seguida consulta GET "/api/v1/clinic/localization" para ambas as unidades
      Então a segunda unidade deve resolver para country_code "BO", locale "es-BO", currency_code "BOB", timezone "America/La_Paz" e active_pack "GENERIC" (is_generic_fallback true)
      E "MOD-LOC-BR" deve permanecer ativo em "tenant_entitlements" enquanto a unidade padrão continuar resolvendo para "BR"

  Regra: Alternância regional da clínica, sincronização de MOD-LOC-<ISO>, preservação histórica e auditoria

    @http-contract @integration-db @modular
    Cenário: CA-03 — PUT /api/v1/clinic/localization alterna BR para BO (GENERIC) preservando histórico, data_region e auditando diff
      Dado um tenant ativo em "BR" ("BRL", "pt-BR", "America/Sao_Paulo", data_region "southamerica-east1", version 1) com MOD-LOC-BR ativo
      E um clinic_profiles existente com tax_id "11222333000181" (CNPJ) e country_metadata_json {"cnes": "1234567", "cro_cl": "SP-999"} e um usuário com national_id "52998224725" (CPF)
      Quando o Administrador envia PUT para "/api/v1/clinic/localization" com If-Match "\"v1\"" e payload {"country_code": "BO", "locale": "es-BO", "currency_code": "BOB", "timezone": "America/La_Paz", "confirm_impact": true}
      Então o status HTTP deve ser 200 com cabeçalho ETag "\"v2\"" e version 2
      E a resposta deve retornar country_code "BO", currency_code "BOB" e active_pack.is_generic_fallback true
      E no PostgreSQL os campos clinic_profiles.tax_id, clinic_profiles.country_metadata_json, users.national_id e tenants.data_region ("southamerica-east1") devem permanecer integralmente preservados
      E a tabela audit_logs deve registrar um evento append-only contendo before_state_json com "BR"/"BRL"/"MOD-LOC-BR" e after_state_json com "BO"/"BOB"/"GENERIC"

    @http-contract @integration-db @modular
    Cenário: CA-04 — PUT /api/v1/clinic/localization alterna BO (GENERIC) para BR inserindo/ativando MOD-LOC-BR via UPSERT em qualquer plano
      Dado um tenant ativo no plano "INDIVIDUAL" provisionado originalmente em "BO" ("BOB", "es-BO", "America/La_Paz", GENERIC, version 2) sem linha prévia de "MOD-LOC-BR" em "tenant_entitlements"
      Quando o Administrador envia PUT para "/api/v1/clinic/localization" com If-Match "\"v2\"" e payload {"country_code": "BR", "locale": "pt-BR", "currency_code": "BRL", "timezone": "America/Sao_Paulo", "confirm_impact": true}
      Então o status HTTP deve ser 200 com cabeçalho ETag "\"v3\"" e version 3
      E MOD-LOC-BR deve ser criado/habilitado via UPSERT em tenant_entitlements sem exigir upgrade de plano
      E o bloco active_pack deve indicar module_code "MOD-LOC-BR" e is_generic_fallback false
      E o bloco localization deve expor tipos de documento "CPF" e "CNPJ", licença "CRO" e pagamento "PIX"
      E a tabela audit_logs deve registrar o diff completo da transição de "BO" para "BR"

    @unit
    Esquema do Cenário: CA-05 — Regra de preservação permite editar campos não-documentais em cadastro antigo e revalida apenas se o documento mudar
      Dado um registro cadastrado anteriormente sob "GENERIC" com documento tipo "NATIONAL_ID" e valor "CI-884422" em uma clínica migrada para "BR" ("MOD-LOC-BR")
      Quando executo "localization.ValidateDocumentOnChange" para "<acao_edicao>" com novo tipo "<novo_tipo>" e novo valor "<novo_valor>"
      Então o resultado da validação deve ser "<resultado>"
      E quando rejeitado deve retornar ValidationError com ReasonCode "<reason_code>"

      Exemplos:
        | acao_edicao                   | novo_tipo   | novo_valor     | resultado               | reason_code          |
        | edicao_apenas_nome_e_telefone | NATIONAL_ID | CI-884422      | permitido_sem_revalidar |                      |
        | alteracao_para_cpf_valido     | CPF         | 529.982.247-25 | valido_revalidado       |                      |
        | alteracao_para_cpf_invalido   | CPF         | 111.111.111-11 | rejeitado               | INVALID_CHECK_DIGIT  |
        | alteracao_para_tipo_invalido  | SSN         | 123-45-6789    | rejeitado               | UNSUPPORTED_DOC_TYPE |

    @http-contract
    Esquema do Cenário: CA-06 — PUT /api/v1/clinic/localization rejeita códigos regionais inválidos ou ausência de confirmação explícita
      Dado um Administrador autenticado com cabeçalho If-Match "\"v1\"" correspondente à versão atual da clínica
      Quando envia PUT para "/api/v1/clinic/localization" com country_code "<pais>", locale "<locale>", currency_code "<moeda>", timezone "<fuso>" e confirm_impact <confirmado>
      Então o status HTTP deve ser 422 com Content-Type "application/problem+json"
      E o corpo deve conter code "VALIDATION_ERROR" referenciando o campo "<campo>"

      Exemplos:
        | pais | locale          | moeda | fuso              | confirmado | campo          |
        | 99   | pt-BR           | BRL   | America/Sao_Paulo | true       | country_code   |
        | BR   | pt_INVALIDO_999 | BRL   | America/Sao_Paulo | true       | locale         |
        | BR   | pt-BR           | ZZZ   | America/Sao_Paulo | true       | currency_code  |
        | BR   | pt-BR           | BRL   | Mars/Phobos       | true       | timezone       |
        | BO   | es-BO           | BOB   | America/La_Paz    | false      | confirm_impact |

  Regra: Preferência pessoal de idioma (users.preferred_locale) desacoplada da clínica

    @http-contract @integration-db
    Cenário: CA-07 — Usuário não-administrador altera seu preferred_locale sem modificar o CountryPack nem outros usuários
      Dado uma clínica ativa em "BR" ("pt-BR", "BRL", MOD-LOC-BR) com um Cirurgião-Dentista sem permissão "core:clinic:configure" e um Administrador
      Quando o Cirurgião-Dentista envia PATCH para "/api/v1/auth/me" com payload {"preferred_locale": "en-US"}
      Então o status HTTP deve ser 200
      E a resposta e o banco devem refletir user_preferred_locale "en-US" para o Cirurgião-Dentista
      E os parâmetros da clínica devem permanecer em country_code "BR", currency_code "BRL" e module_code "MOD-LOC-BR"
      E o contexto do Administrador deve continuar com effective_ui_locale "pt-BR"

    @http-contract @integration-db
    Cenário: CA-08 — Definir preferred_locale como null restaura a herança do locale da unidade/clínica
      Dado um usuário autenticado com preferred_locale "en-US" em uma clínica configurada com default_locale "pt-BR"
      Quando o usuário envia PATCH para "/api/v1/auth/me" com payload {"preferred_locale": null}
      Então o status HTTP deve ser 200
      E o campo user_preferred_locale deve ser nulo e effective_ui_locale deve voltar a ser "pt-BR"

    @http-contract
    Esquema do Cenário: CA-09 — PATCH /api/v1/auth/me rejeita tag BCP 47 inválida
      Dado um usuário autenticado com sessão ativa
      Quando o usuário envia PATCH para "/api/v1/auth/me" com preferred_locale "<locale_invalido>"
      Então o status HTTP deve ser 422 com Content-Type "application/problem+json"
      E o corpo deve conter code "VALIDATION_ERROR" referenciando o campo "preferred_locale"

      Exemplos:
        | locale_invalido |
        | 123-456         |
        | pt_BR_INVALID   |
        |                 |

  Regra: Matriz mínima de segurança HTTP (ADR-0007)

    @http-contract @security
    Esquema do Cenário: CA-10 — Requisições sem token ou com sessão revogada retornam 401
      Dado o servidor API em execução com rotas protegidas de localização e perfil
      Quando envio "<metodo>" para "<rota>" no estado de autenticação "<estado_auth>"
      Então o status HTTP deve ser 401 com Content-Type "application/problem+json"
      E o corpo deve conter code "<codigo_erro>"

      Exemplos:
        | metodo | rota                       | estado_auth     | codigo_erro        |
        | GET    | /api/v1/clinic/localization | sem_token       | AUTH_TOKEN_INVALID |
        | PUT    | /api/v1/clinic/localization | sem_token       | AUTH_TOKEN_INVALID |
        | PATCH  | /api/v1/auth/me             | sem_token       | AUTH_TOKEN_INVALID |
        | GET    | /api/v1/clinic/localization | sessao_revogada | SESSION_REVOKED    |
        | PUT    | /api/v1/clinic/localization | sessao_revogada | SESSION_REVOKED    |
        | PATCH  | /api/v1/auth/me             | sessao_revogada | SESSION_REVOKED    |

    @http-contract @modular
    Esquema do Cenário: CA-11 — ModuleGuard bloqueia rotas de localização e preferência de idioma com 403 MODULE_DISABLED quando MOD-CORE está inativo
      Dado um tenant de teste cujo entitlement do módulo dono "MOD-CORE" foi desativado para validação do ModuleGuard
      Quando um Administrador autenticado envia "<metodo>" para "<rota>"
      Então o status HTTP deve ser 403 com Content-Type "application/problem+json"
      E o corpo deve conter code "MODULE_DISABLED" e module "MOD-CORE"

      Exemplos:
        | metodo | rota                        |
        | GET    | /api/v1/clinic/localization |
        | PUT    | /api/v1/clinic/localization |
        | PATCH  | /api/v1/auth/me             |

    @http-contract @security
    Esquema do Cenário: CA-12 — Autorização RBAC, senha expirada e Termos/DPA pendentes retornam 403
      Dado um usuário autenticado no cenário de bloqueio "<cenario_acesso>"
      Quando o usuário envia "<metodo>" para "<rota>"
      Então o status HTTP deve ser 403 com Content-Type "application/problem+json"
      E o corpo deve conter code "<codigo_erro>"

      Exemplos:
        | cenario_acesso                             | metodo | rota                        | codigo_erro               |
        | recepcionista_sem_core_clinic_configure    | PUT    | /api/v1/clinic/localization | PERMISSION_DENIED         |
        | auxiliar_sem_core_clinic_view              | GET    | /api/v1/clinic/localization | PERMISSION_DENIED         |
        | admin_com_senha_expirada                   | PUT    | /api/v1/clinic/localization | PASSWORD_EXPIRED          |
        | admin_com_termos_dpa_pendentes             | PUT    | /api/v1/clinic/localization | LEGAL_ACCEPTANCE_REQUIRED |
        | usuario_com_senha_expirada                 | PATCH  | /api/v1/auth/me             | PASSWORD_EXPIRED          |
        | usuario_com_termos_dpa_pendentes           | PATCH  | /api/v1/auth/me             | LEGAL_ACCEPTANCE_REQUIRED |

    @http-contract @security
    Esquema do Cenário: CA-13 — Ciclo de assinatura aplica TENANT_READ_ONLY (liberando GET) e TENANT_SUSPENDED
      Dado um tenant cujo status de assinatura é "<status_tenant>"
      Quando um Administrador autenticado envia "<metodo>" para "<rota>"
      Então o status HTTP deve ser <status_http>
      E quando o status HTTP for 403 o corpo deve conter code "<codigo_erro>" em "application/problem+json"

      Exemplos:
        | status_tenant   | metodo | rota                        | status_http | codigo_erro      |
        | READ_ONLY       | GET    | /api/v1/clinic/localization | 200         |                  |
        | READ_ONLY       | PUT    | /api/v1/clinic/localization | 403         | TENANT_READ_ONLY |
        | READ_ONLY       | PATCH  | /api/v1/auth/me             | 403         | TENANT_READ_ONLY |
        | SUSPENDED       | GET    | /api/v1/clinic/localization | 403         | TENANT_SUSPENDED |
        | SUSPENDED       | PATCH  | /api/v1/auth/me             | 403         | TENANT_SUSPENDED |
        | PENDING_PAYMENT | PUT    | /api/v1/clinic/localization | 403         | TENANT_SUSPENDED |
        | PENDING_PAYMENT | PATCH  | /api/v1/auth/me             | 403         | TENANT_SUSPENDED |

    @http-contract @integration-db @security
    Cenário: CA-14 — Isolamento multi-tenant impede Tenant A de acessar ou alterar localização de unidade do Tenant B
      Dado um Tenant A em "BR" e um Tenant B independente com unidade "unit_b" configurada em "BO" ("BOB")
      Quando um Administrador autenticado do Tenant A envia GET e PUT para "/api/v1/clinic/localization" com cabeçalho X-Unit-Id igual a "unit_b" tentando ler ou alterar para "BR"
      Então ambas as requisições devem retornar status HTTP 403 ou 404 em "application/problem+json" sem vazar metadados do Tenant B
      E a unidade "unit_b" do Tenant B deve permanecer inalterada em "BO" ("BOB") no PostgreSQL

    @http-contract @integration-db
    Esquema do Cenário: CA-15 — Concorrência otimista rejeita If-Match divergente ou ausente com 412 CONCURRENT_MODIFICATION
      Dado uma clínica cuja configuração regional está na version 2 no PostgreSQL
      Quando o Administrador envia PUT para "/api/v1/clinic/localization" com cabeçalho If-Match "<if_match>" e payload regional válido com confirm_impact true
      Então o status HTTP deve ser 412 com Content-Type "application/problem+json"
      E o corpo deve conter code "CONCURRENT_MODIFICATION"
      E a versão persistida no PostgreSQL deve permanecer igual a 2

      Exemplos:
        | if_match |
        | "v1"     |
        |          |

  Regra: UI Flutter — Configurações → Localização e Idioma, confirmação explícita e reatividade (apps/manager)

    @widget @modular
    Cenário: CA-16 — Alternância BR para BO (GENERIC) na UI exibe modal de impacto e atualiza localizationProvider sem novo login
      Dado a tela "Configurações → Localização e Idioma" renderizada para um Administrador em "BR" ("MOD-LOC-BR", "BRL", version 1) com cliente OpenAPI mockado
      Quando o Administrador seleciona país "BO", idioma "es-BO", moeda "BOB", fuso "America/La_Paz", aciona salvar e confirma no modal de impacto
      Então o modal de confirmação deve ter exibido os avisos de regras de validação, moeda apenas para novos lançamentos, preservação do histórico e manutenção da região de dados
      E o cliente OpenAPI deve receber PUT "/api/v1/clinic/localization" com If-Match "\"v1\"" e confirm_impact true
      E o localizationProvider deve atualizar reativamente a interface para "GENERIC" e moeda "BOB" sem redirecionar para login

    @widget @modular
    Cenário: CA-17 — Cancelar o modal de confirmação preserva o estado atual sem enviar requisição PUT
      Dado a tela "Configurações → Localização e Idioma" renderizada para um Administrador em "BR" ("MOD-LOC-BR", "BRL", version 1)
      Quando o Administrador altera a seleção para "BO", abre o modal de confirmação de impacto e clica em cancelar
      Então nenhuma chamada PUT "/api/v1/clinic/localization" deve ser disparada no cliente OpenAPI
      E o localizationProvider e a tela devem permanecer com país "BR" e pacote "MOD-LOC-BR"

    @widget @modular
    Cenário: CA-18 — Reversão BO (GENERIC) para BR na UI reativa imediatamente metadados tipados de MOD-LOC-BR
      Dado a tela "Configurações → Localização e Idioma" renderizada para um Administrador em "BO" ("GENERIC", "BOB", version 2)
      Quando o Administrador seleciona país "BR", confirma no modal de impacto e a API responde 200 com ClientLocalizationMetadata de "MOD-LOC-BR"
      Então o localizationProvider deve atualizar imediatamente exibindo pacote ativo "MOD-LOC-BR", moeda "BRL" e rótulos derivados de label_key/fallback_label sem reiniciar o app

    @widget
    Cenário: CA-19 — Seletor pessoal de idioma altera users.preferred_locale sem abrir modal de impacto regional e preserva degradação de localeResolutionCallback
      Dado a tela "Configurações → Localização e Idioma" renderizada sob "MaterialApp" com "localeResolutionCallback" para um usuário autenticado em clínica "BR" ("MOD-LOC-BR")
      Quando o usuário altera o seletor "Meu Idioma da Interface" para "en-US"
      Então a UI deve disparar PATCH "/api/v1/auth/me" com preferred_locale "en-US" sem exibir modal de impacto regional e sem chamar PUT "/api/v1/clinic/localization"
      E o pacote ativo da clínica no localizationProvider deve permanecer "MOD-LOC-BR" e o "MaterialApp" deve degradar a renderização de "en-US" para "pt_BR" sem erro

    @widget @security
    Esquema do Cenário: CA-20 — Controles de edição regional (e seletor pessoal em READ_ONLY) adaptam-se a RBAC e READ_ONLY sem quebrar perfis sem core:clinic:view
      Dado a tela "Configurações → Localização e Idioma" renderizada no contexto "<contexto_ui>"
      Quando a árvore de widgets finaliza o carregamento inicial
      Então o bloco de localização regional da clínica deve estar em estado "<estado_regional>"
      E o seletor pessoal "Meu Idioma da Interface" deve estar no estado "<estado_seletor_pessoal>"

      Exemplos:
        | contexto_ui                                        | estado_regional                        | estado_seletor_pessoal |
        | recepcionista_com_view_sem_core_clinic_configure   | visivel_somente_leitura                | habilitado             |
        | auxiliar_sem_core_clinic_view                      | oculto_sem_chamar_get_localization     | habilitado             |
        | admin_com_tenant_em_status_READ_ONLY               | visivel_somente_leitura                | desabilitado           |

    @widget
    Cenário: CA-21 — Conflito 412 CONCURRENT_MODIFICATION na UI exibe alerta de edição concorrente com ação de recarga
      Dado a tela "Configurações → Localização e Idioma" carregada na version 1 com o cliente OpenAPI configurado para responder 412 "CONCURRENT_MODIFICATION" no PUT
      Quando o Administrador confirma a alteração regional no modal de impacto
      Então a tela deve exibir uma mensagem de conflito de edição concorrente externalizada via .arb e oferecer ação explícita para recarregar os dados atualizados

    @widget @modular
    Cenário: CA-22 — Menu do avatar do usuário na AppBar concentra "Informações do Sistema" com região, moeda e pacote ativo sem faixa fixa abaixo da AppBar
      Dado o shell autenticado no Manager para uma clínica em "BO" ("BOB", "America/La_Paz", "GENERIC")
      Quando o shell é renderizado e o usuário clica no avatar de usuário na AppBar selecionando "Informações do Sistema"
      Então nenhuma faixa fixa de contexto regional deve ocupar altura permanente abaixo da AppBar
      E o painel "Informações do Sistema" deve exibir dinamicamente país/região "BO", moeda "BOB", fuso "America/La_Paz" e pacote "GENERIC" (atualizando reativamente após alternância regional e sem literais fixos de país)
```

---

## 5. Definition of Done (DoD) e Evidência do Agente

### Verificação Automatizada
- [ ] Todos os cenários `CA-01..CA-22` implementados 1-para-1 como testes automatizados (ciclo *Contract → Red → Green* sem `t.Skip`, `skip: true` nem enfraquecimento de asserções).
- [ ] Backend Go (`services/api/`):
  - `GET /api/v1/clinic/localization`, `PUT /api/v1/clinic/localization`, `PATCH /api/v1/auth/me` e `localization.ValidateDocumentOnChange` implementados (reutilizando `units.version` e `tenants.version` da `00002_core_multi_tenant_foundation.sql`, zero novas migrations) com `WithTenantTx`, RLS, concorrência otimista (`If-Match`/`ETag` via `units.version`), `UPSERT` seguro de `MOD-LOC-<ISO>`, auditoria *append-only* e matriz de segurança HTTP (`ADR-0007`).
  - `sqlc generate && sqlc vet`, `golangci-lint run` (incluindo `depguard` bloqueando imports de `internal/modules/loc/...` fora de `cmd/api`), `go test -race ./...` (com `testcontainers-go` real) e `go run ./cmd/openapi-gen --check` passam com saída `0`.
- [ ] Frontend Flutter (`apps/manager/`):
  - Cliente Dart regenerado em `lib/generated/` via `dart run swagger_parser && dart run build_runner build --delete-conflicting-outputs` a partir de `docs/api/openapi.yaml` (sem edição manual em `lib/generated/`).
  - Tela *Configurações → Localização e Idioma*, menu do avatar do usuário na `AppBar` com item **"Informações do Sistema"** (substituindo a faixa fixa de contexto regional abaixo da `AppBar`) e atualização reativa de `localizationProvider` implementadas com 100% das strings em `.arb` (`pt_BR`) e zero literais hardcoded de país/moeda/documento (`BR`, `BRL`, `R$`, `CPF`, `CNPJ`, `CRO`, `CEP`).
  - `flutter gen-l10n`, `dart format --output=none --set-exit-if-changed .`, `flutter analyze --fatal-infos` e `flutter test` passam com saída `0`.
- [ ] `python3 .agents/skills/especificacao-odontobit/scripts/validar_especificacao.py --strict` passa com saída `0`.

### Evidência Obrigatória no Resumo do PR
- [ ] Resumo do diff de contrato (`docs/api/openapi.yaml` com `GET/PUT /api/v1/clinic/localization` e `PATCH /api/v1/auth/me`, e arquivos regenerados em `apps/manager/lib/generated/`).
- [ ] Tabela `CA-01..CA-22` → arquivo e nome exato do teste automatizado (confirmando *Red* antes da lógica e *Green* ao final).
- [ ] Log resumido dos comandos do DoD (`services/api/`, `apps/manager/` e `docs/`) com saída `0`.
- [ ] **Guia de Revisão Go (HITL)** conforme Seção 6 de [services/api/AGENTS.md](../../../services/api/AGENTS.md) (ordem sugerida de leitura, mapa de fluxo/pontos críticos de RLS/RBAC/`If-Match`/auditoria, explicação de idiomas Go com paralelos em Java/C# e separação entre código gerado e escrito à mão).

---

## 6. Checklist de Validação Humana (HITL — 3 a 5 min)

- [ ] Conferir no diff do PR que **nenhum** arquivo fora do recorte **Entra nesta fatia** foi criado ou alterado (ex.: sem telas de `landing-page`, sem formulário institucional completo da `08-US-02-01a`, sem capacidades ISP de Sprints futuras).
- [ ] Revisar o diff de `docs/api/openapi.yaml` confirmando tipagem forte de `GET/PUT /api/v1/clinic/localization` (`ETag`/`If-Match`, `confirm_impact`, `available_packages`, `ClientLocalizationMetadata`) e `PATCH /api/v1/auth/me` (`preferred_locale`).
- [ ] Com o ambiente local rodando, abrir `apps/manager/` em *Configurações → Localização e Idioma*, alternar `BR` (`MOD-LOC-BR`) → `BO` (`GENERIC`), verificar o modal de impacto e a atualização imediata sem refazer login, e reverter para `BR`; confirmar também que a faixa fixa regional abaixo da `AppBar` foi removida e que clicar no avatar do usuário na `AppBar` → **"Informações do Sistema"** exibe país/região, moeda e pacote ativo atualizados; em seguida alterar o seletor pessoal *Meu Idioma da Interface* confirmando que o `CountryPack` da clínica não muda.
- [ ] Consultar `audit_logs` no PostgreSQL local e confirmar que as duas trocas regionais registraram `before_state_json` e `after_state_json` completos sem alterar `tenants.data_region` nem `clinic_profiles.country_metadata_json`.
- [ ] Conferir na tabela do PR que todos os cenários `CA-01..CA-22` possuem teste correspondente sem `t.Skip`, `skip: true` ou asserções frouxas.
