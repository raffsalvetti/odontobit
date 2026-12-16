# 09 — Inteligência Artificial Aplicada (*Stub* — Release 4+)

**Módulo abrangido:** `MOD-IA` (Opcional / Add-on por consumo — Inteligência Artificial Aplicada).

> **Status do Documento:** **Esboço Conceitual (*Stub*).** Este documento registra apenas os conceitos fundacionais, limites de governança e fronteiras modulares do `MOD-IA` para o roadmap futuro (Release 4+). A especificação funcional detalhada, fluxos de prompt/áudio, métricas de qualidade e ADRs de provedores serão elaborados em etapa posterior.

---

## 1. Propósito e Fronteira Modular (`MOD-IA`)

O módulo `MOD-IA` introduz recursos opcionais de produtividade clínica e automação de atendimento baseados em Inteligência Artificial, comercializados como **add-on independente** (com cobrança/cota por uso) para que o custo variável de inferência nunca onere os planos base.

- **Dependência obrigatória:** apenas `MOD-CORE` (entitlements, RBAC, auditoria e governança de cotas).
- **Integrações opcionais:**
  - `MOD-CLIN`: apoio à redação/estruturação de rascunhos de evolução clínica e anamnese por voz.
  - `MOD-CRM` e `MOD-AGE`: triagem conversacional de leads e pré-agendamento assistido via canais digitais.
- **Degradação graciosa (`RN-MOD-001`):** quando `MOD-IA` estiver desativado, sem créditos ou indisponível em provedor externo, todos os fluxos de prontuário, agenda e CRM continuam operando integralmente de forma tradicional sem bloqueios nem poluição visual.

---

## 2. Conceitos Básicos e Requisitos Preliminares

### 2.1. Requisitos Funcionais

| ID | Requisito Funcional | Prioridade |
| :--- | :--- | :--- |
| `RF-IA-001` | **Assistente IA por Voz e Resumo Clínico para Documentação (Integração opcional com `MOD-CLIN`):** Permitir ao cirurgião-dentista ditar notas de atendimento por voz para transcrição e estruturação assistida em rascunho de evolução clínica ou anamnese — além de gerar **resumo clínico pré-consulta** sintetizando evoluções recentes e orçamentos em aberto do paciente —, apresentando sempre o texto sugerido para edição, revisão e assinatura explícita do profissional antes de qualquer persistência definitiva (`RF-CLN-005`). | Desejável |
| `RF-IA-002` | **Secretária IA de Triagem e Copiloto de Mensagens CRM (Integração opcional com `MOD-CRM` / `MOD-AGE`):** Disponibilizar agente conversacional opcional configurável pela clínica (com base de conhecimento institucional, horários, convênios aceitos e tom de voz) para responder dúvidas frequentes, qualificar leads (`RF-CRM-001`) e propor horários compatíveis para pré-agendamento (`RF-CON-007`), oferecendo transbordo imediato para atendimento humano sempre que solicitado ou fora do escopo autorizado, além de **copiloto para redação e refinamento de mensagens** na Inbox/CRM (`RF-CRM-011`) sempre sob revisão do operador antes do envio. | Desejável |
| `RF-IA-003` | **Governança de Habilitação, Cotas de Consumo e Auditoria de IA:** Permitir ao Administrador da Clínica ativar/desativar cada capacidade de IA individualmente, acompanhar consumo de créditos/minutos de áudio/mensagens frente à cota contratada (com alertas preventivos e bloqueio gracioso sem afetar outros módulos) e auditar eventos relevantes de uso. | Essencial |

### 2.2. Regras de Negócio Preliminares

- **`RN-IA-001` (Supervisão Clínica Obrigatória — *Human-in-the-Loop*):** Nenhuma saída gerada por Inteligência Artificial pode assinar evoluções clínicas, emitir receitas/atestados/solicitações de exames ou alterar prontuários definitivos de forma autônoma; toda documentação clínica assistida nasce exclusivamente como rascunho sujeito à revisão e assinatura explícita do cirurgião-dentista responsável (`RN-DOC-001`, `RF-CLN-005`).
- **`RN-IA-002` (Privacidade em Saúde e Proibição de Treinamento com Dados de Tenants):** O processamento de dados pessoais sensíveis de saúde por provedores de IA deve respeitar integralmente a LGPD e legislações equivalentes do `CountryPack` ativo (`RNF-SEG-003`), aplicando minimização/anonimização de identificadores sempre que possível, registro de aceite institucional pelo Controlador e garantia contratual de que dados de clínicas e pacientes **nunca** sejam utilizados para treinamento de modelos públicos.
