# 04 — Agenda, Gestão de Consultas e CRM

**Módulos abrangidos:** `MOD-AGE` (Obrigatório — Calendário e Gestão de Consultas) e `MOD-CRM` (Opcional — CRM e Automação de Relacionamento).

---

## 1. Sistema de Calendário: Visão por Dentista e Global da Clínica (`MOD-AGE`)

A agenda é o coração operacional da clínica e deve suportar tanto o dentista individual quanto clínicas com múltiplas cadeiras e dezenas de profissionais simultâneos.

### 1.1. Requisitos Funcionais

| ID | Requisito Funcional | Prioridade |
| :--- | :--- | :--- |
| `RF-AGE-001` | **Calendário Individual por Dentista:** Permitir visualizar a agenda exclusiva de um dentista nos modos **Dia**, **Semana**, **Semana Útil**, **Mês** e **Lista**, respeitando sua grade de horários de atendimento, intervalos (almoço) e bloqueios pessoais. | Essencial |
| `RF-AGE-002` | **Calendário Global da Clínica (Visão Consolidada):** Disponibilizar visão unificada da clínica exibindo **colunas lado a lado por dentista** (ou **por sala/cadeira odontológica**) no mesmo dia, permitindo à recepção encontrar rapidamente horários vagos entre múltiplos profissionais, filtrar por especialidade, dentista, unidade, sala, convênio ou status. | Essencial |
| `RF-AGE-003` | **Grade Configurável e Escala de Profissionais:** Permitir configurar a escala recorrente de cada dentista (dias da semana, turnos, unidade, sala preferencial, duração padrão de slot) e exceções pontuais (férias, congressos, folgas, horários extras). | Essencial |
| `RF-AGE-004` | **Bloqueios de Agenda, Compromissos Administrativos, Lembretes e Navegação Ficha ↔ Agenda:** Criar bloqueios pontuais ou recorrentes (almoço, manutenção de equipamento/cadeira, reserva para urgências) e **compromissos administrativos ou lembretes internos sem paciente vinculado** (ex.: reunião clínica, visita de representante, lembrete interno — podendo ser bloqueantes ou não-bloqueantes conforme `RN-AGE-003`, com `title` opcional e pré-preenchível como sugestão em compromissos) por dentista, por sala ou global para toda a clínica, com materialização de ocorrências em janela móvel para garantir detecção de conflitos e proteção concorrente em banco (`EXCLUDE USING gist`) nos eventos bloqueantes. Disponibilizar também atalho bidirecional **"Ver na agenda"** diretamente no histórico de consultas da ficha do paciente e pré-visualização rápida da consulta sem sair do calendário. | Essencial |
| `RF-AGE-005` | **Manipulação Rápida (Drag-and-Drop e Redimensionamento):** Permitir arrastar uma consulta para outro horário ou outro dentista/sala e redimensionar sua duração diretamente no calendário, validando automaticamente conflitos e solicitando confirmação quando houver mudança de data/profissional. | Essencial |
| `RF-AGE-006` | **Detecção de Conflitos e Controle de Encaixes:** Impedir sobreposição involuntária de horários para o mesmo dentista, mesma sala/cadeira ou mesmo paciente; permitir **encaixe autorizado** (overbooking controlado) apenas para perfis com permissão específica e com destaque visual claro. | Essencial |
| `RF-AGE-007` | **Cores Inteligentes Configuráveis:** Permitir alternar a codificação visual por cor dos cartões na agenda entre: **Status da consulta** (padrão), **Dentista**, **Tipo de atendimento/Especialidade** ou **Particular vs. Convênio**. | Importante |

---

## 2. Gestão do Ciclo de Vida da Consulta (`MOD-AGE`)

### 2.1. Máquina de Estados da Consulta

