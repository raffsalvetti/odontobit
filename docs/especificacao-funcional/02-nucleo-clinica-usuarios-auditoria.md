# 02 — Núcleo: Clínica, Usuários, Perfis de Acesso e Auditoria

**Módulos abrangidos:** `MOD-CORE` (Obrigatório), `MOD-LOC-BR` (Opcional — Localização Brasil, referência da família `MOD-LOC-<ISO>`), `MOD-AUD` (Opcional — Auditoria Avançada) e `MOD-MULTI` (Opcional — Multi-Unidade).

---

## 1. Cadastro da Clínica / Consultório (`MOD-CORE`)

O cadastro institucional centraliza os dados legais, fiscais, operacionais e visuais do consultório ou clínica, sendo utilizado automaticamente em cabeçalhos de receitas, atestados, declarações, orçamentos, recibos, NFS-e, guias TISS e comunicações de CRM.

### 1.1. Requisitos Funcionais

| ID | Requisito Funcional | Prioridade |
| :--- | :--- | :--- |
| `RF-CLI-001` | **Dados Institucionais (Profissional Individual ou Organização):** Permitir cadastrar o estabelecimento como **Individual / Pessoa Física** (consultório autônomo — identificador fiscal + registro profissional do titular) ou **Organização / Pessoa Jurídica** (clínica — Razão Social, Nome Fantasia, identificador fiscal `tax_id`, e campos tributários locais em `country_metadata_json`, como Inscrição Municipal/Estadual e Regime Tributário no Brasil quando `MOD-LOC-BR` ativo). | Essencial |
| `RF-CLI-002` | **Registros Sanitários e Profissionais:** Armazenar registro sanitário/institucional da clínica (ex.: `CRO-CL / EPAO` e `CNES` quando `MOD-LOC-BR` ativo, ou equivalente do país), alvará/licença sanitária (com data de validade e alerta de renovação) e **Responsável Técnico (RT)** vinculado a um profissional clínico cadastrado. | Essencial |
| `RF-CLI-003` | **Identidade Visual (Branding):** Permitir upload de **logomarca** (`PNG`/`JPEG` até `2 MiB`, com recorte e redimensionamento automático), logomarca monocromática para impressão P&B, cor primária institucional e texto padrão de rodapé para documentos impressos e PDFs. | Essencial |
| `RF-CLI-004` | **Endereço, Localização Regional e Contatos:** Cadastrar e alternar (pelo Administrador, conforme `RF-LOC-005`, `RN-LOC-004` e `RN-LOC-005`) país (`ISO 3166-1`, selecionando automaticamente o respectivo `MOD-LOC-<ISO>` ou `GENERIC`), idioma padrão (`BCP 47`), moeda (`ISO 4217`), endereço em formato postal internacional (logradouro, número, complemento, bairro/distrito, cidade, estado/província/região, código postal e metadados locais como código IBGE/busca automática por CEP quando suportada pelo `CountryPack`), telefones e WhatsApp comercial em formato livre, e-mail institucional, website e redes sociais. | Essencial |
| `RF-CLI-005` | **Jornada de Funcionamento e Feriados:** Configurar horários de abertura/fechamento por dia da semana (incluindo intervalos), calendário de feriados nacionais, estaduais, municipais e recessos internos da clínica. | Essencial |
| `RF-CLI-006` | **Cadastro de Salas / Cadeiras Odontológicas:** Cadastrar os consultórios/salas/cadeiras físicas da unidade (nome, código, especialidade preferencial, equipamentos fixos vinculados, status ativo/manutenção) para uso na agenda global e alocação de recursos. | Importante |
| `RF-CLI-007` | **Parâmetros Operacionais Globais:** Configurar fuso horário, duração padrão de consulta, intervalo mínimo da grade horária (ex.: 15, 20 ou 30 min), tempo de inatividade para bloqueio de sessão e preferências de notificação. | Essencial |
| `RF-CLI-008` | **Gestão Multi-Unidade (`MOD-MULTI`):** Quando o módulo multi-unidade estiver ativo, permitir cadastrar múltiplas filiais sob o mesmo tenant, cada uma com sua própria localização regional (`country_code`/`locale`/`currency_code`, resolvendo `CountryPack` próprio conforme `RN-LOC-005`), identificador fiscal (`tax_id`), endereço, registro sanitário, salas, grade horária e política configurável de compartilhamento de cadastro de pacientes entre unidades. | Importante |
| `RF-CLI-009` | **Central de Notificações In-App, Changelog e Ajuda Contextual:** Disponibilizar barra/sino de notificações operacionais in-app (consumindo eventos plugáveis dos módulos ativos sem acoplamento circular `RNF-ARQ-001` — ex.: confirmações online de consultas, pendências cadastrais, alertas de prótese/estoque quando ativos), feed enxuto de novidades da plataforma e links de ajuda contextual por tela para reduzir atrito de ativação e tickets de suporte. | Importante |
| `RF-CLI-010` | **Mini-Site Público da Clínica (Gerado Automaticamente — Opt-In):** Permitir ativar opcionalmente (desativado por padrão) uma página pública institucional de apresentação da clínica gerada automaticamente a partir de campos explicitamente públicos do cadastro em `MOD-CORE` (logomarca, nome fantasia, endereço comercial, especialidades, corpo clínico, horários, contato/WhatsApp e atalho direto para o autoagendamento online `RF-CON-007` quando habilitado), **nunca** expondo `tax_id` PF/CPF sem consentimento ou dados internos, e retirando a página do ar automaticamente quando o tenant estiver `SUSPENDED`. | Desejável |

