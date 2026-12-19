# 02 — Backlog do MVP (Parte 1): Núcleo, Pacientes e Agenda

Este documento detalha os épicos **`EP-01` a `EP-04`**, que formam a base obrigatória do MVP (`MOD-CORE`, `MOD-PAC` e `MOD-AGE`).

---

## `EP-01` — Fundação Multi-Tenant e Arquitetura Modular

- **Módulo:** `MOD-CORE`, `MOD-LOC-BR`
- **Release:** MVP (Release 1 — Sprint 1; `US-01-04` na Sprint 2; `US-01-05b` staging mínimo GCP na Sprint 5; `US-01-05c` produção HA/PITR/alertas/offboarding na Sprint 8)
- **Objetivo:** Estabelecer o isolamento estrito entre clínicas (tenants), a fundação operacional de alta disponibilidade/backups/CI-CD, a engine de *Entitlements / Feature Flags* capaz de ativar e desativar módulos opcionais em tempo real e a arquitetura multi-país agnóstica (`GENERIC` + interface `CountryPack` / `MOD-LOC-BR`).
- **Requisitos cobertos:** `RF-MOD-001`, `RF-MOD-002`, `RF-MOD-003`, `RF-MOD-004`, `RF-MOD-005`, `RF-MOD-006`, `RN-MOD-001`, `RN-MOD-002`, `RN-MOD-003`, `RN-MOD-004`, `RN-MOD-005`, `RN-MOD-006`, `RF-LOC-001`, `RF-LOC-002`, `RF-LOC-003`, `RF-LOC-004`, `RF-LOC-005`, `RN-LOC-001`, `RN-LOC-002`, `RN-LOC-003`, `RN-LOC-004`, `RN-LOC-005`, `RN-LOC-006`, `RNF-SEG-001`, `RNF-SEG-002`, `RNF-DIS-001`, `RNF-USA-003`, `RNF-ARQ-001`.

### `US-01-01` — Provisionamento de Tenant, `admin-cli`, Termos/DPA e Isolamento Multi-Tenant
- **Prioridade:** `P0` | **Tamanho:** `G`
- **História:** Como **Administrador SaaS**, quero provisionar e consultar metadados de clínicas (tenants) via `admin-cli` autenticada (ou handoff de checkout) com unidade padrão, registro de Termos/DPA e isolamento lógico completo de dados, para operar o piloto sem SQL manual e garantir que nenhuma informação clínica ou financeira vaze entre clínicas distintas nem seja acessível ao suporte SaaS.
- **Rastreabilidade:** `RF-MOD-001`, `RN-MOD-006`, `RNF-SEG-001`, `RNF-SEG-002`
- **Critérios de Aceite:**
  1. Ao provisionar um tenant (via Cloud Tasks ou `cmd/admin-cli` com OIDC/IAM — `ADR-0009`), o sistema cria uma unidade padrão (`unit_id`), persiste `billing_provider`/`billing_subscription_id` quando informados, cria o mapa inicial de módulos/limites (`plan_limits_json`, `storage_used_bytes = 0`) e o primeiro usuário com perfil *Administrador da Clínica* (suportando `send_invite: true` em `INVITED` quando provisionado sem landing page, bloqueando colisão cross-tenant com `409 EMAIL_ALREADY_IN_USE_OTHER_TENANT` e oferecendo fallback humano operacional de reconciliação em `cmd/admin-cli` para falhas de provisionamento ou tenants travados). Contadores de `tenant_sequences` são inicializados sob demanda de forma atômica (`INSERT ... ON CONFLICT`) pelo pool `odontobit_app` sob RLS.
  2. 100% das consultas e comandos de persistência aplicam filtro obrigatório de `tenant_id` via PostgreSQL RLS (`odontobit_app` sem `BYPASSRLS`); `odontobit_provisioner` (`NOSUPERUSER NOBYPASSRLS`, com policies RLS dedicadas apenas nas tabelas administrativas — `ADR-0002`) e `admin-cli` não possuem permissão de acesso sobre `patients`, prontuários ou financeiro (`RN-MOD-006`), e toda ação administrativa grava trilha *append-only* em `platform_admin_audit_logs`.
  3. Aceite versionado de Termos de Uso e DPA é registrado em `tenant_legal_acceptances` (*append-only*); quando pendente, bloqueia a operação para todos os usuários do tenant com `403 LEGAL_ACCEPTANCE_REQUIRED` até aceite pelo Administrador da Clínica (`GET/POST /api/v1/clinic/legal-acceptances`), preservando rotas `AllowInReadOnly` de exportação legal quando em `READ_ONLY`.
  4. Tentativa de acessar qualquer recurso por ID pertencente a outro `tenant_id` retorna `404` ou `403` sem vazar metadados do registro.

### `US-01-02` — Engine de Entitlements, Limites Comerciais e Validação de Dependências entre Módulos
- **Prioridade:** `P0` | **Tamanho:** `M`
- **História:** Como **Administrador SaaS**, quero configurar o plano comercial, seus limites quantitativos e ativar ou desativar módulos (`MOD-*`) por tenant respeitando o grafo de dependências, para comercializar os 4 níveis de plano (*Individual*, *Essencial*, *Clínica*, *Corporativo*) e *Add-ons* sem quebrar a integridade do sistema.
- **Rastreabilidade:** `RF-MOD-001`, `RF-MOD-002`, `RF-MOD-005`, `RN-MOD-001`, `RN-MOD-002`, `RN-MOD-003`, `RN-MOD-004`, `RN-MOD-005`
- **Critérios de Aceite:**
  1. Ao ativar um módulo com dependência obrigatória desativada (ex.: `MOD-CONV` sem `MOD-SERV`), o sistema bloqueia ou solicita confirmação para ativar a dependência em conjunto.
  2. Ao desativar um módulo que é dependência obrigatória de outro ativo (ex.: `MOD-FIN` com `MOD-FISC` ativo), o sistema impede a operação ou orienta a desativação em cascata.
  3. Desativar um módulo opcional (ex.: `MOD-FIN`) **preserva integralmente** os dados históricos no banco e as permissões RBAC vinculadas (em estado suspenso), restaurando o acesso caso seja reativado posteriormente.
  4. Toda mudança de estado de módulo, limites ou status da assinatura (`PENDING_PAYMENT`, `ACTIVE`, `GRACE_PERIOD`, `READ_ONLY`, `SUSPENDED`) é registrada no log de auditoria com autor, data/hora e motivo.
  5. Limites comerciais (`max_active_dentists`, `max_active_users`, `max_units`, `max_storage_bytes` e, quando configurados, `max_patients` e `max_files`, além da flag `allow_quota_expansion` em `plan_limits_json`) retornam `403 PLAN_LIMIT_EXCEEDED` ao exceder a cota em novas criações; em downgrade ou remoção de pacote de expansão, recursos existentes permanecem operacionais (*grandfathering* — `RN-MOD-005`).
  6. Quando o tenant transita para `READ_ONLY` (inadimplência pós-carência), o backend bloqueia todas as mutações operacionais com `403 TENANT_READ_ONLY`, mantendo leitura (`GET`) e rotas *allowlisted* de exportação legal de prontuários (`POST /api/v1/patients/{id}/export`), relatórios e obrigações fiscais liberadas (`RN-MOD-004`).

