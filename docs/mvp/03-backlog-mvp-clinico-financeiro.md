# 03 — Backlog do MVP (Parte 2): Serviços, Clínico, Financeiro e Relatórios

Este documento detalha os épicos **`EP-05` a `EP-09`**, que entregam o valor clínico, documental, financeiro opcional (Carnê-Leão) e analítico essencial da Release 1 (`MOD-SERV`, `MOD-CLIN`, `MOD-FIN` e `MOD-REL`).

---

## `EP-05` — Catálogo de Serviços e Tabela de Preços Particular

- **Módulo:** `MOD-SERV` *(Opcional — Escopo Essencial no MVP)*
- **Release:** MVP (Release 1 — Sprint 3)
- **Dependências:** `EP-01`, `EP-02`
- **Objetivo:** Padronizar procedimentos, exames e consultas odontológicas (com código TUSS, duração e escopo anatômico) e manter a tabela de preços particular vigente da clínica.
- **Requisitos cobertos:** `RF-SRV-001`, `RF-SRV-002`, `RF-SRV-003`, `RF-SRV-004` *(1 tabela vigente no MVP)*, `RN-SRV-001`, `RN-SRV-002`.

### `US-05-01` — Catálogo de Consultas, Procedimentos e Exames (TUSS e Escopo Anatômico)
- **Prioridade:** `P1` | **Tamanho:** `M`
- **História:** Como **Administrador da Clínica**, quero cadastrar e manter o catálogo de consultas, procedimentos odontológicos e exames (com código interno, código TUSS, especialidade, duração padrão e escopo anatômico), para padronizar agendamentos, orçamentos e solicitações de exames.
- **Rastreabilidade:** `RF-SRV-001`, `RF-SRV-002`, `RF-SRV-003`
- **Critérios de Aceite:**
  1. Suporta classificação por tipo (`Consulta`, `Procedimento`, `Exame`, `Pacote/Combo`), especialidade odontológica, código TUSS e duração média em minutos.
  2. Define escopo anatômico de aplicação (`Dente`, `Face(s)`, `Arcada`, `Quadrante` ou `Geral`).
  3. Itens inativados deixam de aparecer em novos agendamentos/orçamentos sem alterar registros históricos.

### `US-05-02` — Carga Inicial da Tabela de Referência TUSS Odontológica
- **Prioridade:** `P2` | **Tamanho:** `P`
- **História:** Como **Administrador da Clínica**, quero contar com uma base pré-carregada de procedimentos e exames odontológicos no padrão TUSS para ativar apenas os que minha clínica oferece, evitando cadastro manual do zero.
- **Rastreabilidade:** `RF-SRV-002`, `RN-SRV-002`, `RNF-LEG-002`
- **Critérios de Aceite:**
  1. Ao ativar `MOD-SERV`, o tenant pode importar/habilitar itens a partir do pacote versionado da tabela TUSS odontológica.
  2. Permite busca rápida por código TUSS ou descrição e ativação individual ou por especialidade.

### `US-05-03` — Tabela de Preços Particular Vigente
- **Prioridade:** `P1` | **Tamanho:** `P`
- **História:** Como **Administrador da Clínica**, quero definir os preços particulares (valor de venda e valor mínimo permitido para controle de desconto) dos itens do catálogo, para que orçamentos e atendimentos utilizem preços padronizados e imutáveis no histórico.
- **Rastreabilidade:** `RF-SRV-004`, `RN-SRV-001`
- **Critérios de Aceite:**
  1. Permite informar valor de venda e preço mínimo permitido para cada item ativo na tabela particular vigente.
  2. Alterações posteriores de preço atualizam apenas novos orçamentos/atendimentos, **nunca** modificando retroativamente valores já aprovados ou faturados (`RN-SRV-001`).

---

## `EP-06` — Prontuário Eletrônico, Odontograma e Planos de Tratamento

- **Módulo:** `MOD-CLIN` *(Opcional — Escopo Essencial no MVP)*
- **Release:** MVP (Release 1 — Sprints 5 e 6)
- **Dependências:** `EP-01`, `EP-02`, `EP-03` *(integração opcional com `EP-04`, `EP-05` e `EP-08`)*
- **Objetivo:** Permitir o registro clínico completo com segurança médico-legal (guarda de 20 anos e imutabilidade pós-assinatura), anamnese com alertas automáticos, odontograma gráfico FDI e aprovação de orçamentos.
- **Requisitos cobertos:** `RF-CLN-001`, `RF-CLN-003`, `RF-CLN-004`, `RF-CLN-005`, `RF-CLN-006`, `RF-CLN-007`, `RNF-LEG-001`, `RNF-DIS-002`.