### 1.2. Regras de Negócio

- **`RN-CLI-001`:** Alterações em logomarca, endereço ou razão social aplicam-se apenas a novos documentos gerados; documentos históricos emitidos e assinados mantêm o registro original da data de emissão.
- **`RN-CLI-002`:** A validação de documentos fiscais e metadados municipais (ex.: CNPJ/CPF e código IBGE no Brasil via `MOD-LOC-BR`) segue o `CountryPack` ativo e torna-se obrigatória quando `MOD-FISC` ou extensões fiscais locais do `MOD-FIN` estiverem ativos.
- **`RN-CLI-003`:** O sistema deve exigir ao menos um Responsável Técnico com registro/licença profissional válida (conforme `CountryPack` ativo — ex.: CRO no `MOD-LOC-BR`) para emissão de documentos clínicos institucionais e guias de convênio.

---

## 2. Cadastro de Usuários e Profissionais (`MOD-CORE`)

Gerencia todas as pessoas que acessam o sistema (dentistas, recepcionistas, auxiliares, gestores financeiros, administradores) e seus dados profissionais.

### 2.1. Requisitos Funcionais

| ID | Requisito Funcional | Prioridade |
| :--- | :--- | :--- |
| `RF-USR-001` | **CRUD de Usuários:** Cadastrar, consultar, editar, ativar, suspender e desativar usuários com dados básicos: nome completo, nome social/exibição, documento de identificação tipado (`national_id_type` + `national_id`, validado pelo `CountryPack` ativo — ex.: CPF no `MOD-LOC-BR`), e-mail (login único), telefone/WhatsApp (formato livre), idioma preferencial, foto de perfil, cargo/função, unidade(s) vinculada(s) e perfil(is) de acesso. | Essencial |
| `RF-USR-002` | **Extensão de Dados Clínicos (Cirurgião-Dentista):** Para usuários marcados como profissionais clínicos, habilitar campos adicionais: registro/licença profissional (`license_authority`, `license_region`, `license_number` — ex.: número e UF do **CRO** no `MOD-LOC-BR`), especialidades odontológicas, cor identificadora na agenda, assinatura digitalizada (imagem) para impressão em receitas/atestados, certificado digital (quando habilitado pelo pacote de país) e configurações padrão de agenda (duração padrão, dias/horários de atendimento). | Essencial |
| `RF-USR-003` | **Convite, Ativação e Onboarding Seguro:** Ao criar um usuário, enviar link seguro de ativação com prazo de expiração para que o próprio colaborador defina sua senha inicial (sem senhas em texto claro por e-mail/WhatsApp), promovendo automaticamente o usuário de `INVITED` para `ACTIVE` no primeiro login verificado, permitindo **reenvio de convite** em caso de expiração do link e sincronizando eventual correção/troca de e-mail entre o provedor de identidade e o banco de dados. | Essencial |
| `RF-USR-004` | **Política de Autenticação e Segurança:** Suportar política configurável de força de senha, expiração opcional, bloqueio temporário após tentativas inválidas consecutivas e autenticação em dois fatores (**MFA/2FA** via aplicativo TOTP ou e-mail). | Essencial |
| `RF-USR-005` | **Desativação Preservando Histórico (Soft Delete):** Usuários que já realizaram atendimentos, lançamentos ou ações no sistema nunca podem ser excluídos fisicamente; devem ser inativados, revogando imediatamente sessões ativas e preservando integridade referencial em prontuários e auditoria. | Essencial |
| `RF-USR-006` | **Restrição de Janela de Acesso por Funcionário:** Permitir opcionalmente definir dias da semana, horários permitidos (ex.: seg–sex das 07:30 às 19:30) e lista opcional de IPs autorizados (ex.: rede da clínica) para login de colaboradores não administradores. | Importante |
| `RF-USR-007` | **Parâmetros de Repasse do Profissional (Integração com `MOD-FIN`):** Quando o módulo financeiro estiver ativo, permitir configurar na ficha do dentista suas regras padrão de comissão/repasse (percentual fixo, por procedimento, sobre valor bruto ou líquido após taxas/custos de prótese/impostos). | Importante |

