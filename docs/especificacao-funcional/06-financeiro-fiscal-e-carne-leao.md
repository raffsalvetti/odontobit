# 06 — Gestão Financeira, Fiscal e Carnê-Leão

**Módulos abrangidos:** `MOD-FIN` (Opcional — Gestão Financeira e Livro Caixa multi-moeda; extensões **Carnê-Leão/DMED** habilitadas quando `MOD-LOC-BR` ativo) e `MOD-FISC` (Opcional — Integração Fiscal eletrônica, com NFS-e e NF-e brasileiros condicionados a `MOD-LOC-BR`).

> **Princípio de Independência Modular:** Todo este domínio (`MOD-FIN` e `MOD-FISC`) pode ser **completamente desativado** em clínicas que utilizem ERPs contábeis/financeiros externos, sem causar qualquer restrição ou degradação nos módulos de pacientes, agenda, prontuário, documentos clínicos, convênios, estoque, CRM ou periféricos.

---

## 1. Gestão Financeira Básica e Avançada (`MOD-FIN`)

### 1.1. Livro Caixa e Contas Financeiras

| ID | Requisito Funcional | Prioridade |
| :--- | :--- | :--- |
| `RF-FIN-001` | **Cadastro de Contas / Caixas:** Gerenciar múltiplas contas financeiras (Caixa físico da recepção, Contas bancárias correntes, Contas de maquininhas de cartão/gateways PIX e Cofre) com saldo inicial, saldo atual em tempo real e transferências entre contas. | Essencial |
| `RF-FIN-002` | **Plano de Contas Odontológico Configurável:** Fornecer plano de contas hierárquico padrão (Receitas: Consultas Particulares, Procedimentos, Convênios, Ortodontia; Despesas: Materiais Odontológicos, Laboratório de Prótese, Aluguel, Energia/Água, CRO/Conselhos, Folha/Encargos, Impostos, Marketing, Taxas de Cartão) personalizável pela clínica, indicando quais categorias são **dedutíveis no Livro Caixa (Carnê-Leão)** para Pessoa Física. | Essencial |
| `RF-FIN-003` | **Livro Caixa Detalhado (Visão Diária e Mensal):** Exibir todas as entradas, saídas e **contra-lançamentos de estorno** efetivamente realizados (regime de caixa, usando a data normalizada pela `units.timezone`) em ordem cronológica com saldo acumulado linha a linha, preservando intactos os saldos de dias já encerrados, com filtros por conta, categoria, forma de pagamento, dentista, paciente/fornecedor, centro de custo/unidade e classificação fiscal (dedutível/não dedutível). | Essencial |
| `RF-FIN-004` | **Abertura e Fechamento de Caixa Diário:** Permitir abrir caixa de balcão com fundo de troco, registrar sangrias e suprimentos ao longo do dia e realizar fechamento com conferência por meio de pagamento (dinheiro, PIX, débito, crédito), apontando eventuais quebras/sobras e gerando comprovante de fechamento auditável. | Essencial |

### 1.2. Contas a Receber, Recebimentos e Inadimplência

