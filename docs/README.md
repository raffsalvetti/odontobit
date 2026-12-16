# Documentação — OdontoBit

Este diretório centraliza a documentação oficial do **OdontoBit**, um sistema modular de gestão odontológica, marcação de consultas, CRM, prontuário eletrônico, estoque, periféricos clínicos e gestão financeira/fiscal para dentistas autônomos, consultórios e clínicas.

> **Nota de governança:** A especificação funcional (`docs/especificacao-funcional/`) constitui a **fonte de verdade** do produto, e o backlog em `docs/mvp/` define o fatiamento em releases, épicos (`EP-*`) e histórias de usuário (`US-*`) rastreáveis aos requisitos. As aplicações em `apps/` e os serviços em `services/` deverão ser arquitetados e remodelados em conformidade com estes documentos.

---

## Especificação Funcional

| # | Documento | Escopo Principal |
| :-: | :--- | :--- |
| 01 | [Visão Geral e Arquitetura Modular](especificacao-funcional/01-visao-geral-e-arquitetura-modular.md) | Objetivos do produto, personas, arquitetura em módulos independentes, matriz de dependências, feature flags, planos comerciais e degradação graciosa |
| 02 | [Núcleo: Clínica, Usuários, Perfis e Auditoria](especificacao-funcional/02-nucleo-clinica-usuarios-auditoria.md) | Cadastro da clínica/consultório (multi-unidade, branding, dados fiscais/CRO), cadastro de usuários, RBAC granular por funcionalidade e log de auditoria imutável |
| 03 | [Pacientes, Prontuário e Documentos Clínicos](especificacao-funcional/03-pacientes-prontuario-e-documentos.md) | Cadastro de pacientes, anamnese digital, odontograma interativo, prontuário eletrônico, planos de tratamento/orçamentos, receitas, atestados, solicitações de exames, declarações e TCLE |
| 04 | [Agenda, Gestão de Consultas e CRM](especificacao-funcional/04-agenda-consultas-e-crm.md) | Calendário por dentista e global da clínica, ciclo completo de consultas, sala de espera, lista de espera, CRM odontológico, recall preventivo e comunicação omnichannel |
| 05 | [Serviços, Convênios, Estoque e Prótese](especificacao-funcional/05-servicos-convenios-e-estoque.md) | Catálogo de procedimentos/exames/consultas (TUSS), tabelas de preços particulares e por plano odontológico (TISS/glosas), inventário, materiais de consumo e laboratório de prótese |
| 06 | [Gestão Financeira, Fiscal e Carnê-Leão](especificacao-funcional/06-financeiro-fiscal-e-carne-leao.md) | Livro caixa, contas a pagar/receber, repasse de profissionais, exportação Carnê-Leão (IRPF) e DMED, emissão de NFS-e/recibos e importação de NF-e de fornecedores |
| 07 | [Periféricos Tecnológicos, Imagens e Diagnóstico](especificacao-funcional/07-perifericos-imagens-e-diagnostico.md) | Gestão de drivers e periféricos (sensores de raio-X, câmeras intraorais, scanners 3D, impressoras), ponte local (Device Bridge), captura DICOM/TWAIN e visualizador clínico |
| 08 | [Relatórios, BI e Requisitos Não-Funcionais](especificacao-funcional/08-relatorios-requisitos-nao-funcionais.md) | Catálogo de relatórios adaptativos aos módulos ativos, dashboards/KPIs, metas de vendas, LGPD, conformidade CFO/ANVISA, segurança, disponibilidade, arquitetura offline/híbrida e glossário |
| 09 | [Inteligência Artificial Aplicada (*Stub* — Release 4+)](especificacao-funcional/09-inteligencia-artificial.md) | Esboço conceitual do módulo opcional `MOD-IA`: assistente por voz e resumo clínico pré-consulta, secretária IA/copiloto CRM e governança/privacidade (*Human-in-the-Loop*) |

---

## Backlog e Escopo do MVP

