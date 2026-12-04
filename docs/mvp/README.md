# Backlog Estruturado e Escopo do MVP — OdontoBit

Este diretório transforma a [Especificação Funcional](../especificacao-funcional/01-visao-geral-e-arquitetura-modular.md) do **OdontoBit** (159 `RF`, 45 `RN` e 14 `RNF` distribuídos em 16 módulos, incluindo a família de localização por país `MOD-LOC-<ISO>` com `MOD-LOC-BR` no MVP) em um **backlog ágil estruturado por Épicos (`EP-*`) e Histórias de Usuário (`US-*`)**, com definição objetiva do **escopo ideal do MVP (Release 1)** e do roadmap de evolução (**Releases 2 a 4**).

---

## Navegação dos Documentos

| # | Documento | Conteúdo |
| :-: | :--- | :--- |
| 01 | [Escopo do MVP, Critérios de Corte e Roadmap](01-escopo-e-roadmap-mvp.md) | Estratégia do MVP, público-alvo inicial, matriz de corte por módulo (In vs. Out), plano sugerido de Sprints, métricas de sucesso e critérios DoR/DoD |
| 02 | [Backlog MVP — Parte 1: Núcleo, Pacientes e Agenda](02-backlog-mvp-nucleo-e-clinica.md) | `EP-01` Fundação Modular & Multi-Tenant, `EP-02` Clínica, Usuários, RBAC & Acessos, `EP-03` Pacientes & LGPD, `EP-04` Agenda & Ciclo de Consultas |
| 03 | [Backlog MVP — Parte 2: Serviços, Clínico, Financeiro e Relatórios](03-backlog-mvp-clinico-financeiro.md) | `EP-05` Catálogo de Serviços & Preços, `EP-06` Prontuário, Odontograma & Orçamentos, `EP-07` Documentos Clínicos (Receitas, Atestados, Exames e Declarações), `EP-08` Financeiro Básico, Livro Caixa & Carnê-Leão, `EP-09` Dashboard & Relatórios Essenciais |
| 04 | [Backlog Pós-MVP — Expansão (Releases 2, 3 e 4)](04-backlog-pos-mvp-expansao.md) | `EP-10` CRM, `EP-11` Clínico/Agenda Avançados & ICP-Brasil, `EP-12` Financeiro Avançado & DMED, `EP-13` Fiscal (NFS-e/NF-e), `EP-14` Convênios & TISS, `EP-15` Estoque, Patrimônio & Prótese, `EP-16` Periféricos, Drivers & Imagens, `EP-17` Auditoria Avançada, Multi-Unidade & BI |

---

## Resumo Executivo do MVP (Release 1)

- **Público-alvo inicial (Beachhead):** cirurgiões-dentistas autônomos (**Plano Individual — PF**) e pequenos consultórios particulares com 1 a 3 dentistas e recepção (**Plano Consultório — PF/PJ**).
- **Proposta de valor entregue no Dia 1:**
  1. Operação diária completa de **agenda individual e global**, **cadastro de pacientes com alertas clínicos** e **prontuário com odontograma, evoluções imutáveis e orçamentos**.
  2. Emissão rápida e padronizada de **receitas (simples e controle especial 2 vias), atestados, solicitações de exames e declarações** com identidade visual da clínica.
  3. **Prova real da arquitetura modular:** módulo financeiro (`MOD-FIN`) — com livro caixa, recibos e exportação **Carnê-Leão** — totalmente ativável/desativável sem qualquer impacto na agenda, nos pacientes ou no prontuário.
- **Módulos no MVP:** `MOD-CORE`, `MOD-LOC-BR` *(incluso automático — pacote de país)*, `MOD-PAC`, `MOD-AGE`, `MOD-SERV` *(essencial)*, `MOD-CLIN` *(essencial)*, `MOD-FIN` *(opcional — básico + Carnê-Leão)* e `MOD-REL` *(essencial adaptativo)*.
- **Fora do MVP (Releases 2–4):** `MOD-CRM`, `MOD-FISC` (NFS-e/NF-e), `MOD-CONV` (TISS/glosas), `MOD-EST`, `MOD-PROT`, `MOD-PER` (Device Bridge/drivers de raio-X), `MOD-AUD` avançado e `MOD-MULTI`.

---

## Convenções do Backlog

- **Épicos (`EP-NN`):** agrupamentos funcionais orientados a valor de negócio e fronteiras de módulo (`EP-01` a `EP-09` no MVP; `EP-10` a `EP-17` no Pós-MVP).
- **Histórias de Usuário (`US-NN-MM`):** onde `NN` é o número do épico e `MM` é a sequência da história dentro do épico (ex.: `US-04-02`).
- **Prioridade no MVP:**
  - `P0` — Bloqueante / Fundação arquitetural ou regulatória.
  - `P1` — Essencial para operação diária do consultório.
  - `P2` — Complementar de alto valor (pode ser fatiado se houver restrição de prazo).
- **Tamanho Relativo (T-Shirt):** `PP` (≤ 1 dia), `P` (2–3 dias), `M` (4–6 dias), `G` (1–2 semanas), `GG` (> 2 semanas — quebrar em sub-tarefas técnicas antes da Sprint).
- **Rastreabilidade:** todas as histórias referenciam explicitamente os identificadores `RF-*`, `RN-*` e `RNF-*` da especificação funcional.
