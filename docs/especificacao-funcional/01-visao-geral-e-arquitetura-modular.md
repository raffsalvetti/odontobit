# 01 — Visão Geral e Arquitetura Modular

## 1. Propósito do Documento

Esta especificação define os requisitos funcionais, regras de negócio, fluxos operacionais e o modelo de modularização do sistema **OdontoBit** — uma plataforma integrada para gestão de consultas, relacionamento com pacientes (CRM), prontuário eletrônico, gestão de serviços/convênios, inventário, periféricos clínicos e gestão financeira/fiscal voltada para profissionais de odontologia, consultórios e clínicas de pequeno, médio e grande porte.

---

## 2. Visão do Produto e Objetivos de Negócio

O OdontoBit foi concebido para atender desde o **cirurgião-dentista autônomo** (Pessoa Física, que precisa de agenda simples, prontuário, receituário e livro caixa para o Carnê-Leão) até **clínicas multidisciplinares e redes** (Pessoa Jurídica, com múltiplos dentistas, cadeiras, convênios, estoque, emissão de NFS-e, CRM ativo e periféricos de imagem integrados).

### Objetivos principais
1. **Modularidade real (plug-and-play comercial):** permitir que cada clínica contrate e ative apenas os módulos de que necessita, sem que a ausência de módulos opcionais prejudique a usabilidade, a estabilidade ou os fluxos essenciais.
2. **Centralidade no paciente e no atendimento:** unificar agenda, histórico clínico, imagens, documentos e comunicação em uma visão 360° do paciente.
3. **Conformidade regulatória brasileira:** aderência à **LGPD** (Lei 13.709/2018), às normas do **CFO** (Conselho Federal de Odontologia — guarda de prontuários e receituário), ao padrão **TISS/TUSS** da **ANS**, à **ANVISA** (rastreabilidade de lotes de insumos) e às obrigações fiscais (**Carnê-Leão/Receita Federal**, **DMED** e **NFS-e**).
4. **Rastreabilidade e segurança:** controle granular de acesso por funcionalidade (RBAC) e trilha de auditoria imutável de todas as operações críticas.
5. **Independência de plataforma:** experiência consistente em desktop (Windows, Linux, macOS — essencial para periféricos locais), web e dispositivos móveis.

---

## 3. Personas e Atores do Sistema

| Persona | Perfil Típico | Principais Necessidades |
| :--- | :--- | :--- |
| **Administrador da Clínica / Sócio** | Gestor ou proprietário | Configurar a clínica, gerenciar usuários/permissões, acompanhar indicadores financeiros, auditoria, relatórios gerenciais e gestão da assinatura/módulos. |
| **Cirurgião-Dentista (Autônomo ou Parceiro)** | Profissional clínico (CRO) | Consultar sua agenda, registrar anamnese/odontograma/evolução, emitir receitas e atestados, capturar imagens de raio-X, acompanhar seus procedimentos e comissões/livro caixa. |
| **Recepcionista / Secretária** | Atendimento de balcão | Cadastrar pacientes, agendar/confirmar/remarcar consultas na agenda global, gerenciar sala de espera, receber pagamentos (se habilitado) e operar follow-ups de CRM. |
| **Auxiliar / Técnico em Saúde Bucal (ASB/TSB)** | Apoio clínico | Preparar sala/materiais, dar baixa em insumos, auxiliar na captura de imagens de periféricos e atualizar status do paciente na sala de espera. |
| **Gestor Financeiro / Faturista** | Backoffice administrativo | Operar livro caixa, contas a pagar/receber, repasses a dentistas, faturamento de convênios (TISS/glosas), emissão de NFS-e e exportação contábil/Carnê-Leão. |
| **Estoquista / Comprador** | Operações / Suprimentos | Controlar inventário, lotes/validades, alertas de reposição, compras e entrada de notas fiscais de fornecedores. |
| **Paciente (Ator Externo)** | Cliente final | Receber lembretes/confirmações, preencher anamnese prévia online, receber documentos/NFS-e e (opcionalmente) solicitar agendamentos. |
| **Administrador SaaS (Superadmin)** | Operador da plataforma | Provisionar tenants (clínicas), configurar planos comerciais, habilitar/desabilitar módulos por contrato e monitorar saúde da plataforma. |

---

## 4. Arquitetura Modular e Modelo de Planos