```mermaid
stateDiagram-v2
    [*] --> PreAgendada : Solicitação online / Lista de espera
    [*] --> Agendada : Marcação direta
    PreAgendada --> Agendada : Aprovação da recepção
    PreAgendada --> Cancelada
    Agendada --> Confirmada : Confirmação paciente (manual ou CRM)
    Agendada --> Remarcada
    Agendada --> Cancelada
    Agendada --> Faltou : No-show
    Confirmada --> Aguardando : Check-in na recepção
    Agendada --> Aguardando : Check-in na recepção
    Confirmada --> Remarcada
    Confirmada --> Cancelada
    Confirmada --> Faltou : No-show
    Aguardando --> EmAtendimento : Dentista chama paciente
    Aguardando --> Cancelada : Desistência
    EmAtendimento --> Aguardando : Reversão auditada (erro de chamada)
    EmAtendimento --> Cancelada : Cancelamento auditado (sem evolução assinada)
    EmAtendimento --> Finalizada : Checkout clínico
    Remarcada --> [*]
    Cancelada --> [*]
    Faltou --> [*]
    Finalizada --> [*]
```

### 2.2. Requisitos Funcionais

| ID | Requisito Funcional | Prioridade |
| :--- | :--- | :--- |
| `RF-CON-001` | **Marcação Completa e Agendamento Rápido:** Permitir agendar informando paciente (com opção de **pré-cadastro rápido** de novo paciente sem sair da agenda), dentista, sala/cadeira, data, hora de início, duração, tipo de consulta (`Primeira Consulta / Avaliação`, `Retorno`, `Procedimento`, `Urgência`, `Manutenção Ortodôntica`), convênio/particular (se `MOD-CONV` ativo), procedimentos previstos (se `MOD-SERV` ativo — somando automaticamente a duração sugerida) e observações. | Essencial |
| `RF-CON-002` | **Consultas Recorrentes / Séries:** Permitir agendar sequências recorrentes (ex.: manutenção ortodôntica mensal por 12 meses ou sessões semanais), criando cada ocorrência vinculada à série com opção de editar uma ocorrência isolada ou todas as futuras. | Importante |
| `RF-CON-003` | **Sala de Espera em Tempo Real (Painel de Recepção):** Exibir lista ordenada dos pacientes com status `Aguardando`, mostrando horário agendado, horário real de check-in, **tempo de espera decorrido** (com alerta visual ao ultrapassar limite configurável, ex.: 15 min), dentista responsável e botão de chamada pelo dentista (com notificação sonora/visual opcional para TV da recepção). | Essencial |
| `RF-CON-004` | **Lista de Espera Inteligente (Fila de Encaixe):** Cadastrar pacientes interessados em antecipar consulta (informando dentista/especialidade e turnos preferenciais). Sempre que uma consulta for cancelada ou remarcada, o sistema deve sugerir automaticamente pacientes compatíveis da lista de espera para preencher o horário vago. | Importante |
| `RF-CON-005` | **Gestão de Cancelamentos, Remarcações, Reversão de Atendimento e Faltas (No-Show):** Exigir seleção de motivo padronizado ao cancelar/remarcar (ex.: *Solicitação do paciente*, *Imprevisto do dentista*, *Atraso*, *Problema financeiro*), mantendo histórico vinculado entre a consulta original e a remarcada e contabilizando o índice de faltas do paciente. Permitir **reversão auditada saindo de `EmAtendimento`** (`EmAtendimento → Aguardando` ou `EmAtendimento → Cancelada`) mediante justificativa obrigatória, descartando/arquivando exclusivamente rascunhos não-assinados de evolução vinculados à consulta e **bloqueando** a reversão caso já exista evolução clínica assinada. | Essencial |
| `RF-CON-006` | **Encerramento da Consulta (Checkout):** Ao finalizar o atendimento, registrar horário real de término, abrir atalho opcional para agendar retorno, e acionar integrações apenas dos módulos ativos: vincular evolução (`MOD-CLIN`), dar baixa em insumos (`MOD-EST`) e abrir tela de recebimento (`MOD-FIN`). Se `MOD-FIN` estiver desativado, o encerramento conclui-se imediatamente sem qualquer etapa financeira. | Essencial |
| `RF-CON-007` | **Autoagendamento Online (Portal/Link do Paciente):** Opcionalmente disponibilizar link público (integrável à `landing-page`) para o paciente consultar disponibilidade configurada pela clínica e solicitar pré-agendamento ou agendamento direto, sujeito às regras de antecedência mínima e aprovação da recepção. | Desejável |