| # | Documento | Escopo Principal |
| :-: | :--- | :--- |
| — | [Índice Executivo do MVP e Backlog](mvp/README.md) | Resumo executivo da Release 1, público-alvo inicial e convenções de Épicos (`EP-*`) e Histórias (`US-*`) |
| 01 | [Escopo do MVP, Critérios de Corte e Roadmap](mvp/01-escopo-e-roadmap-mvp.md) | Matriz de corte (MVP vs. Releases 2–4), sequenciamento de Sprints (Sprints 1–8), DoR/DoD e métricas de validação |
| 02 | [Backlog MVP — Parte 1: Núcleo, Pacientes e Agenda](mvp/02-backlog-mvp-nucleo-e-clinica.md) | `EP-01` a `EP-04`: Fundação modular multi-tenant, clínica, usuários, RBAC, acessos, pacientes/LGPD e agenda individual/global |
| 03 | [Backlog MVP — Parte 2: Serviços, Clínico, Financeiro e Relatórios](mvp/03-backlog-mvp-clinico-financeiro.md) | `EP-05` a `EP-09`: Catálogo TUSS/preços, prontuário/odontograma/orçamentos, receitas/atestados/exames/declarações, controle financeiro básico/livro caixa (opcional) e relatórios essenciais |
| 04 | [Backlog Pós-MVP — Expansão (Releases 1.5, 2, 3 e 4+)](mvp/04-backlog-pos-mvp-expansao.md) | `EP-10` a `EP-19`: R1.5 Comercial (`landing-page`, `BillingProvider`, importação CSV/notificações), CRM/Inbox/indicações/metas, contratos/assinatura paciente/Mini-Site/HOF/alinhadores/galeria "Antes & Depois"/Portal PWA/ICP-Brasil, Carnê-Leão/DMED/PSP/recorrência/MDR/TEF/crédito, NFS-e/NF-e, convênios TISS, estoque/prótese, periféricos/raio-X, planos/cotas elásticas, auditoria/multi-unidade e stub `MOD-IA` |

---

## Execução por Sprints (Fatias Executáveis + Gherkin)

| Documento | Escopo Principal |
| :--- | :--- |
| [Padrão Global de Execução por Fatias (`docs/sprints/`)](sprints/README.md) | Convenção única para todas as sprints (1 fatia = 1 branch = 1 PR), padrão Gherkin atômico (`Regra:`, `CA-NN`, tags `ADR-0007`), protocolo *Contract → Red → Green* e checklist de validação humana (*HITL*) |
| [Template Oficial de Fatia](sprints/_template-fatia.md) | Modelo padronizado para criar novas fatias em `docs/sprints/sprint-NN/` |
| [Sprint 1 — Sequenciamento de Fatias](sprints/sprint-01/README.md) | Fatiamento operacional *Just-in-Time* da Sprint 1 (`EP-01` e início de `EP-02`) |

---

## Arquitetura Técnica e ADRs

