# 03 — Backlog do MVP (Parte 2): Serviços, Clínico, Financeiro e Relatórios

Este documento detalha os épicos **`EP-05` a `EP-09`**, que entregam o valor clínico, documental, financeiro básico opcional e analítico essencial da Release 1 (`MOD-SERV`, `MOD-CLIN`, `MOD-FIN` e `MOD-REL`).

---

## `EP-05` — Catálogo de Serviços e Tabela de Preços Particular

- **Módulo:** `MOD-SERV` *(Opcional — Escopo Essencial no MVP)*
- **Release:** MVP (Release 1 — Sprint 3)
- **Dependências:** `EP-01`, `EP-02`
- **Objetivo:** Padronizar procedimentos, exames e consultas odontológicas (com código TUSS, duração e escopo anatômico) e manter a tabela de preços particular vigente da clínica.
- **Requisitos cobertos:** `RF-SRV-001`, `RF-SRV-002`, `RF-SRV-003`, `RF-SRV-004` *(1 tabela vigente no MVP)*, `RN-SRV-001`, `RN-SRV-002`.

### `US-05-01` — Catálogo de Consultas, Procedimentos e Exames (Códigos Externos e Escopo Anatômico)
- **Prioridade:** `P1` | **Tamanho:** `M`
- **História:** Como **Administrador da Clínica**, quero cadastrar e manter o catálogo de consultas, procedimentos odontológicos e exames (com código interno, código externo opcional conforme catálogo do país, especialidade, duração padrão e escopo anatômico), para padronizar agendamentos, orçamentos e solicitações de exames.
- **Rastreabilidade:** `RF-SRV-001`, `RF-SRV-002`, `RF-SRV-003`
- **Critérios de Aceite:**
  1. Suporta classificação por tipo (`Consulta`, `Procedimento`, `Exame`, `Pacote/Combo`), especialidade odontológica, código externo (`external_code_system` + `external_code`, ex.: TUSS quando `MOD-LOC-BR` ativo), `fiscal_metadata_json` validado pelo `CountryPack` e duração média em minutos.
  2. Define escopo anatômico de aplicação (`Dente`, `Face(s)`, `Arcada`, `Quadrante` ou `Geral`).
  3. Itens inativados deixam de aparecer em novos agendamentos/orçamentos sem alterar registros históricos.

### `US-05-02` — Carga Inicial da Tabela de Referência de Procedimentos (`procedure_reference_catalog`)
- **Prioridade:** `P2` | **Tamanho:** `P`
- **História:** Como **Administrador da Clínica**, quero contar com uma base pré-carregada de procedimentos e exames odontológicos do catálogo oficial suportado pelo meu país (ex.: TUSS no `MOD-LOC-BR`) para ativar apenas os que minha clínica oferece, evitando cadastro manual do zero.
- **Rastreabilidade:** `RF-SRV-002`, `RN-SRV-002`, `RN-LOC-001`, `RNF-LEG-002`
- **Critérios de Aceite:**
  1. Ao ativar `MOD-SERV`, o tenant pode importar/habilitar itens a partir de `procedure_reference_catalog` filtrada pelos `reference_catalog_systems` do `CountryPack` ativo (ex.: `TUSS` no `MOD-LOC-BR`), ou operar com catálogo 100% próprio em modo `GENERIC`.
  2. Permite busca rápida por código ou descrição e ativação individual ou por especialidade.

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

