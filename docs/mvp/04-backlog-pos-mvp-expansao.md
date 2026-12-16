# 04 — Backlog Pós-MVP: Expansão (Releases 1.5, 2, 3 e 4+)

Este documento mapeia o restante da especificação funcional em épicos (**`EP-10` a `EP-19`**) e histórias de usuário prontas para refinamento nas releases subsequentes ao MVP, mantendo rastreabilidade integral com todos os módulos (`MOD-*`) e requisitos (`RF-*`, `RN-*`).

---

## Release 2 — Crescimento, Automação e Gestão de Consultório

> **Regra de Cadência Anti-Sobrecarga:** Nas sprints da Release 2 e subsequentes, os blocos são agrupados por infraestrutura compartilhada e limitados a **no máximo 1 integração externa de terceiros por sprint** (ex.: WhatsApp/SMS em `EP-10`, ICP-Brasil em `EP-11`, Gateway PSP em `EP-12`), evitando sprints "depósito de implementações difíceis".

### `EP-10` — CRM Odontológico, Inbox Omnichannel e Automação de Relacionamento (`MOD-CRM`)

- **Dependências:** `EP-03`, `EP-04` *(integração opcional com `EP-06` e `EP-08`)*
- **Requisitos cobertos:** `RF-CRM-001` a `RF-CRM-011`, `RN-CRM-001` a `RN-CRM-003`, `RF-REL-005`.

| ID | História de Usuário | Rastreabilidade | Tam. |
| :--- | :--- | :--- | :---: |
| `US-10-01` | **Funil de Captação de Leads (Kanban):** Como **Recepcionista**, quero gerenciar leads de WhatsApp, site e indicações em um pipeline visual com motivo de perda e conversão em paciente com 1 clique, para não perder oportunidades de primeira avaliação. | `RF-CRM-001`, `RF-CRM-007` | `M` |
| `US-10-02` | **Follow-up de Orçamentos em Aberto:** Como **Recepcionista/Consultor**, quero receber tarefas automáticas de acompanhamento (D+2, D+7, D+15) para orçamentos apresentados e não aprovados no `MOD-CLIN`, registrando contatos e objeções, para aumentar a taxa de fechamento. | `RF-CRM-002`, `RF-CRM-007` | `M` |
| `US-10-03` | **Lembretes e Confirmação Automática Multicanal (`Confirmada online`):** Como **Recepcionista**, quero disparar lembretes automáticos via WhatsApp/SMS/E-mail (48h/24h antes) com resposta rápida (`1-Confirmar` / `2-Remarcar`) que atualiza automaticamente o status na agenda (distinguindo **`Confirmada online`** de confirmação manual) e respeita janela de silêncio, para reduzir drasticamente o *no-show*. | `RF-CRM-003`, `RN-CRM-001`, `RN-CRM-002` | `G` |
| `US-10-04` | **Motor de Recall Preventivo (com Indicador na Agenda) e Relacionamento:** Como **Gestor da Clínica**, quero automatizar alertas/mensagens de retorno periódico (ex.: profilaxia 6 meses, com contador contextual de retornos previstos na agenda e na ficha do paciente), cuidados pós-operatórios, resgate de faltosos e aniversariantes, para fidelizar pacientes ativos. | `RF-CRM-004`, `RF-CRM-005`, `RN-CRM-001`, `RN-CRM-002` | `M` |
| `US-10-05` | **Pesquisa NPS, Campanhas Segmentadas e Régua de Cobrança:** Como **Gestor da Clínica**, quero coletar NPS pós-consulta (com alerta imediato para notas ≤ 6), enviar campanhas segmentadas respeitando opt-in LGPD e ativar régua amigável de cobrança quando `MOD-FIN` estiver ativo. | `RF-CRM-006`, `RF-CRM-008`, `RF-CRM-009`, `RN-CRM-001`, `RN-CRM-003` | `G` |
| `US-10-06` | **Programa de Indicações e Metas de Vendas:** Como **Gestor da Clínica**, quero gerenciar indicações de pacientes (rastreando quem indicou, links/códigos e conversões) e configurar metas mensais de vendas/faturamento por clínica, unidade, dentista ou avaliador com acompanhamento no dashboard, para impulsionar crescimento previsível. | `RF-CRM-010`, `RF-REL-005` | `M` |
| `US-10-07` | **Inbox Omnichannel (Mensagens Recebidas/Enviadas) e Templates Rápidos:** Como **Recepcionista**, quero acessar uma caixa de entrada global no sistema para ler e responder mensagens de WhatsApp/SMS sem trocar de aplicativo, usando modelos rápidos com variáveis e consultando extrato/erros de entrega, para agilizar o atendimento e manter histórico centralizado. *(Reaproveita a mesma integração de mensageria da `US-10-03`.)* | `RF-CRM-011`, `RF-CRM-007`, `RN-CRM-001` | `G` |

