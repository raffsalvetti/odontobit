# 08 — Relatórios, BI e Requisitos Não-Funcionais

**Módulo abrangido:** `MOD-REL` (Relatórios e Business Intelligence — adaptativo aos módulos ativos) + Requisitos Não-Funcionais transversais a todo o sistema.

---

## 1. Módulo de Relatórios e Business Intelligence (`MOD-REL`)

O módulo de relatórios consolida dados operacionais, clínicos, comerciais, financeiros, fiscais e de auditoria. Ele é **sensível aos módulos contratados** e **às permissões RBAC**: se `MOD-FIN` ou `MOD-EST` estiver desativado, os respectivos grupos de relatórios e indicadores simplesmente não são exibidos; se um dentista tem escopo "Apenas Próprios", seus relatórios exibem exclusivamente seus próprios atendimentos e produções.

### 1.1. Requisitos Funcionais Gerais de Relatórios

| ID | Requisito Funcional | Prioridade |
| :--- | :--- | :--- |
| `RF-REL-001` | **Painel Gerencial (Dashboard) Adaptativo:** Exibir cartões de KPIs e gráficos interativos configuráveis na tela inicial de acordo com o perfil do usuário e os módulos ativos (ex.: Recepcionista vê consultas do dia, confirmações e sala de espera; Dentista vê sua agenda, pacientes aguardando e produção do mês; Gestor vê ocupação, conversão de orçamentos, faturamento e inadimplência). | Essencial |
| `RF-REL-002` | **Motor de Filtros Padronizados:** Todo relatório deve oferecer filtros consistentes por período (com atalhos: Hoje, Semana, Mês Atual, Mês Anterior, Trimestre, Ano, Personalizado), unidade (`MOD-MULTI`), dentista, especialidade, convênio/particular, status e categorias específicas do domínio. | Essencial |
| `RF-REL-003` | **Exportação Multiformato:** Permitir exportar qualquer relatório em **PDF** (formatado com cabeçalho/logomarca da clínica, filtros aplicados, data/hora e usuário emissor), **XLSX (Excel)** e **CSV (UTF-8)**, respeitando a permissão específica `exportar` do RBAC e registrando em auditoria. | Essencial |
| `RF-REL-004` | **Relatórios Favoritos e Agendados:** Permitir salvar combinações de filtros como relatórios favoritos e agendar envio periódico automático por e-mail (diário, semanal ou mensal) para gestores autorizados (ex.: resumo de fechamento diário de caixa e ocupação semanal). | Desejável |
| `RF-REL-005` | **Metas de Vendas e Faturamento:** Permitir configurar metas periódicas (mensais/trimestrais) por clínica, unidade (`MOD-MULTI`), dentista ou avaliador/consultor — medidas sobre orçamentos aprovados (`MOD-CLIN`) e/ou receita efetivamente recebida (`MOD-FIN`, quando ativo) — exibindo percentual de atingimento, projeção do período e comparativo histórico no dashboard (`RF-REL-001`) e nos relatórios gerenciais. | Importante |

### 1.2. Catálogo de Relatórios por Domínio Modular