---

## 3. Gestão de Perfis de Acesso por Funcionalidade — RBAC (`MOD-CORE`)

O controle de acesso é baseado em **Perfis (Roles)** compostos por **Permissões Granulares** no formato `<módulo>:<funcionalidade>:<ação>` combinadas com **Escopo de Visibilidade de Dados**.

### 3.1. Requisitos Funcionais

| ID | Requisito Funcional | Prioridade |
| :--- | :--- | :--- |
| `RF-PER-001` | **Perfis Pré-configurados:** O sistema deve fornecer perfis padrão prontos para uso (que podem ser clonados ou ajustados): *Administrador da Clínica*, *Cirurgião-Dentista*, *Recepcionista*, *Auxiliar (ASB/TSB)*, *Financeiro/Faturista* e *Estoquista*. | Essencial |
| `RF-PER-002` | **Criação e Edição de Perfis Customizados:** Permitir ao administrador criar novos perfis e marcar/desmarcar permissões em uma matriz organizada por módulo e funcionalidade, exibindo somente módulos ativos no tenant. | Essencial |
| `RF-PER-003` | **Granularidade de Ações por Funcionalidade:** Suportar permissões independentes para cada operação aplicável: **Visualizar**, **Criar**, **Editar**, **Excluir/Inativar**, **Imprimir**, **Exportar Dados**, **Aprovar/Finalizar** e **Configurar**. | Essencial |
| `RF-PER-004` | **Escopo de Visibilidade de Dados:** Para recursos sensíveis (Agenda, Pacientes, Prontuário, Orçamentos, Financeiro/Comissões), permitir restringir o escopo do perfil entre: **Apenas Próprios** (ex.: dentista parceiro vê somente sua própria agenda, seus pacientes e suas comissões), **Unidade Atual** ou **Todas as Unidades**. | Essencial |
| `RF-PER-005` | **Proteção de Dados Clínicos Sensíveis (Sigilo Odontológico):** Permitir configurar perfis administrativos (ex.: Recepcionista, Financeiro) para visualizar dados cadastrais e agenda do paciente **sem acesso** ao conteúdo clínico sigiloso (anamnese, odontograma, evoluções e receitas). | Essencial |
| `RF-PER-006` | **Exceções Temporárias / Permissões Pontuais:** Permitir conceder uma permissão adicional pontual ou elevação temporária (com data/hora de expiração) a um usuário específico, com registro obrigatório de justificativa em auditoria. | Desejável |