| ID | Requisito Funcional | Prioridade |
| :--- | :--- | :--- |
| `RF-FIN-005` | **Contas a Receber e Parcelamento:** Gerar títulos a receber manualmente ou automaticamente a partir de orçamentos aprovados (`MOD-CLIN`, com alocação opcional por `treatment_plan_item_id` para viabilizar rateio de repasses entre dentistas executores), consultas (`MOD-AGE`) ou lotes de convênios (`MOD-CONV`), suportando entrada + parcelamento (com aritmética exata em *minor units* e ajuste determinístico de resto na última parcela), recorrência mensal (ex.: mensalidade ortodôntica), juros/multa configuráveis em caso de atraso e descontos com alçada por perfil. | Essencial |
| `RF-FIN-006` | **Múltiplas Formas de Pagamento e Taxas:** Registrar recebimentos na moeda configurada do tenant (`currency_code`, em `BIGINT` *minor units*) utilizando meios universais (Dinheiro, Cartão de Débito, Cartão de Crédito — à vista ou parcelado registrando `gross_amount_minor`, `fee_amount_minor`, `net_amount_minor` e `installments_count` —, Transferência Bancária, Cheque e Pagamento Instantâneo) além dos meios específicos expostos pelo `CountryPack` ativo (ex.: PIX com QR Code e Boleto no `MOD-LOC-BR`) ou pagamento misto. | Essencial |
| `RF-FIN-007` | **Emissão de Recibo / Comprovante Odontológico e Controle Receita Saúde:** Para todo recebimento liquidado, permitir gerar, imprimir (nos formatos de papel do `CountryPack` ativo ou térmico) e enviar por e-mail/mensageiro um documento numerado contendo dados da clínica/dentista (`tax_id` e licença profissional), nome e documento do pagador, nome e documento do paciente beneficiário (quando diferentes), descrição dos serviços, valor pago na moeda do tenant (e por extenso no idioma do tenant) e data. No Brasil (`MOD-LOC-BR`), para profissionais **Pessoa Física (PF)** atendendo pacientes PF (IN RFB nº 2.240/2024 — **Receita Saúde**, obrigatório desde 01/01/2025), o PDF emitido deve ser rotulado explicitamente como **"Comprovante Interno de Pagamento — não substitui o Recibo Oficial no app Receita Saúde"** e o recebimento deve manter controle de pendência/conciliação fiscal por parcela quitada (`fiscal_receipt_status`: `PENDING` / `ISSUED_EXTERNAL` / `EXEMPT_PJ`, `fiscal_receipt_ref`). | Essencial |
| `RF-FIN-008` | **Estorno Contábil e Renegociação Auditados:** Permitir estornar pagamentos ou renegociar parcelas vencidas (reagrupando em novas parcelas) apenas para perfis autorizados, exigindo justificativa obrigatória e preservando o histórico original no log de auditoria. O estorno de pagamento liquidado **nunca** exclui nem reescreve saldos passados no Livro Caixa — gera um **contra-lançamento negativo na data efetiva do estorno** e registra evento imutável `REVOKED` em `document_verification_events` para que a verificação pública via QR Code do recibo original exiba claramente a revogação. | Essencial |

### 1.3. Contas a Pagar, Fluxo de Caixa e Repasse de Profissionais

| ID | Requisito Funcional | Prioridade |
| :--- | :--- | :--- |
| `RF-FIN-009` | **Contas a Pagar e Despesas Recorrentes:** Cadastrar despesas avulsas, parceladas ou recorrentes (aluguel, folha, contas de consumo, fornecedores de insumos via `MOD-EST`, laboratórios de prótese via `MOD-PROT`), com anexo de boleto/comprovante/nota fiscal e alertas de vencimento. | Essencial |
| `RF-FIN-010` | **Fluxo de Caixa (Previsto vs. Realizado) e DRE Gerencial:** Exibir projeção diária, semanal e mensal de entradas previstas, saídas previstas e saldo projetado, além de Demonstrativo de Resultado do Exercício (**DRE gerencial**) por competência e por caixa. | Essencial |
| `RF-FIN-011` | **Conciliação Bancária (OFX / Extrato):** Permitir importar extrato bancário (arquivo OFX/CSV) para conciliar automaticamente lançamentos do sistema com movimentações reais da conta bancária. | Importante |
| `RF-FIN-012` | **Comissionamento e Repasse de Cirurgiões-Dentistas:** Calcular automaticamente o repasse devido a cada dentista parceiro por período, suportando regras configuráveis: percentual fixo ou por procedimento, gatilho por **procedimento executado** ou **efetivamente recebido do paciente/convênio**, com desconto configurável de taxas de cartão, custos de laboratório de prótese, materiais especiais e impostos. Gera demonstrativo analítico detalhado para aprovação do dentista e lança o pagamento em Contas a Pagar. | Essencial |
| `RF-FIN-013` | **Cobrança Digital de Pacientes via Gateway/PSP (PIX Dinâmico, Boleto e Link de Pagamento):** Disponibilizar camada adaptadora desacoplada para integração com provedores de pagamento (PSP/subcontas suportados pelo `CountryPack` ativo), permitindo gerar a partir de títulos em Contas a Receber (`RF-FIN-005`) cobranças digitais enviáveis ao paciente — **PIX dinâmico** (QR Code / Copia-e-Cola), **Boleto bancário registrado** e **Link de Pagamento** (cartão/PIX) — com liquidação automática via webhook, registro das taxas do provedor e degradação graciosa para registro manual (`RF-FIN-006`) quando nenhum gateway estiver habilitado. | Importante |

