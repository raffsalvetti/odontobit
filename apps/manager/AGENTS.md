# AGENTS.md — Frontend Flutter (`apps/manager`)

Regras específicas da aplicação principal do **OdontoBit**. Complementa o [AGENTS.md raiz](../../AGENTS.md).

## 1. Documentos Obrigatórios de Referência

Antes de criar telas, providers ou integrações com a API, consulte:
- [ADR-0006 — Frontend Flutter Web Modular](../../docs/adr/0006-frontend-flutter-web-modular-riverpod-gorouter.md)
- [ADR-0003 — Identity Platform, RBAC e Sessões](../../docs/adr/0003-autenticacao-identity-platform-rbac-e-sessoes.md)
- [ADR-0005 — Cloud Storage (Signed URLs) e PDFs Server-Side](../../docs/adr/0005-storage-gcs-signed-urls-e-pdfs-server-side.md)
- [ADR-0007 — Estratégia de Testes Automatizados e ATDD](../../docs/adr/0007-estrategia-testes-tdd-e-isolamento.md)
- [ADR-0008 — Arquitetura Global-Ready e Módulos de Localização (`MOD-LOC-<ISO>`)](../../docs/adr/0008-arquitetura-global-ready-e-modulos-de-localizacao.md)
- [Guia e Template de Módulos de Localização (`MOD-LOC-<ISO>`)](../../docs/arquitetura/guia-modulos-localizacao.md)
- [Contratos de API REST (MVP)](../../docs/arquitetura/contratos-api-mvp.md)
- [Backlog MVP](../../docs/mvp/01-escopo-e-roadmap-mvp.md)
- [Skill de Engenharia Flutter (`apps/*`)](../../.agents/skills/engenharia-flutter-odontobit/SKILL.md) — arquitetura Dart 3, Riverpod/GoRouter, testes, portabilidade Web → Desktop → Mobile e `auditar_flutter.py`.
- [Skill de Design Frontend (`apps/*`)](../../.agents/skills/design-frontend-odontobit/SKILL.md) — identidade visual, tokens Material 3, catálogo de componentes, responsividade, acessibilidade e padrões visuais clínicos (odontograma, agenda, prontuário).

## 2. Alvo do MVP e Remodelagem do Protótipo Legado

- **Plataforma oficial no MVP:** **Flutter Web** publicado no Firebase Hosting (`ADR-0006`), com layout responsivo de `360px` até monitores widescreen (`RNF-USA-001`).
- **Portabilidade futura (Desktop/Mobile):** mantenha `core/` e `features/` livres de acoplamento direto a `dart:html` (use abstrações em `core/` para storage/download) para habilitar Flutter Desktop na Release 4 (`MOD-PER`) e Mobile sem reescrita.
- **Código legado removido (Onda 0):** o protótipo flat anterior (`lib/models`, `lib/pages`, `lib/screens`, `lib/services`, `lib/widgets`) foi removido; construa 100% do MVP na estrutura *feature-first* abaixo com `flutter analyze --fatal-infos` obrigatório em todo o pacote.

## 3. Estrutura *Feature-First* Espelhando `MOD-*`

```text
apps/manager/lib/
├── app/            # Bootstrap, Theme, l10n (pt_BR .arb), GoRouter e Shell adaptativo
├── core/           # Firebase Auth, Entitlements, RBAC, Dio + interceptors, rascunhos locais, widgets base
├── generated/      # Cliente REST e DTOs gerados a partir de docs/api/openapi.yaml (NÃO editar à mão)
└── features/
    ├── clinic/     # MOD-CORE (clínica, usuários, perfis, sessões, módulos)
    ├── patients/   # MOD-PAC
    ├── agenda/     # MOD-AGE
    ├── services/   # MOD-SERV
    ├── clinical/   # MOD-CLIN (anamnese, odontograma, evoluções, orçamentos, documentos)
    ├── financial/  # MOD-FIN (contas, transferências, livro caixa, recibos, Carnê-Leão)
    └── reports/    # MOD-REL
```

## 4. Regras Arquiteturais e de UI