### `US-01-03` — Proteção em Camadas e Degradação Graciosa de Módulos (UI + API)
- **Prioridade:** `P0` | **Tamanho:** `M`
- **História:** Como **usuário da clínica**, quero que a interface e a API se adaptem automaticamente aos módulos ativos no meu tenant, para que funcionalidades desativadas não gerem erros nem poluam minha rotina.
- **Rastreabilidade:** `RF-MOD-003`, `RF-MOD-004`, `RN-MOD-001`, `RNF-ARQ-001`
- **Critérios de Aceite:**
  1. O frontend oculta imediatamente menus, rotas, abas, botões de ação e cards do dashboard de qualquer módulo desativado sem exigir reinstalação do aplicativo.
  2. Qualquer chamada direta a endpoints de um módulo desativado é bloqueada no backend com HTTP `403` e código padronizado `MODULE_DISABLED`.
  3. *(Sprint 1 `US-01-03a`: degradação modular em UI/API no shell e guards / Sprint 8 `EP-09`: fechamento E2E após entrega de pacientes, agenda e prontuário nas Sprints 3–6)* Suíte automatizada valida o fluxo completo *Cadastrar Paciente → Agendar → Atender → Finalizar Consulta* com `MOD-FIN` e `MOD-SERV` desativados sem nenhum erro.

### `US-01-04` — Ocultação Operacional de Módulos Contratados pelo Administrador da Clínica
- **Prioridade:** `P2` | **Tamanho:** `P`
- **História:** Como **Administrador da Clínica**, quero poder desativar operacionalmente um módulo opcional incluso no meu plano (como o Financeiro), para simplificar o sistema quando minha clínica utiliza uma ferramenta externa para aquela área.
- **Rastreabilidade:** `RF-MOD-006`, `RF-MOD-005`, `RN-MOD-003`
- **Critérios de Aceite:**
  1. Na tela *Configurações → Módulos*, o Administrador visualiza os módulos disponíveis no seu plano e pode alternar o status operacional dos módulos opcionais.
  2. As mesmas regras de dependência (`RF-MOD-002`), preservação de dados (`RF-MOD-005`) e auditoria (`RN-MOD-003`) são aplicadas.
  3. Módulos obrigatórios (`MOD-CORE`, `MOD-PAC`, `MOD-AGE`) aparecem identificados como *Base do Sistema* e não podem ser desativados.

### `US-01-05` — Fundação Operacional: Ambiente Dev Local, CI/CD, Migrações, Observabilidade e Backups (PITR)
- **Prioridade:** `P0` | **Tamanho:** `M`
- **História:** Como **Administrador SaaS / Equipe de Operações**, quero contar com ambiente de desenvolvimento local completo (sem depender do GCP), pipeline de CI/CD, migrações versionadas de banco, monitoramento de saúde/alertas e rotina automatizada de backups criptografados com recuperação pontual (PITR), para desenvolver com agilidade e garantir disponibilidade contínua em horário comercial e proteção contra perda de dados clínicos e fiscais.
- **Rastreabilidade:** `RNF-DIS-001`, `RNF-SEG-002`, `RNF-LEG-001`, `RN-AUD-003`
- **Entrega faseada:** **`US-01-05a` (Sprint 1)** cobre fundação local, CI e guardrails sem GCP; **`US-01-05b` (Sprint 5)** antecipa um **staging mínimo GCP** (`min-instances=0`, CD + Cloud Run Job de migrations, CORS GCS e adaptador `Mailer` Resend/DNS) para desarmar riscos de nuvem cedo; **`US-01-05c` (Sprint 8 — Hardening MVP / go-live piloto)** entrega IaC Produção HA multi-zona, backups AES-256/PITR, drill de restauração em staging, alertas operacionais (`RN-AUD-003`) e job `offboarding-export` (`RN-MOD-006`).
- **Critérios de Aceite:**
  1. *(Sprint 1 — `US-01-05a` + `US-01-01a`)* Ambiente local (`docker-compose.yml` + `Makefile` — ver [Ambiente de Desenvolvimento Local](../arquitetura/ambiente-desenvolvimento-local.md)) sobe PostgreSQL 16 com as 3 roles (`odontobit_migrator`, `odontobit_app`, `odontobit_provisioner`), Firebase Auth Emulator com volume persistente, Mailpit e adaptadores locais (`storage/local`, `tasks/inline`, trava *fail-fast* fora de `APP_ENV=local`), permitindo executar o fluxo completo + `dev-seed` via `admin-cli` sem dependência do GCP.
  2. *(Sprint 1 `US-01-05a`: CI / Sprint 5 `US-01-05b`: CD e migrations em staging)* Pipeline automatizado executa validação de código, testes (`testcontainers-go`) e migrações versionadas idempotentes em CI (Sprint 1) e antes da promoção automatizada para staging via Cloud Run Job (Sprint 5).
  3. *(Sprint 8 — `US-01-05c`)* Perfis IaC separados (**Piloto/Staging** zonal econômico vs. **Produção Comercial** HA multi-zona — `ADR-0009`), ambos com backups diários criptografados (AES-256) e replicação contínua (*point-in-time recovery*) atendendo às metas de **RPO ≤ 15 min** e **RTO ≤ 2 horas** (`RNF-DIS-001`) e retenção compatível com guarda legal (`RNF-LEG-001`).
  4. *(Sprint 8 — `US-01-05c`)* Procedimento de restauração documentado e validado em ambiente de staging antes do go-live do MVP (com teste periódico agendado) e job `POST /internal/v1/tenants/{tenantId}/offboarding-export` validado (`RN-MOD-006`).
  5. *(Sprint 1 `US-01-05a` + `US-01-01a`: probes, logs, interface `Mailer`/SMTP local e `rate_limit_buckets` `UNLOGGED` / Sprint 5 `US-01-05b`: Resend DNS / Sprint 8 `US-01-05c`: alertas)* Endpoints de *health check*, logs estruturados (sem dados sensíveis/segredos), infraestrutura base de `Mailer` (adaptador Resend na `US-01-05b` com SPF/DKIM/DMARC) e `RateLimiter` (`rate_limit_buckets` `UNLOGGED`), e alertas operacionais ativos cobrindo disponibilidade da API e falhas no subsistema de auditoria (`RN-AUD-003`).