---

### `EP-11` — Agenda Avançada, Prontuário Remoto, Assinatura do Paciente, Mini-Site, Contratos, HOF, Galeria e ICP-Brasil (`MOD-AGE`, `MOD-CLIN`, `MOD-SERV`, `MOD-CORE`, `MOD-PAC`)

- **Dependências:** `EP-02`, `EP-03`, `EP-04`, `EP-05`, `EP-06`, `EP-07` *(integração opcional com `EP-08` e `EP-16` na `US-11-07`)*
- **Requisitos cobertos:** `RF-AGE-007`, `RF-CON-002`, `RF-CON-004`, `RF-CON-007`, `RF-CLI-010`, `RF-PAC-006` *(favoritos/Antes & Depois sem exigir `MOD-PER`)*, `RF-PAC-011` *(R3)*, `RN-PAC-005` *(R3)*, `RF-CLN-002`, `RF-CLN-008`, `RF-CLN-009`, `RF-DOC-008`, `RF-DOC-011`, `RF-DOC-012`, `RN-DOC-004`, `RF-SRV-005`.

| ID | História de Usuário | Rastreabilidade | Tam. |
| :--- | :--- | :--- | :---: |
| `US-11-01` | **Consultas Recorrentes, Lista de Espera e Cores Inteligentes:** Como **Recepcionista**, quero agendar séries recorrentes (ex.: manutenção ortodôntica mensal), manter uma fila de espera que sugere encaixes ao ocorrer cancelamento e alternar cores da agenda por critério. | `RF-AGE-007`, `RF-CON-002`, `RF-CON-004` | `M` |
| `US-11-02` | **Autoagendamento Online e Mini-Site Público da Clínica:** Como **Paciente / Dono de Consultório**, quero disponibilizar uma página pública institucional gerada automaticamente a partir do cadastro da clínica (`MOD-CORE`) integrada ao link público de autoagendamento para consulta de horários e solicitação de pré-agendamento. | `RF-CON-007`, `RF-CLI-010` | `G` |
| `US-11-03` | **Anamnese Remota e Assinatura Eletrônica Avançada do Paciente (Evoluções, TCLE e Documentos Personalizados):** Como **Recepcionista/Dentista**, quero gerar link seguro/modo tablet para o paciente (ou responsável legal, para menores) preencher a anamnese e assinar eletronicamente (em tabela *append-only* separada sem mutar evoluções assinadas, com evidências de IP/timestamp/OTP/SHA-256) TCLEs, documentos personalizados e evoluções clínicas relevantes (ex.: entrega de alinhadores), agilizando a recepção e reforçando a segurança jurídica. | `RF-CLN-002`, `RF-DOC-006`, `RF-DOC-012`, `RN-DOC-004` | `G` |
| `US-11-04` | **Assinatura Digital Qualificada (ICP-Brasil A1/A3):** Como **Cirurgião-Dentista**, quero assinar digitalmente receitas, atestados, solicitações de exames e laudos com meu certificado ICP-Brasil (validável no ITI/CFO), para enviá-los com validade jurídica total sem papel. | `RF-DOC-008`, `RN-DOC-001` | `G` |
| `US-11-05` | **Múltiplas Tabelas Particulares, Reajuste em Massa e Fichas Especializadas:** Como **Administrador e Dentista**, quero gerenciar múltiplas tabelas particulares com vigência e reajuste em massa (CSV/XLSX), além de utilizar periodontograma e ficha ortodôntica opcionais. | `RF-SRV-004`, `RF-SRV-005`, `RF-CLN-008` | `G` |
| `US-11-06` | **Modelos de Contratos Integrados ao Orçamento, Faceograma HOF, Alinhadores e Galeria "Antes & Depois":** Como **Cirurgião-Dentista/Gestor**, quero gerar contratos de prestação de serviços preenchidos automaticamente a partir do orçamento aprovado (com assinatura eletrônica do paciente), utilizar faceograma gráfico feminino/masculino para HOF (com vínculo opcional a lotes ANVISA), acompanhar ciclos de trocas de placas de alinhadores estéticos e organizar fotos importadas na galeria do paciente com **favoritos, seleção em massa e montagem comparativa "Antes & Depois"** (sem exigir `MOD-PER`). | `RF-DOC-011`, `RF-DOC-012`, `RN-DOC-004`, `RF-CLN-009`, `RF-PAC-006` | `G` |
| `US-11-07` | **Portal Web do Paciente — PWA Unificado *(Alocado na Release 3)*:** Como **Paciente (ou Responsável Legal de menor)**, quero acessar uma área web responsiva (PWA) mediante autenticação verificada (OTP + verificação cadastral + sessão revogável — `RN-PAC-005`) para acompanhar minhas consultas, visualizar documentos/receitas e imagens compartilhadas pelo dentista, consultar cobranças em aberto e responder anamneses/assinaturas sem instalar aplicativo nativo de loja. | `RF-PAC-011`, `RN-PAC-005`, `RF-CLN-002`, `RF-CON-007` | `G` |

