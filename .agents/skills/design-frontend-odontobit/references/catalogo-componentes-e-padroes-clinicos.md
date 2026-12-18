# Catálogo de Componentes e Padrões Visuais de Domínio (`apps/*`)

Referência viva dos componentes reutilizáveis e padrões visuais específicos do domínio odontológico e comercial do OdontoBit. Atualize este catálogo sempre que um novo padrão reutilizável for consolidado em `lib/core/widgets/` ou `lib/app/`.

---

## 1. Catálogo de Componentes Base (Reutilizáveis)

Antes de criar um widget novo em uma feature, verifique se o padrão pertence à camada compartilhada:

| Categoria | Componentes atuais / previstos | Regras visuais essenciais |
| :--- | :--- | :--- |
| **Shell & Navegação** | `AdaptiveAppShell` (`apps/manager/lib/app/shell/`), cabeçalho responsivo da landing page | `NavigationRail` (`>= 600px`) ↔ `Drawer` (`< 600px`), `SelectionArea` global, `AppBar` limpa com contexto da clínica/unidade e indicador regional |
| **Gates & Status** | `ModuleGate`, `PermissionGate`, `ReadOnlyActionGuard` (`lib/core/widgets/`), banners persistentes (`READ_ONLY`, `GRACE_PERIOD`) | Banners de status usam tokens de `AppSemanticColors` (`warning`/`info`), ícone explícito e texto objetivo; gates omitidos não deixam divisores órfãos |
| **Listagens Adaptativas** | `ResponsiveDataView` (tabela em `expanded` ↔ lista de cards em `compact`/`medium`) | Em `expanded`, cabeçalho fixo, números com `tabularFigures()` e ações alinhadas à direita; em `compact`, card com título + 2–3 metadados chave + ação principal |
| **Formulários Clínicos** | Seções agrupadas com largura máxima (`720–960px`), barra de ações clara, pickers Material (`showDatePicker`/`showTimePicker`) | Rótulo persistente (nunca depender só de `hintText`), indicação clara de campos obrigatórios, validação inline ao sair/submeter, suporte a rascunho seguro |
| **Documentos & PDF** | Visualizador modal in-app via `Blob` (`ADR-0005`), diálogo de confirmação com preview | Nunca depender de `window.open` pós-`await`; oferecer ações claras de *Imprimir* e *Baixar* com estado de carregamento explícito |
| **Feedback & Estados** | `EmptyStateView`, `ErrorStateView` (com retry), `LoadingStateView`, `ConfirmActionDialog` | Ações destrutivas (inativar, cancelar, revogar sessão) usam botão com ênfase de erro e descrição clara do impacto (sempre respeitando guarda legal: inativar, nunca excluir prontuário) |

---

## 2. Padrões Visuais de Domínio Clínico (`apps/manager`)

### 2.1 Odontograma (`MOD-CLIN`)
- **Legibilidade e precisão em mouse e toque:** cada dente (numeração FDI `11..48` e decíduos `51..85`) e suas 5 faces (oclusal/incisal, mesial, distal, vestibular, lingual/palatina) devem ter área de seleção clara e feedback visual imediato de seleção/hover.
- **Nunca depender apenas de cor:** diferencie procedimentos existentes, planejados, realizados e ausências combinando **cor semântica + hachura/ícone/legenda explícita** (acessibilidade para daltonismo e impressão).
- **Responsividade:** em `expanded`, permita visualização das arcadas completa + painel lateral de detalhes/procedimentos do dente selecionado; em `compact`/`medium`, use zoom/pan confortável ou alternância de quadrantes + *bottom sheet* de detalhes.
- **Independência da galeria de imagens (`RF-IMG-001`):** o odontograma pode exibir atalhos para imagens vinculadas, mas a galeria do paciente existe de forma autônoma sem exigir vínculo obrigatório a um dente.

### 2.2 Agenda Clínica (`MOD-AGE`)
- **Hierarquia temporal limpa:** coluna fixa de horários com `tabularFigures()`, fuso horário IANA da clínica/unidade visível quando relevante (`ClinicClock`), e visualização por dia/semana/profissional.
- **Cards de agendamento:** mostre no primeiro olhar **horário + paciente + procedimento/tipo + badge de status** (confirmado, aguardando, em atendimento, finalizado, faltou, cancelado) usando **ícone + cor semântica + rótulo** (nunca blocos coloridos sem contraste).
- **Responsividade:** grade multi-coluna em `expanded` (profissionais ou dias lado a lado) degrada para visualização de 1 dia / lista cronológica em `compact` (`360px`) com seletor de data rápido no topo.
- **Ações opcionais degradáveis (`RN-MOD-001`):** atalhos para módulos opcionais no checkout da agenda (ex.: *Registrar Recebimento* de `MOD-FIN`) usam `ModuleGate` + `PermissionGate` + `ReadOnlyActionGuard`.

### 2.3 Prontuário, Anamnese e Documentos Clínicos (`MOD-CLIN`)
- **Cabeçalho fixo do paciente:** nome completo, idade/data de nascimento, número do prontuário (`record_number`) e **faixa de alertas críticos** (alergias e comorbidades graves) permanentemente visível em alto contraste (`clinicalAlert`) durante toda a evolução e prescrição.
- **Segurança regulatória visível na UI:**
  - **CID-10** sempre apresentado como opção **desmarcada por padrão** em atestados e documentos (`AGENTS.md` §4).
  - **Alerta de alergia em prescrição (`RN-DOC-003`):** exige caixa de confirmação explícita destacada (não apenas um toast passageiro) antes de liberar a emissão.
- **Evoluções e rascunhos:** diferenciação visual clara entre *Rascunho* (editável, com indicador sutil de salvamento efêmero) e *Assinado/Finalizado* (somente leitura, com data/profissional e ação de retificação/adendo sem apagar histórico).

---

## 3. Padrões Visuais da Landing Page (`apps/landing-page` / `apps/landingpage`)

- **Seções modulares e responsivas:** Hero com proposta de valor objetiva + 1 CTA primário, grade de módulos (`MOD-*`) explicando flexibilidade modular, tabela/cards de planos com preços formatados dinamicamente conforme o país/moeda selecionado (zero `R$` hardcoded — `ADR-0008`), seção de segurança/conformidade e funil de pré-cadastro em etapas curtas.
- **Seletor regional visível:** posicionado no cabeçalho e no bloco de planos/checkout, pré-selecionado pelo idioma do navegador e alterável manualmente a partir de `GET /public/v1/localization/countries`.
- **Consistência de marca:** reutiliza a mesma semente (`#0B6E99`), tokens de raio/espaçamento e escala tipográfica de `identidade-visual-e-tokens.md`, variando apenas a densidade (editorial vs. operacional).