### `US-01-06` — Motor Multi-País Agnóstico (`GENERIC`), Alternância Regional e Interface de Localização (`MOD-LOC-BR`)
- **Prioridade:** `P0` | **Tamanho:** `M`
- **História:** Como **dono de clínica de qualquer país** (ex.: Brasil, Bolívia, Canadá), quero que meu país/idioma seja detectado automaticamente no cadastro inicial (com escolha manual), que todos os pacotes de localização sejam inclusos no plano e que eu possa alternar a configuração regional no Manager como em um sistema operacional — carregando validações do Brasil via `MOD-LOC-BR` ou operando em `GENERIC` — para usar o produto globalmente sem travas regionais.
- **Rastreabilidade:** `RF-LOC-001`, `RF-LOC-002`, `RF-LOC-003`, `RF-LOC-004`, `RF-LOC-005`, `RN-LOC-001`, `RN-LOC-002`, `RN-LOC-003`, `RN-LOC-004`, `RN-LOC-005`, `RN-LOC-006`, `RNF-USA-003`
- **Critérios de Aceite:**
  1. Tenant e unidades armazenam `country_code` (`ISO 3166-1`), `locale` (`BCP 47`), `currency_code` (`ISO 4217`) e `timezone` (com resolução efetiva `coalesce(unit, tenant)` — `RN-LOC-005`); `GET /public/v1/localization/countries` expõe os pacotes disponíveis para detecção inicial por idioma e modificação manual na `apps/landing-page/` (`RF-LOC-005`).
  2. Backend implementa na Sprint 1 a interface pura núcleo `localization.CountryPack` (`ADR-0008`, incluindo `ValidateClinicMetadata` para `clinic_profiles.country_metadata_json`), o lookup padrão `ISO 4217`, registro explícito em `cmd/api` (pacote `internal/modules/loc/br`), erros estruturados `ValidationError` e a suíte reutilizável `RunCountryPackContractTests` (`RN-LOC-003`) aprovada por `GENERIC` e `MOD-LOC-BR`. As interfaces opcionais de capacidade (ISP) entram **de forma faseada nos épicos que as consomem**: `MetadataSchemaValidator` (Sprint 2 — `US-02-03` para `dentist_profiles.country_metadata_json`, estendido depois a `service_items` em `EP-05` e `chart_of_accounts` em `EP-08`), `PostalLookupProvider` (Sprint 3 — `US-02-01b`, via `GET /api/v1/localization/postal-lookup`), `DentalNotationProvider` e `ControlledPrescriptionProvider` (Sprint 6 — `EP-06`/`EP-07`), `AmountSpeller` (Sprint 7 — `EP-08`, valor por extenso em recibos) e `TaxExportProvider` (Release 2 — `EP-12`, Carnê-Leão/Receita Saúde/DMED).
  3. Todos os `MOD-LOC-<ISO>` instalados são inclusos automaticamente em todos os planos (`RN-LOC-004`). O Administrador da Clínica pode alternar a localização regional em `PUT /api/v1/clinic/localization` (ação com confirmação explícita, distinta da preferência pessoal de idioma `users.preferred_locale`), ativando o respectivo `MOD-LOC-<ISO>` ou `GENERIC`, preservando registros históricos e moedas anteriores, sem bloquear edições de outros campos em cadastros antigos cujo documento não foi alterado (`RN-LOC-004`, `RN-LOC-005`) e registrando a troca em `audit_logs`.
  4. Quando `MOD-LOC-BR` está ativo, validações de CPF, CNPJ, CRO/UF, CEP/IBGE e extensões brasileiras (TUSS e 2 vias ANVISA no MVP; `br-carne-leao`/`br-dmed` via `tax_exports` na R2) são habilitadas; quando outro país ou `GENERIC` está ativo, degradam graciosamente sem bloquear nenhum fluxo universal (`RN-LOC-001`, `RN-LOC-002`).
  5. Bootstrap da sessão (`POST /api/v1/auth/sessions` e `GET /api/v1/auth/me`) retorna os parâmetros regionais efetivos e `localization` (`ClientLocalizationMetadata` tipado no idioma efetivo) — exibidos no `apps/manager/` sob o item **"Informações do Sistema"** no menu do avatar do usuário na `AppBar` (evitando faixa fixa permanente na área útil); o cadastro de pacientes aceita `PASSPORT` / `FOREIGN_ID` tratados centralmente na plataforma com chave `<ISO>:<NUM>` (`RF-LOC-004`, `RN-LOC-006`).

---

## `EP-02` — Cadastro da Clínica, Usuários, RBAC e Gestão de Acessos