1. **Estado Reativo, Navegação e Degradação Graciosa:**
   - Use **Riverpod** (preferencialmente `AsyncNotifier`) como gerenciamento de estado e injeção de dependências (`sessionBootstrapProvider` centraliza perfil, `tenant_status`, `country_code`, `locale`, `currency_code`, metadados `localization` do `CountryPack` ativo, `enabled_modules`, permissões RBAC e unidade ativa). **Nunca** misture chamadas HTTP ou regras de negócio dentro de `Widget.build()`.
   - Use **GoRouter** com *route guards* verificando sessão autenticada, `tenant_status`, módulo ativo no tenant e permissão RBAC (`RF-MOD-003`, `RN-MOD-004`, `RN-PER-003`). Quando `tenant_status == READ_ONLY`, exiba aviso persistente de modo somente leitura, desabilite ações de escrita na UI e mantenha consulta e exportação de prontuários/documentos acessíveis.
   - Uma feature em `lib/features/<mod>/` **não deve importar diretamente outra feature opcional**: pontos de extensão opcionais (ex.: botão *Registrar Recebimento* no checkout da agenda ou aprovação de orçamento) devem consultar `entitlements` + permissões via `core/` e desaparecer integralmente quando o módulo alvo estiver desativado (`RN-MOD-001`).

2. **Consumo de API e Cliente OpenAPI:**
   - Consuma exclusivamente o cliente tipado (`Retrofit` + `Dio` + `Freezed`) em `lib/generated/`, gerado diretamente de `docs/api/openapi.yaml` (OpenAPI 3.1) via `swagger_parser` + `build_runner` (`ADR-0006`).
   - **Nunca** edite arquivos dentro de `lib/generated/` manualmente; se o contrato mudou, atualize primeiro o Huma v2 no `services/api/`, regenere `docs/api/openapi.yaml` e só então regenere o client Dart.
   - O interceptor Dio deve anexar `Authorization: Bearer <idToken>`, `X-Session-Id`, `X-Unit-Id` (enquanto `If-Match` é passado como parâmetro explícito `@Header('If-Match')` formatado via `formatEtag(version)` nas mutações versionadas, sem duplicar no interceptor), gerar `Idempotency-Key` (UUID) em operações críticas (pagamentos e emissão de documentos) e tratar erros RFC 9457 (`401 AUTH_TOKEN_INVALID` → 1 retry automático com `getIdToken(true)` antes de redirecionar ao login; `401 SESSION_REVOKED` → login; `403 PASSWORD_EXPIRED` → tela de troca de senha; `403 LEGAL_ACCEPTANCE_REQUIRED` → modal bloqueante de aceite de Termos/DPA exibindo o conteúdo de `LegalDocumentSpec.content_url`; `403 PLAN_LIMIT_EXCEEDED` → aviso de cota/upgrade; `403 MODULE_DISABLED` → recarregar entitlements e redirecionar; `403 TENANT_READ_ONLY` → atualizar `sessionBootstrapProvider` para modo somente leitura; `403 TENANT_SUSPENDED` → tela de assinatura suspensa; `412 CONCURRENT_MODIFICATION` → avisar conflito e recarregar registro; `429 RATE_LIMIT_EXCEEDED` → respeitar `Retry-After`).
   - **Sessão em PC compartilhado e fuso IANA (`ADR-0006`):** configure `Persistence.SESSION` no Firebase Auth Web (fechar navegador encerra credenciais), armazene `X-Session-Id` em `sessionStorage`, monitore `visibilitychange` para expiração por inatividade e encapsule datas/horários da clínica via pacote `timezone` (`ClinicClock` alimentado por `SessionBootstrap.timezone`).
   - Nunca valide segurança/RBAC ou cálculos fiscais definitivos apenas no cliente; o backend é a autoridade.