---

### `EP-12` — Financeiro Avançado, Cobrança Digital PSP, MDR, Repasses, Carnê-Leão e DMED (`MOD-FIN`)

- **Dependências:** `EP-08`
- **Requisitos cobertos:** `RF-FIN-004`, `RF-FIN-006` *(taxas MDR/PIX)*, `RF-FIN-010`, `RF-FIN-011`, `RF-FIN-012`, `RF-FIN-013`, `RF-FIN-014` *(MDR na R2; conciliação TEF na R3)*, `RF-FIN-015` *(R4+)*, `RN-FIN-001`, `RN-FIN-002`, `RF-USR-007`, `RF-SRV-007`, `RF-IR-001` a `RF-IR-005`, `RN-IR-001` a `RN-IR-003`, `RN-LOC-002`.

| ID | História de Usuário | Rastreabilidade | Tam. |
| :--- | :--- | :--- | :---: |
| `US-12-01` | **Abertura e Fechamento de Caixa Diário de Balcão:** Como **Recepcionista/Financeiro**, quero abrir o caixa com fundo de troco, registrar sangrias/suprimentos e realizar fechamento conferido por forma de pagamento com comprovante auditável. | `RF-FIN-004` | `M` |
| `US-12-02` | **Comissionamento de Execução Clínica e Comissão por Vendas/Avaliador:** Como **Gestor Financeiro**, quero calcular automaticamente repasses de dentistas executores (percentual global/procedimento, execução ou recebimento, abatendo taxas/prótese/impostos) **e comissões comerciais por vendas** para avaliadores/consultores que fecham orçamentos, com demonstrativo para aprovação. | `RF-FIN-012`, `RF-USR-007`, `RF-SRV-007` | `G` |
| `US-12-03` | **Fluxo de Caixa Projetado, DRE Gerencial, Planos de Taxas MDR e Conciliação OFX:** Como **Administrador**, quero acompanhar fluxo de caixa previsto × realizado, DRE gerencial por competência/caixa, cadastrar **tabelas de taxas MDR por maquininha/bandeira/parcela** (com prazo de liquidação/antecipação) e conciliar extratos bancários via OFX/CSV. | `RF-FIN-006`, `RF-FIN-010`, `RF-FIN-011`, `RF-FIN-014` | `G` |
| `US-12-04` | **Engine `tax_exports`, Conciliação Receita Saúde + Carnê-Leão Web (Despesas PF), Simulador IRPF e DMED (PJ):** Como **Dentista PF (plano Essencial ou add-on no Individual) ou Gestor PJ (Clínica/Corporativo)**, quero acompanhar pendências do **Receita Saúde** (cópia rápida por parcela quitada, excluindo receitas avulsas marcadas como `NOT_APPLICABLE` — `RN-FIN-002`), validar pendências fiscais, exportar o arquivo oficial do **Carnê-Leão Web** para despesas dedutíveis do Livro Caixa (sem duplicar receitas do Receita Saúde, com rateio por profissional e simulador de base IRPF) e gerar o arquivo/relatório anual da **DMED** por meio da engine agnóstica `tax_exports` (`MOD-LOC-BR`). | `RF-IR-001`, `RF-IR-002`, `RF-IR-003`, `RF-IR-004`, `RF-IR-005`, `RN-IR-001`, `RN-IR-002`, `RN-IR-003`, `RN-FIN-002`, `RN-LOC-002` | `G` |
| `US-12-05` | **Cobrança Digital via PSP (PIX Dinâmico, Boleto, Link e Recorrência em Cartão):** Como **Gestor Financeiro/Recepcionista**, quero emitir cobranças digitais (PIX dinâmico, boleto registrado, link de pagamento e **parcelamento por recorrência em cartão sem consumir o limite total**) diretamente a partir de Contas a Receber com baixa automática idempotente via webhook, mantendo degradação graciosa para registro manual quando nenhum PSP estiver configurado. | `RF-FIN-013`, `RN-FIN-001` | `G` |
| `US-12-06` | **Conferência e Conciliação de Transações de Maquininhas (TEF/SmartPOS) *(Alocado na Release 3)*:** Como **Gestor Financeiro**, quero conferir automaticamente transações passadas nas maquininhas/adquirentes frente às baixas do caixa e previsões de recebimento, identificando divergências de taxas ou estornos. | `RF-FIN-014`, `RF-FIN-006` | `G` |
| `US-12-07` | **Interface Plugável de Análise de Crédito e Financiamento Odontológico *(Alocado na Release 4+)*:** Como **Gestor da Clínica**, quero consultar opcionalmente score de crédito (antes de parcelamento próprio) ou encaminhar orçamentos de alto ticket a parceiros de financiamento suportados pelo `CountryPack` ativo (mediante consentimento do paciente), sem impacto quando não contratado. | `RF-FIN-015`, `RN-LOC-002` | `G` |