### 1.4. Regras de Negócio Financeiras

- **`RN-FIN-001` (Idempotência e Desacoplamento de Cobranças via PSP):** Todo webhook de confirmação de pagamento recebido de um provedor externo (`RF-FIN-013`) deve ter sua assinatura criptográfica validada e ser processado de forma idempotente por identificador de evento (impedindo baixas duplicadas no Livro Caixa); a indisponibilidade ou desativação do gateway PSP nunca impede o registro manual de recebimentos (`RF-FIN-006`) nem a operação dos demais módulos.

---

## 2. Exportações Fiscais por País — Receita Saúde, Carnê-Leão (IRPF) e DMED (`MOD-FIN` + `MOD-LOC-BR`)

O módulo `MOD-FIN` permanece 100% agnóstico de país, expondo um mecanismo genérico de validação e geração de exportações regulatórias (`tax_exports` + rotas `/api/v1/financial/tax-exports/{exportType}/validate|export`) despachado para o `TaxExportProvider` do `CountryPack` ativo (`ADR-0008`). No Brasil (habilitado somente quando `MOD-FIN` e `MOD-LOC-BR` estiverem ambos ativos — `RN-LOC-002`), o pacote atende à legislação vigente pós-2025 (**IN RFB nº 2.240/2024 — Receita Saúde**): separa o **painel de conciliação de receitas PF** (cujos recibos oficiais devem ser emitidos por parcela recebida no app Receita Saúde, alimentando automaticamente o Carnê-Leão Web) da **escrituração e exportação de despesas dedutíveis do Livro Caixa (Carnê-Leão Web)** para cirurgiões-dentistas PF, além da **DMED** para clínicas PJ.

### 2.1. Requisitos Funcionais

