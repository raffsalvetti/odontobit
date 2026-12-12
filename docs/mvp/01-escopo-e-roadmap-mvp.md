# 01 — Escopo do MVP, Critérios de Corte e Roadmap

## 1. Estratégia e Tese do MVP

A especificação funcional completa do **OdontoBit** abrange 17 módulos (incluindo o esboço conceitual de `MOD-IA` para R4+ e o pacote de localização Brasil `MOD-LOC-BR`, da família extensível `MOD-LOC-<ISO>` — `ADR-0008`) e cobre desde o dentista autônomo até redes multi-unidade em qualquer nacionalidade, com integração de hardware de raio-X e faturamento de convênios. Tentar lançar todo esse escopo em uma única entrega elevaria drasticamente o *time-to-market* e o risco técnico (principalmente por dependências externas de prefeituras para NFS-e, operadoras para TISS e SDKs proprietários de sensores).

O **escopo ideal do MVP (Release 1)** é desenhado para validar simultaneamente **três hipóteses críticas**:

1. **Hipótese de Valor Clínico-Operacional:** um dentista autônomo ou pequeno consultório consegue rodar 100% da sua rotina diária (agendar por dentista/cadeira, cadastrar pacientes e armazenar imagens, registrar anamnese com templates/evolução/odontograma, emitir orçamentos, receitas, atestados, declarações e solicitações de exames) com agilidade superior a planilhas ou sistemas legados.
2. **Hipótese de Controle Financeiro e Relatórios Práticos:** consultórios conseguem controlar recebimentos básicos, contas a pagar/receber, recibos e consultar relatórios operacionais imediatos (como a lista de pacientes atendidos por data) sem atrito, enquanto obrigações fiscais especializadas (**Carnê-Leão**, DMED e NFS-e) entram organizadamente nas releases seguintes.
3. **Hipótese Arquitetural de Modularidade e Cotas Parametrizáveis:** a arquitetura baseada em *Entitlements / Feature Flags* e `plan_limits_json` permite ativar e desativar módulos opcionais (com destaque para `MOD-FIN` e `MOD-SERV`) sem quebrar fluxos centrais, validando o modelo comercial de 4 planos (*Individual*, *Essencial*, *Clínica*, *Corporativo*), *add-ons* e expansão elástica de cotas desde a primeira release.

---

## 2. Matriz de Corte: O que Entra vs. O que Fica para Pós-MVP