---

## Release 3 — Clínicas Estruturadas, Fiscal, Convênios e Suprimentos

### `EP-13` — Integração Fiscal: Emissão de NFS-e e Entrada de NF-e (`MOD-FISC`)

- **Dependências:** `EP-08` *(integração opcional com `EP-15`)*
- **Requisitos cobertos:** `RF-FIS-001` a `RF-FIS-008`, `RN-FIS-001` a `RN-FIS-003`.

| ID | História de Usuário | Rastreabilidade | Tam. |
| :--- | :--- | :--- | :---: |
| `US-13-01` | **Configuração Fiscal, Certificado A1 e Gateway Desacoplado:** Como **Administrador**, quero configurar o certificado digital A1 (armazenado criptografado com alerta de vencimento), CNAE/LC 116 (4.12), ISS/retenções e ambiente de homologação/produção via adaptador compatível com Padrão Nacional NFS-e e prefeituras. | `RF-FIS-001`, `RF-FIS-002`, `RN-FIS-002` | `G` |
| `US-13-02` | **Emissão Individual/Lote de NFS-e, Cancelamento e Envio Automático:** Como **Financeiro**, quero emitir NFS-e em 1 clique ou em lote a partir de recebimentos (impedindo duplicidade), acompanhar rejeições/cancelamentos/substituições, enviar DANFSe + XML ao tomador e baixar pacote mensal ZIP para o contador. | `RF-FIS-003`, `RF-FIS-004`, `RF-FIS-005`, `RN-FIS-001`, `RN-FIS-003` | `G` |
| `US-13-03` | **Admissão/Importação de XML de NF-e de Fornecedores e Manifestação:** Como **Financeiro/Estoquista**, quero importar XML/chave de acesso de NF-e de fornecedores para gerar automaticamente Contas a Pagar e (se `MOD-EST` ativo) entrada de materiais com lotes/validades, além de suportar manifestação do destinatário PJ. | `RF-FIS-006`, `RF-FIS-007`, `RF-FIS-008` | `G` |

---

### `EP-14` — Planos Odontológicos, Tabelas por Convênio e Faturamento TISS (`MOD-CONV`)

