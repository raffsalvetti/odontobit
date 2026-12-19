# Catálogo de Componentes e Padrões Visuais de Domínio (`apps/*`)

Referência viva dos componentes reutilizáveis, regras de abertura de telas e padrões visuais específicos do domínio odontológico e comercial do OdontoBit. Atualize este catálogo sempre que um novo padrão reutilizável for consolidado em `lib/core/widgets/` ou `lib/app/`.

---

## 1. Matriz de Abertura de Telas e Formulários (Padrão Híbrido)

Para evitar inconsistência de UX entre features, toda interação no `apps/manager` deve seguir exatamente uma das três superfícies abaixo:

| Superfície | Largura / Comportamento | Quando Usar | Exemplos Canônicos |
| :--- | :--- | :--- | :--- |
| **Painel Lateral (`AppSideSheet`)** | Desktop: `440px` (detalhes/ações rápidas) ou `560px` (formulário composto) à direita com scrim leve; Mobile (`< 600px`): `ModalBottomSheet` arrastável | Ver detalhes e criar/editar registros **sem perder o contexto visual** da agenda, lista ou odontograma atrás | Agendamento rápido, detalhe/check-in de consulta, pré-cadastro rápido de paciente, detalhes de dente no odontograma, recebimento rápido (`MOD-FIN`), Sala de Espera recolhível |
| **Diálogo Modal (`Dialog`)** | `440..520px` (confirmações/alertas); até `960px` (preview de PDF) | Confirmações críticas, decisões destrutivas/regulatórias e visualização de documentos | Motivo de cancelamento/remarcação, reversão de `EmAtendimento`, inativação de paciente/usuário, confirmação de alergia em prescrição (`RN-DOC-003`), dupla confirmação de exclusão de pasta (`RN-PAC-003`), visualizador de PDF via `Blob` |
| **Página Dedicada (Rota GoRouter)** | Largura útil até `1440px` (formulários longos centralizados em `720..960px`) | Fluxos profundos, multi-abas ou que exigem URL compartilhável (*deep linking* — `RF-PAC-001`) | Ficha do Paciente (com abas internas), Agenda, Listagem de Pacientes, Configurações da Clínica, Relatórios, Exportação Legal |

---

## 2. Catálogo de Componentes Base (Reutilizáveis)

Antes de criar um widget novo em `lib/features/`, verifique se o padrão pertence à camada compartilhada (`lib/app/` ou `lib/core/widgets/`):

| Categoria | Componentes atuais / previstos | Regras Visuais e Comportamentais Essenciais |
| :--- | :--- | :--- |
| **Shell & Navegação** | `AdaptiveAppShell` (`lib/app/shell/`), `GlobalCommandPalette` (`Ctrl+K`), `AppPageHeader`, cabeçalho da landing page | `NavigationRail` colapsável (`>= 600px`: recolhido só com ícones + `Tooltip` ↔ expandido com ícones + labels) ↔ `Drawer` modal (`< 600px`), `SelectionArea` global, `AppBar` limpa com clínica/unidade à esquerda, busca rápida (`Ctrl+K`) e slots à direita na ordem **Mensagens** (`RF-CRM-011`, sob `ModuleGate(MOD-CRM)`) → **Alertas/Notificações** (`RF-CLI-009`) → **Avatar do Usuário** (menu com *Meu Perfil*, *Configurações* sob `PermissionGate`, *Informações do Sistema* exibindo país/região, moeda, fuso IANA e pacote ativo `MOD-LOC-<ISO>`/`GENERIC` sem faixa fixa abaixo da `AppBar`, e *Sair*) |
| **Gates & Banners** | `ModuleGate`, `PermissionGate`, `ReadOnlyActionGuard`, `StatusBanner` (`lib/core/widgets/`) | Banners `READ_ONLY` (`errorContainer` + `Icons.lock_outline`) e `GRACE_PERIOD` (`warningContainer` + `Icons.warning_amber_outlined`) fixos no topo do shell; itens ocultados por gate desaparecem integralmente sem deixar divisores, abas vazias ou espaços órfãos |
| **Superfícies & Badges** | `AppCard`, `AppSideSheet`, `StatusBadge`, `ClinicalAlertChip` | Cards planos (`elevation: 0` + `1px outlineVariant` sobre `surface`); badges sempre em pílula (`AppRadius.pill`) combinando **ícone + cor semântica + rótulo curto** |
| **Listagens Adaptativas** | `ResponsiveDataView` (tabela em `expanded` ↔ lista de cards em `compact`/`medium`) | Em `expanded`: cabeçalho fixo (`surfaceContainerHighest`), linhas `48–52px`, números com `tabularFigures()` e ações alinhadas à direita (sem depender só de hover); em `compact`: card com título + 2–3 metadados-chave + ação principal |
| **Formulários Clínicos** | `AppFormSection`, `AppFormActionsBar`, pickers nativos Material (`showDatePicker`/`showTimePicker`) | Rótulo persistente (`labelText` sempre visível, nunca só `hintText`), indicação clara de campos obrigatórios, validação inline ao sair/submeter, largura máxima `720–960px` em página, suporte a rascunho efêmero em `sessionStorage` (`RNF-DIS-002`) |
| **Documentos & PDF** | `PdfPreviewDialog` (via `Blob` autenticado — `ADR-0005`), `ConfirmActionDialog`, `DoubleConfirmDeleteDialog` | Nunca depender de `window.open` pós-`await`; oferecer ações claras de *Imprimir* e *Baixar* com estado de carregamento explícito e aviso regulatório visível quando aplicável (`RF-DOC-002`) |
| **Feedback & Estados** | `AppToastHost` / `AppToastCard` (`lib/core/widgets/app_toast.dart`), `LoadingStateView`, `EmptyStateView`, `ErrorStateView` (com retry) | Feedback transitório pós-ação usa exclusivamente o toast flutuante no canto superior direito (Seção 2.1), nunca `SnackBar` avulso; ações destrutivas (inativar, cancelar, revogar sessão) usam botão com ênfase `error` e texto objetivo de impacto — sempre respeitando guarda legal (inativar, nunca excluir fisicamente prontuário) |