### `US-06-02` — Evolução Clínica Imutável Pós-Assinatura, Tratamento Avulso e Extrato PDF Efêmero
- **Prioridade:** `P0` | **Tamanho:** `M`
- **Entrega faseada:** **`US-06-02a` (Sprint 5)** entrega registro/rascunho resiliente, lançamento rápido de procedimento avulso (com integração financeira editável se `MOD-FIN` ativo), assinatura/travamento imutável e adendos; **`US-06-02b` (Sprint 6)** entrega o extrato PDF efêmero sob demanda (`POST /api/v1/patients/{id}/evolutions/pdf`, `AllowInReadOnly: true`) consumindo a infra `pdf.Renderer` entregue em `US-07-05a`.
- **História:** Como **Cirurgião-Dentista**, quero registrar a evolução clínica de cada atendimento (com lançamento rápido de procedimento avulso e rascunho resiliente), finalizá-la/assiná-la tornando-a imutável e emitir extrato PDF seletivo de evoluções, para garantir agilidade e validade médico-legal conforme a legislação do país.
- **Rastreabilidade:** `RF-CLN-004`, `RF-CLN-005`, `RN-LOC-006`, `RNF-LEG-001`, `RNF-DIS-002`
- **Critérios de Aceite:**
  1. *(Sprint 5 — `US-06-02a`)* Permite registrar queixa principal, exame clínico, procedimentos realizados — inclusive **lançamento rápido de procedimento/tratamento avulso** sem exigir orçamento formal prévio (usando catálogo `MOD-SERV` ou texto livre se desativado; quando `MOD-FIN` estiver ativo, gera automaticamente o lançamento financeiro correspondente em contas a receber com **valor editável**; quando `MOD-FIN` desativado, grava apenas o ato clínico) —, observações e anexos vinculados à consulta/paciente.
  2. *(Sprint 5 — `US-06-02a`)* Rascunhos em digitação são salvos localmente de forma temporária para evitar perda em oscilações breves de rede (`RNF-DIS-002`).
  3. *(Sprint 5 — `US-06-02a`)* Após *Finalizar/Assinar Evolução* (identificada com nome, licença profissional formatada pelo `CountryPack` — ex.: CRO no `MOD-LOC-BR` — e data/hora), o texto torna-se estritamente imutável; correções posteriores só podem ser feitas via **Adendo/Retificação** datado e identificado.
  4. *(Sprint 6 — `US-06-02b`)* Permite emitir/imprimir **extrato PDF efêmero sob demanda** das evoluções filtradas (com respectivos adendos, consumindo a infra `pdf.Renderer` de `US-07-05a`, sem arquivar em `clinical_documents`/WORM, liberado em `READ_ONLY` e auditado em `audit_logs`); perfis sem permissão de acesso clínico (`RN-PER-003` / `RF-PER-005`) não visualizam evoluções nem endpoints da API.

### `US-06-03` — Odontograma Gráfico Interativo Genérico (Permanente, Decídua, Mista e Múltiplos Alvos Anatômicos)
- **Prioridade:** `P1` | **Tamanho:** `G`
- **História:** Como **Cirurgião-Dentista**, quero registrar achados clínicos, condições pré-existentes, procedimentos planejados/realizados e anotações rápidas por dente em um odontograma gráfico interativo genérico (suportando dentição permanente, decídua, mista e vinculação a múltiplos alvos anatômicos simultâneos), para visualizar rapidamente o estado bucal e orofacial do paciente.
- **Rastreabilidade:** `RF-CLN-003`
- **Critérios de Aceite:**
  1. Utiliza modelo genérico extensível (`odontogram_entries` + `odontogram_entry_targets`, `chart_kind`) sobre armazenamento canônico FDI ISO 3950 (`11–48` permanente, `51–85` decídua e modo **dentição mista** simultâneo, com conversão plugável via `CountryPack` para Universal/ADA e Palmer).
  2. Permite selecionar e combinar **1..N alvos anatômicos na mesma anotação**: dente inteiro, faces (M, D, O/I, V, L/P com validação anatômica), raiz, **maxila**, **mandíbula**, **face**, **arcada superior**, **arcada inferior** (inclusive ambas juntas), quadrante ou boca toda.
  3. Diferencia visualmente por cor/ícone (*Condição Pré-existente*, *Planejado*, *Realizado* e **Anotações rápidas colaborativas por dente** `entry_state = NOTE` com `condition_or_procedure` opcional e filtros instantâneos *Aberto* = `PLANNED` / *Finalizado* = `COMPLETED` + `PRE_EXISTING` / *Anotações* = `NOTE`) com histórico temporal imutável (`supersedes_entry_id`) e integração direta com planos de tratamento e evoluções clínicas.