- **Dependências:** `EP-05` *(integração opcional com `EP-03`, `EP-04`, `EP-06`, `EP-08`)*
- **Requisitos cobertos:** `RF-PAC-004`, `RF-CNV-001` a `RF-CNV-007`.

| ID | História de Usuário | Rastreabilidade | Tam. |
| :--- | :--- | :--- | :---: |
| `US-14-01` | **Cadastro de Operadoras, Planos e Carteirinha do Paciente:** Como **Gestor/Recepcionista**, quero cadastrar operadoras (Registro ANS, prazos, retenções), seus respectivos planos e vincular carteirinhas com validade na ficha do paciente. | `RF-CNV-001`, `RF-PAC-004` | `M` |
| `US-14-02` | **Tabela de Preços por Plano/Procedimento e Importação em Massa:** Como **Faturista**, quero definir valor de repasse, coparticipação, cobertura e exigência de autorização/perícia por plano × procedimento TUSS, com importação CSV/XLSX e versionamento por vigência. | `RF-CNV-002`, `RF-CNV-003` | `G` |
| `US-14-03` | **Gestão de Guias Odontológicas (GTO / SP-SADT) e Lotes XML TISS:** Como **Faturista**, quero emitir e acompanhar guias no padrão TISS (com senha de autorização e radiografias periciais), agrupar guias concluídas em lotes por competência e exportar o XML TISS válido. | `RF-CNV-004`, `RF-CNV-005`, `RNF-LEG-002` | `G` |
| `US-14-04` | **Controle de Glosas, Recursos e Conciliação Financeira Opcional:** Como **Faturista**, quero registrar demonstrativos de retorno (manual ou XML), gerenciar glosas/prazos de recurso e integrar previsão de recebimento/coparticipação ao `MOD-FIN` apenas quando ativo. | `RF-CNV-006`, `RF-CNV-007` | `G` |

---

### `EP-15` — Inventário, Materiais de Consumo e Laboratório de Prótese (`MOD-EST`, `MOD-PROT`)

- **Dependências:** `EP-01`, `EP-02` *(integração opcional com `EP-05`, `EP-06`, `EP-08`, `EP-13`)*
- **Requisitos cobertos:** `RF-EST-001` a `RF-EST-007`, `RF-PAT-001`, `RF-PAT-002`, `RN-EST-001`, `RN-EST-002`, `RF-SRV-006`, `RF-PRT-001` a `RF-PRT-003`.

| ID | História de Usuário | Rastreabilidade | Tam. |
| :--- | :--- | :--- | :---: |
| `US-15-01` | **Cadastro de Materiais, Lotes/Validade (FEFO) e Múltiplos Locais:** Como **Estoquista**, quero cadastrar materiais (registro ANVISA, fator de conversão embalagem/consumo, estoque mínimo), controlar lotes com alertas de vencimento (90/60/30 dias) e gerenciar saldos por almoxarifado/sala com bloqueio de uso de item vencido. | `RF-EST-001`, `RF-EST-002`, `RF-EST-003`, `RN-EST-001` | `G` |
| `US-15-02` | **Movimentações, Compras, Balanço e Baixa Automática por Procedimento:** Como **Estoquista/ASB**, quero registrar entradas/saídas/ajustes, gerar ordens de compra para itens abaixo do mínimo, realizar contagem de inventário e efetuar baixa assistida por ficha técnica de procedimento (vinculando lote ANVISA de implantes/biomateriais ao prontuário). | `RF-EST-004`, `RF-EST-005`, `RF-EST-006`, `RF-EST-007`, `RF-SRV-006`, `RN-EST-002` | `G` |
| `US-15-03` | **Inventário Patrimonial e Manutenção Preventiva de Equipamentos:** Como **Administrador**, quero cadastrar equipamentos/bens com número de série e garantia e agendar manutenções preventivas/calibrações (autoclave, compressor, raio-X) com alertas de vencimento e anexo de laudos. | `RF-PAT-001`, `RF-PAT-002` | `M` |
| `US-15-04` | **Gestão de Laboratório de Prótese (`MOD-PROT`):** Como **Dentista/Recepcionista**, quero cadastrar laboratórios parceiros, emitir Ordens de Serviço protéticas vinculadas ao paciente/consulta e rastrear envio/retorno com alerta na agenda caso a peça atrase. | `RF-PRT-001`, `RF-PRT-002`, `RF-PRT-003` | `M` |