### 2.1 Padrão Oficial de Notificações Flutuantes Pós-Ação (`AppToastHost`)

Toda mensagem de feedback imediato disparada após uma ação do usuário (ex.: clicar em *Salvar*, enviar logomarca, alterar idioma, confirmar ou falhar uma requisição) deve usar o componente reutilizável `AppToastHost` + `appToastProvider` em `lib/core/widgets/app_toast.dart`, nunca `ScaffoldMessenger.of(context).showSnackBar(...)` solto nas telas.

- **Posicionamento sempre na visão do usuário:**
  - Renderizado em camada flutuante global acima do `Navigator` (em `MaterialApp.router(..., builder: ...)`), permanecendo sempre visível independentemente de scroll, `AppSideSheet` ou diálogos abertos.
  - Em `medium` e `expanded` (`>= 600px`): ancorado no **canto superior direito, logo abaixo da `AppBar`** (`top: kToolbarHeight + AppSpacing.lg`, `right: AppSpacing.lg`, largura controlada entre `320px` e `400px`) para nunca sobrepor o menu do avatar ou ações da barra superior.
  - Em `compact` (`< 600px`): ancorado no **topo centralizado, logo abaixo da `AppBar`** (`top: kToolbarHeight + AppSpacing.lg`, margem horizontal `AppSpacing.lg`), preservando leitura sem overflow em `360px`.
- **Aparência canônica (fundo suave + borda reforçada):**
  - Fundo suave (`*Container`), **borda reforçada (`1.5px`)** na cor semântica forte, texto/ícone em `*onContainer`, raio `AppRadius.lg`, sombra flutuante sutil (`colorScheme.shadow` em baixa opacidade) e botão explícito de fechar (`Icons.close` com `tooltip` traduzido).
  - Sempre combina **cor semântica + ícone Material + texto** (nunca apenas cor — WCAG 2.1 AA) e anuncia mudanças via `Semantics(liveRegion: true)`.

| Criticidade (`AppToastSeverity`) | Fundo (`bg`) | Borda reforçada (`1.5px`) | Texto e ícone (`fg`) | Ícone obrigatório | Auto-fechamento |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Erro (`error` — vermelho)** | `colorScheme.errorContainer` | `colorScheme.error` | `colorScheme.onErrorContainer` | `Icons.error_outline` | **`8s`** |
| **Atenção (`warning` — amarelo)** | `semantic.warning.container` | `semantic.warning.effectiveBorder` | `semantic.warning.onContainer` | `Icons.warning_amber_rounded` | **`6s`** |
| **Informação (`info` — azul)** | `semantic.info.container` | `semantic.info.effectiveBorder` | `semantic.info.onContainer` | `Icons.info_outline` | **`4s`** |
| **Sucesso (`success` — verde)** | `semantic.success.container` | `semantic.success.effectiveBorder` | `semantic.success.onContainer` | `Icons.check_circle_outline` | **`4s`** |