### `US-06-04` — Planos de Tratamento, Orçamentos e Ciclo de Aprovação (Parcial e Aditivos)
- **Prioridade:** `P1` | **Tamanho:** `M`
- **História:** Como **Cirurgião-Dentista**, quero montar planos de tratamento/orçamentos vinculados ao odontograma, imprimir/enviar o PDF ao paciente e aprová-los (integral ou parcialmente, com aditivos durante a execução, integrando ao financeiro apenas quando `MOD-FIN` estiver ativo), para formalizar tratamentos com transparência.
- **Rastreabilidade:** `RF-CLN-006`, `RF-CLN-007`, `RN-MOD-001`, `RN-SRV-001`
- **Critérios de Aceite:**
  1. Permite adicionar procedimentos (da tabela `MOD-SERV` ou texto livre com valor manual se `MOD-SERV` desativado), alvos anatômicos, descontos (respeitando alçada/preço mínimo em *minor units*), validade e condições de pagamento.
  2. Controla status do plano (`Rascunho`, `Apresentado`, `Aprovado`, `Reprovado`, `Expirado`, `Em Execução`, `Concluído`) e status individual por item (`PROPOSED`/`APPROVED`/`IN_PROGRESS`/`COMPLETED`/`CANCELLED`), suportando aprovação parcial, aditivos e geração de PDF padronizado.
  3. Ao aprovar: **se `MOD-FIN` estiver ativo**, oferece geração automática das contas a receber com alocação por `treatment_plan_item_id`; **se `MOD-FIN` estiver desativado**, conclui a aprovação apenas no escopo clínico sem erros nem telas financeiras.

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
  3. Restrito a usuários cadastrados como Cirurgião-Dentista com registro/licença profissional ativa (`RN-DOC-001`); gera PDF com cabeçalho da clínica e licença formatada pelo `CountryPack` ativo (ex.: CRO no `MOD-LOC-BR`).

### `US-07-02` — Receituário de Controle Especial e Antimicrobianos (Regulamentação Local — 2 Vias ANVISA no `MOD-LOC-BR`)
- **Prioridade:** `P0` | **Tamanho:** `M`
- **História:** Como **Cirurgião-Dentista**, quero emitir receitas de controle especial e antimicrobianos formatadas conforme a regulamentação sanitária do meu pacote de país (no Brasil, 2 vias ANVISA via `MOD-LOC-BR`), para evitar recusas em farmácias e garantir conformidade sanitária.
- **Rastreabilidade:** `RF-DOC-002`, `RN-DOC-001`, `RN-DOC-003`, `RN-LOC-002`
- **Critérios de Aceite:**
  1. Habilitado quando o `CountryPack` ativo implementar `ControlledPrescriptionProvider` (no `MOD-LOC-BR`: gera automaticamente **1ª Via — Retenção na Farmácia** e **2ª Via — Orientação ao Paciente** conforme Portaria 344/98, RDC 471/2021 e RDC 873/2024); quando o país ativo não suportar esse layout (ex.: `GENERIC`), a opção é ocultada na UI e a rota específica retorna `403 MODULE_DISABLED` (`RN-LOC-002`).
  2. Inclui campos obrigatórios de identificação do emitente, endereço completo do paciente, validade da receita e quadros de identificação do comprador e do fornecedor; **enquanto sem assinatura qualificada ICP-Brasil (`RF-DOC-008`)/SNCR**, bloqueia envio digital direto e assinatura PNG, estampa aviso obrigatório de impressão em 2 vias com assinatura e carimbo manuscritos e oferece campo opcional `external_prescription_ref` (talonário/SNCR/`prescricao.cfo.org.br`).
  3. Aplica a mesma verificação de alergias (`RN-DOC-003`) e restrição de licença profissional ativa (`RN-DOC-001`).