| Grupo | Módulo Exigido | Relatórios Previstos |
| :--- | :--- | :--- |
| **Agenda & Operacional** | `MOD-AGE` | • **Lista de pacientes atendidos por data/período** (com filtros por dentista, unidade e status)<br>• Consultas por período, status, dentista e sala/cadeira<br>• Taxa de ocupação da agenda (horas disponíveis × ocupadas)<br>• Índice de faltas (*no-show*) e cancelamentos por motivo e por paciente<br>• Tempo médio de espera na recepção e tempo médio de atendimento<br>• Horários e dias de maior demanda |
| **Pacientes & Clínico** | `MOD-PAC`, `MOD-CLIN` | • Novos pacientes cadastrados por período, faixa etária e origem<br>• Pacientes ativos × inativos × em tratamento<br>• Procedimentos realizados por especialidade, dentista e período<br>• Orçamentos emitidos × aprovados × reprovados (taxa de conversão, ticket médio e atingimento de metas `RF-REL-005`)<br>• Tratamentos em andamento sem consulta futura agendada (risco de abandono)<br>• Relatório de receitas, atestados, solicitações de exames, contratos e declarações emitidos |
| **CRM & Relacionamento** | `MOD-CRM` | • Conversão do funil de captação por canal de origem (WhatsApp, site, indicação)<br>• Ranking e conversão do programa de indicações (`RF-CRM-010`)<br>• Efetividade de lembretes automáticos (taxa de confirmação vs. redução de faltas)<br>• Lista de pacientes elegíveis para recall preventivo<br>• Evolução do NPS e detalhamento de feedbacks por dentista/unidade<br>• Desempenho de campanhas e taxa de opt-out |
| **Convênios & TISS** | `MOD-CONV` | • Produção odontológica por operadora e plano<br>• Guias pendentes de autorização ou próximas do vencimento<br>• Lotes faturados × pagos × pendentes<br>• Ranking e motivos de glosas por operadora e taxa de recuperação em recursos<br>• Comparativo de rentabilidade: Particular vs. Convênios |
| **Estoque, Patrimônio & Prótese** | `MOD-EST`, `MOD-PROT` | • Posição atual e valoração financeira do estoque por local<br>• Itens abaixo do estoque mínimo (lista de compras)<br>• Lotes vencidos e próximos do vencimento (30/60/90 dias)<br>• Consumo de materiais por período, sala, procedimento e dentista (Curva ABC)<br>• Inventário patrimonial e agenda de manutenções/calibrações vencidas ou a vencer<br>• Ordens de serviço protéticas em aberto, em atraso e custos por laboratório |
| **Financeiro & Fiscal** | `MOD-FIN`, `MOD-FISC` | • Livro Caixa oficial (diário/mensal) com filtros de dedutibilidade<br>• Fluxo de Caixa (Previsto × Realizado)<br>• DRE Gerencial (por caixa e por competência)<br>• Contas a Receber e Relatório de Inadimplência por faixa de atraso (*Aging*: 1–30, 31–60, 61–90, >90 dias)<br>• Contas a Pagar por categoria e fornecedor<br>• Demonstrativo analítico e sintético de Comissões/Repasses por dentista<br>• Fechamento de caixa diário por operador e meio de pagamento<br>• Conferência mensal/anual **Carnê-Leão (PF)** e **DMED (PJ)**<br>• Relação de NFS-e emitidas, canceladas e impostos estimados; NF-e de entrada importadas |
| **Auditoria & LGPD** | `MOD-CORE`, `MOD-AUD` | • Log de acessos (logins, falhas, acessos fora do horário de expediente)<br>• Trilha de alterações críticas e estornos financeiros<br>• Acessos a prontuários por funcionário<br>• **Relatório de Titular LGPD** (dossiê completo dos dados pessoais armazenados de um paciente específico para atendimento ao direito de acesso/portabilidade) |

---

## 2. Requisitos Não-Funcionais (RNFs)

### 2.1. Segurança e Privacidade (LGPD)

| ID | Requisito | Critério / Meta |
| :--- | :--- | :--- |
| `RNF-SEG-001` | **Isolamento Multi-Tenant Rigoroso:** Os dados de cada clínica (tenant) devem ser estritamente isolados lógica ou fisicamente no banco de dados e no armazenamento de arquivos, garantindo impossibilidade de vazamento entre tenants em consultas, buscas, caches ou arquivos. | 100% das consultas filtradas por `tenant_id` no nível de repositório/política de banco (ex.: Row-Level Security). |
| `RNF-SEG-002` | **Criptografia em Trânsito e em Repouso:** Todo tráfego cliente-servidor deve usar **TLS 1.3** (HTTPS/WSS). Dados sensíveis em repouso (banco de dados, imagens radiográficas, prontuários, certificados A1, backups) devem ser criptografados com **AES-256**. Senhas de usuários devem usar algoritmo de hash resistente (Argon2id ou bcrypt). | Zero segredos ou senhas em texto claro em banco, logs ou código-fonte. |
| `RNF-SEG-003` | **Conformidade de Privacidade e Dados Sensíveis de Saúde (LGPD / Global):** Atender integralmente às boas práticas internacionais de privacidade em saúde (consentimento versionado, acesso mínimo necessário por RBAC, trilha de auditoria de leitura/escrita, portabilidade de dados do titular e anonimização de dados administrativos respeitando a guarda legal clínica) e, quando `MOD-LOC-BR` estiver ativo, aos Arts. 7º e 11º da Lei nº 13.787/2018 e Lei nº 13.709/2018 (LGPD). | Atendimento a solicitações de titulares em até 15 dias com ferramenta nativa de exportação. |
| `RNF-SEG-004` | **Proteção de Sessão e API:** Tokens JWT de curta duração com revogação imediata *server-side* por sessão/dispositivo (ou *refresh token* rotacionado e revogável), proteção contra força bruta (*rate limiting*), validação rigorosa de entrada (proteção contra SQL Injection, XSS e CSRF) e bloqueio automático de tela por inatividade configurável no consultório. | Conformidade com diretrizes OWASP Top 10 / ASVS Nível 2. |