O sistema é estruturado em **Módulos Funcionais Desacoplados**. Cada módulo possui fronteiras bem definidas, contratos de integração via eventos/interfaces internas e controles de habilitação (*Feature Flags* / *Entitlements*) gerenciados por assinatura/tenant.

### 4.1. Catálogo de Módulos

| Código | Módulo | Categoria | Descrição Resumida |
| :--- | :--- | :--- | :--- |
| `MOD-CORE` | **Núcleo do Sistema** | Obrigatório (Base) | Cadastro da clínica/consultório, usuários, autenticação, RBAC por funcionalidade, configurações gerais e gestão da assinatura. |
| `MOD-PAC` | **Pacientes & Prontuário Básico** | Obrigatório (Base) | Cadastro de pacientes, ficha cadastral, histórico de visitas, anexos básicos e consentimento LGPD. |
| `MOD-AGE` | **Agenda & Gestão de Consultas** | Obrigatório (Base) | Calendário individual por dentista e global da clínica, marcação, confirmação, sala de espera e ciclo de vida das consultas. |
| `MOD-CLIN` | **Prontuário Clínico Avançado & Documentos** | Opcional | Anamnese digital configurável, odontograma interativo, planos de tratamento/orçamentos, impressão de receitas, atestados, solicitações de exames, declarações e TCLE. |
| `MOD-SERV` | **Catálogo de Serviços & Tabelas de Preços** | Opcional | Cadastro de procedimentos, exames e consultas (TUSS), tabelas de preços particulares com vigência e duração padrão. |
| `MOD-CONV` | **Planos Odontológicos & Convênios (TISS)** | Opcional | Cadastro de operadoras/planos, tabela de preços por plano/procedimento, guias TISS, faturamento em lote e gestão de glosas. |
| `MOD-CRM` | **CRM & Relacionamento com Pacientes** | Opcional | Funil de captação/orçamentos, lembretes automáticos (WhatsApp/SMS/E-mail), recall preventivo, pesquisas NPS e campanhas segmentadas. |
| `MOD-FIN` | **Gestão Financeira & Livro Caixa** | Opcional | Livro caixa, contas a pagar/receber, fluxo de caixa, parcelamento, fechamento de caixa, comissões/repasses e exportação **Carnê-Leão / DMED**. |
| `MOD-FISC` | **Integração Fiscal (NFS-e / NF-e)** | Opcional | Emissão de NFS-e (prefeituras / padrão nacional), emissão de recibos fiscais e importação de XML de NF-e de fornecedores. |
| `MOD-EST` | **Inventário & Materiais de Consumo** | Opcional | Gestão de equipamentos/patrimônio, materiais de consumo, controle de lotes/validades, fornecedores, compras e baixa automática por procedimento. |
| `MOD-PROT` | **Gestão de Laboratório de Prótese** | Opcional | Controle de ordens de serviço protéticas, envio/retorno de peças, prazos de entrega e custos de laboratório. |
| `MOD-PER` | **Periféricos Tecnológicos & Imagens** | Opcional | Gestão de drivers/Device Bridge (sensores de raio-X, câmeras intraorais, scanners 3D, impressoras), captura direta e visualizador DICOM/imagens. |
| `MOD-AUD` | **Auditoria Avançada & Compliance** | Opcional | Trilha de auditoria completa (visualização de prontuários, diff antes/depois, alertas de acesso suspeito, relatórios de conformidade LGPD). *(Nota: logs básicos de autenticação existem no `MOD-CORE`.)* |
| `MOD-REL` | **Relatórios & Business Intelligence** | Opcional (Níveis) | Relatórios operacionais, clínicos, financeiros e gerenciais, dashboards com KPIs e exportação/agendamento. Adapta-se automaticamente aos módulos ativos. |
| `MOD-MULTI` | **Multi-Unidade / Rede de Clínicas** | Opcional | Gestão centralizada de múltiplas filiais, compartilhamento controlado de pacientes, consolidação financeira e estoque multi-unidade. |

### 4.2. Grafo e Matriz de Dependências entre Módulos

O princípio arquitetural central é o **baixo acoplamento**: módulos com dependência **forte** exigem o módulo base para existir; módulos com integração **fraca (opcional)** enriquecem sua experiência quando ambos estão ativos, mas operam normalmente de forma isolada.