### 3.2. Exemplo de Matriz de Permissões por Perfil Padrão

| Funcionalidade / Módulo | Administrador | Dentista | Recepcionista | Auxiliar (ASB/TSB) | Financeiro | Estoquista |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| Clínica & Configurações (`MOD-CORE`) | Total | Visualizar | Visualizar | — | Visualizar | — |
| Usuários & Perfis (`MOD-CORE`) | Total | — | — | — | — | — |
| Pacientes — Cadastro (`MOD-PAC`) | Total | Próprios / Clínica | Criar/Editar | Visualizar | Visualizar | — |
| Prontuário & Documentos (`MOD-CLIN`) | Visualizar* / Total | Total (Próprios) | — (Bloqueado) | Auxiliar/Visualizar | — (Bloqueado) | — |
| Agenda Global (`MOD-AGE`) | Total | Própria (ou Global leitura) | Total | Visualizar/Check-in | Visualizar | — |
| Procedimentos & Preços (`MOD-SERV`) | Total | Visualizar | Visualizar | Visualizar | Total | — |
| Convênios & TISS (`MOD-CONV`) | Total | Visualizar | Consultar/Guias | — | Total | — |
| CRM & Lembretes (`MOD-CRM`) | Total | Próprios | Total | — | Cobrança | — |
| Financeiro & Carnê-Leão (`MOD-FIN`) | Total | Próprias comissões | Recebimento balcão | — | Total | — |
| Fiscal NFS-e / NF-e (`MOD-FISC`) | Total | — | Emitir (opcional) | — | Total | Importar NF-e |
| Estoque & Materiais (`MOD-EST`) | Total | Visualizar/Baixa | — | Baixa consumo | Custos/Compras | Total |
| Periféricos & Raio-X (`MOD-PER`) | Configurar | Capturar/Visualizar | — | Capturar | — | — |
| Auditoria (`MOD-AUD`) | Total (Leitura/Export) | Próprios acessos | — | — | — | — |

*\*Conforme política da clínica e LGPD, administradores não clínicos podem ter acesso restrito a evoluções clínicas.*

### 3.3. Regras de Negócio de Acesso

- **`RN-PER-001`:** Todo tenant deve manter pelo menos **um usuário ativo** com perfil Administrador; o sistema impede a inativação ou remoção de permissão administrativa do último administrador ativo.
- **`RN-PER-002`:** Alterações em permissões de um perfil ou usuário passam a vigorar imediatamente na próxima requisição autenticada (invalidação de cache de permissões).
- **`RN-PER-003`:** A validação de permissões é obrigatória tanto na camada de interface (ocultar/desabilitar controles) quanto na camada de API/backend (princípio *deny-by-default*).

---

## 4. Gestão de Acesso de Funcionários e Log de Auditoria (`MOD-CORE` / `MOD-AUD`)

Garante controle efetivo sobre quem acessou o sistema, quando, de onde e o que visualizou ou modificou — requisito fundamental para governança interna, prevenção de fraudes e conformidade com a **LGPD** e o **CFO**.

### 4.1. Requisitos Funcionais