- **Modo de operação e ergonomia:**
  - **Pausa no *hover*:** em Web/Desktop, posicionar o ponteiro sobre o card pausa a contagem regressiva de auto-fechamento e retoma o tempo restante ao sair.
  - **Empilhamento controlado:** máximo de **3 notificações simultâneas** empilhadas verticalmente (mais recente no topo); novas mensagens acima do limite descartam a mais antiga.
  - **Ação opcional:** aceita 1 ação secundária curta (ex.: *Recarregar* em conflito `412`), mantendo o card enxuto.
- **Quando NÃO usar o toast flutuante:**
  - **Erros de validação de campo** continuam *inline* no próprio input (o toast de *Atenção* ou *Erro* pode ser exibido como resumo complementar em formulários longos quando o erro estiver fora da área visível).
  - **Alertas regulatórios e bloqueios críticos** (`READ_ONLY`, `GRACE_PERIOD`, alerta de alergia na prescrição `RN-DOC-003`, confirmações destrutivas) **nunca** usam toast passageiro — continuam em banners persistentes ou diálogos bloqueantes.

---

## 3. Padrões Visuais de Domínio Clínico (`apps/manager`)

### 3.1 Ficha do Paciente, Prontuário, Anamnese e Documentos (`MOD-PAC` + `MOD-CLIN`)

#### Anatomia da Ficha do Paciente (Cabeçalho Fixo + Alergias + Abas Horizontais)
1. **Cabeçalho Clínico Fixo (sempre visível no topo da ficha):**
   - Avatar (foto ou iniciais sobre `primaryContainer`), **Nome completo** (com destaque ao **Nome social** quando preenchido), idade/data de nascimento, número de prontuário (`record_number` em `tabularFigures()`) e badge de status cadastral (`Ativo`, `Em Tratamento`, etc.).
   - Ações rápidas alinhadas à direita (`Agendar consulta`, `Novo documento`, menu secundário com `Exportar prontuário`), respeitando `ModuleGate`, `PermissionGate` e `ReadOnlyActionGuard` (mantendo exportação legal liberada em `READ_ONLY`).
2. **Faixa Permanente de Alertas Críticos (`clinicalAlert`):**
   - Exibida imediatamente abaixo do cabeçalho sempre que o paciente possuir **alergias declaradas** ou **alertas clínicos da anamnese** (`RF-CLN-001`).
   - Usa `clinicalAlertContainer` (`#FEE2E2`), borda `1px` em `#DC2626`, texto `onClinicalAlertContainer` (`#7F1D1D`) e `Icons.warning_rounded` + chips por alergia/condição; permanece visível enquanto o profissional alterna entre abas.
3. **Abas Horizontais Roláveis (`TabBar`):**
   - Ordem canônica: *Cadastro* | *Anamnese* | *Odontograma* | *Evoluções* | *Orçamentos* | *Documentos* | *Galeria* | *Financeiro*.
   - Abas de módulos desativados (`MOD-CLIN`, `MOD-FIN`) ou restritas por sigilo clínico/RBAC (`RF-PER-005`) são removidas por `ModuleGate`/`PermissionGate`, liberando 100% da largura horizontal para Odontograma, tabelas e galeria.

#### Regras Visuais Regulatórias e de Segurança Clínica
- **CID-10 desmarcado por padrão (`RN-DOC-002`):** em atestados e solicitações de exames, o checkbox de divulgação do CID-10 inicia **sempre desmarcado**, acompanhado do texto explícito de ciência/autorização do paciente.
- **Alerta de alergia em prescrição (`RN-DOC-003`):** quando um medicamento conflitar com alergia cadastrada, exibir bloco bloqueante em `clinicalAlertContainer` dentro do fluxo/modal de prescrição exigindo **confirmação explícita (checkbox + botão destacado)** — nunca apenas um *snackbar/toast* passageiro.
- **Receituário controlado/antimicrobiano sem ICP-Brasil (`RF-DOC-002`):** desabilitar visualmente o envio digital com explicação clara e exibir aviso de impressão obrigatória em 2 vias + campo opcional `external_prescription_ref`.
- **Evoluções em Rascunho vs. Assinadas (`RF-CLN-005`):**
  - *Rascunho:* badge `infoContainer` (*Rascunho*), borda sutil e indicador discreto de salvamento efêmero.
  - *Assinada / Finalizada:* badge `successContainer` (*Assinada*), fundo neutro somente leitura, identificação do profissional/licença/timestamp e ação explícita *Adicionar Adendo/Retificação* (nunca botão de editar/apagar).