```mermaid
flowchart TD
    CORE["MOD-CORE<br/>Núcleo, Clínica, Usuários e RBAC"]
    PAC["MOD-PAC<br/>Pacientes"]
    AGE["MOD-AGE<br/>Agenda e Consultas"]

    CLIN["MOD-CLIN<br/>Prontuário, Odontograma e Documentos"]
    SERV["MOD-SERV<br/>Procedimentos, Exames e Preços"]
    CONV["MOD-CONV<br/>Planos Odontológicos e Convênios"]
    CRM["MOD-CRM<br/>CRM e Automação"]
    FIN["MOD-FIN<br/>Financeiro, Livro Caixa e Carnê-Leão"]
    FISC["MOD-FISC<br/>Emissão NFS-e / Entrada NF-e"]
    EST["MOD-EST<br/>Inventário e Materiais"]
    PROT["MOD-PROT<br/>Laboratório de Prótese"]
    PER["MOD-PER<br/>Periféricos e Raio-X"]
    AUD["MOD-AUD<br/>Auditoria Avançada"]
    REL["MOD-REL<br/>Relatórios e BI"]
    MULTI["MOD-MULTI<br/>Multi-Unidade"]

    PAC --> CORE
    AGE --> CORE
    AGE --> PAC

    CLIN --> PAC
    SERV --> CORE
    CONV --> SERV
    CRM --> PAC
    CRM --> AGE
    FIN --> CORE
    FISC --> FIN
    EST --> CORE
    PROT --> CLIN
    PER --> PAC
    AUD --> CORE
    REL --> CORE
    MULTI --> CORE

    CLIN -. "integração opcional" .-> SERV
    CLIN -. "integração opcional" .-> FIN
    CLIN -. "integração opcional" .-> EST
    CLIN -. "integração opcional" .-> PER
    AGE -. "integração opcional" .-> SERV
    AGE -. "integração opcional" .-> CONV
    AGE -. "integração opcional" .-> FIN
    CONV -. "integração opcional" .-> FIN
    EST -. "integração opcional" .-> FIN
    EST -. "integração opcional" .-> FISC
    CRM -. "integração opcional" .-> CLIN
```

> **Legenda:** Setas contínuas (`-->`) indicam **dependência obrigatória**. Setas tracejadas (`-.->`) indicam **integração opcional (enriquecimento)** — se o módulo alvo estiver desativado, a integração simplesmente não é exibida e o módulo de origem continua funcionando integralmente.

#### Matriz Detalhada de Independência e Degradação Graciosa

| Módulo | Dependências Obrigatórias | Integrações Opcionais | Comportamento quando módulos integrados estão DESATIVADOS |
| :--- | :--- | :--- | :--- |
| **`MOD-AGE` (Agenda)** | `MOD-CORE`, `MOD-PAC` | `MOD-SERV`, `MOD-CONV`, `MOD-FIN`, `MOD-CRM` | Sem `MOD-SERV`: usuário informa título/descrição livre e duração manual. Sem `MOD-CONV`: todas as consultas são particulares. Sem `MOD-FIN`: botão "Receber/Faturar" não aparece; consulta finaliza normalmente. Sem `MOD-CRM`: não dispara lembretes automáticos. |
| **`MOD-CLIN` (Prontuário/Docs)** | `MOD-PAC` | `MOD-SERV`, `MOD-FIN`, `MOD-EST`, `MOD-PER` | Sem `MOD-SERV`: procedimentos no prontuário/orçamento podem ser descritos em texto livre. Sem `MOD-FIN`: aprovação de orçamento apenas registra o plano clínico sem gerar contas a receber. Sem `MOD-EST`: não realiza baixa automática de materiais. Sem `MOD-PER`: imagens só entram via upload manual de arquivo. |
| **`MOD-FIN` (Financeiro)** | `MOD-CORE` | `MOD-PAC`, `MOD-CLIN`, `MOD-CONV`, `MOD-EST`, `MOD-FISC` | Pode ser **totalmente desativado** sem impactar agenda, prontuário, estoque, CRM ou periféricos. Quando ativo sem `MOD-FISC`, emite recibos simples (sem NFS-e). Quando ativo sem `MOD-CLIN`, lançamentos são feitos manualmente no livro caixa/contas a receber. |
| **`MOD-FISC` (Fiscal)** | `MOD-FIN` | `MOD-EST` | Depende do `MOD-FIN` para dados de cobrança/recebimento. Sem `MOD-EST`, importação de XML de NF-e alimenta apenas contas a pagar (sem dar entrada em estoque). |
| **`MOD-CONV` (Convênios)** | `MOD-SERV` | `MOD-FIN`, `MOD-AGE`, `MOD-CLIN` | Depende do `MOD-SERV` para vincular tabelas de preços aos procedimentos. Sem `MOD-FIN`, gera guias e relatórios de produção para faturamento externo sem lançar contas a receber internas. |
| **`MOD-EST` (Estoque)** | `MOD-CORE` | `MOD-SERV`, `MOD-CLIN`, `MOD-FIN`, `MOD-FISC` | Funciona de forma 100% autônoma (entradas/saídas manuais). Se `MOD-SERV` e `MOD-CLIN` estiverem ativos, habilita ficha técnica de insumos por procedimento e baixa automática. Se `MOD-FIN` estiver ativo, compras geram contas a pagar. |
| **`MOD-CRM` (CRM)** | `MOD-PAC`, `MOD-AGE` | `MOD-CLIN`, `MOD-FIN` | Funciona para captação, lembretes de consulta e recall. Se `MOD-CLIN` estiver ativo, acompanha funil de orçamentos pendentes. Se `MOD-FIN` estiver ativo, habilita régua de cobrança preventiva/inadimplência. |
| **`MOD-PER` (Periféricos)** | `MOD-PAC` | `MOD-CLIN` | Captura ou importa imagens e vincula à galeria do paciente sem exigir associação a dentes do odontograma (com suporte opcional a marcação de dentes na própria imagem, título e texto explicativo). Se `MOD-CLIN` estiver ativo, permite referenciar essas imagens em evoluções clínicas ou filtrá-las por dente marcado. |
| **`MOD-REL` (Relatórios)** | `MOD-CORE` | Todos os demais | Exibe dinamicamente apenas os grupos de relatórios correspondentes aos módulos ativos no tenant. |