### `US-06-01` — Anamnese Configurável com Geração Automática de Alertas Clínicos
- **Prioridade:** `P0` | **Tamanho:** `M`
- **História:** Como **Cirurgião-Dentista**, quero criar modelos de anamnese odontológica (com perguntas que geram alerta automático) e preenchê-los com o paciente, para manter o histórico sistêmico organizado e destacar riscos críticos em toda a clínica.
- **Rastreabilidade:** `RF-CLN-001`, `RF-PAC-003`
- **Critérios de Aceite:**
  1. Sistema inclui modelo padrão de anamnese odontológica e permite criar/editar modelos adicionais com perguntas do tipo Sim/Não (+ detalhe), múltipla escolha e texto livre.
  2. Respostas marcadas como críticas (ex.: alergia a penicilina, gestante, uso de anticoagulantes) alimentam automaticamente a barra de alertas críticos da ficha do paciente (`RF-PAC-003`).
  3. Atualizações futuras da anamnese criam novas versões datadas, preservando as respostas anteriores para histórico médico-legal.

### `US-06-02` — Evolução Clínica Imutável Pós-Assinatura e Adendos
- **Prioridade:** `P0` | **Tamanho:** `M`
- **História:** Como **Cirurgião-Dentista**, quero registrar a evolução clínica de cada atendimento (com rascunho resiliente) e finalizá-la/assiná-la tornando-a imutável, para garantir validade médico-legal conforme as normas do CFO.
- **Rastreabilidade:** `RF-CLN-004`, `RF-CLN-005`, `RNF-LEG-001`, `RNF-DIS-002`
- **Critérios de Aceite:**
  1. Permite registrar queixa principal, exame clínico, procedimentos realizados (do catálogo `MOD-SERV` ou texto livre se desativado), observações e anexos vinculados à consulta/paciente.
  2. Rascunhos em digitação são salvos localmente de forma temporária para evitar perda em oscilações breves de rede (`RNF-DIS-002`).
  3. Após *Finalizar/Assinar Evolução* (identificada com nome, CRO e data/hora), o texto torna-se estritamente imutável; correções posteriores só podem ser feitas via **Adendo/Retificação** datado e identificado.
  4. Perfis sem permissão de acesso clínico (`RN-PER-003` / `RF-PER-005`) não visualizam evoluções nem endpoints da API.

### `US-06-03` — Odontograma Gráfico Interativo (FDI Permanente e Decídua)
- **Prioridade:** `P1` | **Tamanho:** `G`
- **História:** Como **Cirurgião-Dentista**, quero registrar achados clínicos, condições pré-existentes, procedimentos planejados e realizados diretamente em um odontograma gráfico interativo (dente e faces), para visualizar rapidamente o estado bucal do paciente.
- **Rastreabilidade:** `RF-CLN-003`
- **Critérios de Aceite:**
  1. Exibe graficamente dentição permanente (FDI 11–48) e decídua (FDI 51–85), com seleção de dente inteiro, faces (M, D, O/I, V, L/P), raiz ou arcada.
  2. Diferencia visualmente por cor/ícone: *Condição Pré-existente*, *Planejado* e *Realizado*, com histórico temporal das marcações.
  3. Itens planejados no odontograma podem ser adicionados diretamente a um Plano de Tratamento/Orçamento.