| Módulo | Status no MVP | Escopo INCLUÍDO no MVP (Release 1) | Escopo ADIADO para Pós-MVP (Releases 2–4) |
| :--- | :---: | :--- | :--- |
| `MOD-CORE` | **Completo (Base)** | Multi-tenancy, engine de *Entitlements/Feature Flags*, limites comerciais parametrizáveis (`plan_limits_json` com `max_active_dentists`, `max_active_users`, `max_units`, `max_storage_bytes` e suporte opcional a `max_patients`/`max_files`) + downgrade seguro (`RN-MOD-005`), aceite versionado de Termos/DPA (`RN-MOD-006`), `cmd/admin-cli` operacional, motor de localização agnóstico (`GENERIC` + `CountryPack`, alternância regional pelo Admin), cadastro da clínica (Individual/Organização, branding, jornada, salas), usuários/dentistas (`INVITED → ACTIVE`, reenvio de convite, licença profissional localizada), RBAC granular + escopo de dados, sigilo clínico, login seguro, sessões ativas e log de autenticação. | Trial self-service de 7 dias sem cartão com onboarding em 2 etapas na landing page (`RF-MOD-010`, `RN-MOD-007`), catálogo editável de planos e pacotes de expansão elástica self-service (`RF-MOD-008`, `RF-MOD-009`), restrição de janela de acesso/IP (`RF-USR-006`), exceções temporárias (`RF-PER-006`), período de trial automático por módulo (`RF-MOD-007`), MFA TOTP obrigatório (inicialmente opcional/e-mail), painel web de backoffice SaaS. |
| `MOD-LOC-BR` | **Incluso Automático (País)** | Primeiro pacote da família `MOD-LOC-<ISO>` (`ADR-0008`), incluso em todos os planos e pré-selecionado por idioma na landing page (alternável no Manager): validações CPF/CNPJ/CRO-UF/CEP-IBGE, catálogo TUSS (`procedure_reference_catalog`), receituário 2 vias ANVISA e retenção legal 20 anos (LGPD/CFO). | Extensões brasileiras das Releases 2–3: exportador `br-carne-leao` (`tax_exports` — incluso no plano *Essencial* / add-on no *Individual*) e `br-dmed` (`RF-IR-001` a `RF-IR-005`), assinatura ICP-Brasil A1/A3 (`RF-DOC-008`), gateway NFS-e/NF-e (`MOD-FISC`), guias/lotes TISS (`MOD-CONV`) e novos pacotes `MOD-LOC-<ISO>` para outros países. |
| `MOD-PAC` | **Completo (Base)** | Ficha cadastral completa (cadastro manual via Manager, documentos tipados via `CountryPack` + `PASSPORT`/`FOREIGN_ID`), responsável legal/financeiro, alertas clínicos em destaque, busca rápida + alerta de duplicidade, anexos gerais (upload manual com cota de storage), registro de consentimentos de privacidade (LGPD/Global) e **exportação do prontuário/dossiê do paciente (`RF-PAC-009`)**. | Importador *self-service* em massa via CSV na UI (caso uma clínica piloto precise pontualmente de migração, utiliza-se utilitário cliente autenticado pela própria clínica contra `POST /api/v1/patients`, sem privilégio de Superadmin), mesclagem assistida avançada de duplicidades, linha do tempo cross-módulo completa (`RF-PAC-008` parcial no MVP), vínculo de carteirinha de convênio (`RF-PAC-004` entra com `MOD-CONV`). |
| `MOD-AGE` | **Core Completo** | Calendário individual por dentista e visão global lado a lado da clínica, escala/bloqueios, detecção de conflitos, marcação rápida, sala de espera com tempo decorrido, máquina de estados completa (`Agendada` → `Finalizada`/`Faltou`/`Cancelada`/`Remarcada`) e checkout adaptativo aos módulos ativos. | Consultas recorrentes/séries (`RF-CON-002`), lista de espera inteligente (`RF-CON-004`), cores avançadas por múltiplos critérios (`RF-AGE-007`), autoagendamento online público (`RF-CON-007`). |
| `MOD-SERV` | **Fatiado (Essencial)** | Catálogo de consultas, procedimentos e exames (códigos próprios ou `procedure_reference_catalog` do país, ex.: TUSS no `MOD-LOC-BR`, especialidade, duração padrão e escopo anatômico) e **1 tabela de preço particular vigente** na moeda da unidade. | Múltiplas tabelas particulares simultâneas, reajuste/importação em massa (`RF-SRV-005`), ficha técnica de insumos (`RF-SRV-006`), comissão por procedimento (`RF-SRV-007`). |
| `MOD-CLIN` | **Fatiado (Essencial)** | Anamnese configurável (com templates e alertas automáticos), odontograma interativo FDI (permanente/decídua, dente/face), evolução clínica imutável pós-assinatura (com adendos), orçamento/plano de tratamento com aprovação e **emissão/impressão PDF (A4/A5/Letter/Half-Letter/timbrado conforme `CountryPack`) de receitas simples, prescrição controlada local (2 vias ANVISA no `MOD-LOC-BR`), atestados (CID-10 ético), solicitações de exames e declarações** com kits favoritos e histórico imutável. | Preenchimento remoto de anamnese pelo paciente (`RF-CLN-002`), editor livre avançado de TCLE e modelos de contratos integrados ao orçamento (`RF-DOC-006`, `RF-DOC-011`), assinatura digital qualificada (`RF-DOC-008`), periodontograma, ficha ortodôntica, faceograma HOF e controle de ciclos de alinhadores (`RF-CLN-008`, `RF-CLN-009`). |
| `MOD-FIN` | **Opcional no MVP (Controle Básico)** | **Ativável/desativável por tenant e 100% agnóstico de país.** Contas/caixas multi-moeda, plano de contas odontológico, contas a receber/pagar básicas, registro de recebimentos com emissão de Recibo Odontológico, estorno auditado e Livro Caixa diário/mensal. | Engine genérica `tax_exports` + **Carnê-Leão Web** (`RF-IR-001` a `RF-IR-004` — plano *Essencial* / add-on no *Individual*), **DMED** (`RF-IR-005`), **cobrança digital via PSP** — PIX dinâmico/Boleto/Link (`RF-FIN-013`), abertura/fechamento formal de caixa de balcão (`RF-FIN-004`), taxas automáticas MDR/parcelamento avançado, fluxo de caixa projetado + DRE (`RF-FIN-010`), conciliação OFX (`RF-FIN-011`) e comissionamento/repasse de dentistas (`RF-FIN-012`). |
| `MOD-REL` | **Fatiado (Essencial)** | Dashboard inicial adaptativo ao perfil e módulos ativos + relatórios essenciais (incluindo **Lista de Pacientes Atendidos por Data**, Agenda/Faltas, Produção/Orçamentos, Livro Caixa/Recebimentos se `MOD-FIN` ativo, e Log de Acessos) com filtros de período e exportação CSV/PDF. | Metas de vendas e faturamento (`RF-REL-005`), relatórios agendados por e-mail (`RF-REL-004`), exportação XLSX estilizada avançada, BI consolidado multi-unidade e relatórios de módulos Pós-MVP. |
| `MOD-CRM` | **Pós-MVP (R2)** | *Não incluso* (degradação graciosa: confirmação manual na agenda). | Funil de leads, follow-up de orçamentos, lembretes/confirmação automática WhatsApp/SMS/E-mail, recall preventivo, programa de indicações (`RF-CRM-010`), NPS, campanhas e régua de cobrança. |
| `MOD-AUD` | **Pós-MVP (R2)** | *Apenas logs básicos de autenticação e sessões do `MOD-CORE` + logs críticos mínimos de estorno/módulos.* | Trilha CRUD completa com diff antes/depois, auditoria de leitura de prontuários (`RF-AUD-005`), alertas de anomalia e dossiê LGPD automatizado. |
| `MOD-FISC` | **Pós-MVP (R3)** | *Não incluso* (recibo simples via `MOD-FIN`). | Certificado A1, gateway NFS-e (individual/lote/cancelamento/envio), importação XML NF-e de fornecedores e manifestação do destinatário. |
| `MOD-CONV` | **Pós-MVP (R3)** | *Não incluso* (atendimentos particulares no MVP). | Operadoras/planos ANS, tabelas por plano/TUSS, guias TISS (GTO/SP-SADT), lotes XML TISS, controle de glosas e recursos. |
| `MOD-EST` | **Pós-MVP (R3)** | *Não incluso.* | Materiais de consumo, lotes/validades FEFO, registro ANVISA, múltiplos locais, baixa automática, compras, balanço e inventário patrimonial/manutenções. |
| `MOD-PROT` | **Pós-MVP (R3)** | *Não incluso.* | Laboratórios parceiros, OS protética e rastreamento de envios/retornos com alerta na agenda. |
| `MOD-PER` | **Pós-MVP (R4)** | *Não incluso* (imagens entram como anexos manuais no `MOD-PAC`). | *OdontoBit Device Bridge*, gerenciador de drivers/plugins (Raio-X TWAIN/WIA/DICOM/SDK, câmeras UVC, scanners 3D, impressoras), visualizador odontológico, marcação opcional de dentes na imagem + título/texto explicativo e fila offline. |
| `MOD-MULTI` | **Pós-MVP (R4)** | *Estrutura de dados já preparada com `unit_id` (1 unidade padrão por tenant).* | Gestão completa de múltiplas unidades/filiais, compartilhamento configurável de pacientes e consolidação gerencial. |
| `MOD-IA` | **Pós-MVP (R4+ · Stub)** | *Não incluso.* | Esboço conceitual (`09-inteligencia-artificial.md`): assistente IA por voz para prontuário, secretária IA (CRM/Agenda) e governança de consumo/privacidade como add-on pago à parte. |

