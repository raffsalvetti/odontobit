# AGENTS.md — OdontoBit Monorepo

Instruções globais para agentes de IA operando neste repositório. Regras específicas de cada aplicação ou serviço devem ser colocadas em arquivos `AGENTS.md` dentro de seus respectivos diretórios.

---

## 1. Sobre o Produto

O **OdontoBit** é um SaaS modular **global-ready (multi-país)** para gestão de consultórios e clínicas odontológicas — com MVP validado comercialmente no **Brasil** (`MOD-LOC-BR`, `pt-BR`, meios de pagamento brasileiros) e arquitetura pré-disposta para expansão futura nas **Américas (Norte, Central e Sul)** — atendendo desde cirurgiões-dentistas autônomos até clínicas multidisciplinares e redes, com núcleo 100% agnóstico de país (fallback `GENERIC`) e pacotes de localização plugáveis por país (`MOD-LOC-<ISO>`, iniciando por `MOD-LOC-BR`: **LGPD**, **CFO**, **TISS/TUSS**, **ANVISA**, **Carnê-Leão/DMED** e **NFS-e/NF-e** — `ADR-0008`).

## 2. Estrutura do Monorepo

| Caminho | Responsabilidade |
| :--- | :--- |
| `docs/` | **Fonte de verdade do produto.** Especificação funcional (`docs/especificacao-funcional/01..08`), backlog/MVP (`docs/mvp/`), arquitetura técnica (`docs/arquitetura/`), ADRs (`docs/adr/`), fatias executáveis por sprint (`docs/sprints/`) e contratos OpenAPI (`docs/api/`). |
| `apps/manager/` | Aplicação principal de gestão (Flutter Web no MVP via Firebase Hosting — `ADR-0006`, evoluindo para Desktop/Mobile). |
| `apps/landing-page/` | Site institucional, captação comercial e onboarding via Firebase (`ADR-0001`). |
| `services/api/` | Monólito modular em Go (Huma v2 sobre `chi`, `pgx/v5`, `sqlc`, `goose`) rodando no Cloud Run com Cloud SQL PostgreSQL + RLS (`ADR-0001` a `ADR-0005`). |
| `.agents/` | Customizações versionadas de agentes (`skills/`, `rules/`, `agents/`). |

## 3. Governança e Princípios Arquiteturais

1. **Documentação como Fonte de Verdade (*Spec-Driven*):**
   - Antes de projetar ou implementar qualquer funcionalidade, consulte [docs/README.md](docs/README.md), o documento correspondente em `docs/especificacao-funcional/`, o escopo/histórias aplicáveis em `docs/mvp/`, bem como as decisões em `docs/adr/` e os modelos/contratos em `docs/arquitetura/`.
   - Em caso de divergência entre código existente e especificação funcional, a especificação prevalece — nunca altere requisitos silenciosamente para acomodar código legado.
   - Ao criar, alterar ou remover requisitos (`RF-*`, `RN-*`, `RNF-*`) em `docs/especificacao-funcional/`, mantenha o backlog em `docs/mvp/` sincronizado e rastreável (100% de cobertura de IDs).
   - Sempre referencie os identificadores relevantes (`RF-*`, `RN-*`, `RNF-*`, `EP-*`, `US-*`) em planos técnicos, ADRs e descrições de mudanças.

2. **Modularidade e Degradação Graciosa:**
   - Respeite o catálogo de módulos (`MOD-CORE`, `MOD-PAC`, `MOD-AGE`, `MOD-CLIN`, `MOD-SERV`, `MOD-CONV`, `MOD-CRM`, `MOD-FIN`, `MOD-FISC`, `MOD-EST`, `MOD-PROT`, `MOD-PER`, `MOD-AUD`, `MOD-REL`, `MOD-MULTI`, `MOD-IA` e pacotes de país `MOD-LOC-<ISO>`, iniciando por `MOD-LOC-BR`) e a matriz de dependências definida em `docs/especificacao-funcional/01-visao-geral-e-arquitetura-modular.md`.
   - Integrações opcionais entre módulos devem degradar graciosamente quando o módulo alvo estiver desabilitado no *tenant* (*Feature Flags* / *Entitlements*).

3. **Segurança, Multi-Tenancy e Conformidade:**
   - Isolamento estrito por `tenant_id` (e `unit_id` quando `MOD-MULTI` ativo) em toda consulta e comando.
   - Autorização RBAC (*deny-by-default*) obrigatória no backend; a UI apenas reflete permissões para melhorar a UX.
   - Nunca exclua fisicamente registros com histórico clínico, fiscal ou financeiro (*soft delete* + trilha de auditoria imutável).
   - Trate dados de prontuário, anamnese e imagens clínicas como dados pessoais sensíveis de saúde (LGPD / sigilo odontológico).

4. **Fronteiras entre Componentes:**
   - Mantenha contratos explícitos entre `apps/*` e `services/*`.
   - Não vaze regras de negócio críticas, segredos ou validação fiscal/RBAC exclusivamente para o cliente.

