# 01 — Visão Geral e Arquitetura Modular

## 1. Propósito do Documento

Esta especificação define os requisitos funcionais, regras de negócio, fluxos operacionais e o modelo de modularização do sistema **OdontoBit** — uma plataforma integrada para gestão de consultas, relacionamento com pacientes (CRM), prontuário eletrônico, gestão de serviços/convênios, inventário, periféricos clínicos e gestão financeira/fiscal voltada para profissionais de odontologia, consultórios e clínicas de pequeno, médio e grande porte.

---

## 2. Visão do Produto e Objetivos de Negócio

O OdontoBit foi concebido como um SaaS odontológico **global-ready (multi-país)** para atender desde o **cirurgião-dentista autônomo** (Pessoa Física / *Individual*, que precisa de agenda simples, prontuário, receituário e livro caixa) até **clínicas multidisciplinares e redes** (Pessoa Jurídica / *Organization*, com múltiplos dentistas, cadeiras, convênios, estoque, faturamento fiscal, CRM ativo e periféricos de imagem integrados) em **qualquer nacionalidade**.

### Objetivos principais
1. **Modularidade real (plug-and-play comercial):** permitir que cada clínica contrate e ative apenas os módulos de que necessita, sem que a ausência de módulos opcionais prejudique a usabilidade, a estabilidade ou os fluxos essenciais.
2. **Arquitetura Global-Ready com Localização Plugável (`MOD-LOC-<ISO>`):** manter o núcleo do sistema livre de referências fixas a um país específico (permitindo cadastro e operação de clínicas de qualquer nacionalidade via perfil neutro `GENERIC`), enquanto validações de documentos, máscaras, regras sanitárias e obrigações fiscais de cada país são carregadas como módulos independentes implementando uma interface única (`ADR-0008`), começando pelo Brasil (`MOD-LOC-BR`).
3. **Centralidade no paciente e no atendimento:** unificar agenda, histórico clínico, imagens, documentos e comunicação em uma visão 360° do paciente.
4. **Conformidade regulatória parametrizável por jurisdição:** proteção de dados pessoais sensíveis de saúde e guarda legal de prontuários adaptáveis a cada país — com pacote completo para o Brasil via `MOD-LOC-BR` (**LGPD** Lei 13.709/2018, **CFO**, **TISS/TUSS** da **ANS**, **ANVISA**, **Carnê-Leão/DMED** e **NFS-e/NF-e**).
5. **Rastreabilidade e segurança:** controle granular de acesso por funcionalidade (RBAC) e trilha de auditoria imutável de todas as operações críticas.
6. **Independência de plataforma:** experiência consistente em desktop (Windows, Linux, macOS — essencial para periféricos locais), web e dispositivos móveis.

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
| `MOD-CORE` | **Núcleo do Sistema** | Obrigatório (Base) | Cadastro da clínica/consultório (agnóstico de país, com perfil de localização `GENERIC`), usuários, autenticação, RBAC por funcionalidade, configurações gerais e gestão da assinatura. |
| `MOD-PAC` | **Pacientes & Prontuário Básico** | Obrigatório (Base) | Cadastro de pacientes (incluindo documentos internacionais/estrangeiros), ficha cadastral, histórico de visitas, anexos básicos e gestão de consentimentos de privacidade. |
| `MOD-AGE` | **Agenda & Gestão de Consultas** | Obrigatório (Base) | Calendário individual por dentista e global da clínica, marcação, confirmação, sala de espera e ciclo de vida das consultas. |
| `MOD-CLIN` | **Prontuário Clínico Avançado & Documentos** | Opcional | Anamnese digital configurável, odontograma interativo, planos de tratamento/orçamentos, impressão de receitas, atestados, solicitações de exames, declarações e TCLE. |
| `MOD-SERV` | **Catálogo de Serviços & Tabelas de Preços** | Opcional | Cadastro de procedimentos, exames e consultas (códigos próprios ou catálogos oficiais versionados, como TUSS com `MOD-LOC-BR`), tabelas de preços particulares com vigência e duração padrão. |
| `MOD-CONV` | **Planos Odontológicos & Convênios** | Opcional | Cadastro de operadoras/planos, tabela de preços por plano/procedimento, guias (ex.: TISS com `MOD-LOC-BR`), faturamento em lote e gestão de glosas. |
| `MOD-CRM` | **CRM & Relacionamento com Pacientes** | Opcional | Funil de captação/orçamentos, lembretes automáticos (WhatsApp/SMS/E-mail), recall preventivo, pesquisas NPS e campanhas segmentadas. |
| `MOD-FIN` | **Gestão Financeira & Livro Caixa** | Opcional | Livro caixa multi-moeda, contas a pagar/receber, fluxo de caixa, parcelamento, fechamento de caixa, recibos e comissões/repasses (habilita **Carnê-Leão / DMED** quando `MOD-LOC-BR` ativo). |
| `MOD-FISC` | **Integração Fiscal (NFS-e / NF-e)** | Opcional | Emissão de documentos fiscais eletrônicos e importação de notas fiscais de fornecedores (no Brasil: NFS-e / NF-e condicionados a `MOD-LOC-BR`). |
| `MOD-EST` | **Inventário & Materiais de Consumo** | Opcional | Gestão de equipamentos/patrimônio, materiais de consumo, controle de lotes/validades, fornecedores, compras e baixa automática por procedimento. |
| `MOD-PROT` | **Gestão de Laboratório de Prótese** | Opcional | Controle de ordens de serviço protéticas, envio/retorno de peças, prazos de entrega e custos de laboratório. |
| `MOD-PER` | **Periféricos Tecnológicos & Imagens** | Opcional | Gestão de drivers/Device Bridge (sensores de raio-X, câmeras intraorais, scanners 3D, impressoras), captura direta e visualizador DICOM/imagens. |
| `MOD-AUD` | **Auditoria Avançada & Compliance** | Opcional | Trilha de auditoria completa (visualização de prontuários, diff antes/depois, alertas de acesso suspeito, relatórios de conformidade LGPD). *(Nota: logs básicos de autenticação existem no `MOD-CORE`.)* |
| `MOD-REL` | **Relatórios & Business Intelligence** | Opcional (Níveis) | Relatórios operacionais, clínicos, financeiros e gerenciais, dashboards com KPIs e exportação/agendamento. Adapta-se automaticamente aos módulos ativos. |
| `MOD-MULTI` | **Multi-Unidade / Rede de Clínicas** | Opcional | Gestão centralizada de múltiplas filiais, compartilhamento controlado de pacientes, consolidação financeira e estoque multi-unidade. |
| `MOD-IA` | **Inteligência Artificial Aplicada *(Stub R4+)*** | Opcional (Add-on) | Camada opcional de assistentes de IA sob supervisão humana (ditado clínico por voz, secretária IA de triagem/agendamento e governança de consumo). *(Esboço conceitual em `09-inteligencia-artificial.md`, detalhamento futuro.)* |
| `MOD-LOC-BR` | **Localização & Conformidade Brasil** | Opcional (País) | Primeiro módulo da família extensível `MOD-LOC-<ISO>` (`ADR-0008`): validações oficiais de CPF, CNPJ, CRO/UF, CNES e CEP/IBGE, receituário ANVISA, regras LGPD/CFO (20 anos) e extensões brasileiras (TUSS/TISS, Carnê-Leão, DMED, NFS-e/NF-e). |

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
    IA["MOD-IA<br/>Inteligência Artificial (Stub)"]
    LOCBR["MOD-LOC-BR<br/>Localização Brasil<br/>(família MOD-LOC-&lt;ISO&gt;)"]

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
    IA --> CORE
    LOCBR --> CORE

    FIN -. "extensões BR (Carnê-Leão/DMED)" .-> LOCBR
    FISC -. "regras fiscais BR (NFS-e/NF-e)" .-> LOCBR
    CONV -. "padrão BR (TISS/TUSS)" .-> LOCBR
    CLIN -. "integração opcional" .-> SERV
    CLIN -. "integração opcional" .-> FIN
    CLIN -. "integração opcional" .-> EST
    CLIN -. "integração opcional" .-> PER
    PAC -. "ficha 360° / portal PWA" .-> CLIN
    PAC -. "ficha 360° / portal PWA" .-> FIN
    PAC -. "galeria / portal PWA" .-> PER
    PAC -. "ficha 360° / portal PWA" .-> AGE
    AGE -. "integração opcional" .-> SERV
    AGE -. "integração opcional" .-> CONV
    AGE -. "integração opcional" .-> FIN
    CONV -. "integração opcional" .-> FIN
    EST -. "integração opcional" .-> FIN
    EST -. "integração opcional" .-> FISC
    CRM -. "integração opcional" .-> CLIN
    IA -. "integração opcional" .-> CLIN
    IA -. "integração opcional" .-> CRM
    IA -. "integração opcional" .-> AGE