| # | Documento | Escopo Principal |
| :-: | :--- | :--- |
| — | [Modelagem de Dados do MVP (PostgreSQL + RLS)](arquitetura/modelo-de-dados-mvp.md) | DER do MVP (`EP-01` a `EP-09`), tabelas por módulo, chaves compostas com `tenant_id`, políticas PostgreSQL RLS, triggers de imutabilidade e índices |
| — | [Contratos de API REST e Workflow OpenAPI 3.1 (MVP)](arquitetura/contratos-api-mvp.md) | Workflow *Types-First* com Huma v2 (`docs/api/openapi.yaml` + `swagger_parser` 3.1), erros RFC 9457, handoff `Cloud Tasks → Cloud Run` e mapa de endpoints |
| — | [Guia e Template de Módulos de Localização (`MOD-LOC-<ISO>`)](arquitetura/guia-modulos-localizacao.md) | Contratos `CountryPack` e capacidades opcionais (ISP), schema tipado de `ClientLocalizationMetadata`, erros estruturados e passo a passo para novos países |
| — | [Ambiente de Desenvolvimento Local](arquitetura/ambiente-desenvolvimento-local.md) | Setup local sem GCP (`docker-compose` com PostgreSQL 16 + 3 roles, Firebase Auth Emulator, Mailpit, adaptadores locais `storage/local` e `tasks/inline` e `dev-seed` via `admin-cli`) |
| `0001` | [ADR-0001: Arquitetura GCP e Onboarding via Firebase](adr/0001-arquitetura-gcp-cloud-run-go-e-onboarding-firebase.md) | Região `southamerica-east1`, Cloud Run (Go), Cloud SQL (fonte única), Firebase Onboarding, `BillingProvider` agnóstico e Cloud Tasks |
| `0002` | [ADR-0002: Multi-Tenancy com PostgreSQL RLS](adr/0002-multi-tenancy-postgresql-rls.md) | Banco/schema compartilhados, `tenant_id` + `unit_id`, `SET LOCAL app.tenant_id` e role sem `BYPASSRLS` |
| `0003` | [ADR-0003: Identity Platform, RBAC e Sessões Imediatas](adr/0003-autenticacao-identity-platform-rbac-e-sessoes.md) | Custom Claims enxutos (< 200B), validação imediata no PostgreSQL e interface plugável para Memorystore |
| `0004` | [ADR-0004: Monólito Modular Go, Huma v2 e sqlc](adr/0004-monolito-modular-go-huma-types-first-e-sqlc.md) | Fronteiras por módulo, `pgx/v5` + `sqlc` + `goose`, OpenAPI 3.1 *Types-First* e verificação de drift no CI |
| `0005` | [ADR-0005: Cloud Storage e PDFs Server-Side Imutáveis](adr/0005-storage-gcs-signed-urls-e-pdfs-server-side.md) | GCS privado via Signed URLs, renderização server-side em Go, SHA-256, QR Code e preparação ICP-Brasil |
| `0006` | [ADR-0006: Frontend Flutter Web Modular](adr/0006-frontend-flutter-web-modular-riverpod-gorouter.md) | Flutter Web no Firebase Hosting, *feature-first* espelhando `MOD-*`, Riverpod, GoRouter, Dio e codegen `swagger_parser` (Retrofit + Freezed) |
| `0007` | [ADR-0007: Estratégia de Testes Automatizados e ATDD](adr/0007-estrategia-testes-tdd-e-isolamento.md) | Fluxo *Contract → Red → Green*, `testcontainers-go` com PostgreSQL real (RLS/triggers/concorrência), matriz de segurança HTTP e Widget Tests ON/OFF |
| `0008` | [ADR-0008: Arquitetura Global-Ready e Módulos de Localização (`MOD-LOC-<ISO>`)](adr/0008-arquitetura-global-ready-e-modulos-de-localizacao.md) | Núcleo 100% agnóstico de país com fallback `GENERIC`, interface canônica `CountryPack`, primeiro pacote `MOD-LOC-BR`, suporte a estrangeiros (`PASSPORT`) e i18n/l10n dinâmica |
| `0009` | [ADR-0009: Operação SaaS (`admin-cli`), `Mailer` (Resend), Rate Limiting e Perfis de Infra](adr/0009-operacao-saas-mailer-rate-limiting-e-infra-piloto.md) | `cmd/admin-cli` via OIDC/IAM sem acesso a prontuários, `Mailer` com Resend + Mailpit local, `RateLimiter` em PostgreSQL `UNLOGGED` e perfis Piloto (zonal com PITR) vs. Produção Comercial (HA) |

---

## Convenções Adotadas na Especificação

- **Identificadores de Requisitos Funcionais (`RF-<MÓD>-<NNN>`):** identificam de forma única cada requisito funcional por domínio (ex.: `RF-MOD-001`, `RF-AGE-004`, `RF-FIN-012`).
- **Identificadores de Regras de Negócio (`RN-<MÓD>-<NNN>`):** definem restrições, cálculos, validações e comportamentos obrigatórios.
- **Identificadores de Requisitos Não-Funcionais (`RNF-<CAT>-<NNN>`):** especificam atributos de qualidade (segurança, desempenho, conformidade legal, usabilidade, disponibilidade).
- **Épicos (`EP-<NN>`) e Histórias de Usuário (`US-<NN>-<MM>`):** estruturam o backlog em `docs/mvp/` com rastreabilidade direta para `RF-*`, `RN-*` e `RNF-*`.
- **Prioridade MoSCoW:**
  - **Essencial (Must):** obrigatório para operação do módulo.
  - **Importante (Should):** alto valor agregado, previsto para primeira fase completa do módulo.
  - **Desejável (Could):** diferencial competitivo ou evolução incremental.

---

## Validação Automatizada da Documentação

Sempre que alterar arquivos em `docs/especificacao-funcional/`, `docs/mvp/`, `docs/arquitetura/`, `docs/adr/` ou `docs/sprints/`, execute o validador estrutural a partir da raiz do repositório:

```bash
python3 .agents/skills/especificacao-odontobit/scripts/validar_especificacao.py --strict
```

O script verifica integridade de IDs (`RF-*`, `RN-*`, `RNF-*`, `EP-*`, `US-*`, `ADR-*`), catálogo de módulos (`MOD-*`), prioridades MoSCoW, template obrigatório de ADRs (metadados e seções), padrão Gherkin/estrutura das fatias em `docs/sprints/`, links relativos internos, sincronia completa de índices (`docs/README.md`, `docs/mvp/README.md` e `docs/sprints/sprint-NN/README.md`) e **rastreabilidade cruzada completa entre especificação funcional, backlog MVP, arquitetura técnica, ADRs e sprints**.