---

## 5. Planos Comerciais e Modularização de Venda

Os planos são composições configuráveis de **módulos habilitados** + **limites quantitativos** (usuários, profissionais/dentistas, unidades, armazenamento de imagens, cota de mensagens CRM/NFS-e), podendo ser expandidos com **Módulos Avulsos (Add-ons)**.

### 5.1. Matriz Sugerida de Planos

| Recurso / Módulo | **Individual** *(Autônomo PF)* | **Consultório** *(Pequena equipe)* | **Clínica** *(Multiprofissional)* | **Rede / Enterprise** *(Multi-unidade)* |
| :--- | :---: | :---: | :---: | :---: |
| **Limites Base** | 1 dentista + 1 recepção, 1 unidade | Até 3 dentistas, 1 unidade | Dentistas ilimitados*, 1 unidade | Múltiplas unidades e usuários ilimitados* |
| `MOD-CORE` Núcleo, Clínica & RBAC | Incluso (perfis padrão) | Incluso (perfis customizáveis) | Incluso (RBAC completo) | Incluso (RBAC + SSO/2FA obrigatório) |
| `MOD-PAC` Pacientes | Incluso | Incluso | Incluso | Incluso |
| `MOD-AGE` Agenda Individual & Global | Incluso (individual) | Incluso (individual + global) | Incluso (global + salas/cadeiras) | Incluso (multi-unidade) |
| `MOD-CLIN` Prontuário, Odontograma & Documentos | Incluso | Incluso | Incluso | Incluso |
| `MOD-SERV` Procedimentos, Exames & Preços | Incluso (1 tabela) | Incluso (múltiplas tabelas) | Incluso (múltiplas tabelas) | Incluso (tabelas centralizadas/locais) |
| `MOD-FIN` Financeiro, Livro Caixa & Carnê-Leão | Add-on (ou Incluso PF) | Incluso | Incluso (+ repasses) | Incluso (+ DRE consolidado) |
| `MOD-FISC` Emissão de NFS-e / Entrada NF-e | Add-on | Add-on | Incluso | Incluso |
| `MOD-CONV` Planos Odontológicos & TISS | Add-on | Add-on | Incluso | Incluso |
| `MOD-CRM` CRM, Recall & Lembretes Automáticos | Add-on | Incluso (básico) | Incluso (completo) | Incluso (completo + campanhas) |
| `MOD-EST` Inventário & Materiais de Consumo | Add-on | Add-on | Incluso | Incluso (transferência entre unidades) |
| `MOD-PROT` Laboratório de Prótese | Add-on | Add-on | Add-on / Incluso | Incluso |
| `MOD-PER` Periféricos & Raio-X (Drivers) | Add-on | Add-on | Incluso | Incluso |
| `MOD-AUD` Auditoria Avançada & Compliance | Log básico | Log básico | Incluso | Incluso (+ retenção estendida) |
| `MOD-REL` Relatórios & BI | Essenciais | Gerenciais | Completos + Exportação | Completos + BI Consolidado |
| `MOD-MULTI` Gestão Multi-Unidade | — | — | — | Incluso |