### `US-06-04` — Planos de Tratamento, Orçamentos e Ciclo de Aprovação
- **Prioridade:** `P1` | **Tamanho:** `M`
- **História:** Como **Cirurgião-Dentista**, quero montar planos de tratamento/orçamentos vinculados ao odontograma, imprimir/enviar o PDF ao paciente e aprová-los (integrando automaticamente ao financeiro apenas quando `MOD-FIN` estiver ativo), para formalizar tratamentos com transparência.
- **Rastreabilidade:** `RF-CLN-006`, `RF-CLN-007`, `RN-MOD-001`, `RN-SRV-001`
- **Critérios de Aceite:**
  1. Permite adicionar procedimentos (da tabela `MOD-SERV` ou texto livre com valor manual se `MOD-SERV` desativado), dentes/faces, descontos (respeitando alçada/preço mínimo), validade e condições de pagamento.
  2. Controla status (`Rascunho`, `Apresentado`, `Aprovado`, `Reprovado`, `Expirado`, `Em Execução`, `Concluído`) e gera PDF padronizado com logomarca da clínica.
  3. Ao marcar como `Aprovado`: **se `MOD-FIN` estiver ativo**, oferece geração automática das contas a receber; **se `MOD-FIN` estiver desativado**, conclui a aprovação apenas no escopo clínico sem erros nem telas financeiras.

---

## `EP-07` — Emissão e Impressão de Documentos Clínicos

- **Módulo:** `MOD-CLIN` *(Opcional — Escopo Essencial no MVP)*
- **Release:** MVP (Release 1 — Sprints 6 e 7)
- **Dependências:** `EP-02`, `EP-03`, `EP-06` *(integração opcional com `EP-05`)*
- **Objetivo:** Permitir a emissão ágil, padronizada e auditável de receitas (simples e controle especial 2 vias), atestados (com controle ético de CID-10), solicitações de exames e declarações, com impressão A4/A5/timbrado e arquivamento imutável no prontuário.
- **Requisitos cobertos:** `RF-DOC-001` a `RF-DOC-007`, `RF-DOC-009`, `RF-DOC-010`, `RN-DOC-001`, `RN-DOC-002`, `RN-DOC-003`, `RN-CLI-001`.

### `US-07-01` — Receituário Simples com Base de Medicamentos, Kits Favoritos e Alerta de Alergia
- **Prioridade:** `P0` | **Tamanho:** `M`
- **História:** Como **Cirurgião-Dentista**, quero emitir receitas simples rapidamente a partir de uma base de medicamentos ou kits favoritos — sendo alertado em caso de alergia do paciente —, para prescrever com agilidade e segurança clínica.
- **Rastreabilidade:** `RF-DOC-001`, `RF-DOC-003`, `RN-DOC-001`, `RN-DOC-003`
- **Critérios de Aceite:**
  1. Permite cadastrar medicamentos e criar **kits/protocolos favoritos** (ex.: *Pós-operatório Exodontia*) inseríveis em 1 clique e editáveis antes da emissão.
  2. Exibe alerta visual explícito antes da emissão caso o princípio ativo conste nas alergias registradas do paciente (`RN-DOC-003`).
  3. Restrito a usuários cadastrados como Cirurgião-Dentista com CRO ativo (`RN-DOC-001`); gera documento com cabeçalho da clínica e dados/CRO do profissional.

### `US-07-02` — Receituário de Controle Especial e Antimicrobianos (2 Vias ANVISA)
- **Prioridade:** `P0` | **Tamanho:** `M`
- **História:** Como **Cirurgião-Dentista**, quero emitir receitas de controle especial e antimicrobianos automaticamente formatadas em 2 vias conforme normas da ANVISA, para evitar recusas em farmácias e garantir conformidade sanitária.
- **Rastreabilidade:** `RF-DOC-002`, `RN-DOC-001`, `RN-DOC-003`
- **Critérios de Aceite:**
  1. Gera automaticamente **1ª Via (Retenção na Farmácia)** e **2ª Via (Orientação ao Paciente)** no layout regulamentar (Portaria 344/98 e RDC de antimicrobianos).
  2. Inclui campos obrigatórios de identificação do emitente, endereço completo do paciente, validade da receita e quadros de identificação do comprador e do fornecedor.
  3. Aplica a mesma verificação de alergias (`RN-DOC-003`) e restrição de CRO ativo (`RN-DOC-001`).

### `US-07-03` — Emissão de Atestados Odontológicos com Controle Ético de CID-10
- **Prioridade:** `P0` | **Tamanho:** `P`
- **História:** Como **Cirurgião-Dentista**, quero emitir atestados odontológicos de afastamento (em horas ou dias) com inclusão estritamente opcional e autorizada de CID-10, para atender o paciente respeitando o Código de Ética Odontológica e a LGPD.
- **Rastreabilidade:** `RF-DOC-004`, `RN-DOC-001`, `RN-DOC-002`
- **Critérios de Aceite:**
  1. Permite informar período de afastamento (horas ou dias corridos), data/hora do atendimento e texto padronizado/personalizável.
  2. O campo **CID-10** inicia sempre vazio/desmarcado e só é incluído no documento quando o dentista marca explicitamente a autorização do paciente (`RN-DOC-002`), imprimindo a declaração de autorização correspondente.
  3. Restrito a Cirurgião-Dentista com CRO ativo (`RN-DOC-001`).