```

> **Legenda:** Setas contínuas (`-->`) indicam **dependência obrigatória**. Setas tracejadas (`-.->`) indicam **integração opcional (enriquecimento)** — se o módulo alvo estiver desativado, a integração simplesmente não é exibida e o módulo de origem continua funcionando integralmente.

#### Matriz Detalhada de Independência e Degradação Graciosa

| Módulo | Dependências Obrigatórias | Integrações Opcionais | Comportamento quando módulos integrados estão DESATIVADOS |
| :--- | :--- | :--- | :--- |
| **`MOD-CORE` (Núcleo)** | *(base)* | `MOD-AGE`, `MOD-PAC`, `MOD-CRM`, `MOD-EST`, `MOD-PROT` *(via eventos/contratos plugáveis)* | Opera de forma 100% autônoma sem importar pacotes de domínio (`RNF-ARQ-001`). Na Central de Notificações In-App (`RF-CLI-009`), exibe apenas feeds dos módulos ativos; no Mini-Site Público (`RF-CLI-010`), oculta o botão de autoagendamento quando `RF-CON-007` não estiver habilitado. |
| **`MOD-PAC` (Pacientes)** | `MOD-CORE` | `MOD-AGE`, `MOD-CLIN`, `MOD-CONV`, `MOD-CRM`, `MOD-FIN`, `MOD-PER` | Opera integralmente com ficha 360°, anexos/pastas multi-nível, galeria de fotos importadas (favoritos e montagem "Antes & Depois" independentes de `MOD-PER`), consentimentos e exportação do prontuário (`RF-PAC-009`). Abas, linha do tempo, dossiê exportável e Portal Web PWA do Paciente (`RF-PAC-011`) adaptam-se dinamicamente ocultando seções de módulos desativados. |
| **`MOD-AGE` (Agenda)** | `MOD-CORE`, `MOD-PAC` | `MOD-SERV`, `MOD-CONV`, `MOD-FIN`, `MOD-CRM` | Sem `MOD-SERV`: usuário informa título/descrição livre e duração manual. Sem `MOD-CONV`: todas as consultas são particulares. Sem `MOD-FIN`: botão "Receber/Faturar" não aparece; consulta finaliza normalmente. Sem `MOD-CRM`: não dispara lembretes automáticos. |
| **`MOD-CLIN` (Prontuário/Docs)** | `MOD-PAC` | `MOD-SERV`, `MOD-FIN`, `MOD-EST`, `MOD-PER` | Sem `MOD-SERV`: procedimentos no prontuário/orçamento podem ser descritos em texto livre. Sem `MOD-FIN`: aprovação de orçamento apenas registra o plano clínico sem gerar contas a receber. Sem `MOD-EST`: não realiza baixa automática de materiais. Sem `MOD-PER`: imagens só entram via upload manual de arquivo. |
| **`MOD-FIN` (Financeiro)** | `MOD-CORE` | `MOD-PAC`, `MOD-CLIN`, `MOD-CONV`, `MOD-EST`, `MOD-FISC` | Pode ser **totalmente desativado** sem impactar agenda, prontuário, estoque, CRM ou periféricos. Quando ativo sem `MOD-FISC`, emite recibos simples (sem NFS-e). Quando ativo sem `MOD-CLIN`, lançamentos são feitos manualmente no livro caixa/contas a receber. |
| **`MOD-FISC` (Fiscal)** | `MOD-FIN` | `MOD-EST` | Depende do `MOD-FIN` para dados de cobrança/recebimento. Sem `MOD-EST`, importação de XML de NF-e alimenta apenas contas a pagar (sem dar entrada em estoque). |
| **`MOD-CONV` (Convênios)** | `MOD-SERV` | `MOD-FIN`, `MOD-AGE`, `MOD-CLIN` | Depende do `MOD-SERV` para vincular tabelas de preços aos procedimentos. Sem `MOD-FIN`, gera guias e relatórios de produção para faturamento externo sem lançar contas a receber internas. |
| **`MOD-EST` (Estoque)** | `MOD-CORE` | `MOD-SERV`, `MOD-CLIN`, `MOD-FIN`, `MOD-FISC` | Funciona de forma 100% autônoma (entradas/saídas manuais). Se `MOD-SERV` e `MOD-CLIN` estiverem ativos, habilita ficha técnica de insumos por procedimento e baixa automática. Se `MOD-FIN` estiver ativo, compras geram contas a pagar. |
| **`MOD-CRM` (CRM)** | `MOD-PAC`, `MOD-AGE` | `MOD-CLIN`, `MOD-FIN` | Funciona para captação, lembretes de consulta e recall. Se `MOD-CLIN` estiver ativo, acompanha funil de orçamentos pendentes. Se `MOD-FIN` estiver ativo, habilita régua de cobrança preventiva/inadimplência. |
| **`MOD-PER` (Periféricos)** | `MOD-PAC` | `MOD-CLIN` | Captura ou importa imagens e vincula à galeria do paciente sem exigir associação a dentes do odontograma (com suporte opcional a marcação de dentes na própria imagem, título e texto explicativo). Se `MOD-CLIN` estiver ativo, permite referenciar essas imagens em evoluções clínicas ou filtrá-las por dente marcado. |
| **`MOD-REL` (Relatórios)** | `MOD-CORE` | Todos os demais | Exibe dinamicamente apenas os grupos de relatórios correspondentes aos módulos ativos no tenant. |
| **`MOD-IA` (Inteligência Artificial)** | `MOD-CORE` | `MOD-CLIN`, `MOD-CRM`, `MOD-AGE` | Totalmente desacoplado: quando desativado (ou sem créditos), todos os fluxos clínicos, de agenda e de CRM operam normalmente sem qualquer dependência de IA. |
| **`MOD-LOC-BR` (Localização Brasil)** | `MOD-CORE` | `MOD-PAC`, `MOD-CLIN`, `MOD-SERV`, `MOD-CONV`, `MOD-FIN`, `MOD-FISC` | Quando desativado (ou para tenants de outros países sem módulo `MOD-LOC-<ISO>` dedicado), o sistema opera automaticamente no perfil global **`GENERIC`** (`RN-LOC-001`), mantendo 100% dos módulos universais funcionais sem validações ou obrigações exclusivas do Brasil. |

---

## 5. Planos Comerciais e Modularização de Venda

Os planos são composições **editáveis e parametrizáveis** (`RF-MOD-008`) de **módulos habilitados** + **limites quantitativos base** (dentistas ativos, usuários ativos, unidades, armazenamento de imagens/arquivos, e limites opcionais de pacientes ou arquivos cadastrados em `plan_limits_json`), podendo ser expandidos com **Módulos Avulsos (Add-ons)** e **Pacotes de Expansão Elástica de Cotas** (`RF-MOD-009` — ex.: pacotes adicionais de `+5 GB`, `+10 GB`, `+20 GB` ou `+50 GB` de armazenamento e pacotes de dentistas ativos, cuja disponibilidade pode ser ativada ou desativada em qualquer nível de plano).

### 5.1. Matriz de Referência dos 4 Planos Comerciais

> **Nota de Disponibilidade por Release:** Itens marcados com `(R2)`, `(R3)` ou `(R4)` entram progressivamente conforme o [Escopo e Roadmap do MVP](../mvp/01-escopo-e-roadmap-mvp.md) e não devem ser prometidos como ativos durante o Piloto R1.

| Recurso / Módulo | **Individual** *(Autônomo PF — porta de entrada)* | **Essencial** *(Consultório / entrada completo)* | **Clínica** *(Multiprofissional / crescimento)* | **Corporativo** *(Avançado, CRM completo & Redes)* |
| :--- | :---: | :---: | :---: | :---: |
| **Código Canônico (`plan_code`)** | `INDIVIDUAL` | `ESSENCIAL` | `CLINICA` | `CORPORATIVO` |
| **Limites Base (Parametrizáveis)** | 1 dentista + 1 recepção, 1 unidade, 30 GB* | Até 3 dentistas, 1 unidade, cota ampliada* | Dentistas ampliados/ilimitados*, 1 unidade | Múltiplas unidades, usuários e cota corporativa* |
| **Expansão Elástica de Cotas (`RF-MOD-009` — R4)** | Habilitável (+GB / +dentistas) | Habilitável (+GB / +dentistas) | Habilitável (+GB / +dentistas) | Habilitável (+GB / +dentistas / +unidades) |
| `MOD-CORE` Núcleo, Clínica & RBAC | Incluso (perfis padrão + notificações R1.5) | Incluso (perfis customizáveis + Mini-Site R2) | Incluso (RBAC completo + Mini-Site R2) | Incluso (RBAC + políticas corporativas + Mini-Site R2) |
| `MOD-PAC` Pacientes | Incluso (+ importação CSV R1.5) | Incluso (+ galeria "Antes & Depois" R2 + Portal PWA R3) | Incluso (+ galeria "Antes & Depois" R2 + Portal PWA R3) | Incluso (+ galeria "Antes & Depois" R2 + Portal PWA R3) |
| `MOD-AGE` Agenda Individual & Global | Incluso (individual) | Incluso (global + cadeiras) | Incluso (global + cadeiras + recorrência R2) | Incluso (multi-unidade R4) |
| `MOD-CLIN` Prontuário, Odontograma & Documentos | Incluso (essencial R1) | Incluso (+ assinatura paciente `RF-DOC-012` e ICP-Brasil R2) | Incluso (+ contratos, orto, HOF e alinhadores R2) | Incluso (+ pacote clínico completo R2) |
| `MOD-SERV` Procedimentos, Exames & Preços | Incluso (1 tabela R1) | Incluso (múltiplas tabelas R2) | Incluso (múltiplas tabelas R2) | Incluso (tabelas centralizadas/locais R4) |
| `MOD-FIN` Financeiro & Livro Caixa | Incluso (básico R1) / opcional | Incluso (+ cobrança PSP/recorrência e planos MDR R2) | Incluso (+ fluxo de caixa, comissões clínicas/vendas, MDR/DMED R2 e conciliação TEF R3) | Incluso (+ DRE consolidado, TEF R3 e crédito/financiamento plugável R4+) |
| **Extensão Carnê-Leão / Receita Saúde (PF — `MOD-LOC-BR`)** | **Add-on (R2)** *(conciliação PF básica no R1)* | **Incluso (R2)** | Opcional / Add-on (R2) *(foco PJ: DMED)* | Opcional / Add-on (R2) *(foco PJ: DMED)* |
| `MOD-FISC` Emissão de NFS-e / Entrada NF-e *(R3)* | Add-on (R3) | Add-on (R3) | Incluso (R3) | Incluso (R3) |
| `MOD-CONV` Planos Odontológicos & TISS *(R3)* | Add-on (R3) | Incluso / Add-on (R3) | Incluso (R3) | Incluso (R3) |
| `MOD-CRM` CRM, Inbox, Recall, Funil & Indicações *(R2)* | Add-on (R2) | Incluso (lembretes/recall R2) | Incluso (Inbox + funil R2) | Incluso (Inbox, funil completo, indicações e campanhas R2) |
| `MOD-EST` Inventário & Materiais de Consumo *(R3)* | Add-on (R3) | Incluso / Add-on (R3) | Incluso (R3) | Incluso (transferência entre unidades R4) |
| `MOD-PROT` Laboratório de Prótese *(R3)* | Add-on (R3) | Add-on (R3) | Incluso (R3) | Incluso (R3) |
| `MOD-PER` Periféricos & Raio-X (Drivers — R4) | Add-on (R4) | Add-on (R4) | Incluso (R4) | Incluso (R4) |
| `MOD-AUD` Auditoria Avançada & Compliance *(R2)* | Log básico (R1) | Log básico (R1) | Incluso (R2) | Incluso (+ retenção estendida R2) |
| `MOD-REL` Relatórios, Metas & BI | Essenciais (R1) | Gerenciais (R1/R2) | Completos + Excel XLSX (R2/R4) | Completos + Metas + BI Consolidado (R4) |
| `MOD-MULTI` Gestão Multi-Unidade *(R4)* | — | — | Add-on (R4) | Incluso (R4) |
| `MOD-IA` Inteligência Artificial *(R4+)* | Add-on *(consumo)* | Add-on *(consumo)* | Add-on *(consumo)* | Add-on *(consumo)* |
| `MOD-LOC-<ISO>` Localização por País (`MOD-LOC-BR` / `GENERIC`) | Incluso automaticamente | Incluso automaticamente | Incluso automaticamente | Incluso automaticamente (por unidade R4) |

*\*Todos os valores base de limites (`max_active_dentists`, `max_active_users`, `max_units`, `max_storage_bytes`, `max_patients`, `max_files`, onde `null` representa ilimitado) e a permissão de contratação de pacotes adicionais (`allow_quota_expansion`) são editáveis dinamicamente no catálogo de planos (`RF-MOD-008`, `RF-MOD-009`). Os pacotes de localização instalados (`MOD-LOC-<ISO>`, iniciando por `MOD-LOC-BR`) são inclusos em todos os planos, pré-selecionados pelo idioma/região na landing page e alternáveis posteriormente pelo Administrador da Clínica nas configurações (`RF-LOC-005`, `RN-LOC-004`).*

---

## 6. Requisitos Funcionais da Engine de Modularização

| ID | Requisito Funcional | Prioridade |
| :--- | :--- | :--- |
| `RF-MOD-001` | **Gestão de Entitlements, Ciclo de Vida da Assinatura e Fallback Operacional:** O sistema deve manter para cada clínica (tenant) o mapa de módulos ativos, limites quantitativos, data de vigência, vínculo de cobrança externa (`billing_provider`, `billing_subscription_id`) e o status operacional do ciclo de vida da assinatura (`PENDING_PAYMENT`, `ACTIVE`, `GRACE_PERIOD`, `READ_ONLY`, `SUSPENDED`), provendo também mecanismo operacional auditado de **fallback humano** (via `admin-cli`) para inspecionar, reconciliar ou destravar clientes com erro em provisionamento (pagamento ou etapa subsequente via landing page) ou em estado `PENDING_PAYMENT`/`SUSPENDED`. | Essencial |
| `RF-MOD-002` | **Validação de Dependências na Ativação/Desativação:** Ao ativar um módulo opcional, o sistema deve verificar se suas dependências obrigatórias estão ativas (oferecendo ativá-las em conjunto). Ao desativar um módulo, deve impedir a desativação caso outro módulo ativo dependa obrigatoriamente dele, ou orientar a desativação em cascata. | Essencial |
| `RF-MOD-003` | **Ativação/Desativação em Tempo Real (Sem Queda):** A habilitação ou desabilitação de um módulo deve refletir imediatamente na interface (menus, rotas, abas, botões, widgets do dashboard e relatórios) e nas APIs de backend sem exigir reinstalação ou perda de sessão de outros módulos. | Essencial |
| `RF-MOD-004` | **Proteção em Camadas (Frontend + Backend):** Um módulo desativado deve ocultar seus elementos na UI **e** bloquear qualquer chamada direta às suas rotas/endpoints na API (retornando código padronizado `403 MODULE_DISABLED`). | Essencial |
| `RF-MOD-005` | **Preservação de Dados na Desativação (Soft Disable):** Ao desativar um módulo (ex.: downgrade retirando `MOD-FIN` ou `MOD-EST`), todos os dados históricos previamente registrados devem ser **preservados de forma segura e imutável** (com opção de exportação antes/após desativação), ficando novamente acessíveis caso o módulo seja reativado no futuro. | Essencial |
| `RF-MOD-006` | **Autonomia do Administrador da Clínica para Ocultar Módulos Contratados:** Mesmo quando um módulo está incluso no plano contratado, o Administrador da Clínica deve poder desativá-lo operacionalmente nas configurações (ex.: clínica que usa financeiro externo e deseja desativar `MOD-FIN` para simplificar a interface da equipe). | Importante |
| `RF-MOD-007` | **Período de Avaliação (Trial) por Módulo:** Permitir habilitar um módulo avulso em modo de degustação por prazo determinado (ex.: 14 dias), com aviso automático de expiração e reversão segura para desativado ao término. | Desejável |
| `RF-MOD-008` | **Catálogo Editável de Planos Comerciais e Cotas Parametrizáveis:** Permitir ao Operador SaaS criar, versionar e editar fluidamente planos comerciais (ex.: `INDIVIDUAL`, `ESSENCIAL`, `CLINICA`, `CORPORATIVO`), definindo módulos inclusos, módulos/extensões elegíveis como add-on (ex.: extensão `br-carne-leao`) e tetos quantitativos opcionais (`max_active_dentists`, `max_active_users`, `max_units`, `max_storage_bytes`, `max_patients` e `max_files`, onde `null` significa ilimitado), refletindo a configuração efetiva em `tenants.plan_limits_json` sem necessidade de deploy. | Importante |
| `RF-MOD-009` | **Pacotes de Expansão Elástica de Cotas (Add-ons de Capacidade):** Permitir configurar e contratar pacotes avulsos de expansão de capacidade sobre qualquer plano cuja flag `allow_quota_expansion` esteja ativa (ativável ou desativável por nível de plano) — por exemplo, pacotes de armazenamento adicional (`+5 GB`, `+10 GB`, `+20 GB`, `+50 GB`), pacotes de dentistas ativos adicionais (`+1`, `+3`, `+5`) ou pacotes extras de arquivos/pacientes — mantendo rastreabilidade separada entre cotas base do plano e pacotes adicionais contratados na composição do limite efetivo em `plan_limits_json`. | Importante |
| `RF-MOD-010` | **Teste Gratuito Self-Service sem Cartão de Crédito e Onboarding em 2 Etapas:** Permitir que novas clínicas iniciem um período de teste gratuito sem exigir cartão de crédito (padrão configurável de **7 dias**) por meio de onboarding em 2 etapas na `apps/landing-page/`: (**Etapa 1**) coleta exclusivamente do **e-mail** (com pré-seleção automática de país/idioma/moeda/fuso via navegador — `RF-LOC-005`) e envio de confirmação de e-mail; (**Etapa 2**, somente após confirmação efetiva do e-mail) coleta obrigatória de **Senha** (conforme `RF-USR-004`), **Nome completo**, **Nome do Consultório/Clínica**, **Telefone/WhatsApp (formato livre)** e **aceite versionado dos Termos de Uso e DPA (`RN-MOD-006`)**, disparando então o provisionamento idempotente do tenant pronto para acesso imediato. | Essencial |

### Regras de Negócio de Modularização

- **`RN-MOD-001`:** Nenhum módulo opcional pode impedir a criação, edição ou finalização de cadastros de pacientes (`MOD-PAC`) ou consultas (`MOD-AGE`) quando estiver desativado.
- **`RN-MOD-002`:** As permissões de perfil (RBAC) vinculadas a um módulo desativado ficam suspensas, mas preservadas na configuração do perfil para o caso de reativação futura.
- **`RN-MOD-003`:** O sistema deve registrar em log de auditoria toda alteração de ativação/desativação de módulos (tanto comercial quanto operacional pelo administrador da clínica) e toda transição de status da assinatura do tenant.
- **`RN-MOD-004`:** No status **`READ_ONLY`** (inadimplência após o período de carência `GRACE_PERIOD`), o sistema deve bloquear mutações operacionais retornando `403 TENANT_READ_ONLY`, mas **manter liberadas** (via *allowlist* explícita de rotas, e não apenas por verbo HTTP) todas as operações de leitura (`GET`/`HEAD`), a gestão da própria sessão/troca obrigatória de senha e as rotas de **exportação legal** de prontuários, cadastros, evoluções, documentos clínicos, relatórios e obrigações fiscais (`POST /api/v1/patients/{id}/export`, `POST /api/v1/patients/export-list`, `POST /api/v1/patients/{id}/evolutions/pdf`, `POST .../reports/*/export`, `POST .../tax-exports/*` — conformidade CFO/LGPD, `RF-PAC-009`, `RF-PAC-010`, `RF-CLN-005`, `RNF-LEG-001`). Apenas o status `SUSPENDED` (ou `PENDING_PAYMENT` antes da ativação) bloqueia integralmente o acesso operacional (`403 TENANT_SUSPENDED`).
- **`RN-MOD-005` (Limites Comerciais, Pacotes de Expansão e Downgrade Seguro):** Os limites quantitativos efetivos do tenant (`max_active_dentists`, `max_active_users`, `max_units`, `max_storage_bytes` e, quando configurados, `max_patients` e `max_files`, compostos por cotas base do plano + pacotes adicionais ativos de `RF-MOD-009` em `tenants.plan_limits_json`, além de limites específicos por módulo) são validados no backend retornando `403 PLAN_LIMIT_EXCEEDED` (incluindo uso atual e teto) ao tentar criar ou reativar recursos acima da cota. Usuários contam nos status `ACTIVE` e `INVITED`; cotas de armazenamento (`max_storage_bytes`) e quantidade de arquivos (`max_files`) bloqueiam novos uploads de anexos, mas **nunca** impedem a emissão de documentos médico-legais obrigatórios durante um atendimento. Em caso de **downgrade** de plano ou **cancelamento de pacote de expansão** que reduza o limite abaixo do uso atual, o sistema **nunca** inativa usuários, exclui pacientes nem remove arquivos existentes (`RF-MOD-005`), mantendo-os operacionais (*grandfathering*) e bloqueando apenas novas inclusões acima do teto vigente.
- **`RN-MOD-006` (Termos/DPA, Offboarding e Sigilo de Suporte):** Sob a LGPD e legislações equivalentes, a clínica atua como Controladora e o OdontoBit como Operador: o aceite versionado de **Termos de Uso e DPA** pelo Administrador da Clínica deve ser registrado de forma imutável (*append-only*) antes da operação plena (`403 LEGAL_ACCEPTANCE_REQUIRED`). O operador SaaS (Superadmin / `admin-cli`) possui acesso estritamente limitado a metadados administrativos de tenant/assinatura — **sem acesso a prontuários, pacientes ou lançamentos financeiros**. No encerramento/offboarding da clínica, garante-se janela em `READ_ONLY` para exportação integral de dados pelo Controlador antes da transição para `SUSPENDED`.
- **`RN-MOD-007` (Anti-Abuso, Cotas e Expiração Segura do Trial Self-Service):** Nenhum tenant ou usuário operacional deve ser provisionado no PostgreSQL ou no Identity Platform antes da confirmação efetiva do e-mail na Etapa 1 (`RF-MOD-010`). O fluxo deve bloquear domínios de e-mail descartáveis, aplicar *rate limiting* e proteção anti-bot, e restringir múltiplos trials para o mesmo e-mail, telefone ou documento fiscal (`tax_id`). Durante o período de teste gratuito, aplicam-se cotas próprias de avaliação em `plan_limits_json` (ex.: teto reduzido de armazenamento e usuários) e bloqueiam-se recursos com custo variável externo (ex.: disparos pagos de WhatsApp/SMS, emissão real de NFS-e em produção e `MOD-IA`). Ao expirar o prazo do trial sem contratação, o tenant transita automaticamente para **`READ_ONLY`** (`RN-MOD-004`), preservando todos os registros criados (permitindo assinatura com 1 clique e mantendo liberada a exportação legal `RF-PAC-009` durante a janela de retenção) antes da transição para **`SUSPENDED`**.

---

## 7. Requisitos de Internacionalização e Pacotes de Localização por País (`MOD-CORE` / `MOD-LOC-<ISO>`)

Conforme definido na [ADR-0008](../adr/0008-arquitetura-global-ready-e-modulos-de-localizacao.md), o OdontoBit separa o **núcleo universal agnóstico de país** dos **pacotes de localização plugáveis por país** (`MOD-LOC-<ISO>`), permitindo que clínicas de qualquer nacionalidade se cadastrem e operem desde o MVP.

| ID | Requisito Funcional | Prioridade |
| :--- | :--- | :--- |
| `RF-LOC-001` | **Núcleo Agnóstico de País e Perfil Padrão (`GENERIC`):** O núcleo do sistema não deve conter referências fixas a um único país (como CPF, CNPJ, CRO, CEP, moeda BRL ou idioma único). Qualquer clínica de qualquer nacionalidade (ex.: Bolívia, Canadá, Brasil) deve conseguir se cadastrar e operar normalmente configurando país (`ISO 3166-1 alpha-2`), idioma (`BCP 47`), moeda (`ISO 4217`), fuso horário (`IANA`) e telefones em formato livre (sem obrigatoriedade de `E.164`), utilizando o perfil global neutro `GENERIC` como fallback automático. | Essencial |
| `RF-LOC-002` | **Módulos Plugáveis de Localização (`MOD-LOC-<ISO>`) sob Contrato Único:** Regras de validação e normalização de documentos (civis, fiscais e licenças profissionais), endereços/códigos postais, métodos de pagamento locais, formatos de papel e políticas de conformidade de um país devem ser carregadas como módulos independentes (`MOD-LOC-BR` no MVP, extensível para novos países sem alterar o núcleo) implementando uma interface padrão bem definida (`CountryPack` — `ADR-0008`). | Essencial |
| `RF-LOC-003` | **Metadados Dinâmicos de Localização no Bootstrap:** A API deve expor no bootstrap da sessão (e em endpoint público de descoberta para o pré-cadastro) os parâmetros regionais efetivos (`country_code`, `locale`, `currency_code`, `timezone`) e os metadados declarativos tipados do pacote de localização ativo (tipos e rótulos localizados de documentos aceitos, máscaras, métodos de pagamento locais, formatos de papel, exportações fiscais disponíveis e campos específicos do país), permitindo que o frontend se adapte sem regras fixas por país. | Essencial |
| `RF-LOC-004` | **Identificação de Pacientes e Documentos Estrangeiros:** Independentemente do país da clínica ou do módulo `MOD-LOC-<ISO>` ativo, o cadastro de pacientes deve suportar identificação tipada (`national_id_type` + `national_id`, incluindo `PASSPORT` e `FOREIGN_ID`, validados centralmente pela camada de plataforma) e nacionalidade opcional, permitindo atender pacientes estrangeiros sem bloqueio de validação local. | Importante |
| `RF-LOC-005` | **Detecção Inicial no Onboarding e Alternância Regional pelo Administrador:** Durante o cadastro inicial na landing page, o sistema deve pré-selecionar automaticamente o pacote de localização (`MOD-LOC-<ISO>` ou `GENERIC`), idioma, moeda e fuso com base no idioma/região detectado no navegador, permitindo modificação manual antes da confirmação. Após o provisionamento no Manager, o Administrador da Clínica deve poder alternar a localização/região da clínica (ou unidade) nas configurações — de forma análoga às configurações regionais de um sistema operacional — ativando o pacote correspondente ou o perfil `GENERIC`. | Essencial |

### Regras de Negócio de Localização

- **`RN-LOC-001`:** Quando não existir um módulo `MOD-LOC-<ISO>` instalado ou habilitado para o país efetivo da unidade/tenant, o sistema deve operar automaticamente em modo `GENERIC` (*graceful fallback*), aplicando validações estruturais neutras e mantendo 100% dos módulos universais funcionais.
- **`RN-LOC-002`:** Funcionalidades estritamente vinculadas à legislação fiscal ou regulatória de um país específico (ex.: Carnê-Leão/DMED via `tax_exports`, NFS-e/NF-e, TISS/TUSS e receituário controlado ANVISA no Brasil) ficam condicionadas à ativação do respectivo módulo de localização (`MOD-LOC-BR`).
- **`RN-LOC-003`:** Todo novo módulo de localização (`MOD-LOC-<ISO>`) deve implementar integralmente a interface canônica `CountryPack` (`ADR-0008`), declarar suas capacidades opcionais aplicáveis e aprovar a suíte automatizada de testes de contrato (validação e formatação de documentos válidos/inválidos, normalização, suporte central a passaporte estrangeiro, endereço e metadados de UI em múltiplos locales) antes de ser habilitado em produção.
- **`RN-LOC-004`:** Todos os pacotes `MOD-LOC-<ISO>` disponíveis são inclusos automaticamente em todos os planos. Ao alternar a localização da clínica/unidade nas configurações (`RF-LOC-005` — ação administrativa com confirmação explícita, distinta da preferência pessoal de idioma `users.preferred_locale`), o sistema aplica prospectivamente o novo `CountryPack` (ou `GENERIC`), **preserva integralmente** todos os registros históricos, documentos emitidos (`RN-CLI-001`) e metadados anteriores (`RF-MOD-005`), não bloqueia edições de outros campos em cadastros antigos cujo documento não foi alterado (revalidando documento apenas quando modificado) e registra a alteração em `audit_logs` (`RN-MOD-003`).
- **`RN-LOC-005`:** Os parâmetros regionais efetivos são resolvidos por `coalesce(unit, tenant)` (`country_code`, `locale`, `currency_code`), suportando filiais em países distintos (`MOD-MULTI`). Caso a moeda padrão (`currency_code`) da clínica/unidade seja alterada após existirem movimentações financeiras, contas e lançamentos anteriores mantêm sua moeda original imutável, sendo **proibido** somar ou transferir valores entre moedas distintas sem conversão explícita.
- **`RN-LOC-006`:** Documentos estrangeiros (`PASSPORT` e `FOREIGN_ID`) incluem o país emissor na chave normalizada (`<ISO>:<NUM>`) para prevenir falsas colisões de unicidade entre nacionalidades distintas; a guarda legal mínima de prontuários (`RetentionYears`) e a maioridade civil (`AgeOfMajority`) são parametrizadas pela `CompliancePolicy` do `CountryPack` vigente na emissão/cadastro.