---

## Release 4 — Periféricos Clínicos, Imagens, Auditoria Avançada e Redes

### `EP-16` — Periféricos Tecnológicos, Drivers e Imagens Diagnósticas (`MOD-PER`)

- **Dependências:** `EP-03` *(integração opcional com `EP-06`, `EP-14`, `EP-15`)*
- **Requisitos cobertos:** `RF-DEV-001` a `RF-DEV-006`, `RF-IMG-001` a `RF-IMG-008`, `RN-DEV-001` a `RN-DEV-004`, `RNF-DES-002`, `RNF-DIS-002`.

| ID | História de Usuário | Rastreabilidade | Tam. |
| :--- | :--- | :--- | :---: |
| `US-16-01` | **OdontoBit Device Bridge Local e Pareamento Seguro de Estações:** Como **Administrador**, quero instalar o agente local na estação do consultório (restrito a `localhost` com token pareado), cadastrar estações por sala e monitorar saúde/diagnóstico dos periféricos em tempo real com isolamento de falhas de drivers. | `RF-DEV-002`, `RF-DEV-004`, `RF-DEV-006`, `RN-DEV-003` | `GG` |
| `US-16-02` | **Catálogo de Drivers/Plugins e Descoberta de Hardware:** Como **Administrador/ASB**, quero instalar e configurar adaptadores de periféricos (sensores Raio-X TWAIN/WIA/DICOM/SDK, câmeras intraorais UVC+pedal, scanners 3D/CBCT via watch folder, impressoras térmicas/etiquetas e leitores) além de registrar calibração de sensores. | `RF-DEV-001`, `RF-DEV-003`, `RF-DEV-005` | `GG` |
| `US-16-03` | **Captura Direta, Importação, Templates de Séries e Fila Offline:** Como **Dentista/ASB**, quero acionar o sensor/câmera em 1 clique (ou importar JPEG/PNG/TIFF/DICOM), usar templates opcionais de séries radiográficas e contar com buffer local criptografado contra perda em quedas de internet (com caixa de capturas pendentes de vínculo). | `RF-IMG-001`, `RF-IMG-002`, `RF-IMG-005`, `RF-IMG-007`, `RN-DEV-001`, `RN-DEV-002`, `RNF-DIS-002` | `G` |
| `US-16-04` | **Visualizador Odontológico Diagnóstico, Marcação de Dentes e Exportação:** Como **Dentista**, quero abrir imagens radiográficas/DICOM e capturas de periféricos em visualizador diagnóstico com brilho/contraste/negativo/filtros/medições calibradas/comparação lado a lado (integrando-as automaticamente à galeria do paciente com pastas/favoritos/"Antes & Depois" de `RF-PAC-006`), podendo **opcionalmente** marcar dentes diretamente sobre a imagem (sem vínculo obrigatório ao odontograma) e associar **título e texto explicativo** não-destrutivos, com exportação em PDF/JPEG/DICOM. | `RF-IMG-003`, `RF-IMG-004`, `RF-IMG-005`, `RF-IMG-006`, `RF-IMG-008`, `RN-DEV-004`, `RNF-DES-002` | `G` |

---

### `EP-17` — Auditoria Avançada, Planos/Cotas Elásticas, Multi-Unidade e BI Corporativo (`MOD-AUD`, `MOD-MULTI`, `MOD-REL`, `MOD-CORE`)

- **Dependências:** `EP-01`, `EP-02`, `EP-09`
- **Requisitos cobertos:** `RF-AUD-003` a `RF-AUD-007`, `RF-USR-004` *(MFA/2FA TOTP)*, `RF-USR-006`, `RF-PER-006`, `RF-MOD-007`, `RF-MOD-008`, `RF-MOD-009`, `RF-MOD-010`, `RN-MOD-005`, `RN-MOD-007`, `RF-CLI-008`, `RF-REL-004`, `RNF-SEG-003`.