| ID | Requisito Funcional | Prioridade |
| :--- | :--- | :--- |
| `RF-AUD-001` | **Log de Autenticação e Sessões (`MOD-CORE`):** Registrar automaticamente todo login bem-sucedido, tentativa de login falha (motivo), logout manual, expiração por inatividade, troca/redefinição de senha e bloqueio de conta, contendo data/hora (UTC e local), usuário, endereço IP, navegador/dispositivo e unidade. | Essencial |
| `RF-AUD-002` | **Painel de Sessões Ativas e Revogação Remota (`MOD-CORE`):** Permitir ao administrador (e ao próprio usuário para suas sessões) visualizar todas as sessões abertas em tempo real e encerrar ("deslogar") qualquer sessão remotamente com efeito imediato. | Essencial |
| `RF-AUD-003` | **Trilha de Auditoria de Operações — CRUD (`MOD-AUD`):** Registrar de forma imutável toda criação, alteração, exclusão/inativação, aprovação, cancelamento e impressão/exportação em entidades críticas (pacientes, prontuários, receitas, consultas, tabelas de preços, lançamentos financeiros, NFS-e, movimentações de estoque, permissões e módulos). | Essencial |
| `RF-AUD-004` | **Snapshot Antes e Depois (Diff):** Para operações de alteração (`UPDATE`), armazenar o estado anterior e o novo estado dos campos alterados (ex.: alteração de valor de lançamento financeiro, alteração de horário de consulta ou mudança de perfil de acesso), mascarando dados secretos como senhas e chaves de certificado. | Essencial |
| `RF-AUD-005` | **Auditoria de Leitura de Dados Sensíveis (`MOD-AUD`):** Registrar eventos de visualização e download/impressão de prontuários, anamneses, radiografias e documentos clínicos (quem visualizou qual paciente e quando), atendendo à rastreabilidade de dados sensíveis de saúde (LGPD). | Importante |
| `RF-AUD-006` | **Consulta Avançada e Filtros:** Disponibilizar tela de consulta de logs com filtros por intervalo de data/hora, usuário/funcionário, unidade, módulo, entidade, ID do registro (ex.: todo o histórico de ações sobre um paciente específico), tipo de evento e endereço IP. | Essencial |
| `RF-AUD-007` | **Exportação de Logs e Alertas de Anomalia (`MOD-AUD`):** Permitir exportar relatórios filtrados de auditoria em CSV/PDF com hash de integridade e configurar alertas automáticos para o administrador em eventos críticos (ex.: múltiplas falhas de login, acesso fora do expediente, exportação em massa de base de pacientes ou exclusão/estorno financeiro acima de determinado valor). | Importante |

### 4.2. Estrutura Mínima de um Registro de Auditoria

| Campo | Descrição |
| :--- | :--- |
| `event_id` | Identificador único (UUID) do evento |
| `timestamp_utc` | Carimbo de data/hora preciso em UTC (com precisão de milissegundos) |
| `tenant_id` / `unit_id` | Clínica e unidade onde ocorreu a ação |
| `actor_user_id` / `actor_name` / `actor_role` | Usuário executor e seu perfil no momento da ação |
| `module_code` | Módulo de origem (ex.: `MOD-FIN`, `MOD-CLIN`) |
| `action_type` | `LOGIN`, `LOGIN_FAILED`, `LOGOUT`, `VIEW`, `CREATE`, `UPDATE`, `DELETE`, `EXPORT`, `PRINT`, `PERMISSION_CHANGE`, `MODULE_TOGGLE` |
| `entity_type` / `entity_id` | Tipo e identificador do registro afetado (ex.: `Patient#1042`) |
| `before_state` / `after_state` | JSON com os campos alterados antes e depois |
| `ip_address` / `user_agent` / `device_id` | Origem técnica da requisição |
| `justification` | Motivo informado pelo usuário (obrigatório em estornos, cancelamentos críticos e acessos excepcionais) |

### 4.3. Regras de Negócio de Auditoria

- **`RN-AUD-001` (Imutabilidade):** Nenhum perfil — nem mesmo o Administrador da Clínica — pode editar ou apagar registros de auditoria. O armazenamento deve ser *append-only* (somente inserção).
- **`RN-AUD-002` (Retenção):** Logs de autenticação e operações devem ser retidos pelo prazo mínimo configurável (padrão: 5 anos para operações gerais e compatível com a guarda legal de prontuários quando vinculados a atos clínicos).
- **`RN-AUD-003` (Desacoplamento):** A gravação de logs de auditoria não pode ser desabilitada silenciosamente; falhas no subsistema de auditoria devem gerar alerta operacional imediato para a equipe de infraestrutura.