### `US-07-03` — Emissão de Atestados Odontológicos com Controle Ético de CID-10
- **Prioridade:** `P0` | **Tamanho:** `P`
- **História:** Como **Cirurgião-Dentista**, quero emitir atestados odontológicos de afastamento (em horas ou dias) com inclusão estritamente opcional e autorizada de CID-10, para atender o paciente respeitando o sigilo clínico e a privacidade.
- **Rastreabilidade:** `RF-DOC-004`, `RN-DOC-001`, `RN-DOC-002`
- **Critérios de Aceite:**
  1. Permite informar período de afastamento (horas ou dias corridos), data/hora do atendimento e texto padronizado/personalizável.
  2. O campo **CID-10** inicia sempre vazio/desmarcado e só é incluído no documento quando o dentista marca explicitamente a autorização do paciente (`RN-DOC-002`), imprimindo a declaração de autorização correspondente.
  3. Restrito a Cirurgião-Dentista com registro/licença profissional ativa (`RN-DOC-001`).

### `US-07-04` — Emissão de Solicitações de Exames Complementares
- **Prioridade:** `P0` | **Tamanho:** `M`
- **História:** Como **Cirurgião-Dentista**, quero emitir solicitações estruturadas de exames de imagem, laboratoriais ou anatomopatológicos (usando o catálogo de exames, kits favoritos ou texto livre) e acompanhar seu status até o recebimento do resultado, para agilizar o diagnóstico complementar.
- **Rastreabilidade:** `RF-DOC-010`, `RN-DOC-001`
- **Critérios de Aceite:**
  1. Suporta seleção de exames do catálogo `MOD-SERV` (com código externo do país quando ativo, ex.: TUSS), kits favoritos de exames (ex.: *Pré-operatório Cirurgia Oral*, *Planejamento de Implantes*) ou descrição livre.
  2. Contempla indicação/justificativa clínica, região/dente(s) opcionais, especificações técnicas (ex.: DICOM/PDF), caráter (`Eletivo`/`Urgência`), CID-10 opcional e clínica/laboratório parceiro sugerido (opcional).
  3. Mantém status do pedido (`Solicitado`, `Resultado Anexado`, `Avaliado`) com atalho para anexar o exame recebido na ficha do paciente.
  4. Emissão restrita a Cirurgião-Dentista com registro/licença profissional ativa (`RN-DOC-001`).

### `US-07-05` — Infraestrutura de PDF Imutável, Declarações, TCLE Básico, Templates e Verificação QR Code
- **Prioridade:** `P1` | **Tamanho:** `M`
- **Entrega faseada:** **`US-07-05a` (abertura da Sprint 6)** entrega a infraestrutura base de renderização server-side (`internal/platform/pdf.Renderer`), `clinical_documents`, `document_verifications`/`document_verification_events`, layouts (`A4`/`A5`/`Letter`/`Half-Letter`/`Letterhead`) e QR Code (consumidos por `US-06-02b`, `US-06-04`, `US-07-01` e `US-07-02`); **`US-07-05b` (Sprint 7)** entrega declarações de comparecimento/genéricas, **TCLE básico (`doc_type = TCLE`)** e editor de templates com variáveis.
- **História:** Como **Dentista ou Recepcionista**, quero contar com geração confiável de PDFs imutáveis com QR Code e emitir declarações e TCLE básico a partir de modelos com variáveis dinâmicas nos formatos de papel do meu país, para padronizar a documentação clínica e administrativa.
- **Rastreabilidade:** `RF-DOC-005`, `RF-DOC-006`, `RF-DOC-007`, `RF-DOC-009`, `RN-DOC-001`, `RN-CLI-001`, `RN-LOC-006`
- **Critérios de Aceite:**
  1. *(Sprint 7 — `US-07-05b`)* Declaração de comparecimento preenche automaticamente paciente (ou acompanhante) e horários de entrada/saída a partir do check-in/checkout da agenda; recepcionistas com permissão RBAC podem emiti-la.
  2. *(Sprint 7 — `US-07-05b`)* Permite criar/editar templates de declarações genéricas, encaminhamentos, orientações pós-operatórias e **TCLE básico** (`doc_type = TCLE`, com suporte a arquivamento de cópia assinada em papel no prontuário) usando variáveis canônicas agnósticas (`{{paciente.nome}}`, `{{paciente.documento}}`, `{{clinica.nome}}`, `{{dentista.registro_profissional}}`, etc.).
  3. *(Sprint 6 — `US-07-05a`)* Suporta impressão/PDF nos formatos de `SupportedPaperSizes()` do `CountryPack` ativo (**A4**, **A5**, **US Letter**, **Half-Letter** ou **papel timbrado físico** sem cabeçalho), gerando QR Code de verificação de autenticidade (`GET /public/v1/documents/verify/{code}` via função `SECURITY DEFINER`, respeitando restrições de envio digital de `RF-DOC-002`).
  4. *(Sprint 6 — `US-07-05a`)* Todo documento emitido segue ordem segura *commit DB (`PENDING_ARCHIVE`) → upload GCS WORM → `ARCHIVED`* (retenção via `CompliancePolicy.RetentionYears`), registra `DOCUMENT_DOWNLOAD` em auditoria, marca reimpressões como *2ª via* e preserva os dados da clínica da data de emissão (`RN-CLI-001`).