| ID | História de Usuário | Rastreabilidade | Tam. |
| :--- | :--- | :--- | :---: |
| `US-17-01` | **Auditoria CRUD Completa (Diff), Leitura de Prontuários e Alertas de Anomalia:** Como **Administrador/DPO**, quero auditar todas as alterações com snapshot antes/depois, registrar quem visualizou ou exportou prontuários, receber alertas de anomalias (acesso fora do horário, exportação em massa) e enriquecer o dossiê exportável do paciente (`RF-PAC-009` do MVP) com o **Relatório Completo de Titular LGPD** contendo a trilha de acessos/leituras. | `RF-AUD-003`, `RF-AUD-004`, `RF-AUD-005`, `RF-AUD-006`, `RF-AUD-007`, `RNF-SEG-003` | `G` |
| `US-17-02` | **Controles Corporativos de Acesso, MFA/2FA TOTP e Trial de Módulos:** Como **Administrador/Operador SaaS**, quero habilitar MFA/2FA TOTP nativo do Identity Platform (opcional por usuário ou obrigatório para Administradores), restringir login de funcionários por horário/IP, conceder permissões temporárias justificadas e oferecer período de *trial* automático (ex.: 14 dias) para módulos avulsos. | `RF-USR-004`, `RF-USR-006`, `RF-PER-006`, `RF-MOD-007` | `M` |
| `US-17-03` | **Gestão Multi-Unidade / Redes de Clínicas (`MOD-MULTI`):** Como **Gestor de Rede**, quero administrar múltiplas filiais sob o mesmo tenant (cada qual com seu CNPJ, CNES, salas e agenda), configurando compartilhamento de pacientes e consolidando visão financeira e de estoque entre unidades. | `RF-CLI-008` | `GG` |
| `US-17-04` | **Relatórios Completos por Módulo, Exportação XLSX e Envio Agendado:** Como **Gestor**, quero acessar o catálogo completo de relatórios dos módulos pós-MVP (CRM, Convênios/Glosas, Estoque/Curva ABC, DRE, Prótese, Inadimplência Aging), salvar filtros favoritos e agendar envio periódico por e-mail em PDF/XLSX. | `RF-REL-003`, `RF-REL-004` | `M` |
| `US-17-05` | **Catálogo Editável de Planos e Pacotes de Expansão Elástica de Cotas:** Como **Operador SaaS / Administrador da Clínica**, quero gerenciar fluidamente planos comerciais (`INDIVIDUAL`, `ESSENCIAL`, `CLINICA`, `CORPORATIVO`), seus limites parametrizáveis (`max_active_dentists`, `max_active_users`, `max_units`, `max_storage_bytes`, `max_patients`, `max_files`) e a contratação de pacotes extras de capacidade (`+5/10/20/50 GB`, `+dentistas`) quando habilitados no plano, preservando *grandfathering* em reduções. | `RF-MOD-008`, `RF-MOD-009`, `RN-MOD-005` | `G` |
| `US-17-06` | **Trial Self-Service de 7 Dias sem Cartão e Onboarding em 2 Etapas (`apps/landing-page/` — R1.5 Comercial):** Como **visitante / dono de clínica**, quero iniciar um teste gratuito de 7 dias sem cartão informando apenas meu e-mail na landing page e, após confirmar o e-mail, preencher os dados obrigatórios (senha, nome, nome da clínica, WhatsApp e aceite de Termos/DPA) para ter meu ambiente provisionado com cotas de avaliação, proteções anti-abuso e transição segura para `READ_ONLY` ao expirar sem assinatura. *(Alocado no bloco **R1.5 Comercial** junto ao `EP-19`, antes da abertura comercial.)* | `RF-MOD-010`, `RN-MOD-007`, `RN-MOD-004`, `RN-MOD-006` | `G` |

---

### `EP-18` — Inteligência Artificial Aplicada — *Stub* Release 4+ (`MOD-IA`)

- **Dependências:** `EP-01`, `EP-02` *(integração opcional com `EP-04`, `EP-06` e `EP-10`)*
- **Requisitos cobertos:** `RF-IA-001`, `RF-IA-002`, `RF-IA-003`, `RN-IA-001`, `RN-IA-002`.