- **Exclusão de pasta com arquivos na Galeria (`RN-PAC-003`):** usar `DoubleConfirmDeleteDialog` exibindo na 1ª etapa a quantidade exata (`X`) de arquivos vinculados e na 2ª etapa a confirmação explícita de remoção lógica.

---

### 3.2 Odontograma Interativo (`MOD-CLIN` — `RF-CLN-003`)

#### Representação Visual Canônica (Esquemático Geométrico de 5 Faces)
- **Desenho por dente (`CustomPainter` puro em Flutter):** cada dente é renderizado como um **diagrama geométrico limpo de 5 faces** (4 trapézios periféricos — Vestibular, Lingual/Palatina, Mesial, Distal — + quadrado/retângulo central Oclusal/Incisal) acompanhado de indicador discreto de raiz e do número do dente na notação ativa do `CountryPack` (`FDI` `11–48`/`51–85`, `Universal/ADA` ou `Palmer`).
- **Por que esquemático no MVP:** clique inequívoco em mouse e toque, alta legibilidade em monitores clínicos e tablets, suporte uniforme a 52 dentes (permanentes + decíduos + dentição mista) e 100% testável sem dependência de SVGs anatômicos pesados.

#### Layout, Controles e Multi-Alvo
- **Barra de controles superior do Odontograma:**
  - **Seletor de dentição:** `Permanente` | `Decídua` | `Mista`.
  - **Barra de regiões amplas combináveis:** chips clicáveis para `Boca toda`, `Arcada Superior`, `Arcada Inferior`, `Maxila`, `Mandíbula`, `Face` e `Quadrantes (Q1–Q4)` — permitindo selecionar um ou múltiplos dentes/faces ou regiões amplas juntas.
  - **Filtros rápidos padronizados (`RF-CLN-003`):** `Todos` | `Aberto` (`PLANNED`) | `Finalizado` (`COMPLETED` + `PRE_EXISTING`) | `Anotações` (`NOTE`).
- **Legenda sempre visível:** barra compacta abaixo das arcadas combinando **cor + padrão gráfico + rótulo** conforme `OdontogramTokens` em [identidade-visual-e-tokens.md](./identidade-visual-e-tokens.md) (`PLANNED` vermelho hachurado, `COMPLETED` azul sólido, `PRE_EXISTING` grafite pontilhado, `NOTE` pino âmbar, `Ausente` com `X`).
- **Responsividade e Painel de Detalhes:**
  - Em `expanded` (`>= 1024px`): arcadas completas à esquerda + **Painel Lateral de Detalhes (`440px`)** à direita exibindo o histórico temporal imutável do dente/região selecionado, procedimentos planejados/realizados, anotações rápidas colaborativas (`NOTE`) e formulário rápido de lançamento.
  - Em `compact`/`medium` (`< 1024px`): alternância rápida por quadrante (ou zoom/pan controlado com alvos `>= 48dp`) + *Bottom Sheet* de detalhes ao tocar em um dente ou região.
- **Independência da Galeria (`RF-IMG-001`):** o painel do dente pode exibir atalho para fotos/radiografias vinculadas àquele dente, mas a aba *Galeria* do paciente permanece totalmente autônoma sem exigir vínculo obrigatório a dentes.

---

### 3.3 Agenda Clínica e Sala de Espera (`MOD-AGE` — `RF-AGE-001..007`, `RF-CON-001..006`)

#### Visão Padrão e Barra Superior
- **Abertura adaptada ao perfil:**
  - **Recepção / Administrador (visão global autorizada):** abre por padrão em **Dia Global da Clínica** (colunas lado a lado por **Dentista** ou alternável para **Sala/Cadeira** — `RF-AGE-002`).
  - **Dentista individual ou escopo "Apenas Próprios" (`RN-AGE-001`):** abre por padrão na **Semana** da própria agenda.
- **Controles da barra superior da Agenda:**
  - Navegação de data (`< Hoje >` + seletor de data), seletor de modo (`Dia | Semana Útil | Semana | Mês | Lista`), filtros rápidos (dentista, sala, unidade, especialidade, status), seletor de **Cor dos Cards (`RF-AGE-007`: Status [padrão] / Dentista / Especialidade / Particular vs. Convênio)** e botão **`Sala de Espera (N)`** com badge contador (destaque `warning` quando algum paciente ultrapassar o tempo limite configurado).