### `US-07-04` — Emissão de Solicitações de Exames Complementares
- **Prioridade:** `P0` | **Tamanho:** `M`
- **História:** Como **Cirurgião-Dentista**, quero emitir solicitações estruturadas de exames de imagem, laboratoriais ou anatomopatológicos (usando o catálogo de exames, kits favoritos ou texto livre) e acompanhar seu status até o recebimento do resultado, para agilizar o diagnóstico complementar.
- **Rastreabilidade:** `RF-DOC-010`, `RN-DOC-001`
- **Critérios de Aceite:**
  1. Suporta seleção de exames do catálogo `MOD-SERV` (com código TUSS quando ativo), kits favoritos de exames (ex.: *Pré-operatório Cirurgia Oral*, *Planejamento de Implantes*) ou descrição livre.
  2. Contempla indicação/justificativa clínica, região/dente(s) opcionais, especificações técnicas (ex.: DICOM/PDF), caráter (`Eletivo`/`Urgência`), CID-10 opcional e clínica/laboratório parceiro sugerido (opcional).
  3. Mantém status do pedido (`Solicitado`, `Resultado Anexado`, `Avaliado`) com atalho para anexar o exame recebido na ficha do paciente.
  4. Emissão restrita a Cirurgião-Dentista com CRO ativo (`RN-DOC-001`).

### `US-07-05` — Declarações, Templates com Variáveis, Formatos de Impressão e Histórico Imutável
- **Prioridade:** `P1` | **Tamanho:** `M`
- **História:** Como **Dentista ou Recepcionista**, quero emitir declarações de comparecimento e declarações genéricas a partir de modelos com variáveis dinâmicas, imprimir em A4/A5/papel timbrado e consultar o histórico imutável de todos os documentos emitidos, para padronizar a comunicação clínica e administrativa.
- **Rastreabilidade:** `RF-DOC-005`, `RF-DOC-006`, `RF-DOC-007`, `RF-DOC-009`, `RN-DOC-001`, `RN-CLI-001`
- **Critérios de Aceite:**
  1. Declaração de comparecimento preenche automaticamente paciente (ou acompanhante) e horários de entrada/saída a partir do check-in/checkout da agenda; recepcionistas com permissão RBAC podem emiti-la.
  2. Permite criar/editar templates de declarações genéricas, encaminhamentos e orientações pós-operatórias com variáveis dinâmicas (`{{paciente.nome}}`, `{{clinica.nome}}`, `{{dentista.cro}}`, etc.).
  3. Suporta impressão/PDF em **A4**, **A5** e modo **papel timbrado físico** (ocultando cabeçalho/logo), gerando QR Code de verificação de autenticidade e opção de compartilhamento do PDF.
  4. Todo documento emitido fica arquivado em snapshot/PDF imutável no prontuário (reimpressões marcadas como *2ª via*), preservando os dados da clínica da data de emissão (`RN-CLI-001`).

---

## `EP-08` — Gestão Financeira Básica, Livro Caixa e Exportação Carnê-Leão

- **Módulo:** `MOD-FIN` *(Opcional — Ativável/Desativável no MVP)*
- **Release:** MVP (Release 1 — Sprints 7 e 8)
- **Dependências:** `EP-01`, `EP-02` *(integração opcional com `EP-03`, `EP-04` e `EP-06`)*
- **Objetivo:** Entregar controle financeiro essencial (contas a pagar/receber, recibos e livro caixa) com exportação validada para o **Carnê-Leão Web (IRPF)** — e provar em produção que o módulo pode ser desativado sem nenhum impacto nos demais módulos.
- **Requisitos cobertos:** `RF-FIN-001`, `RF-FIN-002`, `RF-FIN-003`, `RF-FIN-005`, `RF-FIN-006` *(sem gateway/MDR automático)*, `RF-FIN-007`, `RF-FIN-008`, `RF-FIN-009`, `RF-IR-001`, `RF-IR-002`, `RF-IR-003`, `RN-IR-001`, `RN-IR-002`, `RN-IR-003`.