## 4. Armadilhas Críticas de Domínio (Invariantes)

Mantenha sempre visíveis estas regras de negócio que não podem ser violadas durante a implementação:

- **Zero hardcode de país no núcleo (`ADR-0008`, `RF-LOC-001`..`005`):** nunca fixe Brasil, `BRL`, `R$`, `pt_BR`, `CPF`, `CNPJ`, `CRO` ou `CEP` no schema, handlers ou telas do núcleo. Use padrões internacionais (`ISO 3166-1`, `BCP 47`, `ISO 4217`, `IANA`), armazene telefones em formato livre (sem obrigatoriedade de `E.164`) e delegue validações/regras de país para `CountryPack` + capacidades opcionais (`MOD-LOC-<ISO>`, inclusos em todos os planos, pré-selecionados na landing page por idioma e alternáveis pelo Admin no Manager via `PUT /api/v1/clinic/localization`, com fallback automático `GENERIC` e tratamento centralizado de `PASSPORT`/`FOREIGN_ID` com chave `<ISO>:<NUM>`). Consulte o [Guia de Módulos de Localização](docs/arquitetura/guia-modulos-localizacao.md) antes de criar novos países.
- **Guarda legal de prontuários (`RNF-LEG-001`, `RN-PAC-002`, `RF-USR-005`):** nunca faça `DELETE` físico em prontuários, evoluções, receitas, documentos clínicos, lançamentos financeiros, usuários com histórico ou auditoria (prazo de retenção parametrizado pelo `CountryPack`, mínimo de 20 anos no `MOD-LOC-BR`).
- **Modo `READ_ONLY` por inadimplência (`RN-MOD-004`):** status válidos do tenant são `PENDING_PAYMENT`, `ACTIVE`, `GRACE_PERIOD`, `READ_ONLY` e `SUSPENDED`. Em `READ_ONLY`, bloqueie mutações operacionais (`403 TENANT_READ_ONLY`), mas **mantenha liberadas via *allowlist* explícita (`AllowInReadOnly`)** todas as consultas (`GET`/`HEAD`), gestão da própria sessão/troca obrigatória de senha e rotas `POST` de exportação legal de prontuários (`POST /api/v1/patients/{id}/export` — `RF-PAC-009`, `POST /api/v1/patients/export-list` — `RF-PAC-010`, `POST /api/v1/patients/{id}/evolutions/pdf` — `RF-CLN-005`), documentos, relatórios e obrigações fiscais.
- **Limites comerciais, Termos/DPA e sigilo de suporte (`RN-MOD-005`, `RN-MOD-006`, `ADR-0009`):** valide cotas do plano retornando `403 PLAN_LIMIT_EXCEEDED` (com *grandfathering* em downgrade — nunca inative usuários nem bloqueie emissão de PDFs médico-legais obrigatórios por cota de storage); exija aceite versionado em `tenant_legal_acceptances` (`403 LEGAL_ACCEPTANCE_REQUIRED`); e mantenha `cmd/admin-cli` / `odontobit_provisioner` estritamente bloqueados para leitura ou escrita em `patients`, prontuários e financeiro.
- **Concorrência otimista e sequências por tenant (`modelo-de-dados-mvp.md`):** use sempre `tenant_sequences` para `record_number`, `plan_number` e `receipt_number` (nunca `MAX() + 1` nem `SEQUENCE` global) e exija `If-Match` / `version` (`412 CONCURRENT_MODIFICATION`) em edições de entidades críticas (`patients`, `appointments`, `treatment_plans`, `clinic_profiles`, `users`, `roles`, `clinical_evolutions` em rascunho, `financial_entries`).
- **Proteção do último administrador (`RN-PER-001`):** nunca permita inativar ou remover permissões do último Administrador ativo do tenant (`409 LAST_ADMIN_PROTECTED`).
- **Sigilo e segurança clínica:** **CID-10** sempre desmarcado por padrão em atestados/documentos; prescrições com alerta de alergia exigem confirmação explícita (`RN-DOC-003`).
- **Integridade financeira:** preços de itens em orçamentos e atendimentos usam *snapshot* imutável (`RN-SRV-001`); **nunca** use `float`/`double` para valores monetários.
- **Imagens independentes do odontograma (`RF-IMG-001`):** imagens capturadas ou importadas (`MOD-PER`) pertencem à galeria do paciente (`MOD-PAC`) e **não** exigem vinculação obrigatória a dentes ou a um atendimento específico.
- **PDFs oficiais *server-side* (`ADR-0005`, `ADR-0008`):** receitas, atestados, solicitações de exames, declarações e recibos (formatos **A4**, **A5**, **US Letter**, **Half-Letter** e **papel timbrado**, conforme `CountryPack`) são renderizados exclusivamente no backend com SHA-256 e QR Code de verificação.

## 5. Convenções de Trabalho para Agentes