### 2.2. Conformidade Legal e Regulatória Odontológica

| ID | Requisito | Critério / Meta |
| :--- | :--- | :--- |
| `RNF-LEG-001` | **Guarda Legal de Prontuários (Parametrizável por País / 20 anos no Brasil):** Prontuários eletrônicos, evoluções assinadas, documentos clínicos emitidos e radiografias devem garantir integridade, autenticidade e retenção mínima configurada pelo `CountryPack` ativo (no Brasil via `MOD-LOC-BR`: **20 anos** conforme CFO / Lei 13.787/2018), impedindo exclusão física definitiva. | Imutabilidade pós-assinatura + backups versionados com retenção legal parametrizada. |
| `RNF-LEG-002` | **Padrões Oficiais e Pacotes de País Atualizáveis:** Tabelas de códigos clínicos (**TUSS**, **CID-10** e equivalentes internacionais), layouts de convênios (**TISS**) e layouts fiscais (**Carnê-Leão Web / DMED / NFS-e** no `MOD-LOC-BR` e equivalentes em futuros `MOD-LOC-<ISO>`) devem ser implementados de forma parametrizável/versionada sem reescrever o núcleo do sistema. | Atualizações regulatórias e novos países via pacotes de dados/módulos versionados. |

### 2.3. Desempenho, Escalabilidade e Disponibilidade

| ID | Requisito | Critério / Meta |
| :--- | :--- | :--- |
| `RNF-DES-001` | **Tempo de Resposta da Interface e API:** Operações interativas críticas (carregar agenda do dia/semana, buscar paciente, abrir ficha cadastral, salvar evolução) devem responder rapidamente mesmo em clínicas com grande volume histórico. | p95 ≤ 400 ms para consultas da API; busca incremental de pacientes ≤ 300 ms em bases de até 100.000 pacientes por tenant. |
| `RNF-DES-002` | **Carregamento de Imagens Clínicas:** Miniaturas (*thumbnails*) devem ser geradas de forma assíncrona no upload para renderização instantânea da galeria, carregando imagens em alta resolução/DICOM sob demanda (*lazy loading*). | Abertura de galeria ≤ 1 s; visualização de radiografia periapical ≤ 2 s em rede padrão. |
| `RNF-DIS-001` | **Disponibilidade e Backup:** Alta disponibilidade do ambiente em nuvem com backups automatizados diários (e replicação contínua *point-in-time recovery*) testados periodicamente. | SLA alvo ≥ 99,5% em horário comercial; RPO ≤ 15 min; RTO ≤ 2 horas. |
| `RNF-DIS-002` | **Resiliência a Oscilações de Rede:** O cliente desktop/mobile deve exibir aviso claro de perda de conectividade sem perder formulários em preenchimento (rascunho local temporário) e manter a fila local de imagens do Device Bridge (`RF-IMG-007`) até reconexão. | Zero perda de evoluções em digitação ou radiografias recém-capturadas durante quedas breves de internet. |

### 2.4. Multiplataforma, Usabilidade e Arquitetura