### `US-08-01` — Cadastro de Contas Financeiras e Plano de Contas Odontológico
- **Prioridade:** `P1` | **Tamanho:** `P`
- **História:** Como **Administrador ou Dentista Autônomo**, quero configurar minhas contas/caixas e um plano de contas odontológico já sinalizando quais despesas são dedutíveis no Livro Caixa, para classificar corretamente entradas e saídas desde o início.
- **Rastreabilidade:** `RF-FIN-001`, `RF-FIN-002`, `RF-IR-001`
- **Critérios de Aceite:**
  1. Permite cadastrar contas (Caixa Recepção, Conta Bancária, Maquininha/PIX) com saldo inicial, saldo atual em tempo real e transferências entre contas.
  2. Fornece plano de contas padrão odontológico editável, com vínculo opcional de cada categoria de despesa à **Natureza de Despesa Dedutível da Receita Federal** (Carnê-Leão).

### `US-08-02` — Contas a Receber, Recebimentos, Parcelamento e Recibo Odontológico
- **Prioridade:** `P1` | **Tamanho:** `G`
- **História:** Como **Recepcionista ou Gestor Financeiro**, quero lançar contas a receber (manuais ou a partir de orçamentos aprovados), registrar pagamentos parciais/parcelados em múltiplos meios e emitir Recibo Odontológico numerado, para controlar o faturamento com segurança.
- **Rastreabilidade:** `RF-FIN-005`, `RF-FIN-006`, `RF-FIN-007`, `RF-FIN-008`, `RN-PAC-001`
- **Critérios de Aceite:**
  1. Permite criar lançamentos à vista ou parcelados (manuais ou gerados a partir de orçamento aprovado no `MOD-CLIN`), informando pagador (CPF obrigatório para recibo/Carnê-Leão) e beneficiário (paciente).
  2. Registra recebimentos em Dinheiro, PIX, Cartão Débito/Crédito, Boleto, Transferência ou pagamento misto.
  3. Gera e imprime **Recibo Odontológico** numerado (A4/A5/PDF) contendo CPF/CNPJ e CRO da clínica/dentista, CPF do pagador e do beneficiário, descrição e valor por extenso.
  4. Estorno ou exclusão de lançamento liquidado exige permissão específica + justificativa obrigatória, ficando registrado em auditoria.

### `US-08-03` — Contas a Pagar e Despesas Recorrentes
- **Prioridade:** `P1` | **Tamanho:** `P`
- **História:** Como **Gestor Financeiro ou Dentista Autônomo**, quero cadastrar contas a pagar avulsas, parceladas ou recorrentes (aluguel, energia, materiais, CRO, protético) com anexo de comprovante, para controlar vencimentos e despesas dedutíveis.
- **Rastreabilidade:** `RF-FIN-009`
- **Critérios de Aceite:**
  1. Permite cadastrar despesas com categoria do plano de contas, fornecedor/favorecido, data de vencimento, recorrência mensal opcional, anexo de boleto/comprovante e registro de pagamento efetivo.
  2. Destaca visualmente despesas vencidas e a vencer nos próximos 7 dias.

### `US-08-04` — Livro Caixa Diário e Mensal (Regime de Caixa)
- **Prioridade:** `P1` | **Tamanho:** `M`
- **História:** Como **Dentista Autônomo ou Gestor Financeiro**, quero consultar o Livro Caixa cronológico com saldo acumulado e filtros por conta, categoria, forma de pagamento e dedutibilidade fiscal, para acompanhar o caixa real do consultório.
- **Rastreabilidade:** `RF-FIN-003`, `RN-IR-001`
- **Critérios de Aceite:**
  1. Exibe exclusivamente movimentações efetivamente pagas/recebidas (regime de caixa) com saldo anterior, saldo acumulado linha a linha e totais do período.
  2. Permite filtrar por período, conta, categoria, forma de pagamento, profissional e classificação *Dedutível / Não Dedutível*.
  3. Exporta o **Livro Caixa** formatado em PDF (com cabeçalho da clínica) e CSV.