*\*Limites comerciais configuráveis por faixa de assinatura no painel do operador SaaS.*

---

## 6. Requisitos Funcionais da Engine de Modularização

| ID | Requisito Funcional | Prioridade |
| :--- | :--- | :--- |
| `RF-MOD-001` | **Gestão de Entitlements e Ciclo de Vida da Assinatura por Tenant:** O sistema deve manter para cada clínica (tenant) o mapa de módulos ativos, limites quantitativos, data de vigência e o status operacional do ciclo de vida da assinatura (`PENDING_PAYMENT`, `ACTIVE`, `GRACE_PERIOD`, `READ_ONLY`, `SUSPENDED`). | Essencial |
| `RF-MOD-002` | **Validação de Dependências na Ativação/Desativação:** Ao ativar um módulo opcional, o sistema deve verificar se suas dependências obrigatórias estão ativas (oferecendo ativá-las em conjunto). Ao desativar um módulo, deve impedir a desativação caso outro módulo ativo dependa obrigatoriamente dele, ou orientar a desativação em cascata. | Essencial |
| `RF-MOD-003` | **Ativação/Desativação em Tempo Real (Sem Queda):** A habilitação ou desabilitação de um módulo deve refletir imediatamente na interface (menus, rotas, abas, botões, widgets do dashboard e relatórios) e nas APIs de backend sem exigir reinstalação ou perda de sessão de outros módulos. | Essencial |
| `RF-MOD-004` | **Proteção em Camadas (Frontend + Backend):** Um módulo desativado deve ocultar seus elementos na UI **e** bloquear qualquer chamada direta às suas rotas/endpoints na API (retornando código padronizado `403 MODULE_DISABLED`). | Essencial |
| `RF-MOD-005` | **Preservação de Dados na Desativação (Soft Disable):** Ao desativar um módulo (ex.: downgrade retirando `MOD-FIN` ou `MOD-EST`), todos os dados históricos previamente registrados devem ser **preservados de forma segura e imutável** (com opção de exportação antes/após desativação), ficando novamente acessíveis caso o módulo seja reativado no futuro. | Essencial |
| `RF-MOD-006` | **Autonomia do Administrador da Clínica para Ocultar Módulos Contratados:** Mesmo quando um módulo está incluso no plano contratado, o Administrador da Clínica deve poder desativá-lo operacionalmente nas configurações (ex.: clínica que usa financeiro externo e deseja desativar `MOD-FIN` para simplificar a interface da equipe). | Importante |
| `RF-MOD-007` | **Período de Avaliação (Trial) por Módulo:** Permitir habilitar um módulo avulso em modo de degustação por prazo determinado (ex.: 14 dias), com aviso automático de expiração e reversão segura para desativado ao término. | Desejável |

### Regras de Negócio de Modularização

- **`RN-MOD-001`:** Nenhum módulo opcional pode impedir a criação, edição ou finalização de cadastros de pacientes (`MOD-PAC`) ou consultas (`MOD-AGE`) quando estiver desativado.
- **`RN-MOD-002`:** As permissões de perfil (RBAC) vinculadas a um módulo desativado ficam suspensas, mas preservadas na configuração do perfil para o caso de reativação futura.
- **`RN-MOD-003`:** O sistema deve registrar em log de auditoria toda alteração de ativação/desativação de módulos (tanto comercial quanto operacional pelo administrador da clínica) e toda transição de status da assinatura do tenant.
- **`RN-MOD-004`:** No status **`READ_ONLY`** (inadimplência após o período de carência `GRACE_PERIOD`), o sistema deve bloquear todas as rotas operacionais de escrita (`POST`, `PUT`, `PATCH`, `DELETE`, exceto gestão da própria sessão e troca obrigatória de senha) retornando `403 TENANT_READ_ONLY`, mas **manter liberadas** as operações de leitura (`GET`/`HEAD`) e a exportação de prontuários, documentos clínicos e relatórios legais (conformidade CFO/LGPD — `RNF-LEG-001`). Apenas o status `SUSPENDED` (ou `PENDING_PAYMENT` antes da ativação) bloqueia integralmente o acesso operacional (`403 TENANT_SUSPENDED`).
