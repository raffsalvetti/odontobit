# 03 — Pacientes, Prontuário Eletrônico e Documentos Clínicos

**Módulos abrangidos:** `MOD-PAC` (Obrigatório — Cadastro de Pacientes) e `MOD-CLIN` (Opcional — Prontuário Avançado, Odontograma, Planos de Tratamento e Documentos).

---

## 1. Cadastro de Pacientes (`MOD-PAC`)

É o cadastro central da clínica, acessível em uma **Ficha 360°** cujas abas se adaptam dinamicamente aos módulos ativos (ex.: aba *Financeiro* só aparece com `MOD-FIN`; aba *Imagens/Raio-X* expandida com `MOD-PER`; aba *CRM/Interações* com `MOD-CRM`).

### 1.1. Requisitos Funcionais

| ID | Requisito Funcional | Prioridade |
| :--- | :--- | :--- |
| `RF-PAC-001` | **Ficha Cadastral Completa:** Cadastrar e editar pacientes com: código/prontuário único sequencial, nome completo, nome social, documento principal tipado (`national_id_type` + `national_id`, com validação delegada ao `CountryPack` ativo — ex.: CPF no `MOD-LOC-BR` — e suporte a `PASSPORT`/documentos estrangeiros conforme `RF-LOC-004`, com prevenção de duplicidade), documento secundário opcional (ex.: RG/cartão de saúde), data de nascimento, sexo/gênero, estado civil, profissão, nacionalidade (`ISO 3166-1`), foto do paciente (upload ou captura por webcam), telefone principal (`E.164`), WhatsApp (flag de autorização de contato), telefone recado, e-mail, endereço completo em formato postal internacional (com busca automática de código postal quando suportada pelo `CountryPack`, ex.: CEP no `MOD-LOC-BR`), origem/como conheceu a clínica (para CRM), dentista de referência, tags/etiquetas livres e status (`Ativo`, `Inativo`, `Em Tratamento`, `Abandonou`, `Óbito`). | Essencial |
| `RF-PAC-002` | **Responsável Legal / Financeiro:** Para menores de idade ou incapazes (ou quando o pagador for terceiro — essencial para recibos e declarações fiscais locais), vincular um ou mais responsáveis (nome, documento tipado `national_id_type`/`national_id`, parentesco, contato), podendo vincular a outro paciente já existente na base (núcleo familiar). | Essencial |
| `RF-PAC-003` | **Alertas Clínicos e Administrativos em Destaque:** Exibir banners/selos visuais imediatos no topo da ficha e na agenda para alertas críticos: alergias medicamentosas, alergia a látex, gestante, hipertensão/diabetes, uso de anticoagulantes, marca-passo, necessidades especiais ou pendência cadastral/financeira (se `MOD-FIN` ativo). | Essencial |
| `RF-PAC-004` | **Vínculo de Planos Odontológicos (Integração opcional com `MOD-CONV`):** Quando o módulo de convênios estiver ativo, permitir vincular um ou mais planos ao paciente (operadora, plano, número da carteirinha, validade, titular/dependente, foto da carteirinha). | Essencial |
| `RF-PAC-005` | **Busca Rápida e Detecção de Duplicidade:** Permitir busca instantânea por nome, documento de identificação (`national_id`), telefone, e-mail, número de prontuário ou carteirinha do convênio; alertar em tempo real caso o documento ou nome + data de nascimento já existam, oferecendo ferramenta de **mesclagem segura de prontuários** (restrita ao Administrador, com log de auditoria). | Essencial |
| `RF-PAC-006` | **Anexos Gerais do Paciente:** Permitir anexar documentos diversos (identidade/passaporte, carteirinha, exames externos em PDF/JPEG/PNG) com categorização, data e descrição. | Essencial |
| `RF-PAC-007` | **Gestão de Consentimentos de Privacidade (LGPD / Global):** Registrar aceite datado e versionado dos termos de privacidade (aderente ao arcabouço legal do `CountryPack` ativo — ex.: LGPD no `MOD-LOC-BR`, PIPEDA, GDPR ou termo padrão), autorização de uso de imagem clínica (para fins científicos/marketing, sempre opcional) e preferência de canais de comunicação (opt-in/opt-out de lembretes e campanhas). | Essencial |
| `RF-PAC-008` | **Linha do Tempo Unificada do Paciente:** Exibir cronologicamente todos os marcos relevantes do paciente (consultas, evoluções, documentos emitidos, orçamentos, interações de CRM e pagamentos, conforme módulos ativos e permissão do usuário). | Importante |