- **Idioma:** Toda documentação de produto, explicações ao usuário e textos de interface devem ser escritos em **português brasileiro (pt-BR)**.
- **Alinhamento antes da execução:** Para alterações estruturais, novos módulos ou mudanças que cruzem vários documentos/componentes, apresente um plano conciso antes de editar arquivos.
- **Sem suposições silenciosas:** Não invente regras fiscais, regulatórias ou requisitos não documentados; sinalize lacunas e proponha alternativas claras.
- **Escopo Git, Fatias de Sprint e Commits:** Trabalhe em **1 fatia executável / História de Usuário (`US-*`) por branch** seguindo o padrão global de [docs/sprints/README.md](docs/sprints/README.md) (respeitando estritamente o recorte *Entra vs. Não entra*, mapeamento `CA-NN` → teste automatizado e resumo de evidência para validação humana *HITL*; ex.: `feat/us-03-01-cadastro-paciente`, `fix/rls-tenant-isolation`) e siga **Conventional Commits** (`feat:`, `fix:`, `refactor:`, `test:`, `docs:`, `chore:`) referenciando os IDs aplicáveis (`US-*`, `RF-*`, `ADR-*`).
- **Restrição de Dependências:** **Nunca** adicione novos pacotes/bibliotecas ao `pubspec.yaml`, `go.mod` ou `package.json` sem justificativa explícita na descrição da tarefa e aderência às ADRs.
- **Fluxo *Test-First* Isolado e Anti-Regressão (`ADR-0007`):** Para histórias de negócio, segurança, RLS, RBAC e degradação modular, execute fatias de código via skill `execucao-fatia-odontobit` separando papéis em contextos isolados: **Testador (*Contract + commit Red*)** → **Implementador (*commit Green* com testes do *Red* imutáveis)** → **QA Adversarial em contexto limpo** (com auditoria determinística `auditar_fatia.py --strict` e prova de mutação em invariantes críticas). Nunca enfraqueça asserções ou altere testes congelados no *Red* sem aprovação humana explícita. Para `fix/` pequenos pós-PR (1–3 arquivos, sem nova migration/contrato), execute TDD enxuto direto na conversa principal sem disparar o pipeline de 3 subagentes.
- **Eficiência de Modelos e Tokens (Antigravity):** Prefira o modo **Orchestrator** (Planner frontier + Executor `Gemini 4 Hydrogen`) no desenvolvimento diário e **Gemini 4 Hydrogen** direto (ou *thinking level* `Medium`/`Low`) para tarefas mecânicas, docs e hotfixes. Ao disparar subagentes via `invoke_subagent`, aplique a política de `Model` das skills (`"flash"` por padrão para Implementador *Green*, redatores paralelos de fatias e leitores `research`; `"flash_lite"` para triagem/*Trigger Matrix*; `"inherit"`/`"pro"` reservado a planejamento, Testador/QA de fatias críticas ou escalonamento após 2 falhas no mesmo erro). Mantenha **1 fatia = 1 conversa limpa** (ou `/compact` entre etapas) e consulte documentos extensos sob demanda.
- **Verificação obrigatória:** Ao modificar documentos, skills ou código, execute as validações aplicáveis (`make verify` na raiz cobre `docs/`, skills e `services/api/`; individualmente: em `docs/`, `python3 .agents/skills/especificacao-odontobit/scripts/validar_especificacao.py --strict`; em `.agents/skills/`, `python3 .agents/skills/criador-skills-odontobit/scripts/validar_skill.py --all --strict`; em `apps/manager/`, `dart format --output=none --set-exit-if-changed .`, `flutter analyze` e `flutter test`; em `services/api/`, `sqlc generate && sqlc vet`, `golangci-lint run`, `go test -race ./...` e `go run ./cmd/openapi-gen --check`).
- **Guia de Revisão Go (HITL):** Sempre que criar ou alterar código Go em `services/api/`, inclua na entrega/resumo do PR o **Guia de Revisão Go (HITL)** definido na Seção 6 de [services/api/AGENTS.md](services/api/AGENTS.md) (ordem de leitura, pontos críticos de auditoria, explicação objetiva de trechos idiomáticos de Go com paralelos em Java/C# e separação do que é código gerado).
- **Uso de Skills:** Consulte as skills disponíveis em `.agents/skills/` sempre que a tarefa corresponder a um fluxo especializado (`especificacao-odontobit` para documentação funcional, `fatiamento-sprint-odontobit` para fatiamento de sprint, `prontidao-sprint-odontobit` para auditoria Go/No-Go pré-sprint, `engenharia-flutter-odontobit` para arquitetura Dart/Flutter, portabilidade Web→Desktop→Mobile, testes e auditoria estática em `apps/*`, `design-frontend-odontobit` para identidade visual, tokens Material 3, componentes, responsividade e padrões visuais clínicos/comerciais em `apps/*`, e `execucao-fatia-odontobit` para implementar e auditar fatias `US-*` com separação Testador/Implementador/QA).