#### Grade Temporal e Anatomia do Card de Consulta
- **Grade temporal:** coluna fixa de horários com `tabularFigures()`, linha horizontal discreta indicando o horário atual via `ClinicClock` (fuso IANA da clínica/unidade) e rótulo discreto do fuso quando relevante.
- **Card de consulta (padrão barra lateral + fundo suave):**
  - Barra lateral esquerda de `4px` (`accent`) + fundo `bg` + texto/ícones `fg` de `AgendaStatusTokens`.
  - **1ª linha:** horário (`09:00–09:30` tabular) + ícone e rótulo compacto de status (`AgendaStatusTokens`) + selo `Encaixe` (`warningContainer` + `Icons.bolt_outlined`) quando overbooking autorizado (`RF-AGE-006`).
  - **2ª linha:** nome do paciente (`titleSmall`, com `TextOverflow.ellipsis`; texto tachado se `CANCELLED`).
  - **3ª linha (quando a altura do slot comportar):** tipo/procedimento principal e badge diferenciado quando `Confirmada online` (`RF-CRM-003`).
- **Eventos administrativos (`RN-AGE-003`):**
  - **Bloqueio (`BLOCK`):** fundo neutro hachurado diagonal + `Icons.block` + título opcional, sinalizando indisponibilidade de slot.
  - **Compromisso / Lembrete (`COMMITMENT`):** fundo `surface` com `Icons.sticky_note_2_outlined` e borda tracejada quando não-bloqueante (`is_blocking = false`) ou borda contínua neutra quando bloqueante.

#### Interações Rápidas, Checkout e Sala de Espera
- **Agendamento rápido (`<= 30s` — `RNF-USA-002`):** clicar em qualquer horário livre abre o `AppSideSheet` (`560px`) já pré-preenchido com data, horário, dentista/sala — incluindo busca instantânea de paciente e opção de **pré-cadastro rápido** sem sair da agenda (`RF-CON-001`).
- **Detalhes e transições em 1 clique:** clicar em um card abre o `AppSideSheet` (`440px`) com resumo da consulta, alertas críticos de alergia (se autorizado por sigilo clínico), link *Abrir Ficha do Paciente* e ações de transição direta conforme o estado (*Confirmar*, *Check-in / Chegou*, *Chamar para Atendimento*, *Finalizar / Checkout*, *Remarcar*, *Cancelar*).
- **Checkout com degradação modular (`RF-CON-006`, `RN-MOD-001`):** ao finalizar, exibe atalhos opcionais protegidos por `ModuleGate` + `PermissionGate` + `ReadOnlyActionGuard` (*Registrar Evolução* se `MOD-CLIN`, *Registrar Recebimento* se `MOD-FIN`, *Agendar Retorno*). Se `MOD-FIN` estiver inativo, o checkout conclui imediatamente sem etapa financeira.
- **Drag-and-Drop (`RF-AGE-005`):** arrastar/redimensionar na grade desktop exibe prévia translúcida do novo horário/coluna e solicita confirmação modal quando houver mudança de data ou profissional.
- **Sala de Espera Recolhível (`RF-CON-003`):** painel lateral direito recolhível (`360–400px` em desktop; *Bottom Sheet* em `< 600px`) listando pacientes `Aguardando` ordenados por chegada, com **cronômetro decorrido em `tabularFigures()`**, destaque `warningContainer` ao ultrapassar o limite (ex.: 15 min), dentista responsável e botão *Chamar* em 1 clique.
- **Responsividade (`360px`):** em `compact`, a grade multi-coluna degrada para visualização de 1 dia em lista cronológica limpa com seletor de data no topo e filtros/Sala de Espera em *Bottom Sheets*.

---

## 4. Padrões Visuais da Landing Page (`apps/landing-page` / `apps/landingpage`)

- **Seções modulares e responsivas:** Hero com proposta de valor objetiva + 1 CTA primário (`FilledButton`), grade de módulos (`MOD-*`) explicando flexibilidade modular, tabela/cards de planos com preços formatados dinamicamente pelo país/moeda selecionados (zero `R$` hardcoded — `ADR-0008`), seção de segurança/conformidade e funil de pré-cadastro em etapas curtas.
- **Seletor regional visível:** posicionado no cabeçalho e no bloco de planos/checkout, pré-selecionado pelo idioma do navegador e alterável manualmente via `GET /public/v1/localization/countries`.
- **Consistência de marca:** reutiliza a mesma semente (`#0B6E99`), apoio Teal (`#0F766E`), tokens de raio/espaçamento e `Inter` no corpo, adicionando `Plus Jakarta Sans` nos títulos editoriais e maior respiro vertical.
