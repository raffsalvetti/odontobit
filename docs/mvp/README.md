# Backlog Estruturado e Escopo do MVP — OdontoBit

Este diretório transforma a [Especificação Funcional](../especificacao-funcional/01-visao-geral-e-arquitetura-modular.md) do **OdontoBit** (178 `RF`, 55 `RN` e 14 `RNF` distribuídos em 17 módulos, incluindo o esboço conceitual de `MOD-IA` para R4+ e a família de localização por país `MOD-LOC-<ISO>` com `MOD-LOC-BR` no MVP) em um **backlog ágil estruturado por Épicos (`EP-*`) e Histórias de Usuário (`US-*`)**, com definição objetiva do **escopo ideal do MVP (Release 1)** e do roadmap de evolução (**Releases 1.5 e 2 a 4+**).

---

## Navegação dos Documentos

| # | Documento | Conteúdo |
| :-: | :--- | :--- |
| 01 | [Escopo do MVP, Critérios de Corte e Roadmap](01-escopo-e-roadmap-mvp.md) | Estratégia do MVP, público-alvo inicial, matriz de corte por módulo (In vs. Out), plano sugerido de Sprints, métricas de sucesso e critérios DoR/DoD |
| 02 | [Backlog MVP — Parte 1: Núcleo, Pacientes e Agenda](02-backlog-mvp-nucleo-e-clinica.md) | `EP-01` Fundação Modular & Multi-Tenant, `EP-02` Clínica, Usuários, RBAC & Acessos, `EP-03` Pacientes & LGPD, `EP-04` Agenda & Ciclo de Consultas |
| 03 | [Backlog MVP — Parte 2: Serviços, Clínico, Financeiro e Relatórios](03-backlog-mvp-clinico-financeiro.md) | `EP-05` Catálogo de Serviços & Preços, `EP-06` Prontuário, Odontograma & Orçamentos, `EP-07` Documentos Clínicos (Receitas, Atestados, Exames e Declarações), `EP-08` Financeiro Básico & Livro Caixa (opcional), `EP-09` Dashboard & Relatórios Essenciais |
| 04 | [Backlog Pós-MVP — Expansão (Releases 1.5, 2, 3 e 4+)](04-backlog-pos-mvp-expansao.md) | `EP-19` R1.5 Comercial (`apps/landing-page/`, `BillingProvider`, Regularização, Importação CSV/Dados Pendentes & Notificações In-App), `EP-10` CRM, Inbox Omnichannel, Indicações & Metas, `EP-11` Clínico/Agenda Avançados, Mini-Site, Assinatura do Paciente, Contratos, HOF/Alinhadores, Galeria "Antes & Depois", Portal PWA & ICP-Brasil, `EP-12` Financeiro Avançado, Cobrança PSP/Recorrência, MDR/TEF, Crédito Plugável, Carnê-Leão/Receita Saúde & DMED, `EP-13` Fiscal (NFS-e/NF-e), `EP-14` Convênios & TISS, `EP-15` Estoque, Patrimônio & Prótese, `EP-16` Periféricos, Drivers & Imagens, `EP-17` Auditoria Avançada, MFA, Planos/Cotas Elásticas, Multi-Unidade & BI, `EP-18` Inteligência Artificial (`MOD-IA` — Stub R4+) |

---

## Resumo Executivo do MVP (Release 1)

- **Público-alvo inicial (Beachhead):** cirurgiões-dentistas autônomos (**Plano Individual**) e pequenos consultórios particulares (**Plano Essencial**).
- **Proposta de valor entregue no Dia 1:**
  1. Operação diária completa de **agenda individual e global (por dentista e cadeira)**, **cadastro de pacientes com alertas clínicos e armazenamento de imagens/anexos** e **prontuário com anamnese configurável, odontograma, evoluções imutáveis e orçamentos**.
  2. Emissão rápida e padronizada de **receitas (simples e controle especial 2 vias), atestados, solicitações de exames e declarações** com identidade visual da clínica.
  3. **Prova real da arquitetura modular:** módulo financeiro (`MOD-FIN`) — com controle de pagamentos básico, contas a receber/pagar, recibos e livro caixa — totalmente ativável/desativável sem qualquer impacto na agenda, nos pacientes ou no prontuário, além de relatórios essenciais (incluindo lista de pacientes atendidos por data).
- **Módulos no MVP:** `MOD-CORE`, `MOD-LOC-BR` *(incluso automático — pacote de país)*, `MOD-PAC`, `MOD-AGE`, `MOD-SERV` *(essencial)*, `MOD-CLIN` *(essencial)*, `MOD-FIN` *(opcional — controle básico e livro caixa)* e `MOD-REL` *(essencial adaptativo)*.
- **Fora do MVP (Releases 2–4+):** extensão **Carnê-Leão/DMED** e cobrança digital PSP (R2), `MOD-CRM`, `MOD-FISC` (NFS-e/NF-e), `MOD-CONV` (TISS/glosas), `MOD-EST`, `MOD-PROT`, `MOD-PER` (Device Bridge/drivers de raio-X), `MOD-AUD` avançado, `MOD-MULTI` e `MOD-IA` *(stub R4+)*.

---

## Convenções do Backlog

- **Épicos (`EP-NN`):** agrupamentos funcionais orientados a valor de negócio e fronteiras de módulo (`EP-01` a `EP-09` no MVP; `EP-10` a `EP-19` no Pós-MVP e R1.5 Comercial).
- **Histórias de Usuário (`US-NN-MM`):** onde `NN` é o número do épico e `MM` é a sequência da história dentro do épico (ex.: `US-04-02`).
- **Prioridade no MVP:**
  - `P0` — Bloqueante / Fundação arquitetural ou regulatória.
  - `P1` — Essencial para operação diária do consultório.
  - `P2` — Complementar de alto valor (pode ser fatiado se houver restrição de prazo).
- **Tamanho Relativo (T-Shirt):** `PP` (≤ 1 dia), `P` (2–3 dias), `M` (4–6 dias), `G` (1–2 semanas), `GG` (> 2 semanas — quebrar em sub-tarefas técnicas antes da Sprint).
- **Rastreabilidade:** todas as histórias referenciam explicitamente os identificadores `RF-*`, `RN-*` e `RNF-*` da especificação funcional.