- **Módulo:** `MOD-CORE`
- **Release:** MVP (Release 1 — Sprints 1 e 2)
- **Dependências:** `EP-01`
- **Objetivo:** Permitir configurar os dados institucionais da clínica/consultório, gerenciar a equipe com perfis de acesso granulares (respeitando sigilo clínico) e garantir controle e auditoria básica de sessões e autenticação.
- **Requisitos cobertos:** `RF-CLI-001` a `RF-CLI-007`, `RN-CLI-001` a `RN-CLI-003`, `RF-USR-001` a `RF-USR-005`, `RF-PER-001` a `RF-PER-005`, `RN-PER-001` a `RN-PER-003`, `RF-AUD-001`, `RF-AUD-002`, `RN-AUD-001`, `RNF-SEG-004`.

### `US-02-01` — Cadastro Institucional da Clínica / Consultório (Individual/Organização) e Branding
- **Prioridade:** `P0` | **Tamanho:** `M`
- **História:** Como **Administrador da Clínica**, quero cadastrar os dados legais, registros sanitários/profissionais, localização/endereço, contatos e logomarca do meu consultório (profissional individual ou organização), para que receitas, atestados, declarações e recibos saiam padronizados com a identidade da clínica.
- **Rastreabilidade:** `RF-CLI-001`, `RF-CLI-002`, `RF-CLI-003`, `RF-CLI-004`, `RN-CLI-001`, `RN-CLI-002`, `RN-CLI-003`
- **Entrega faseada:** **`US-02-01a` (Sprint 1)** cobre o cadastro institucional completo (`INDIVIDUAL`/`ORGANIZATION`), validação via `CountryPack` núcleo (incluindo `ValidateClinicMetadata`), Responsável Técnico (`RN-CLI-003`), upload seguro em 2 fases de logomarca (`PNG`/`JPEG` até `2 MiB` com validação de *magic bytes*, decodificação e limites de dimensão, versão monocromática, cor primária e rodapé) e imutabilidade histórica (`RN-CLI-001`); **`US-02-01b` (Sprint 3)** complementa o recorte (*crop*) e redimensionamento automático de logomarca (CA 2 / `RF-CLI-003`) e o preenchimento automático de endereço via `PostalLookupProvider` + `GET /api/v1/localization/postal-lookup` (CEP + código IBGE no `MOD-LOC-BR`, CA 3 / `RF-CLI-004`).
- **Critérios de Aceite:**
  1. *(Sprint 1 — `US-02-01a`)* Suporta seleção entre **Individual (PF)** e **Organização (PJ)** com validação de `tax_id` e campos específicos do país (`country_metadata_json`) delegados ao `CountryPack` ativo (no `MOD-LOC-BR`: CPF/CNPJ, Inscrição Municipal, Regime Tributário, CRO-CL/EPAO e CNES; no `GENERIC`: validação estrutural neutra).
  2. *(Sprint 1 `US-02-01a`: upload em 2 fases `PNG`/`JPEG` até `2 MiB` com validação de imagem / Sprint 3 `US-02-01b`: recorte e redimensionamento automático)* Permite upload de logomarca (`PNG`/`JPEG` até `2 MiB`) com recorte e redimensionamento automático, versão monocromática opcional para impressão P&B e texto de rodapé institucional.
  3. *(Sprint 1 `US-02-01a`: endereço internacional + validação de formato + RT / Sprint 3 `US-02-01b`: `PostalLookupProvider`)* Endereço utiliza formato postal internacional (com preenchimento automático via CEP + código IBGE quando `MOD-LOC-BR` ativo via `GET /api/v1/localization/postal-lookup`) e exige vínculo de ao menos um Responsável Técnico com registro profissional válido para emissão de documentos clínicos.
  4. *(Sprint 1 — `US-02-01a`)* Alterações de logomarca ou razão social afetam apenas novos documentos gerados; documentos históricos permanecem inalterados.

### `US-02-02` — Configuração de Jornada, Feriados, Salas/Cadeiras e Parâmetros Operacionais
- **Prioridade:** `P1` | **Tamanho:** `P`
- **História:** Como **Administrador da Clínica**, quero configurar horários de funcionamento, feriados, salas/cadeiras odontológicas e parâmetros da agenda (slot padrão e timeout de sessão), para estruturar a operação do consultório.
- **Rastreabilidade:** `RF-CLI-005`, `RF-CLI-006`, `RF-CLI-007`
- **Critérios de Aceite:**
  1. Permite definir horários de abertura, intervalos e fechamento por dia da semana, além de cadastrar feriados e recessos.
  2. Permite cadastrar salas/cadeiras físicas (nome, código, especialidade preferencial, status *Ativa/Manutenção*).
  3. Permite configurar fuso horário, duração padrão de consulta, intervalo mínimo da grade (15/20/30 min) e tempo de inatividade para bloqueio automático de tela.

### `US-02-03` — Cadastro de Usuários, Convite (`INVITED → ACTIVE`) e Extensão Profissional de Cirurgiões-Dentistas
- **Prioridade:** `P0` | **Tamanho:** `M`
- **História:** Como **Administrador da Clínica**, quero cadastrar funcionários e cirurgiões-dentistas (com CRO, especialidades, cor na agenda e assinatura digitalizada), gerenciar convites e trocas de e-mail respeitando as cotas do meu plano, para organizar a equipe e habilitar o atendimento clínico.
- **Rastreabilidade:** `RF-USR-001`, `RF-USR-002`, `RF-USR-003`, `RF-USR-005`, `RN-MOD-005`
- **Critérios de Aceite:**
  1. Permite cadastrar, editar (com concorrência otimista `If-Match`/`version` → `412 CONCURRENT_MODIFICATION`), ativar, suspender e inativar usuários com documento de identificação tipado (`national_id_type` + `national_id` validado pelo `CountryPack` ativo) e e-mail único no tenant, respeitando os limites de `max_active_users` e `max_active_dentists` (`403 PLAN_LIMIT_EXCEEDED` — `RN-MOD-005`).
  2. Ao marcar o usuário como *Cirurgião-Dentista*, habilita os campos obrigatórios de licença profissional (`license_authority`, `license_region`, `license_number` — ex.: CRO + UF no `MOD-LOC-BR`), especialidades, cor identificadora na agenda e upload opcional de assinatura digitalizada.
  3. Novo usuário nasce em `INVITED`, recebe convite via `Mailer` (Resend / Cloud Tasks) com link temporário seguro para definição de senha (nenhuma senha trafega em texto claro) e é **promovido automaticamente de `INVITED` para `ACTIVE`** no primeiro login verificado em `POST /api/v1/auth/sessions` (`ADR-0003`); disponibiliza `POST /api/v1/users/{id}/resend-invite` (com *rate limiting* `429`) para links expirados (convite ou verificação de novo e-mail) e sincroniza alterações de e-mail entre PostgreSQL e Identity Platform (enfileirando link de verificação e exigindo `email_verified = true` no próximo bootstrap).
  4. Usuários com histórico operacional nunca são excluídos fisicamente (*soft delete*), e sua inativação revoga imediatamente todas as sessões ativas.