| ID | Requisito Funcional | Prioridade |
| :--- | :--- | :--- |
| `RF-IR-001` | **Classificação Fiscal de Lançamentos para Receita Saúde e Carnê-Leão (PF):** Vincular cada recebimento de Pessoa Física aos campos exigidos pela Receita Federal: **Data efetiva do recebimento** (1 recibo por parcela quitada no Receita Saúde), **CPF do Titular do Pagamento (Pagador)**, **CPF do Beneficiário do Serviço (Paciente)** (obrigatório quando distinto do pagador, ex.: pai pagando tratamento do filho), **Valor recebido**, **Histórico/Descrição**, **Código de Ocupação (Cirurgião-Dentista)** e **status de conciliação Receita Saúde** (`fiscal_receipt_status`, `fiscal_receipt_ref`). Para despesas do consultório, mapear automaticamente para as **Naturezas de Despesas Dedutíveis do Livro Caixa** da Receita Federal (ex.: *P01.01.0001 — Água*, *Energia*, *Aluguel*, *Material odontológico/consumo*, *Empregados/INSS*, *CRO/Anuidade*, *Serviços de terceiros/protético*, etc.). | Essencial |
| `RF-IR-002` | **Validador Pré-Exportação e Painel de Pendências Receita Saúde (Auditoria Fiscal):** Antes de encerrar a competência do mês/ano, executar validação automática listando pendências impeditivas: parcelas recebidas de PF ainda sem confirmação de emissão no **Receita Saúde** (com atalho de cópia rápida de CPF pagador/beneficiário, valor e data efetiva), recebimentos sem CPF do pagador ou beneficiário, CPFs inválidos, despesas dedutíveis sem documento comprobatório/histórico, ou lançamentos não classificados — permitindo correção rápida em tela dedicada. | Essencial |
| `RF-IR-003` | **Exportação no Layout Oficial do Carnê-Leão Web (Despesas Dedutíveis / Conferência Receita Saúde):** Gerar arquivo CSV/TXT estruturado no padrão aceito pelo **Carnê-Leão Web (Portal e-CAC)** focado em **pagamentos/despesas dedutíveis escrituradas em Livro Caixa** (evitando duplicidade com receitas PF já integradas automaticamente via Receita Saúde, com opção explícita de conferência separada), além de exportar planilha conferência (XLSX) e **Relatório de Livro Caixa Oficial (PDF)** pronto para envio ao contador ou arquivamento fiscal. | Essencial |
| `RF-IR-004` | **Simulador/Resumo Mensal de Base de Cálculo IRPF:** Exibir painel mensal resumindo: Total de Receitas PF, Total de Despesas Dedutíveis (respeitando o teto legal de dedução limitado às receitas do mês, com controle de transporte de excesso de despesas para meses seguintes dentro do mesmo ano-calendário, conforme regra da Receita Federal), Base de Cálculo estimada e lembrete de vencimento do DARF. | Importante |
| `RF-IR-005` | **Exportação Auxiliar para DMED (Clínicas PJ):** Para estabelecimentos Pessoa Jurídica, consolidar anualmente todos os recebimentos particulares de pacientes/responsáveis (CPF pagador, Nome pagador, CPF beneficiário, Nome beneficiário, Data de nascimento quando dependente sem CPF e Valor total recebido no ano-calendário), gerando relatório conferência e arquivo no layout oficial do programa **DMED da Receita Federal**. | Importante |

### 2.2. Regras de Negócio Fiscais (Carnê-Leão / DMED)

- **`RN-IR-001` (Regime de Caixa Estrito):** Tanto o Carnê-Leão quanto a DMED consideram exclusivamente valores **efetivamente recebidos** dentro da data da competência (regime de caixa), nunca valores apenas orçados ou parcelados ainda não quitados.
- **`RN-IR-002` (Separação de Profissionais):** Em consultórios compartilhados por mais de um dentista PF que dividam despesas comuns (rateio), o sistema deve permitir configurar percentuais de rateio de despesas dedutíveis e gerar a exportação do Carnê-Leão individualizada por CPF/CRO de cada dentista.
- **`RN-IR-003` (Responsabilidade Contábil):** O sistema deve exibir aviso claro de que os arquivos exportados e cálculos estimados são ferramentas de apoio à escrituração, recomendando revisão final pelo profissional ou contador responsável antes da transmissão à Receita Federal.

---

## 3. Integração para Emissão e Entrada de Notas Fiscais (`MOD-FISC`)

Abrange tanto a **emissão de Notas Fiscais de Serviços Eletrônica (NFS-e)** para pacientes e convênios quanto a **admissão/entrada de Notas Fiscais (NF-e / NFC-e)** recebidas de fornecedores. Depende obrigatoriamente de `MOD-FIN`.

### 3.1. Emissão de NFS-e (Saída — Prestação de Serviços Odontológicos)