### 2.3. Regras de Negócio de Agenda e Consultas

- **`RN-AGE-001`:** Quando um profissional possuir escopo de perfil restrito a "Apenas Próprios", ele só poderá visualizar e gerenciar sua própria agenda; a visão global da clínica permanece acessível apenas a perfis autorizados.
- **`RN-AGE-002`:** O tempo médio de espera e a duração real do atendimento são calculados automaticamente pelas transições `Aguardando → EmAtendimento → Finalizada`, alimentando indicadores operacionais (`MOD-REL`).
- **`RN-AGE-003` (Eventos Bloqueantes vs. Lembretes Não-Bloqueantes):** Eventos administrativos em `agenda_blocks` (`RF-AGE-004`) distinguem `event_kind` (`BLOCK` | `COMMITMENT`) e a flag `is_blocking` (padrão `true` para `BLOCK`; configurável em `COMMITMENT` para suportar tanto compromissos bloqueantes quanto lembretes internos não-bloqueantes). Apenas eventos com `is_blocking = true` materializam ocorrências bloqueantes na verificação concorrente `EXCLUDE USING gist` contra consultas. O campo `title` nunca é obrigatório no contrato de dados, podendo ser sugerido/pré-preenchido automaticamente na UI quando `event_kind = COMMITMENT`.

---

## 3. CRM e Relacionamento com Pacientes (`MOD-CRM`)

O módulo de CRM transforma o sistema em uma ferramenta ativa de captação, conversão de tratamentos, redução de faltas (*no-show*) e fidelização de pacientes. Pode ser totalmente ativado ou desativado de forma independente.

### 3.1. Requisitos Funcionais