---

## 3. Roadmap de Releases e Sequenciamento de Sprints

```mermaid
flowchart LR
    R1["Release 1 — MVP<br/>Sprints 1 a 8 (16 semanas)<br/>EP-01 a EP-09<br/>Planos: Individual e Essencial"]
    R2["Release 2 — Crescimento<br/>Sprints 9 a 14<br/>EP-10, EP-11, EP-12, EP-17 (Auditoria)<br/>CRM, Contratos, HOF, PSP, Repasses, Carnê-Leão/DMED"]
    R3["Release 3 — Clínicas & Fiscal<br/>Sprints 15 a 20<br/>EP-13, EP-14, EP-15<br/>NFS-e/NF-e, Convênios TISS, Estoque e Prótese"]
    R4["Release 4+ — Hardware, Redes & IA<br/>Sprints 21+<br/>EP-16, EP-17 (Cotas/Multi-Unidade/BI), EP-18 (MOD-IA)<br/>Device Bridge/Raio-X, Multi-Unidade e IA"]

    R1 --> R2 --> R3 --> R4
```

### Sequência Sugerida de Sprints do MVP (Sprints de 2 semanas)

| Sprint | Foco Principal | Épicos / Histórias Chave | Incremento Entregável (Demo) |
| :---: | :--- | :--- | :--- |
| **Sprint 1** | Fundação técnica, ambiente local, localização núcleo, autenticação e modularidade | `EP-01` (`US-01-01` a `US-01-03`, `US-01-05` — parte `a` local/CI, `US-01-06`), `EP-02` (`US-02-01` — parte `a` perfil/branding base, `US-02-04`) | Ambiente dev local (`docker-compose` + emuladores/Mailpit, custo zero de nuvem), pipeline CI (validação/testes/migrations locais/OpenAPI), `cmd/admin-cli` (OIDC/IAM), provisionamento de tenant (Termos/DPA, limites, `tenant_sequences`, `country_code`/`locale`/`currency_code`), interface núcleo `CountryPack` (`GENERIC` + `MOD-LOC-BR` base incluindo `ValidateClinicMetadata`; capacidades ISP entram de forma faseada nas Sprints 2, 7 e 8), login seguro (`INVITED → ACTIVE`), engine de *feature flags* (API + Flutter) e cadastro institucional da clínica com upload seguro de logomarca em 2 fases (`US-02-01a`). *(Lookup postal CEP+IBGE e recorte/redimensionamento de logomarca entram na `US-02-01b` — Sprint 2; suíte E2E clínica com `MOD-FIN` e `MOD-SERV` desativados de `US-01-03` AC-3, bem como CD/promoção, IaC GCP Piloto/Produção + backups/PITR, restore em staging, Resend e alertas de `US-01-05b`, fecham na Sprint 8.)* |
| **Sprint 2** | Clínica completa, usuários, RBAC e acessos | `EP-01` (`US-01-04`), `EP-02` (`US-02-01` — parte `b` lookup postal e recorte/redimensionamento de logomarca, `US-02-02`, `US-02-03`, `US-02-05` a `US-02-07`) | Auto-preenchimento de endereço via `PostalLookupProvider` (CEP + código IBGE em `GET /api/v1/localization/postal-lookup`) e recorte/redimensionamento automático de logomarca (`US-02-01b`), gestão de jornada/salas, ocultação operacional de módulos, equipe/dentistas (CRO + `MetadataSchemaValidator` para `dentist_profiles`), matriz RBAC funcional com sigilo clínico, log de acessos e revogação de sessão. |
| **Sprint 3** | Pacientes e Catálogo de Serviços | `EP-03` (`US-03-01` a `US-03-05`), `EP-05` (`US-05-01` a `US-05-03`) | Ficha 360° de paciente com alertas críticos/LGPD/anexos e catálogo de procedimentos/exames (TUSS) com tabela particular. |
| **Sprint 4** | Calendário Individual/Global e Agendamento | `EP-04` (`US-04-01` a `US-04-04`) | Agenda individual e visão global lado a lado da clínica, bloqueios, validação de conflitos e marcação rápida. |
| **Sprint 5** | Ciclo da Consulta, Sala de Espera e Prontuário (Parte 1) | `EP-04` (`US-04-05`, `US-04-06`), `EP-06` (`US-06-01`, `US-06-02`) | Sala de espera em tempo real, checkout adaptativo, anamnese configurável (com alertas) e evolução clínica imutável. |
| **Sprint 6** | Odontograma, Orçamentos e Documentos Clínicos (Parte 1) | `EP-06` (`US-06-03`, `US-06-04`), `EP-07` (`US-07-01`, `US-07-02`) | Odontograma FDI interativo, planos de tratamento/orçamentos aprovados e emissão de receitas (simples e controle especial 2 vias). |
| **Sprint 7** | Documentos Clínicos (Parte 2) e Financeiro Básico | `EP-07` (`US-07-03` a `US-07-05`), `EP-08` (`US-08-01` a `US-08-03`) | Atestados (CID-10 ético), solicitações de exames, declarações, contas/caixas, contas a receber/pagar e recibo odontológico. |
| **Sprint 8** | Livro Caixa, Relatórios Essenciais, Implantação Staging/Piloto e Hardening MVP | `EP-01` (`US-01-05` — parte `b` nuvem/staging), `EP-08` (`US-08-04`), `EP-09` (`US-09-01`, `US-09-02`) | Livro caixa diário/mensal, dashboard e relatórios essenciais (incluindo lista de pacientes atendidos por data), bateria E2E de degradação modular do fluxo completo (*Cadastrar Paciente → Agendar → Atender → Finalizar Consulta*) com `MOD-FIN` e `MOD-SERV` desativados (fechamento de `US-01-03` AC-3) e **implantação em ambiente staging/piloto GCP (`US-01-05b`)**: CD/promoção com migrations, perfis IaC (Piloto/Staging vs. Produção HA) + backups AES-256/PITR (`RPO ≤ 15 min`, `RTO ≤ 2h`), validação do procedimento de restauração em staging, adaptador `Mailer` Resend (SPF/DKIM/DMARC) e alertas de disponibilidade/auditoria (`RN-AUD-003`). |

