# 05 — Serviços, Convênios Odontológicos, Estoque e Prótese

**Módulos abrangidos:** `MOD-SERV` (Catálogo de Serviços e Preços), `MOD-CONV` (Planos Odontológicos e Convênios), `MOD-EST` (Inventário e Materiais de Consumo) e `MOD-PROT` (Laboratório de Prótese).

---

## 1. Cadastro de Procedimentos, Exames e Consultas com Tabela de Preços (`MOD-SERV`)

Padroniza o catálogo clínico e comercial da clínica, servindo de base para agendamentos (duração), odontograma/orçamentos, tabelas particulares, tabelas de convênios e baixa de materiais.

### 1.1. Requisitos Funcionais

| ID | Requisito Funcional | Prioridade |
| :--- | :--- | :--- |
| `RF-SRV-001` | **Catálogo Unificado de Itens Clínicos:** Cadastrar, editar e inativar itens classificados por tipo: **Consulta** (avaliação, retorno, urgência), **Procedimento Odontológico** (restauração, endodontia, implante, profilaxia, etc.), **Exame** (radiografia periapical, panorâmica, tomografia, escaneamento intraoral) e **Pacote/Combo** (ex.: kit clareamento + profilaxia). | Essencial |
| `RF-SRV-002` | **Padronização de Códigos Externos e Especialidades:** Cada item deve suportar: código interno, código de tabela oficial externa configurável por país (`external_code_system` + `external_code` — ex.: **TUSS/ANS** quando `MOD-LOC-BR` ativo, CDT/ADA ou USC&LS em futuros pacotes), descrição comercial, descrição técnica, especialidade odontológica, duração média estimada (em minutos) e metadados fiscais do país (`fiscal_metadata_json`, ex.: código LC 116/03 quando `MOD-LOC-BR` + `MOD-FISC` ativos). | Essencial |
| `RF-SRV-003` | **Escopo Anatômico de Aplicação:** Definir onde o procedimento se aplica no odontograma: **Dente específico**, **Face(s) do dente**, **Arcada (Superior/Inferior)**, **Hemiarcada/Quadrante** ou **Geral (Boca toda)** — automatizando a validação no orçamento e no prontuário. | Essencial |
| `RF-SRV-004` | **Múltiplas Tabelas de Preços Particulares:** Permitir criar e gerenciar diferentes tabelas de preço particular (ex.: *Particular Padrão 2026*, *Particular VIP*, *Parceiros/Empresas*, *Tabela Promocional*) com data de início e fim de vigência, valor de venda, preço mínimo permitido (para controle de desconto) e custo direto estimado. | Essencial |
| `RF-SRV-005` | **Reajuste e Importação em Massa:** Permitir reajustar valores de uma tabela inteira ou por especialidade por percentual ou valor fixo, clonar uma tabela para nova vigência e importar/exportar tabelas via CSV/XLSX. | Importante |
| `RF-SRV-006` | **Ficha Técnica de Insumos por Procedimento (Integração opcional com `MOD-EST`):** Quando o módulo de estoque estiver ativo, permitir vincular uma lista padrão de materiais de consumo e quantidades médias consumidas ao procedimento (ex.: *Restauração em Resina* consome 1 kit luvas, 1 tubete anestésico, 0,2g resina) para cálculo de custo real e baixa automática na finalização do atendimento. | Importante |
| `RF-SRV-007` | **Parâmetros de Comissão por Procedimento (Integração opcional com `MOD-FIN`):** Permitir sobrescrever a regra geral de repasse do dentista para procedimentos específicos (ex.: percentual diferenciado ou valor fixo em procedimentos cirúrgicos ou de alta complexidade). | Importante |

### 1.2. Regras de Negócio

- **`RN-SRV-001`:** Alterações de preço em uma tabela **nunca** modificam retroativamente o valor de orçamentos já aprovados ou procedimentos já realizados/faturados.
- **`RN-SRV-002`:** Catálogos oficiais de referência do país (ex.: tabela TUSS odontológica quando `MOD-LOC-BR` ativo) podem ser pré-carregados na inicialização do tenant como base de referência, cabendo à clínica ativar e precificar os itens que efetivamente realiza (ou cadastrar itens próprios livremente no modo `GENERIC`).

---

## 2. Cadastro de Planos Odontológicos e Tabelas por Convênio (`MOD-CONV`)

Gerencia operadoras de saúde bucal, seus diferentes planos/categorias, tabelas de remuneração por procedimento e o ciclo de faturamento TISS. Depende apenas de `MOD-SERV`.

### 2.1. Requisitos Funcionais