### 1.2. Regras de Negócio

- **`RN-PAC-001`:** A obrigatoriedade do documento fiscal/civil do paciente (ou de seu responsável financeiro, para menores) em recibos, declarações fiscais ou guias de convênio segue o `CountryPack` ativo (no Brasil via `MOD-LOC-BR`: CPF obrigatório para maiores em Carnê-Leão, NFS-e e TISS, ou CPF do responsável financeiro para menores).
- **`RN-PAC-002`:** Pacientes com prontuário ou histórico de atendimento **não podem ser excluídos fisicamente**, respeitando o prazo mínimo de guarda legal definido pelo `CountryPack` ativo (no Brasil via `MOD-LOC-BR`: mínimo de 20 anos conforme Lei nº 13.787/2018 e Resoluções do CFO; padrão conservador global igualmente imutável).

---

## 2. Prontuário Eletrônico, Anamnese e Odontograma (`MOD-CLIN`)

### 2.1. Requisitos Funcionais

| ID | Requisito Funcional | Prioridade |
| :--- | :--- | :--- |
| `RF-CLN-001` | **Anamnese Configurável:** Permitir criar e manter múltiplos modelos de questionários de anamnese (ex.: Adulto, Odontopediatria, Ortodontia, Implantodontia, Harmonização Orofacial) com tipos de pergunta variados (Sim/Não + detalhe, múltipla escolha, texto livre, escala) e marcação de respostas que geram **alerta clínico automático** na ficha do paciente. | Essencial |
| `RF-CLN-002` | **Preenchimento Digital de Anamnese pelo Paciente:** Gerar link seguro temporário ou modo quiosque/tablet na recepção para que o próprio paciente preencha e assine sua anamnese antes da consulta, com validação posterior pelo dentista e histórico versionado de atualizações anuais. | Importante |
| `RF-CLN-003` | **Odontograma Gráfico Interativo:** Disponibilizar representação visual interativa das arcadas dentárias (dentição permanente — numeração FDI 11 a 48 — e decídua — 51 a 85), permitindo selecionar dente inteiro, faces específicas (M, D, O/I, V, L/P), raiz ou região/arcada para registrar condições pré-existentes, achados clínicos, procedimentos planejados e procedimentos realizados, com legenda cromática clara e histórico temporal. | Essencial |
| `RF-CLN-004` | **Evolução Clínica (Prontuário de Atendimento):** Registrar evoluções por consulta com data/hora, dentista responsável (CRO), queixa principal, exame clínico, procedimentos realizados, materiais utilizados (integração opcional com `MOD-EST`), observações técnicas e anexos/imagens vinculados. | Essencial |
| `RF-CLN-005` | **Assinatura e Travamento de Evolução:** Após finalização/assinatura da evolução pelo dentista, o texto torna-se **imutável**; correções posteriores devem ser registradas apenas como **adendo/retificação** datada e identificada, garantindo validade médico-legal. | Essencial |
| `RF-CLN-006` | **Planos de Tratamento e Orçamentos:** Montar planos de tratamento vinculados ao odontograma com lista de procedimentos, dentes/faces, profissional executor, tabela de preço aplicada (particular via `MOD-SERV`, convênio via `MOD-CONV`, ou valor manual se ambos desativados), descontos (por item ou global, com alçada por perfil), validade do orçamento e simulação de condições de pagamento. | Essencial |
| `RF-CLN-007` | **Ciclo de Aprovação do Orçamento:** Gerenciar status do orçamento (`Rascunho`, `Apresentado`, `Em Negociação`, `Aprovado`, `Reprovado`, `Expirado`, `Em Execução`, `Concluído`). Ao aprovar, permitir coleta de assinatura do paciente (em tela/tablet ou link digital), impressão/envio em PDF e — **somente se `MOD-FIN` estiver ativo** — geração automática do plano financeiro/contas a receber. | Essencial |
| `RF-CLN-008` | **Periodontograma e Ficha Ortodôntica:** Oferecer fichas clínicas especializadas opcionais para acompanhamento periodontal (profundidade de sondagem, sangramento, recessão, mobilidade) e ortodôntico (manutenções, fios, elásticos, fotos comparativas de evolução). | Desejável |