### `US-02-04` — Autenticação Segura, Recuperação de Senha e Bloqueio por Inatividade
- **Prioridade:** `P0` | **Tamanho:** `M`
- **História:** Como **usuário do sistema**, quero autenticar-me de forma segura com política de senha forte, proteção contra força bruta e bloqueio automático por inatividade, para proteger o acesso aos dados sensíveis da clínica.
- **Rastreabilidade:** `RF-USR-004`, `RNF-SEG-002`, `RNF-SEG-004`
- **Critérios de Aceite:**
  1. Autenticação gerenciada pelo **Google Cloud Identity Platform / Firebase Auth** (`ADR-0003`) com transporte via `Authorization: Bearer <ID_Token>` (Custom Claims enxutos `< 200B`) e registro/validação imediata da sessão em `user_sessions` no backend Go (`X-Session-Id`, com *write-throttling* em `last_seen_at`).
  2. Política de senha forte configurável pelo tenant (`tenants.password_policy_json`) e expiração opcional (`tenants.password_expiration_days` + `users.password_changed_at`), retornando `403 PASSWORD_EXPIRED` quando vencida e exigindo troca via `PUT /api/v1/auth/password` (que revoga demais sessões e registra auditoria).
  3. Bloqueio temporário progressivo após tentativas falhas consecutivas (*rate limiting*), com registro de motivo no log de acesso (`LOGIN_FAILED` encaminhado do Identity Platform para `audit_logs`).
  4. Fluxo seguro de redefinição de senha via token com expiração e uso único (gerenciado pelo Identity Platform).
  5. Tela bloqueia automaticamente após o tempo de inatividade configurado em `RF-CLI-007`, exigindo reautenticação para retomar.

### `US-02-05` — Perfis de Acesso (RBAC Granular), Escopo de Dados e Sigilo Clínico
- **Prioridade:** `P0` | **Tamanho:** `G`
- **História:** Como **Administrador da Clínica**, quero gerenciar perfis de acesso pré-configurados e customizados com permissões granulares por módulo/ação e escopo de visibilidade, para garantir que cada funcionário acesse apenas o necessário e respeite o sigilo odontológico.
- **Rastreabilidade:** `RF-PER-001`, `RF-PER-002`, `RF-PER-003`, `RF-PER-004`, `RF-PER-005`, `RN-PER-001`, `RN-PER-002`, `RN-PER-003`
- **Critérios de Aceite:**
  1. Sistema fornece perfis padrão prontos (*Administrador*, *Cirurgião-Dentista*, *Recepcionista*, *Auxiliar ASB/TSB*, *Financeiro*) editáveis ou clonáveis para perfis customizados.
  2. Matriz exibe apenas módulos ativos no tenant, com permissões granulares (`visualizar`, `criar`, `editar`, `excluir`, `imprimir`, `exportar`, `aprovar`, `configurar`) e escopo (`Apenas Próprios` vs. `Clínica/Unidade`).
  3. Perfil *Recepcionista* e *Financeiro* por padrão visualizam dados cadastrais/agenda sem acesso ao conteúdo sigiloso do prontuário (`MOD-CLIN`).
  4. Backend valida permissões em 100% dos endpoints (*deny-by-default*) com efeito imediato após alteração; sistema impede remover ou inativar o último Administrador ativo do tenant.

### `US-02-06` — Log de Autenticação e Acessos de Funcionários
- **Prioridade:** `P0` | **Tamanho:** `P`
- **História:** Como **Administrador da Clínica**, quero consultar o histórico imutável de logins, falhas de autenticação, logouts e operações críticas dos funcionários, para monitorar acessos indevidos e cumprir requisitos de auditoria.
- **Rastreabilidade:** `RF-AUD-001`, `RF-AUD-006`, `RN-AUD-001`, `RN-AUD-002`, `RN-AUD-003`
- **Critérios de Aceite:**
  1. Registra automaticamente (em tabela *append-only*) todo login, falha de login (com motivo), logout, expiração de sessão, redefinição de senha, troca de permissões, ativação/desativação de módulos e estornos financeiros.
  2. Cada registro contém `timestamp_utc`, usuário, perfil, ação, IP, dispositivo/user-agent e unidade.
  3. Tela de consulta permite filtrar por período, funcionário, tipo de evento e IP; nenhum usuário (nem o Administrador) pode editar ou excluir registros.

### `US-02-07` — Painel de Sessões Ativas e Revogação Remota
- **Prioridade:** `P1` | **Tamanho:** `P`
- **História:** Como **Administrador da Clínica**, quero visualizar todas as sessões abertas dos funcionários e encerrá-las remotamente, para agir imediatamente em caso de perda de equipamento, desligamento de colaborador ou acesso suspeito.
- **Rastreabilidade:** `RF-AUD-002`
- **Critérios de Aceite:**
  1. Exibe sessões ativas com usuário, data/hora de início, último acesso, IP e navegador/dispositivo.
  2. Ação *Encerrar Sessão* revoga imediatamente a sessão alvo em `user_sessions` (sem derrubar outros dispositivos do mesmo usuário); a ação *Encerrar Todas as Sessões* (ou inativação do usuário) revoga todas as sessões e chama `RevokeRefreshTokens` no Identity Platform (`ADR-0003`), registrando o evento na auditoria.
  3. Cada usuário também pode visualizar e encerrar suas próprias sessões ativas em seu perfil.