| ID | Requisito Funcional | Prioridade |
| :--- | :--- | :--- |
| `RF-CNV-001` | **Cadastro de Operadoras e Planos:** Cadastrar operadoras de planos odontológicos (Razão Social, Nome Fantasia, CNPJ, **Registro ANS**, código do prestador na operadora, contatos de autorização/faturamento, prazo médio de pagamento em dias, dia de corte do lote, alíquotas de retenção fiscal) e seus respectivos **planos/categorias** (ex.: *Básico*, *Executivo*, *Ortodontia Plus*, *Empresarial*). | Essencial |
| `RF-CNV-002` | **Tabela de Preços por Plano e Procedimento:** Associar a cada plano (ou operadora) uma tabela específica vinculada ao catálogo `MOD-SERV` (via código TUSS), informando: **valor de repasse do convênio**, **valor de coparticipação do paciente** (se houver), indicação se o procedimento é **coberto ou não coberto**, exigência de **autorização prévia**, exigência de **radiografia inicial/final (perícia)** e periodicidade/limite de repetição. | Essencial |
| `RF-CNV-003` | **Importação e Versionamento de Tabelas de Convênio:** Permitir importar planilhas fornecidas pelas operadoras (CSV/XLSX) mapeando código TUSS → valor, manter histórico de versões por data de vigência e comparar visualmente diferenças de preço entre convênios e tabela particular. | Essencial |
| `RF-CNV-004` | **Gestão de Guias Odontológicas (Padrão TISS):** Criar, acompanhar e imprimir/exportar guias de **Tratamento Odontológico (GTO)** e solicitação de autorização contendo dados da clínica (CNES/CRO), dentista, beneficiário (carteirinha), dentes/faces, códigos TUSS, senha de autorização, status (`Solicitada`, `Autorizada`, `Negada`, `Em Execução`, `Concluída`, `Enviada para Faturamento`, `Paga`, `Glosada`) e anexos de radiografias periciais. | Essencial |
| `RF-CNV-005` | **Faturamento em Lote e Exportação XML TISS:** Agrupar guias concluídas por operadora/competência em **Lotes de Faturamento**, validando campos obrigatórios conforme versão vigente do padrão **TISS (ANS)** e gerando arquivo XML para envio ao portal da operadora. | Importante |
| `RF-CNV-006` | **Controle de Glosas e Recursos:** Registrar retorno de demonstrativos de pagamento das operadoras (manual ou importação XML de retorno TISS), destacando procedimentos pagos integralmente, pagos parcialmente ou **glosados** (com código/motivo da glosa ANS), controlando prazos para abertura e acompanhamento de **recurso de glosa**. | Importante |
| `RF-CNV-007` | **Integração Opcional com Financeiro (`MOD-FIN`):** Quando `MOD-FIN` estiver ativo, o fechamento do lote gera automaticamente a previsão de **Contas a Receber** contra a operadora (com data prevista conforme prazo contratual) e a coparticipação do paciente gera lançamento individual; ao baixar o pagamento do lote, permite conciliar glosas e liberar comissões dos dentistas. Quando `MOD-FIN` estiver desativado, o módulo continua gerenciando tabelas, guias e relatórios de produção normalmente. | Essencial |

---

## 3. Cadastro de Inventário e Materiais de Consumo (`MOD-EST`)

Divide-se em duas frentes complementares: **Materiais de Consumo** (insumos descartáveis, resinas, anestésicos, medicamentos, materiais de esterilização) e **Inventário Patrimonial / Equipamentos** (cadeiras, autoclaves, compressores, fotopolimerizadores, sensores, computadores). Opera de forma totalmente independente do financeiro.

### 3.1. Requisitos Funcionais — Materiais de Consumo

