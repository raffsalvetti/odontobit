# Convenções, Módulos e Prefixos — OdontoBit

Referência complementar da skill `especificacao-odontobit`.

---

## 1. Catálogo Oficial de Módulos (`MOD-*`)

Fonte: `docs/especificacao-funcional/01-visao-geral-e-arquitetura-modular.md`.

| Código | Módulo | Categoria |
| :--- | :--- | :--- |
| `MOD-CORE` | Núcleo do Sistema (Clínica, Usuários, RBAC, Assinatura) | Obrigatório |
| `MOD-PAC` | Pacientes & Prontuário Básico | Obrigatório |
| `MOD-AGE` | Agenda & Gestão de Consultas | Obrigatório |
| `MOD-CLIN` | Prontuário Clínico Avançado & Documentos | Opcional |
| `MOD-SERV` | Catálogo de Serviços & Tabelas de Preços (TUSS) | Opcional |
| `MOD-CONV` | Planos Odontológicos & Convênios (TISS) | Opcional |
| `MOD-CRM` | CRM & Relacionamento com Pacientes | Opcional |
| `MOD-FIN` | Gestão Financeira, Livro Caixa & Carnê-Leão/DMED | Opcional |
| `MOD-FISC` | Integração Fiscal (NFS-e / NF-e) | Opcional |
| `MOD-EST` | Inventário & Materiais de Consumo | Opcional |
| `MOD-PROT` | Gestão de Laboratório de Prótese | Opcional |
| `MOD-PER` | Periféricos Tecnológicos & Imagens | Opcional |
| `MOD-AUD` | Auditoria Avançada & Compliance | Opcional |
| `MOD-REL` | Relatórios & Business Intelligence | Opcional |
| `MOD-MULTI` | Multi-Unidade / Rede de Clínicas | Opcional |
| `MOD-IA` | Inteligência Artificial Aplicada *(Stub R4+)* | Opcional (Add-on) |
| `MOD-LOC-BR` | Localização & Conformidade Brasil *(família extensível `MOD-LOC-<ISO>`, com fallback `GENERIC` no `MOD-CORE`)* | Opcional (País) |

---

## 2. Mapa de Documentos e Prefixos de IDs

| Documento | Prefixos Atuais | Observações |
| :--- | :--- | :--- |
| `01-visao-geral-e-arquitetura-modular.md` | `RF-MOD`, `RN-MOD`, `RF-LOC`, `RN-LOC` | Modularização, entitlements, degradação graciosa e arquitetura multi-país (`MOD-LOC-<ISO>`) |
| `02-nucleo-clinica-usuarios-auditoria.md` | `RF-CLI`, `RN-CLI`, `RF-USR`, `RF-PER`, `RN-PER`, `RF-AUD`, `RN-AUD` | `RF-PER`/`RN-PER` referem-se a **Perfis de Acesso (RBAC)** |
| `03-pacientes-prontuario-e-documentos.md` | `RF-PAC`, `RN-PAC`, `RF-CLN`, `RF-DOC`, `RN-DOC` | Cadastro de pacientes, prontuário, odontograma e documentos |
| `04-agenda-consultas-e-crm.md` | `RF-AGE`, `RN-AGE`, `RF-CON`, `RF-CRM`, `RN-CRM` | Calendário, ciclo de consultas e CRM |
| `05-servicos-convenios-e-estoque.md` | `RF-SRV`, `RN-SRV`, `RF-CNV`, `RF-EST`, `RN-EST`, `RF-PAT`, `RF-PRT` | Procedimentos, convênios, estoque, patrimônio e prótese |
| `06-financeiro-fiscal-e-carne-leao.md` | `RF-FIN`, `RN-FIN`, `RF-IR`, `RN-IR`, `RF-FIS`, `RN-FIS` | Financeiro, cobrança digital PSP, Carnê-Leão/DMED e NFS-e/NF-e |
| `07-perifericos-imagens-e-diagnostico.md` | `RF-DEV`, `RF-IMG`, `RN-DEV` | Periféricos, Device Bridge e imagens clínicas (`RN-PER` é exclusivo de RBAC no doc 02) |
| `08-relatorios-requisitos-nao-funcionais.md` | `RF-REL`, `RNF-SEG`, `RNF-LEG`, `RNF-DES`, `RNF-DIS`, `RNF-USA`, `RNF-ARQ` | Relatórios, metas de vendas, BI, RNFs e glossário |
| `09-inteligencia-artificial.md` | `RF-IA`, `RN-IA` | Esboço conceitual (*Stub* R4+) de `MOD-IA` (assistente por voz, secretária IA e governança/privacidade) |

---

## 3. Prioridade MoSCoW (para tabelas de `RF-*`)

- **`Essencial`** *(Must)*: obrigatório para a operação mínima viável do módulo.
- **`Importante`** *(Should)*: alto valor agregado, previsto para a primeira fase completa do módulo.
- **`Desejável`** *(Could)*: diferencial competitivo ou evolução incremental.

---

## 4. Templates Padrão

### Seção de Requisitos Funcionais + Regras de Negócio

```markdown
## N. Nome do Subdomínio (`MOD-XXX`)

Resumo objetivo do escopo e da integração com outros módulos.

### N.1. Requisitos Funcionais

| ID | Requisito Funcional | Prioridade |
| :--- | :--- | :--- |
| `RF-XXX-001` | **Título Curto:** Descrição clara, verificável e sem ambiguidade. | Essencial |

### N.2. Regras de Negócio

- **`RN-XXX-001`:** Regra determinística, invariante ou cálculo obrigatório.
```

### Seção de Requisitos Não-Funcionais

```markdown
| ID | Requisito Não-Funcional | Critério de Aceite / Meta |
| :--- | :--- | :--- |
| `RNF-CAT-001` | **Título Curto:** Descrição do atributo de qualidade. | Métrica objetiva ou mecanismo de verificação. |
```

### Template para ADR (Architecture Decision Record — `docs/adr/NNNN-titulo.md`)

```markdown
# ADR-NNNN — Título da Decisão

- **Status:** Proposto | Aceito | Substituído por ADR-XXXX
- **Data:** AAAA-MM-DD
- **Requisitos Relacionados:** `RF-...`, `RNF-...`, `MOD-...`

## Contexto
Problema arquitetural e restrições do OdontoBit.

## Decisão
Escolha adotada de forma objetiva.

## Alternativas Consideradas
- **Opção A:** prós e contras.
- **Opção B:** prós e contras.

## Consequências
Impactos positivos, trade-offs e ações necessárias em `apps/` e `services/`.
```