| ID | História de Usuário | Rastreabilidade | Tam. |
| :--- | :--- | :--- | :---: |
| `US-18-01` | **Fundação `MOD-IA`: Assistente por Voz/Resumo Clínico, Secretária IA/Copiloto CRM e Governança (*Esboço R4+*):** Como **Administrador da Clínica / Cirurgião-Dentista**, quero contratar opcionalmente capacidades de IA com controle estrito de cotas/auditoria e privacidade (assistente de voz e resumo clínico pré-consulta gerando rascunhos sob revisão humana obrigatória, secretária IA para triagem/pré-agendamento com transbordo humano e copiloto de redação de mensagens CRM), sem impactar o núcleo quando desativadas. *(Será refinado em histórias detalhadas após a especificação completa de `09-inteligencia-artificial.md`.)* | `RF-IA-001`, `RF-IA-002`, `RF-IA-003`, `RN-IA-001`, `RN-IA-002` | `GG` |

---

## Release 1.5 — Lançamento Comercial Self-Service (Pós-Piloto Concierge)

> **Posicionamento no Roadmap:** Executada imediatamente após a validação do Piloto R1 (100% concierge via `cmd/admin-cli`) e antes da abertura comercial em escala, em conjunto com `US-17-06` (trial 7 dias sem cartão).

### `EP-19` — Onboarding Comercial (`apps/landing-page/`), `BillingProvider`, Migração Self-Service e Portal de Regularização (`MOD-CORE`, `MOD-PAC`)

- **Dependências:** `EP-01`, `EP-02`, `EP-03`
- **Requisitos cobertos:** `RF-MOD-001`, `RF-MOD-002`, `RF-MOD-010`, `RN-MOD-003`, `RN-MOD-004`, `RN-MOD-006`, `RN-MOD-007`, `RF-LOC-003`, `RF-LOC-005`, `RF-PAC-010`, `RN-PAC-004`, `RF-CLI-009`.

| ID | História de Usuário | Rastreabilidade | Tam. |
| :--- | :--- | :--- | :---: |
| `US-19-01` | **Site Institucional, Pré-Cadastro e Detecção Regional (`apps/landing-page/`):** Como **visitante / dono de clínica**, quero conhecer planos (com disponibilidade real por release), ter país/idioma/moeda/fuso pré-selecionados via `GET /public/v1/localization/countries` (com escolha manual), aceitar Termos/DPA versionados e iniciar meu cadastro na landing page no Firebase Hosting + Firestore. | `RF-LOC-003`, `RF-LOC-005`, `RN-MOD-006` | `G` |
| `US-19-02` | **Checkout `BillingProvider` (Asaas/Stripe), Webhooks e Handoff Cloud Tasks com Fallback Humano:** Como **plataforma SaaS**, quero processar assinatura paga via adaptador `BillingProvider`, validar webhooks idempotentes no Cloud Functions e disparar `POST /internal/v1/tenants/provision` e `PUT /internal/v1/tenants/{tenantId}/entitlements` (transicionando `PENDING_PAYMENT → ACTIVE`, `GRACE_PERIOD`, `READ_ONLY` e `SUSPENDED`), mantendo reconciliação/fallback humano via `cmd/admin-cli` para qualquer falha no pagamento ou etapa subsequente. | `RF-MOD-001`, `RF-MOD-002`, `RN-MOD-003`, `RN-MOD-004` | `G` |
| `US-19-03` | **Portal de Regularização de Assinatura no Manager (Saída de `READ_ONLY`/`SUSPENDED`):** Como **Administrador da Clínica**, quero consultar o status da minha assinatura, faturas em aberto e regularizar pagamento (ou efetuar upgrade/cancelamento self-service) diretamente pelo Manager para restaurar o status `ACTIVE` automaticamente sem acionar suporte humano. | `RF-MOD-001`, `RN-MOD-004`, `RN-MOD-006` | `M` |
| `US-19-04` | **Importador Self-Service de Pacientes (CSV/XLSX), Painel de Dados Pendentes e Notificações/Ajuda In-App:** Como **dono de clínica em trial ou migrando de outro sistema**, quero importar minha base de pacientes em minutos via CSV/XLSX (processamento assíncrono em lote com limites de tamanho, validação de cotas `RN-MOD-005`, mapeamento de colunas, deduplicação e preservação de `external_legacy_code` — `RN-PAC-004`), visualizar cadastros com **Dados Pendentes** e contar com central de notificações in-app, changelog e ajuda contextual por tela, para atingir valor imediato e converter sem atrito. | `RF-PAC-010`, `RN-PAC-004`, `RF-CLI-009`, `RF-PAC-005` | `M` |