---

## `EP-03` — Cadastro de Pacientes e Conformidade LGPD

- **Módulo:** `MOD-PAC`
- **Release:** MVP (Release 1 — Sprint 3)
- **Dependências:** `EP-01`, `EP-02`
- **Objetivo:** Disponibilizar o cadastro central de pacientes com validação de duplicidade, responsáveis legais/financeiros, alertas clínicos em destaque, anexos manuais e gestão de consentimentos LGPD.
- **Requisitos cobertos:** `RF-PAC-001`, `RF-PAC-002`, `RF-PAC-003`, `RF-PAC-005`, `RF-PAC-006`, `RF-PAC-007`, `RF-PAC-008` *(básico)*, `RF-PAC-009`, `RF-PAC-010` *(exportação CSV da listagem no MVP; importação e dados pendentes em R1.5)*, `RN-PAC-001`, `RN-PAC-002`, `RN-PAC-003`, `RN-PAC-004`, `RN-MOD-005`, `RNF-SEG-003`, `RNF-DES-001`.

### `US-03-01` — Ficha Cadastral Completa do Paciente e Pré-Cadastro Rápido
- **Prioridade:** `P0` | **Tamanho:** `M`
- **História:** Como **Recepcionista**, quero cadastrar e atualizar a ficha completa do paciente (ou realizar pré-cadastro rápido com nome e telefone), para registrar atendimentos sem criar atrito no balcão.
- **Rastreabilidade:** `RF-PAC-001`, `RF-LOC-004`, `RN-PAC-001`, `RN-PAC-002`, `RN-LOC-006`
- **Critérios de Aceite:**
  1. Ficha suporta número de prontuário sequencial automático por tenant (gerado atomicamente via `tenant_sequences` sem colisão concorrente), código legado/externo opcional (`external_legacy_code`), nome completo, nome social, documento principal tipado (`national_id_type` + `national_id` validado pelo `CountryPack` ativo — ex.: CPF no `MOD-LOC-BR` — além de `PASSPORT`/`FOREIGN_ID` com normalização `<ISO>:<NUM>` para estrangeiros), documento secundário opcional, nacionalidade (`ISO 3166-1`), data de nascimento, sexo/gênero, telefones/contatos em formato livre, e-mail, endereço em formato postal internacional (com busca de código postal quando suportada pelo `CountryPack`, ex.: CEP), foto, dentista de referência, tags e status (`Ativo`, `Inativo`, `Em Tratamento`, `Abandonou`, `Óbito`), além de rotas diretas (*deep link*) que permitem abrir fichas em nova guia do navegador.
  2. Modo *Pré-cadastro rápido* exige apenas nome completo e telefone/WhatsApp, marcando a ficha com selo de *Cadastro Incompleto* para complementação na recepção.
  3. Edições concorrentes na ficha utilizam controle otimista (`version` + `ETag`/`If-Match` → `412 CONCURRENT_MODIFICATION`), impedindo sobrescrita silenciosa entre recepção e dentista.
  4. Pacientes com histórico de atendimento não podem ser excluídos fisicamente (apenas inativados), respeitando o prazo de guarda legal do `CountryPack` (`CompliancePolicy.RetentionYears` — 20 anos no `MOD-LOC-BR`).

### `US-03-02` — Vínculo de Responsável Legal / Financeiro
- **Prioridade:** `P0` | **Tamanho:** `P`
- **História:** Como **Recepcionista**, quero vincular um responsável legal ou financeiro ao paciente (especialmente para menores de idade), para garantir validade em autorizações clínicas, recibos e exportações fiscais locais.
- **Rastreabilidade:** `RF-PAC-002`, `RN-PAC-001`, `RN-LOC-006`
- **Critérios de Aceite:**
  1. Permite cadastrar dados do responsável (nome, documento tipado `national_id_type`/`national_id` validado pelo `CountryPack`, parentesco, telefone em formato livre) ou vincular a outro paciente já existente na clínica.
  2. Para pacientes abaixo da maioridade civil configurada no `CountryPack` (`CompliancePolicy.AgeOfMajority` — ex.: 18 anos no `MOD-LOC-BR`), o sistema **bloqueia** gravação de consentimento (`patient_consents` exige `guardian_id`) e início de atendimento clínico sem ao menos um responsável legal vinculado (LGPD Art. 14).
  3. Permite indicar qual responsável é o pagador padrão (utilizado automaticamente nos recibos e exportações fiscais `tax_exports` se `MOD-FIN` estiver ativo).

### `US-03-03` — Alertas Clínicos e Administrativos em Destaque
- **Prioridade:** `P0` | **Tamanho:** `P`
- **História:** Como **Cirurgião-Dentista**, quero visualizar alertas críticos (alergias, gestante, uso de anticoagulantes, comorbidades) em destaque no topo da ficha do paciente e no cartão da agenda, para evitar riscos clínicos durante o atendimento.
- **Rastreabilidade:** `RF-PAC-003`
- **Critérios de Aceite:**
  1. Permite cadastrar alertas manuais categorizados (`Alergia`, `Condição Sistêmica`, `Atenção Especial`, `Administrativo`) com severidade visual (`Crítico` em vermelho, `Atenção` em âmbar).
  2. Alertas clínicos críticos aparecem fixos no cabeçalho da ficha do paciente e como ícone de aviso na consulta agendada.
  3. Alertas originados pela anamnese (`MOD-CLIN`) são sincronizados automaticamente nessa barra de destaque.