3. **Storage, PDFs, LGPD, Formatação e Resiliência Local:**
   - Uploads/downloads de anexos e PDFs oficiais ocorrem via **Signed URLs** obtidas do backend (`ADR-0005`, com fluxo em 2 fases para uploads e envio de `required_headers`, incluindo `x-goog-content-length-range`). Não gere receitas, atestados ou recibos oficiais localmente no browser; exiba PDFs em visualizador/modal in-app via `Blob` (fetch autenticado) sem depender de `window.open` pós-`await`. Envolva o shell principal em `SelectionArea` para permitir cópia rápida na recepção (`RNF-USA-002`).
   - **Seleção de arquivos e pickers nativos (`ADR-0006`):** use exclusivamente o plugin oficial **`file_selector`** operando sobre **`XFile`** (`readAsBytes()` / `openRead()`) — **nunca** use `File(path)` de `dart:io` — enviando stream/bytes direto para a Signed URL com validação de tipo/tamanho no cliente (UX) e no servidor (segurança); logomarcas aceitam apenas `PNG` e `JPEG` até `2 MiB` (sem `SVG`). Para seleção de data, hora e calendário em formulários, use os **pickers nativos do Material** (`showDatePicker`, `showTimePicker`, `CalendarDatePicker`) parametrizados pelo `locale` ativo.
   - **Proibido** usar `print()` ou logar dados de pacientes/prontuários/tokens no console do navegador (`avoid_print: error` em `analysis_options.yaml`).
   - Rascunhos locais (`RNF-DIS-002` — evolução clínica/formulários longos) **não** devem ser salvos em texto claro no `IndexedDB`/`localStorage`: use `sessionStorage` (ou cifragem WebCrypto efêmera com TTL curto), segregados por `tenant_id + user_id` e apagados imediatamente no logout, fechamento da aba ou bloqueio por inatividade (`RF-CLI-007`).
   - **Internacionalização, alternância regional e zero hardcode de país (`ADR-0008`):** externalize 100% dos textos visíveis em arquivos `.arb` (iniciando com `pt_BR` no MVP e pronto para adicionar `es`, `en`, `fr`, etc. sem refatoração). **Nunca** fixe `R$`, `BRL`, `dd/MM/yyyy`, máscaras de CPF/CNPJ/CEP ou `CRO` nas telas — formate datas e moedas com `intl` usando o `locale` e `currency_code` efetivos (`coalesce(unit, tenant)`), renderize tipos/máscaras/rótulos (`label_key` com `fallback_label`) e exportações fiscais a partir do DTO tipado `localization` recebido no bootstrap, e invalide `sessionBootstrapProvider` imediatamente após o Administrador alternar a região em `PUT /api/v1/clinic/localization` (`RF-LOC-005`, `RN-LOC-004`; **nunca** use aritmética binária imprecisa de `double` para valores monetários finais).

## 5. Fluxo *Test-First* Comportamental e Regra Anti-Regressão (`ADR-0007`)

1. **Onde aplicar *Test-First* na UI:** escreva primeiro *unit tests* (`ProviderContainer` + `mocktail`) e *widget tests* comportamentais para: (a) degradação modular com `MOD-FIN`/`MOD-SERV` ativos vs. desativados e alternância regional via `PUT /api/v1/clinic/localization`, (b) ocultação por sigilo clínico/RBAC (`RF-PER-005`), (c) regras regulatórias (CID-10 desmarcado por padrão, alerta de alergia) e (d) interceptor Dio (`401`, `403 MODULE_DISABLED`, `403 PASSWORD_EXPIRED`, `403 TENANT_READ_ONLY`, `403 TENANT_SUSPENDED`) + limpeza de rascunhos no logout. Não engesse testes em detalhes cosméticos de layout.
2. **Regra Anti-Regressão:** nunca relaxe, pule (`skip: true`) ou remova asserções de testes aprovados para forçar o `flutter test` a passar.

## 6. Verificação Obrigatória Antes de Concluir Qualquer Tarefa

Execute a partir de `apps/manager/` sempre que alterar código Dart:

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test
```

E a partir da raiz do monorepo, valide os guardrails estáticos de portabilidade, isolamento modular e tema:

```bash
python3 .agents/skills/engenharia-flutter-odontobit/scripts/auditar_flutter.py --app apps/manager --strict
```