| ID | Requisito Funcional | Prioridade |
| :--- | :--- | :--- |
| `RF-CRM-001` | **Gestão de Leads e Funil de Captação (Pipeline Kanban):** Gerenciar contatos interessados que ainda não são pacientes (vindos de WhatsApp, Instagram, site/landing page, indicação ou telefone) em um funil configurável (ex.: *Novo Contato → Qualificado → Avaliação Agendada → Orçamento Enviado → Convertido / Perdido*), com motivo de perda e conversão em paciente com 1 clique. | Essencial |
| `RF-CRM-002` | **Follow-up de Orçamentos em Aberto (Integração opcional com `MOD-CLIN`):** Listar automaticamente orçamentos apresentados e ainda não aprovados, criando tarefas de acompanhamento com prazos (ex.: D+2, D+7, D+15) atribuídas à recepção ou consultor de vendas, com registro de tentativas de contato e objeções. | Essencial |
| `RF-CRM-003` | **Confirmação Automática e Lembretes de Consulta:** Disparar mensagens automáticas multicanal (**WhatsApp via API oficial/integrador**, **SMS** e/ou **E-mail**) configuráveis por antecedência (ex.: 48h e 24h antes), permitindo ao paciente responder `1 - Confirmar` ou `2 - Remarcar` e **atualizando automaticamente o status na agenda** (`Confirmada`, distinguindo visual e auditavelmente **`Confirmada online`** pelo paciente de **`Confirmada` manual** pela recepção, ou gerando alerta de remarcação). | Essencial |
| `RF-CRM-004` | **Motor de Recall Preventivo (Retornos Periódicos):** Agendar alertas e campanhas automáticas de retorno conforme o tipo de tratamento realizado ou última visita (ex.: profilaxia/limpeza a cada 6 meses, revisão de implantes anual, pacientes inativos há mais de 9 meses), gerando fila de contato para a equipe, disparo automático e **indicador contextual de retornos previstos para o período** acessível diretamente na barra da agenda e na ficha do paciente. | Essencial |
| `RF-CRM-005` | **Automação de Relacionamento e Datas Especiais:** Configurar fluxos automáticos para mensagens de boas-vindas ao novo paciente, orientações pré-consulta (ex.: preparo para cirurgia), cuidados pós-operatórios (D+1), resgate de faltosos (*no-show*) e parabéns de aniversário. | Importante |
| `RF-CRM-006` | **Pesquisa de Satisfação e NPS:** Enviar automaticamente pesquisa rápida pós-atendimento (nota 0–10 + comentário opcional), calcular o **NPS (Net Promoter Score)** geral, por unidade e por dentista, e gerar alerta imediato ao gestor em caso de avaliação detratora (nota ≤ 6). | Importante |
| `RF-CRM-007` | **Histórico Centralizado de Interações:** Registrar na ficha do paciente/lead toda comunicação realizada (ligações anotadas, mensagens enviadas/recebidas, e-mails, tarefas concluídas), garantindo continuidade do atendimento por qualquer membro da recepção. | Essencial |
| `RF-CRM-008` | **Segmentação de Base e Campanhas:** Permitir criar listas segmentadas de pacientes (por faixa etária, sexo, especialidade realizada, plano odontológico, tempo sem retorno, origem, tags) para campanhas pontuais, respeitando rigorosamente o opt-in LGPD e limites de frequência (*anti-spam*). | Desejável |
| `RF-CRM-009` | **Régua de Cobrança Amigável (Integração opcional com `MOD-FIN`):** Quando o módulo financeiro estiver ativo, permitir envio automático de lembretes de parcelas a vencer (ex.: 3 dias antes) e avisos graduais de parcelas em atraso. | Importante |
| `RF-CRM-010` | **Programa de Indicações de Pacientes:** Permitir gerenciar indicações para captação de novos pacientes, vinculando o paciente indicador ao novo lead/paciente (`RF-CRM-001`, `RF-PAC-001`), gerando código ou link compartilhável de indicação, acompanhando o funil de conversões originadas por indicação e registrando opcionalmente pontos, descontos ou benefícios de fidelização concedidos (com auditoria e respeito às normas éticas locais do `CountryPack` ativo). | Desejável |
| `RF-CRM-011` | **Caixa de Entrada Centralizada (Inbox Omnichannel) e Templates Rápidos de Mensagem:** Disponibilizar caixa de entrada unificada na barra global do sistema para leitura e resposta bidirecional de mensagens recebidas de pacientes/leads (WhatsApp/SMS via provedor integrado), com contador de não lidas, vínculo direto à ficha do paciente (`RF-CRM-007`), **biblioteca de modelos rápidos de mensagem** com variáveis dinâmicas e extrato/diagnóstico de entregas e erros de disparo. | Importante |

### 3.2. Regras de Negócio de CRM

- **`RN-CRM-001` (Conformidade LGPD):** O sistema **nunca** deve enviar campanhas promocionais para pacientes sem consentimento explícito (`opt-in`), e toda mensagem promocional deve oferecer mecanismo simples de descadastro (`opt-out`). Lembretes de consultas agendadas são tratados como execução de serviço/atendimento, podendo ainda assim ser silenciados individualmente por paciente.
- **`RN-CRM-002` (Controle de Horário de Disparo):** Disparos automáticos devem respeitar uma janela de silêncio configurável (ex.: não enviar mensagens entre 20:00 e 08:00 ou aos domingos), enfileirando-as para o próximo horário útil.
- **`RN-CRM-003` (Independência):** Caso `MOD-CRM` esteja desativado, a recepção continua podendo confirmar consultas manualmente na agenda e abrir um atalho simples `wa.me` se desejar, sem filas de automação ou funil de CRM exibidos na interface.