### `US-03-04` — Busca Rápida de Pacientes, Detecção de Duplicidade, Exportação Cadastral e Mesclagem Segura
- **Prioridade:** `P0` | **Tamanho:** `M`
- **História:** Como **Recepcionista ou Administrador**, quero localizar pacientes em menos de 1 segundo por nome, documento de identificação, telefone ou nº do prontuário, exportar a listagem filtrada com auditoria, ser alertado sobre possíveis cadastros duplicados e poder mesclar fichas duplicadas com auditoria, para evitar fragmentação de prontuários.
- **Rastreabilidade:** `RF-PAC-005`, `RF-PAC-010`, `RN-PAC-004`, `RN-LOC-006`, `RNF-DES-001`
- **Critérios de Aceite:**
  1. Busca incremental (ignora acentos e formatação de documento/telefone, cobrindo também `external_legacy_code`) responde em ≤ 300 ms em bases volumosas com paginação, oferecendo também exportação CSV da listagem filtrada (somente com permissão RBAC `patients:records:export`, liberada em `READ_ONLY`, com sanitização contra *CSV Formula Injection*, *rate limiting* e evento `PATIENT_LIST_EXPORT` em `audit_logs` desde o MVP — `RF-PAC-010`, `RN-PAC-004`).
  2. Ao informar `(national_id_type, national_id_normalized)` já cadastrado no tenant (incluindo `<ISO>:<NUM>` para passaportes estrangeiros), o sistema bloqueia duplicidade (`409 DUPLICATE_NATIONAL_ID`) e oferece atalho direto para abrir a ficha existente.
  3. Ao detectar mesmo nome + data de nascimento, exibe alerta de possível duplicidade antes de confirmar o salvamento.
  4. Perfil Administrador pode executar **mesclagem segura e auditada (`POST /api/v1/patients/merge`)** transferindo vínculos clínicos, agenda e financeiros do paciente duplicado para o principal e registrando `merged_into_patient_id` sem exclusão física.

### `US-03-05` — Anexos Gerais com Pastas Multi-Nível na Galeria, Consentimentos LGPD e Exportação do Prontuário/Dossiê
- **Prioridade:** `P1` | **Tamanho:** `M`
- **História:** Como **Recepcionista, Dentista ou Administrador**, quero anexar documentos/exames externos organizados em pastas multi-nível na ficha do paciente (respeitando a cota de armazenamento), registrar o aceite dos termos de privacidade (LGPD) e exportar o dossiê completo do prontuário quando solicitado pelo titular, para centralizar a documentação com conformidade legal.
- **Rastreabilidade:** `RF-PAC-006`, `RF-PAC-007`, `RF-PAC-008`, `RF-PAC-009`, `RN-PAC-003`, `RN-MOD-004`, `RN-MOD-005`, `RNF-SEG-002`, `RNF-SEG-003`
- **Critérios de Aceite:**
  1. Permite upload seguro em 2 fases (armazenamento criptografado em repouso no GCS) de arquivos PDF, JPEG e PNG com categoria (*Documento Pessoal*, *Exame Externo*, *Termo Assinado*, *Outros*), **organização opcional em pastas multi-nível** na galeria do paciente (`parent_folder_id` com prevenção de ciclos, `folder_id`, busca por nome de arquivo/pasta, e **dupla confirmação obrigatória** ao excluir pasta que contenha arquivos: 1ª exibindo que uma pasta com `X` arquivos será excluída e 2ª confirmando novamente que os arquivos serão excluídos junto com a pasta — `RN-PAC-003`) e validação da cota `max_storage_bytes` do plano (`403 PLAN_LIMIT_EXCEEDED` ao exceder).
  2. Registra consentimentos datados e versionados: *Termo de Privacidade LGPD*, *Autorização de Uso de Imagem* (opcional) e *Opt-in de Comunicação*.
  3. Exibe linha do tempo básica das visitas, anexos e marcos registrados, adaptada às permissões do perfil do usuário.
  4. Disponibiliza `POST /api/v1/patients/{id}/export` (liberado inclusive em `READ_ONLY` — `RN-MOD-004`, com *rate limiting* e auditoria `PATIENT_EXPORT`/`DOCUMENT_DOWNLOAD`) para gerar assincronamente via contribuidores plugáveis (`PatientExportContributor`) o pacote ZIP exportável contendo `patient_bundle.json` (formato aberto estruturado), resumo PDF, anexos e documentos emitidos, entregue via Signed URL temporária (`RF-PAC-009`, `RNF-SEG-003`).

---

## `EP-04` — Calendário por Dentista/Global e Gestão de Consultas

- **Módulo:** `MOD-AGE`
- **Release:** MVP (Release 1 — Sprints 4 e 5)
- **Dependências:** `EP-01`, `EP-02`, `EP-03` *(integração opcional com `EP-05`, `EP-06` e `EP-08`)*
- **Objetivo:** Entregar uma agenda rápida, confiável e intuitiva — com visão individual por dentista e visão global consolidada da clínica — cobrindo todo o ciclo de vida da consulta até o checkout adaptativo.
- **Requisitos cobertos:** `RF-AGE-001` a `RF-AGE-006`, `RF-CON-001`, `RF-CON-003`, `RF-CON-005`, `RF-CON-006`, `RN-AGE-001`, `RN-AGE-002`, `RN-AGE-003`, `RNF-USA-002`.

### `US-04-01` — Escala de Atendimento por Dentista, Bloqueios, Compromissos e Lembretes
- **Prioridade:** `P0` | **Tamanho:** `M`
- **História:** Como **Administrador ou Dentista**, quero configurar a escala semanal de atendimento de cada dentista (dias, turnos, sala preferencial) e criar bloqueios de agenda, compromissos administrativos ou lembretes internos sem paciente, para que a recepção visualize claramente os horários realmente disponíveis.
- **Rastreabilidade:** `RF-AGE-003`, `RF-AGE-004`, `RN-AGE-003`
- **Critérios de Aceite:**
  1. Permite definir turnos recorrentes por dia da semana e exceções pontuais (folgas, férias, horários extras) por dentista.
  2. Permite criar bloqueios pontuais ou recorrentes (`BLOCK`), **compromissos administrativos bloqueantes** (`COMMITMENT`, `is_blocking = true`) e **lembretes internos não-bloqueantes** (`COMMITMENT`, `is_blocking = false`, sem impedir novos agendamentos no horário — `RN-AGE-003`), com `title` opcional (pré-preenchível como sugestão em compromissos), por dentista, por sala ou globais para toda a clínica (respeitando feriados de `RF-CLI-005`).
  3. Horários bloqueados ou fora da escala aparecem visualmente sombreados na grade da agenda, enquanto compromissos administrativos e lembretes não-bloqueantes exibem identificação visual distinta de consultas clínicas.