---

## `EP-08` — Gestão Financeira Básica e Livro Caixa

- **Módulo:** `MOD-FIN` *(Opcional — Ativável/Desativável no MVP)*
- **Release:** MVP (Release 1 — Sprint 7)
- **Dependências:** `EP-01`, `EP-02` *(integração opcional com `EP-03`, `EP-04` e `EP-06`)*
- **Objetivo:** Entregar controle financeiro essencial (contas a pagar/receber, controle de pagamentos de pacientes, recibos e livro caixa) — e provar em produção que o módulo pode ser desativado sem nenhum impacto nos demais módulos. *(A extensão **Carnê-Leão Web / DMED** entra na Release 2 — `EP-12`, comercializada como inclusa no plano `Essencial` e add-on no plano `Individual`.)*
- **Requisitos cobertos:** `RF-FIN-001`, `RF-FIN-002`, `RF-FIN-003`, `RF-FIN-005`, `RF-FIN-006` *(sem gateway/MDR automático)*, `RF-FIN-007`, `RF-FIN-008`, `RF-FIN-009`, `RN-FIN-002`.

### `US-08-01` — Cadastro de Contas Financeiras e Plano de Contas Odontológico
- **Prioridade:** `P1` | **Tamanho:** `P`
- **História:** Como **Administrador ou Dentista Autônomo**, quero configurar minhas contas/caixas multi-moeda e um plano de contas odontológico (já preparado para metadados fiscais locais quando aplicável), para classificar corretamente entradas e saídas desde o início.
- **Rastreabilidade:** `RF-FIN-001`, `RF-FIN-002`, `RN-LOC-005`
- **Critérios de Aceite:**
  1. Permite cadastrar contas (Caixa Recepção, Conta Bancária, Adquirente/Cartão) com `currency_code` (imutável após primeira movimentação), saldo inicial, saldo atual em tempo real e transferências internas exclusivamente entre contas de mesma moeda (`409 CURRENCY_MISMATCH` se moedas distintas).
  2. Fornece plano de contas padrão odontológico editável, com `tax_metadata_json` extensível e validado pelo `CountryPack` ativo (preparado para futuras exportações fiscais na R2).