| ID | Requisito | Critério / Meta |
| :--- | :--- | :--- |
| `RNF-USA-001` | **Experiência Multiplataforma:** Suportar execução fluida em **Desktop** (Windows 10/11, Linux, macOS — foco principal de recepção e consultórios com periféricos), **Web** (navegadores modernos) e **Mobile** (Android e iOS — foco em consulta rápida da agenda pelo dentista, notificações e captura fotográfica rápida). | Layout responsivo adaptável a telas de 360px (mobile) até monitores widescreen (recepção/agenda global). |
| `RNF-USA-002` | **Eficiência Clínica e Acessibilidade:** Fluxos repetitivos (marcar consulta, dar check-in, prescrever receita favorita, capturar raio-X) devem exigir o mínimo de cliques, oferecer atalhos de teclado na agenda/recepção, alto contraste legível em ambientes iluminados de consultório e aderência às boas práticas **WCAG 2.1 Nível AA**. | Fluxo de agendamento rápido concluível em ≤ 30 segundos. |
| `RNF-USA-003` | **Internacionalização (i18n) e Localização Multi-País (l10n):** Núcleo 100% agnóstico de país, moeda, fuso horário e formato de data/documento, com todas as strings externalizadas em arquivos de tradução (`.arb`, iniciando no MVP com `pt-BR` e pronto para novos idiomas como `es`, `en` e `fr` sem refatoração) e regras de validação/máscaras carregadas dinamicamente do `CountryPack` ativo (`GENERIC` ou `MOD-LOC-<ISO>` — `ADR-0008`). | Zero referências fixas de país no núcleo; 100% das strings em `.arb` e formatação dinâmica via `intl` (`locale` + `currency_code`). |
| `RNF-ARQ-001` | **Arquitetura Orientada a Módulos e Eventos:** O backend (`services/api`) e o frontend (`apps/manager`) devem estruturar cada módulo (`MOD-*`) em limites claros de domínio, comunicando integrações opcionais via contratos/eventos assíncronos ou interfaces injetáveis — garantindo que desativar um módulo não cause acoplamento quebrado nem dependência circular. | Cobertura de testes automatizados validando cenários com módulos opcionais (ex.: `MOD-FIN`, `MOD-EST`, `MOD-CRM`, `MOD-PER`) ativados e desativados. |

---

## 3. Glossário

| Termo / Sigla | Definição |
| :--- | :--- |
| **ANS** | Agência Nacional de Saúde Suplementar, reguladora dos planos de saúde e odontológicos no Brasil. |
| **ANVISA** | Agência Nacional de Vigilância Sanitária, responsável pela regulação de medicamentos, insumos, equipamentos médicos e receituário de controle especial. |
| **ASB / TSB** | Auxiliar em Saúde Bucal / Técnico em Saúde Bucal. |
| **Carnê-Leão** | Sistema da Receita Federal para recolhimento mensal obrigatório do Imposto de Renda Pessoa Física (IRPF) por profissionais autônomos que recebem de pessoas físicas, permitindo escrituração de despesas dedutíveis em Livro Caixa. |
| **CBCT** | *Cone Beam Computed Tomography* — Tomografia Computadorizada de Feixe Cônico (odontológica). |
| **CFO / CRO** | Conselho Federal de Odontologia / Conselho Regional de Odontologia. |
| **CID-10** | Classificação Internacional de Doenças (10ª revisão). |
| **CNES** | Cadastro Nacional de Estabelecimentos de Saúde. |
| **DICOM** | *Digital Imaging and Communications in Medicine* — padrão internacional para armazenamento e transmissão de imagens médicas/odontológicas. |
| **DMED** | Declaração de Serviços Médicos e de Saúde, obrigação acessória anual da Receita Federal para clínicas Pessoa Jurídica. |
| **FDI** | Sistema de numeração dentária da *Fédération Dentaire Internationale* (dentes permanentes 11–48; decíduos 51–85). |
| **FEFO** | *First Expired, First Out* — política de estoque em que o lote com validade mais próxima é consumido primeiro. |
| **Glosa** | Recusa total ou parcial, por parte de um convênio odontológico, do pagamento de um procedimento faturado. |
| **GTO** | Guia de Tratamento Odontológico (formulário padrão TISS). |
| **LGPD** | Lei Geral de Proteção de Dados Pessoais (Lei nº 13.709/2018). |
| **NFS-e / NF-e** | Nota Fiscal de Serviços Eletrônica (prestação de serviços odontológicos) / Nota Fiscal Eletrônica (circulação de mercadorias/materiais). |
| **NPS** | *Net Promoter Score* — métrica padronizada de satisfação e lealdade de pacientes (escala 0 a 10). |
| **RBAC** | *Role-Based Access Control* — controle de acesso baseado em perfis e permissões. |
| **TCLE** | Termo de Consentimento Livre e Esclarecido assinado pelo paciente antes de procedimentos clínicos/cirúrgicos. |
| **Tenant** | Instância lógica isolada de uma clínica/consultório assinante dentro da plataforma SaaS. |
| **TISS / TUSS** | Troca de Informações na Saúde Suplementar / Terminologia Unificada da Saúde Suplementar (padrões obrigatórios da ANS). |
| **TWAIN / WIA / UVC** | Padrões de interface de drivers para comunicação local com scanners/sensores de imagem (TWAIN/WIA) e câmeras USB (UVC). |