### `US-08-05` — Validador Pré-Exportação e Exportação para Carnê-Leão Web (IRPF)
- **Prioridade:** `P1` | **Tamanho:** `G`
- **História:** Como **Cirurgião-Dentista Pessoa Física**, quero validar minhas movimentações do mês e exportar o arquivo pronto para importação no **Carnê-Leão Web (e-CAC / Receita Federal)**, para reduzir horas de digitação manual e evitar erros na declaração do IRPF.
- **Rastreabilidade:** `RF-IR-001`, `RF-IR-002`, `RF-IR-003`, `RN-IR-001`, `RN-IR-002`, `RN-IR-003`
- **Critérios de Aceite:**
  1. **Validador pré-exportação** aponta todas as pendências da competência (recebimentos PF sem CPF do pagador ou do beneficiário, CPFs inválidos, despesas dedutíveis sem natureza fiscal mapeada) com atalho direto para correção.
  2. Considera exclusivamente valores efetivamente recebidos/pagos na competência (`RN-IR-001`), separando por CPF/CRO do profissional quando houver rateio de consultório compartilhado (`RN-IR-002`).
  3. Gera arquivo CSV/TXT no layout oficial de importação em lote do **Carnê-Leão Web** + relatório conferência em PDF/CSV, exibindo o aviso legal de conferência contábil (`RN-IR-003`).

---

## `EP-09` — Dashboard Inicial e Relatórios Essenciais Adaptativos

- **Módulo:** `MOD-REL` *(Opcional — Escopo Essencial no MVP)*
- **Release:** MVP (Release 1 — Sprint 8)
- **Dependências:** `EP-01` a `EP-08`
- **Objetivo:** Oferecer visibilidade gerencial imediata da operação do consultório, respeitando estritamente os módulos ativos no tenant e as permissões/escopo de cada usuário.
- **Requisitos cobertos:** `RF-REL-001`, `RF-REL-002`, `RF-REL-003`, `RN-PER-003`, `RN-MOD-001`.

### `US-09-01` — Dashboard Inicial Adaptativo por Perfil e Módulos Ativos
- **Prioridade:** `P1` | **Tamanho:** `M`
- **História:** Como **usuário da clínica**, quero ver ao entrar no sistema um painel inicial com os indicadores mais relevantes para minha função (sem exibir cartões de módulos desativados), para começar o dia com clareza operacional.
- **Rastreabilidade:** `RF-REL-001`, `RN-MOD-001`, `RN-PER-003`
- **Critérios de Aceite:**
  1. Exibe KPIs adaptados ao perfil e aos módulos ativos: consultas do dia, pacientes aguardando na sala de espera, confirmações pendentes, orçamentos em aberto (`MOD-CLIN`) e resumo de recebimentos/caixa do dia/mês (somente se `MOD-FIN` ativo e usuário autorizado).
  2. Dentistas com escopo `Apenas Próprios` visualizam apenas seus próprios indicadores.

### `US-09-02` — Relatórios Essenciais com Filtros Padronizados e Exportação (PDF/CSV)
- **Prioridade:** `P1` | **Tamanho:** `M`
- **História:** Como **Administrador ou Dentista**, quero emitir e exportar relatórios operacionais, clínicos, financeiros (quando ativo) e de acessos com filtros de período e profissional, para tomar decisões baseadas em dados.
- **Rastreabilidade:** `RF-REL-002`, `RF-REL-003`
- **Critérios de Aceite:**
  1. Disponibiliza os 4 relatórios essenciais do MVP conforme módulos ativos:
     - **Agenda & No-Show (`MOD-AGE`):** consultas por status, taxa de faltas/cancelamentos e tempo médio de espera.
     - **Produção & Orçamentos (`MOD-CLIN`):** procedimentos realizados por dentista e conversão de orçamentos (emitidos × aprovados).
     - **Financeiro / Livro Caixa (`MOD-FIN`):** entradas × saídas, recebimentos por forma de pagamento e contas vencidas *(oculto se `MOD-FIN` desativado)*.
     - **Acessos de Funcionários (`MOD-CORE`):** histórico filtrado de logins e falhas de autenticação.
  2. Todos os relatórios permitem filtros por período e profissional, exportação em **PDF** (com logo da clínica, filtros e data/hora) e **CSV (UTF-8)**, respeitando permissão RBAC `exportar` e registrando a exportação em log.