---

## 3. Impressão e Emissão de Receitas, Atestados, Solicitações de Exames e Declarações (`MOD-CLIN`)

Módulo dedicado à emissão rápida, padronizada e juridicamente segura de documentos clínicos e administrativos, utilizando automaticamente a identidade visual da clínica (`MOD-CORE`) e os dados do profissional emissor (nome, CRO/UF e assinatura).

### 3.1. Requisitos Funcionais

| ID | Requisito Funcional | Prioridade |
| :--- | :--- | :--- |
| `RF-DOC-001` | **Receituário Simples:** Emitir prescrições odontológicas contendo cabeçalho da clínica (logomarca, nome, endereço, telefone, identificador fiscal e registro sanitário/profissional conforme `CountryPack` ativo), dados do paciente, lista de medicamentos com princípio ativo/nome comercial, concentração, forma farmacêutica, quantidade, via de administração, posologia detalhada, orientações adicionais, data/hora e identificação/assinatura do cirurgião-dentista (licença profissional localizada). | Essencial |
| `RF-DOC-002` | **Receituário de Controle Especial e Antimicrobianos (Regulamentação Local — 2 vias ANVISA no `MOD-LOC-BR`):** Suportar modelos formatados conforme a política de prescrição controlada exposta pelo `CountryPack` ativo (`RN-LOC-002`). Quando `MOD-LOC-BR` estiver ativo, atender às exigências da ANVISA (Portaria 344/98 e RDC de antimicrobianos), gerando automaticamente **1ª via (Retenção na Farmácia)** e **2ª via (Orientação ao Paciente)** com campos obrigatórios de identificação do comprador, endereço do paciente, data de validade da receita e carimbo/identificação do emitente. | Essencial |
| `RF-DOC-003` | **Base de Medicamentos e Prescrições Favoritas (Kits):** Manter catálogo configurável de medicamentos e **protocolos/receitas favoritas** por dentista ou clínica (ex.: *Pós-operatório Exodontia de Siso*, *Analgesia Padrão*, *Profilaxia Antibiótica*), permitindo inserir múltiplos itens em um clique e editar livremente antes da emissão. | Essencial |
| `RF-DOC-004` | **Atestado Odontológico:** Emitir atestados de afastamento (por horas ou dias corridos) com texto padronizado ou personalizável, data/hora do atendimento, campo opcional de **CID-10** com checkbox explícito de *"Autorizo a divulgação do diagnóstico (CID-10) neste atestado"* (em conformidade com o Código de Ética Odontológica e LGPD). | Essencial |
| `RF-DOC-005` | **Declaração de Comparecimento e Declarações Genéricas:** Emitir declarações de comparecimento (para o paciente ou acompanhante, com horário de entrada e saída preenchidos automaticamente a partir do check-in/checkout da agenda) e **declarações genéricas** (ex.: declaração de tratamento em andamento, encaminhamento a outro especialista, recibo de entrega de exames). | Essencial |
| `RF-DOC-006` | **Editor de Modelos (Templates) com Variáveis Dinâmicas:** Permitir ao administrador/dentista criar e editar modelos personalizados de declarações, encaminhamentos, orientações pós-operatórias e **Termos de Consentimento Livre e Esclarecido (TCLE)** utilizando variáveis canônicas agnósticas de país substituídas automaticamente (`{{paciente.nome}}`, `{{paciente.documento}}`, `{{clinica.nome}}`, `{{clinica.endereco}}`, `{{dentista.nome}}`, `{{dentista.registro_profissional}}`, `{{data.atual}}`, `{{consulta.hora_inicio}}`, etc., formatadas segundo o `CountryPack` e `locale` ativos). | Essencial |
| `RF-DOC-007` | **Formatos de Impressão e Envio Digital:** Permitir configurar layout de impressão conforme formatos suportados pelo `CountryPack` ativo (**A4**, **A5**, **US Letter**, **Half-Letter** ou **papel timbrado físico** sem cabeçalho/logomarca), além de gerar PDF com **QR Code de verificação de autenticidade** e enviar diretamente ao paciente por e-mail ou mensageiro. | Essencial |
| `RF-DOC-008` | **Assinatura Digital Qualificada (Plugável por País — ICP-Brasil A1/A3 no `MOD-LOC-BR`):** Suportar assinatura digital qualificada de receitas, atestados, solicitações de exames e laudos via provedor de assinatura do `CountryPack` ativo (no `MOD-LOC-BR`, certificado digital ICP-Brasil A1/A3 integrável com validadores do ITI e CFO; extensível para padrões de outros países como eIDAS), permitindo validade jurídica integral sem necessidade de impressão física. | Importante |
| `RF-DOC-009` | **Histórico Imutável de Documentos Emitidos:** Todo documento emitido deve ser automaticamente arquivado em PDF (ou snapshot versionado) no prontuário do paciente, permitindo reimpressão (marcada como "2ª via" quando aplicável) sem possibilidade de edição retroativa do conteúdo original. | Essencial |
| `RF-DOC-010` | **Emissão de Solicitações de Exames:** Emitir pedidos estruturados de exames complementares — **imagem/radiologia odontológica** (panorâmica, periapical, interproximal, telerradiografia, tomografia CBCT, documentação ortodôntica, escaneamento intraoral), **laboratoriais/pré-operatórios** (hemograma, coagulograma, glicemia, etc.) e **anatomopatológicos/biópsia**. Permitir seleção a partir do catálogo (`MOD-SERV`, com código TUSS quando ativo), **kits favoritos de exames** (ex.: *Pré-operatório Cirurgia Oral*, *Planejamento de Implantes*) ou texto livre; informar **indicação/justificativa clínica**, **região/dente(s) de interesse** (opcional), especificações técnicas (ex.: formato DICOM/PDF), caráter (`Eletivo`/`Urgência`), **CID-10** opcional e clínica/laboratório parceiro sugerido (opcional). Acompanhar o status do pedido (`Solicitado`, `Resultado Anexado`, `Avaliado`), permitindo vincular posteriormente o resultado/imagens recebidos ao prontuário e emitir guia TISS SP/SADT quando `MOD-CONV` estiver ativo. | Essencial |

### 3.2. Regras de Negócio de Documentos Clínicos

- **`RN-DOC-001`:** Somente usuários cadastrados como **Cirurgião-Dentista com registro/licença profissional ativa** (conforme `CountryPack` ativo — ex.: CRO no `MOD-LOC-BR`) podem assinar/emitir receitas, atestados odontológicos e solicitações de exames. Recepcionistas podem emitir apenas declarações administrativas/de comparecimento se tiverem permissão explícita no RBAC.
- **`RN-DOC-002`:** O campo de CID-10 em atestados **nunca** deve ser preenchido ou impresso por padrão sem ação explícita do profissional e registro da ciência/autorização do paciente.
- **`RN-DOC-003`:** O sistema deve exibir alerta visual caso o dentista tente prescrever um medicamento cujo princípio ativo conste nas **alergias registradas** do paciente.