---

## 4. Critérios de Pronto (DoR / DoD) e Métricas de Sucesso do MVP

### Definition of Ready (DoR) — Antes de puxar uma História para a Sprint
- Referência clara aos `RF-*`, `RN-*` e `RNF-*` aplicáveis.
- Critérios de aceite escritos e revisados (incluindo comportamento com módulos opcionais desativados, quando aplicável).
- Permissões RBAC necessárias mapeadas (`módulo:recurso:ação` + escopo).
- Contratos de API e protótipo/fluxo de tela definidos.

### Definition of Done (DoD) — Para considerar uma História concluída
- Implementação concluída no backend (`services/api`) e frontend (`apps/manager`) com isolamento estrito por `tenant_id` (`RNF-SEG-001`).
- Autorização RBAC validada no backend (*deny-by-default*, `RN-PER-003`) e refletida na UI.
- Testes automatizados passando (unitários + integração), cobrindo o cenário com módulo integrado **ativo e desativado** (`RNF-ARQ-001`).
- Mensagens e textos de interface em `pt-BR` externalizados para *i18n* (`RNF-USA-003`).
- Eventos críticos registrados em auditoria (`MOD-CORE` / `MOD-AUD`) sem vazamento de dados sensíveis em logs.

### Métricas de Validação do MVP (Piloto com 5–10 Consultórios)
- **Agilidade operacional:** tempo médio de agendamento rápido ≤ 30 segundos (`RNF-USA-002`).
- **Adoção diária:** ≥ 80% das consultas do consultório piloto gerenciadas integralmente na agenda e prontuário por 4 semanas consecutivas.
- **Controle financeiro e relatórios operacionais:** 100% dos recebimentos registrados geram recibo numerado e conferem com o Livro Caixa e com o relatório de pacientes atendidos por data sem divergência.
- **Prova modular:** ao menos 1 consultório piloto operando com `MOD-FIN` desativado sem nenhum erro de interface, rota ou fluxo clínico.