### `US-04-02` — Calendário Individual por Dentista
- **Prioridade:** `P0` | **Tamanho:** `M`
- **História:** Como **Cirurgião-Dentista**, quero visualizar minha agenda individual nos modos Dia, Semana, Semana Útil, Mês e Lista, para acompanhar rapidamente meus atendimentos e horários livres.
- **Rastreabilidade:** `RF-AGE-001`, `RF-AGE-004`, `RN-AGE-001`
- **Critérios de Aceite:**
  1. Alternância fluida entre visualizações *Dia*, *Semana*, *Semana Útil*, *Mês* e *Lista*, destacando o horário atual.
  2. Dentista com escopo RBAC `Apenas Próprios` visualiza exclusivamente sua agenda; perfis autorizados podem alternar entre dentistas.
  3. Cada cartão exibe paciente, horário, tipo/procedimento previsto, indicador de status e selo de alerta clínico quando houver; no histórico de consultas da ficha do paciente, disponibiliza atalho **"Ver na agenda"** saltando diretamente para a data/horário da consulta.

### `US-04-03` — Calendário Global da Clínica (Visão Lado a Lado)
- **Prioridade:** `P0` | **Tamanho:** `G`
- **História:** Como **Recepcionista**, quero visualizar a agenda global da clínica com colunas lado a lado por dentista ou por sala/cadeira no mesmo dia, para encontrar encaixes e horários livres entre múltiplos profissionais rapidamente.
- **Rastreabilidade:** `RF-AGE-002`, `RN-AGE-001`
- **Critérios de Aceite:**
  1. Exibe colunas simultâneas configuráveis por **Dentistas selecionados** ou por **Salas/Cadeiras** no modo Dia.
  2. Oferece filtros por especialidade, dentista, sala e status da consulta.
  3. Mantém desempenho responsivo e legibilidade em monitores desktop/web e navegação adaptada em telas menores (`RNF-USA-001`).

### `US-04-04` — Marcação Rápida, Detecção de Conflitos e Drag-and-Drop
- **Prioridade:** `P0` | **Tamanho:** `G`
- **História:** Como **Recepcionista**, quero agendar consultas em poucos cliques (inclusive com pré-cadastro rápido de paciente) e reagendar arrastando ou redimensionando diretamente no calendário, com proteção contra conflitos de horário, para agilizar o atendimento telefônico e presencial.
- **Rastreabilidade:** `RF-AGE-005`, `RF-AGE-006`, `RF-CON-001`, `RNF-USA-002`
- **Critérios de Aceite:**
  1. Fluxo de agendamento rápido concluível em ≤ 30 segundos ao clicar em um slot vazio.
  2. Quando `MOD-SERV` estiver ativo, permite selecionar procedimentos previstos somando automaticamente a duração sugerida; quando desativado, aceita descrição livre e duração manual.
  3. Impede sobreposição acidental para o mesmo dentista, sala/cadeira ou paciente; permite *encaixe autorizado* apenas para perfis com permissão explícita, com destaque visual.
  4. Drag-and-drop para mover horário/dentista e redimensionamento de duração solicitam confirmação e validam conflitos no backend.

### `US-04-05` — Ciclo de Vida da Consulta, Sala de Espera e Gestão de Faltas/Cancelamentos
- **Prioridade:** `P0` | **Tamanho:** `M`
- **História:** Como **Recepcionista e Dentista**, quero acompanhar o status da consulta (confirmada, check-in na sala de espera, em atendimento, finalizada, faltou, cancelada, remarcada) e o tempo de espera em tempo real, para reduzir atrasos e controlar índices de no-show.
- **Rastreabilidade:** `RF-CON-003`, `RF-CON-005`, `RN-AGE-002`
- **Critérios de Aceite:**
  1. Implementa transições válidas da máquina de estados da consulta (`Agendada`, `Confirmada`, `Aguardando`, `EmAtendimento`, `Finalizada`, `Faltou`, `Cancelada`, `Remarcada`), incluindo reversão auditada saindo de `EmAtendimento` (`→ Aguardando` ou `→ Cancelada`) com justificativa obrigatória e bloqueio caso já exista evolução assinada.
  2. Painel de **Sala de Espera** lista pacientes com status `Aguardando`, mostrando horário agendado, check-in e cronômetro de espera com destaque visual ao exceder limite configurável (ex.: 15 min).
  3. Cancelamento ou remarcação exige motivo padronizado, vincula a nova consulta à original e atualiza o histórico de faltas do paciente.
  4. Carimbos automáticos de `check-in`, `início` e `término` calculam tempo de espera e duração real do atendimento.

### `US-04-06` — Encerramento da Consulta (Checkout Adaptativo aos Módulos Ativos)
- **Prioridade:** `P1` | **Tamanho:** `P`
- **História:** Como **Dentista ou Recepcionista**, quero encerrar a consulta com atalhos inteligentes para os próximos passos (retorno, evolução clínica e recebimento financeiro somente quando habilitado), para manter um fluxo contínuo sem telas desnecessárias.
- **Rastreabilidade:** `RF-CON-006`, `RN-MOD-001`
- **Critérios de Aceite:**
  1. Ao finalizar a consulta, registra horário real de término e oferece atalho opcional para agendar retorno.
  2. Se `MOD-CLIN` estiver ativo, oferece atalho direto para abrir/assinar a evolução clínica da consulta.
  3. Se `MOD-FIN` estiver ativo e o usuário tiver permissão, exibe botão *Registrar Recebimento*; se `MOD-FIN` estiver desativado, o checkout conclui imediatamente sem qualquer referência financeira.