### `US-08-02` — Contas a Receber, Recebimentos, Parcelamento e Recibo Odontológico
- **Prioridade:** `P1` | **Tamanho:** `G`
- **História:** Como **Recepcionista ou Gestor Financeiro**, quero lançar contas a receber (manuais ou a partir de orçamentos aprovados), registrar pagamentos parciais/parcelados em múltiplos meios e emitir Recibo Odontológico numerado, para controlar o faturamento com segurança.
- **Rastreabilidade:** `RF-FIN-005`, `RF-FIN-006`, `RF-FIN-007`, `RF-FIN-008`, `RN-FIN-002`, `RN-PAC-001`, `RN-LOC-005`
- **Critérios de Aceite:**
  1. Permite criar lançamentos à vista ou parcelados na moeda efetiva da unidade — manuais, gerados a partir de orçamento aprovado ou procedimento avulso no `MOD-CLIN` (com valor editável), ou como **receita avulsa sem vínculo obrigatório a paciente** (ex.: venda de itens no balcão/sublocação, com `patient_id` nulo e `fiscal_receipt_status = NOT_APPLICABLE` — `RN-FIN-002`) —, informando pagador e beneficiário quando aplicável (com validação documental segundo `CountryPack` — ex.: CPF no `MOD-LOC-BR`).
  2. Registra recebimentos nos meios universais e nos meios específicos expostos por `SupportedPaymentMethods()` do `CountryPack` ativo (ex.: PIX e Boleto no `MOD-LOC-BR`) ou pagamento misto, exigindo mesma moeda entre pagamento e conta.
  3. Gera e imprime **Recibo / Comprovante Odontológico** numerado nos formatos de papel do `CountryPack` contendo `tax_id` e licença formatada da clínica/dentista, documentos do pagador e beneficiário, descrição e valor em *minor units* na moeda do pagamento (com valor por extenso quando `AmountSpeller` disponível); no `MOD-LOC-BR` para profissional PF, estampa aviso obrigatório de que se trata de **comprovante interno não-fiscal perante o Receita Saúde (IN RFB 2.240/2024)** e controla `fiscal_receipt_status`/`fiscal_receipt_ref` por parcela quitada.
  4. Estorno contábil de pagamento liquidado exige permissão específica + justificativa obrigatória, gera **contra-lançamento negativo `REVERSAL` na data do estorno** (sem alterar saldos de dias já fechados), grava evento `REVOKED` em `document_verification_events` (atualizando o status do QR Code) e registra auditoria.

### `US-08-03` — Contas a Pagar e Despesas Recorrentes
- **Prioridade:** `P1` | **Tamanho:** `P`
- **História:** Como **Gestor Financeiro ou Dentista Autônomo**, quero cadastrar contas a pagar avulsas, parceladas ou recorrentes (aluguel, energia, materiais, CRO, protético) com anexo de comprovante, para controlar vencimentos e despesas do consultório.
- **Rastreabilidade:** `RF-FIN-009`
- **Critérios de Aceite:**
  1. Permite cadastrar despesas com categoria do plano de contas, fornecedor/favorecido, data de vencimento, recorrência mensal opcional, anexo de boleto/comprovante e registro de pagamento efetivo.
  2. Destaca visualmente despesas vencidas e a vencer nos próximos 7 dias.

### `US-08-04` — Livro Caixa Diário e Mensal (Regime de Caixa)
- **Prioridade:** `P1` | **Tamanho:** `M`
- **História:** Como **Dentista Autônomo ou Gestor Financeiro**, quero consultar o Livro Caixa cronológico com saldo acumulado e filtros por conta, categoria e forma de pagamento, para acompanhar o caixa real do consultório.
- **Rastreabilidade:** `RF-FIN-003`
- **Critérios de Aceite:**
  1. Exibe exclusivamente movimentações efetivamente pagas/recebidas (regime de caixa) com saldo anterior, saldo acumulado linha a linha e totais do período.
  2. Permite filtrar por período, conta, categoria, forma de pagamento e profissional, além de **salvar combinações favoritas de filtros** para reutilização rápida (`RF-FIN-003`).
  3. Exporta o **Livro Caixa** formatado em PDF (com cabeçalho da clínica) e CSV.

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
  1. Disponibiliza os relatórios essenciais do MVP conforme módulos ativos:
     - **Pacientes Atendidos por Data & Agenda/No-Show (`MOD-AGE` / `MOD-PAC`):** lista de pacientes atendidos por data/período (com dentista, horário, procedimento e status), taxa de faltas/cancelamentos e tempo médio de espera.
     - **Produção & Orçamentos (`MOD-CLIN`):** procedimentos realizados por dentista e conversão de orçamentos (emitidos × aprovados).
     - **Financeiro / Livro Caixa (`MOD-FIN`):** entradas × saídas, recebimentos por forma de pagamento e contas vencidas *(oculto se `MOD-FIN` desativado)*.
     - **Acessos de Funcionários (`MOD-CORE`):** histórico filtrado de logins e falhas de autenticação.
  2. Todos os relatórios permitem filtros por período e profissional, exportação em **PDF** (com logo da clínica, filtros e data/hora) e **CSV (UTF-8)**, respeitando permissão RBAC `exportar` e registrando a exportação em log.