| ID | Requisito Funcional | Prioridade |
| :--- | :--- | :--- |
| `RF-FIS-001` | **Configuração Fiscal e Certificado Digital:** Permitir cadastrar certificado digital **A1 (.pfx/.p12)** (armazenado criptografado, com alerta de vencimento), série/numeração RPS, CNAE odontológico, código de serviço municipal (LC 116 — item 4.12 Odontologia), código NBS/Padrão Nacional NFS-e, alíquota de ISS, regime especial de tributação (ex.: Sociedade Uniprofissional, Simples Nacional) e retenções federais (IRRF, CSLL, PIS, COFINS — aplicáveis principalmente em faturamento para convênios PJ). | Essencial |
| `RF-FIS-002` | **Arquitetura via Gateway/Integrador Fiscal Desacoplado:** A integração de emissão de NFS-e deve utilizar uma camada adaptadora compatível com o **Padrão Nacional de NFS-e** e provedores agregadores fiscais de mercado (para cobrir a diversidade de layouts das prefeituras brasileiras), suportando ambiente de **Homologação (testes)** e **Produção**. | Essencial |
| `RF-FIS-003` | **Emissão Individual e em Lote:** Permitir emitir NFS-e diretamente a partir de um recebimento quitado (1 clique), de forma avulsa, ou **em lote** (ex.: selecionar todos os recebimentos particulares do dia/mês ou o fechamento de um lote de convênio e transmitir em fila assíncrona com acompanhamento de status). | Essencial |
| `RF-FIS-004` | **Gestão do Ciclo da NFS-e:** Acompanhar status (`Pendente`, `Processando`, `Autorizada`, `Rejeitada`, `Cancelada`, `Substituída`), exibir mensagens legíveis de erro da prefeitura em caso de rejeição (permitindo corrigir dados cadastrais e reenviar), permitir **cancelamento** ou **substituição** (dentro das regras da prefeitura, com justificativa) e baixar/armazenar automaticamente o **XML oficial** e o **DANFSe (PDF)**. | Essencial |
| `RF-FIS-005` | **Entrega Automática ao Paciente/Convênio e ao Contador:** Enviar automaticamente o PDF e XML da NFS-e autorizada por e-mail/WhatsApp ao tomador do serviço e oferecer pacote mensal compactado (ZIP com todos os XMLs + planilha resumo) para download pelo contador. | Essencial |

### 3.2. Admissão / Entrada de Notas Fiscais de Fornecedores (NF-e / NFC-e)

| ID | Requisito Funcional | Prioridade |
| :--- | :--- | :--- |
| `RF-FIS-006` | **Importação de NF-e por XML ou Chave de Acesso:** Permitir importar notas fiscais eletrônicas de compra de materiais, equipamentos ou serviços (upload do arquivo `.xml` ou consulta automatizada via SEFAZ/Distribuição DF-e quando habilitada), extraindo automaticamente emitente (fornecedor), número/série, data de emissão, itens, quantidades, valores, lotes/validades (quando presentes na tag `<rastro>` do XML) e duplicatas/parcelas. | Importante |
| `RF-FIS-007` | **Integração Automática com Estoque e Contas a Pagar:** Ao confirmar a entrada de uma NF-e importada: (a) lançar automaticamente as parcelas/duplicatas em **Contas a Pagar** (`MOD-FIN`) já vinculadas ao fornecedor e ao arquivo XML; e (b) **se `MOD-EST` estiver ativo**, mapear os produtos do XML para o catálogo interno de materiais e dar entrada automática no estoque (inclusive com fator de conversão de embalagem e lotes/validades). | Importante |
| `RF-FIS-008` | **Manifestação do Destinatário (Opcional PJ):** Para clínicas PJ com certificado A1, permitir visualizar notas emitidas contra o CNPJ da clínica e registrar Ciência/Confirmação da Operação na SEFAZ. | Desejável |

### 3.3. Regras de Negócio Fiscais

- **`RN-FIS-001`:** O sistema deve impedir emissão duplicada de NFS-e para um mesmo recebimento já vinculado a uma NFS-e autorizada (salvo após cancelamento efetivo da nota anterior).
- **`RN-FIS-002`:** O certificado digital A1 e sua senha devem ser armazenados com criptografia forte em repouso (envelope encryption / KMS) e nunca expostos em logs, APIs ou backups sem proteção.
- **`RN-FIS-003`:** Caso `MOD-FISC` esteja desativado, o `MOD-FIN` permanece 100% funcional emitindo recibos simples e exportações contábeis/Carnê-Leão.