| ID | Requisito Funcional | Prioridade |
| :--- | :--- | :--- |
| `RF-EST-001` | **Cadastro de Materiais de Consumo:** Cadastrar insumos com código interno/EAN (código de barras), nome, categoria (Descartáveis, Anestésicos, Dentística, Endodontia, Cirurgia, Biossegurança/Esterilização, etc.), fabricante, registro **ANVISA**, unidade de compra vs. unidade de consumo (com fator de conversão — ex.: 1 caixa = 50 tubetes), estoque mínimo (ponto de reposição), estoque máximo, custo médio ponderado e fornecedor preferencial. | Essencial |
| `RF-EST-002` | **Controle de Lotes e Validades (FEFO):** Controlar obrigatoriamente **número de lote** e **data de validade** para itens perecíveis/medicamentos/materiais estéreis, sugerindo consumo pela regra **FEFO** (*First Expired, First Out*) e gerando alertas automáticos para itens próximos do vencimento (ex.: 90, 60 e 30 dias) e itens vencidos (bloqueando baixa para uso clínico). | Essencial |
| `RF-EST-003` | **Múltiplos Locais de Armazenamento:** Permitir controlar saldos por localização física (ex.: *Almoxarifado Central*, *Sala 01*, *Sala 02*, *CME / Esterilização*), com registro de transferências internas entre locais. | Importante |
| `RF-EST-004` | **Movimentações de Estoque:** Registrar entradas (compra, bonificação, devolução, entrada via XML NF-e se `MOD-FISC` ativo), saídas (uso clínico manual, consumo interno, perda/quebra, descarte por vencimento) e ajustes de inventário (sempre exigindo motivo/justificativa e registrando usuário responsável). | Essencial |
| `RF-EST-005` | **Baixa Automática ou Assistida por Procedimento (Integração com `MOD-CLIN` / `MOD-SERV`):** Ao finalizar um procedimento que possua ficha técnica de insumos, sugerir/efetuar a baixa automática dos materiais do local da sala de atendimento (permitindo ao dentista ou ASB confirmar ou ajustar quantidades reais e o lote utilizado — garantindo rastreabilidade de implantes/biomateriais no prontuário do paciente). | Importante |
| `RF-EST-006` | **Fornecedores e Ordens de Compra:** Cadastrar dentais/fornecedores (CNPJ, contatos, prazo de entrega), gerar listas automáticas de sugestão de compra para itens abaixo do estoque mínimo, emitir pedidos/ordens de compra e realizar conferência parcial ou total no recebimento. *(Se `MOD-FIN` ativo, a confirmação da entrada gera automaticamente conta a pagar.)* | Importante |
| `RF-EST-007` | **Balanço / Contagem de Inventário Periódico:** Fluxo guiado para contagem física de estoque (com suporte a leitor de código de barras), comparando saldo do sistema vs. saldo contado e gerando relatório de divergências antes de aplicar ajustes. | Importante |

### 3.2. Requisitos Funcionais — Inventário Patrimonial e Equipamentos

| ID | Requisito Funcional | Prioridade |
| :--- | :--- | :--- |
| `RF-PAT-001` | **Cadastro de Bens e Equipamentos:** Cadastrar equipamentos clínicos e administrativos com código de patrimônio/etiqueta, descrição, marca/modelo, número de série, nota fiscal/data de aquisição, valor de compra, prazo de garantia, localização (unidade/sala) e status (`Em Uso`, `Em Manutenção`, `Inativo`, `Baixado`). | Essencial |
| `RF-PAT-002` | **Agenda de Manutenção Preventiva e Calibração:** Registrar plano de manutenção preventiva, calibração e testes biológicos/químicos (ex.: autoclave, compressor, aparelho de raio-X, cadeira odontológica) com alertas automáticos de vencimento, histórico de ordens de serviço técnicas, empresa prestadora e anexos de laudos/certificados. | Importante |

### 3.3. Regras de Negócio de Estoque

- **`RN-EST-001`:** O sistema deve impedir (ou exigir aprovação gerencial explícita) a saída de materiais com data de validade expirada para uso clínico.
- **`RN-EST-002`:** Para materiais implantáveis ou rastreáveis (ex.: implantes dentários, enxertos ósseos, membranas), o sistema deve permitir vincular o **número de lote e registro ANVISA** diretamente à evolução clínica do paciente, atendendo às exigências de tecnovigilância da ANVISA.

---

## 4. Gestão de Laboratório de Prótese (`MOD-PROT`) — Funcionalidade Complementar

Módulo opcional de alto valor operacional para clínicas que trabalham com próteses, alinhadores, placas miorrelaxantes e aparelhos ortodônticos terceirizados.

| ID | Requisito Funcional | Prioridade |
| :--- | :--- | :--- |
| `RF-PRT-001` | **Cadastro de Laboratórios Parceiros:** Cadastrar protéticos/laboratórios com tabela de serviços protéticos, prazos médios de entrega e contatos. | Importante |
| `RF-PRT-002` | **Ordem de Serviço Protética (OS):** Emitir OS vinculada ao paciente, dentista, dente(s) e consulta de prova/entrega, informando cor (escala Vita), material, observações técnicas e arquivos digitais anexos (ex.: escaneamentos STL do `MOD-PER`). | Importante |
| `RF-PRT-003` | **Rastreamento de Envios e Retornos:** Controlar status da peça (`Solicitada`, `Enviada ao Laboratório`, `Em Produção`, `Recebida na Clínica`, `Em Prova`, `Retornada para Ajuste`, `Entregue ao Paciente`), exibindo alerta na agenda caso a consulta de entrega esteja próxima e a peça ainda não tenha chegado à clínica. *(Se `MOD-FIN` ativo, lança custo do laboratório em Contas a Pagar e opcionalmente abate da base de comissão do dentista.)* | Importante |
