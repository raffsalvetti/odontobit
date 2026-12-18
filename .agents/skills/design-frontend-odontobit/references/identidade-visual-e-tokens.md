# Identidade Visual e Tokens de Marca — OdontoBit

Fonte de verdade dos tokens visuais Material 3 compartilháveis entre qualquer app Flutter em `apps/*` (`apps/manager`, `apps/landing-page` / `apps/landingpage` e clientes Desktop/Mobile futuros).

> **Decisões consolidadas:** Personalidade **Clínico Moderno & Sereno**, **MVP 100% Modo Claro** (arquitetura preparada para Modo Escuro futuro sem refatoração), tipografia **`Inter`** embutida localmente no `apps/manager` + **`Plus Jakarta Sans`** nos títulos editoriais da `apps/landing-page`, e **densidade operacional confortável-compacta** para uso prolongado em recepção e consultório.

---

## 1. Personalidade Visual da Marca

O OdontoBit transmite **confiança clínica, clareza operacional e modernidade serena**:
- **Workspace clínico (`apps/manager`):** superfícies claras e frias de alto contraste, bordas leves no lugar de sombras pesadas e densidade confortável-compacta pensada para uso contínuo (8h/dia sob iluminação forte de consultório), sem cores saturadas competindo com alertas clínicos reais.
- **Captação comercial (`apps/landing-page`):** mesma paleta e família base, com maior respiro vertical, títulos geométricos (`Plus Jakarta Sans`) e CTA primário inequívoco.

---

## 2. Estratégia de Tema (Modo Claro MVP + Contrato para Modo Escuro Futuro)

- **MVP oficial:** somente `AppTheme.light()` é exposto ao usuário final (sem alternador de tema na UI do MVP), garantindo legibilidade máxima sob iluminação clínica e validação WCAG 2.1 AA concentrada.
- **Preparação estrutural obrigatória para `AppTheme.dark()` futuro:**
  - **Nunca** use `Colors.white`, `Colors.black`, `Color(0x...)` ou `Colors.<cor>` literais em telas, features ou widgets reutilizáveis (exceto `Colors.transparent`).
  - Toda superfície, borda, texto, ícone e status de domínio deve ler de `Theme.of(context).colorScheme` ou de `Theme.of(context).extension<AppSemanticColors>()!`.
  - Novos tokens adicionados a `AppSemanticColors` devem nascer como campos obrigatórios com `copyWith` e `lerp` implementados, permitindo introduzir `AppSemanticColors.dark()` no futuro sem quebrar nenhuma feature.

---

## 3. Sistema de Cores (Material 3 + Tokens Semânticos)

### 3.1 Sementes e Papéis Principais (`ColorScheme` — Modo Claro)

Baseado em `ColorScheme.fromSeed(seedColor: brandSeedColor, brightness: Brightness.light)` com overrides explícitos de superfícies frias e neutros para nitidez em monitores clínicos e Web CanvasKit:

| Token | Hex (Light) | Contraste / Papel Canônico |
| :--- | :--- | :--- |
| `brandSeedColor` / `primary` | `#0B6E99` | **Azul Clínico OdontoBit** — ação primária (`FilledButton`), foco ativo, item selecionado. Contraste `~5.6:1` sobre `#FFFFFF`. |
| `onPrimary` | `#FFFFFF` | Texto e ícones sobre `primary`. |
| `primaryContainer` | `#D6EEF9` | Destaque ativo em `NavigationRail`/`Drawer`, chips selecionados, badges informativos de marca. |
| `onPrimaryContainer` | `#06344A` | Texto e ícones sobre `primaryContainer` (`> 10:1`). |
| `secondary` | `#0F766E` | **Verde-Água Clínico (Teal)** — apoio visual de saúde, confirmações secundárias, gráficos e destaques complementares. Contraste `~5.4:1` sobre `#FFFFFF`. |
| `onSecondary` | `#FFFFFF` | Texto e ícones sobre `secondary`. |
| `secondaryContainer` | `#D3F3EE` | Badges sutis de apoio, filtros secundários ativos. |
| `onSecondaryContainer` | `#093B36` | Texto e ícones sobre `secondaryContainer` (`> 10:1`). |
| `surface` | `#F8FAFC` | Fundo base do workspace (cinza-frio ultra-limpo para destacar cards brancos sem depender de sombra). |
| `surfaceContainerLowest` | `#FFFFFF` | Fundo de cards, inputs, painéis laterais (*Side Sheets*), diálogos e áreas de leitura clínica. |
| `surfaceContainerLow` | `#F1F5F9` | `NavigationRail`, faixas auxiliares, fundos de cabeçalho de seção e células alternadas sutis. |
| `surfaceContainer` | `#E8EEF4` | Hover sutil de linhas/itens, fundos de badges neutros. |
| `surfaceContainerHighest` | `#DCE4EE` | Faixa de contexto regional, cabeçalhos de tabela e estados desabilitados estruturais. |
| `onSurface` | `#0F172A` | Texto principal (Slate 900 — alto contraste `17.8:1` sobre `#FFFFFF`, menos cansativo que preto puro). |
| `onSurfaceVariant` | `#475569` | Textos secundários, rótulos de campo, metadados e ícones neutros (`7.5:1` sobre `#FFFFFF`). |
| `outline` | `#64748B` | Bordas de controles interativos (inputs, checkboxes, selects — `> 3:1` WCAG 1.4.11). |
| `outlineVariant` | `#CBD5E1` | Bordas sutis de cards, divisores de seção e grades de tabela/agenda. |
| `error` / `onError` | `#B91C1C` / `#FFFFFF` | Erros de validação, ações destrutivas (cancelar, inativar, revogar sessão). Contraste `~6.5:1`. |
| `errorContainer` / `onErrorContainer` | `#FEE2E2` / `#7F1D1D` | Fundo de mensagens de erro inline, banner `READ_ONLY` e confirmações destrutivas (`~9.1:1`). |

> **Regra de hierarquia de ações:** máximo **1 botão `FilledButton` (`primary`) dominante por contexto** (tela, painel lateral ou diálogo). Ações secundárias usam `OutlinedButton` ou `FilledButton.tonal`; ações auxiliares usam `TextButton`.

### 3.2 Tokens Semânticos Globais (`ThemeExtension<AppSemanticColors>`)

| Grupo Semântico | `base` | `onBase` | `container` | `onContainer` | Uso Canônico |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`success`** | `#15803D` | `#FFFFFF` | `#DCFCE7` | `#14532D` | Pagamento confirmado, paciente atendido, sincronizado, orçamento aprovado. |
| **`warning`** | `#B45309` | `#FFFFFF` | `#FEF3C7` | `#78350F` | `GRACE_PERIOD`, tempo de espera excedido na recepção, conflito `412`, encaixe, pendências cadastrais. |
| **`info`** | `#0369A1` | `#FFFFFF` | `#E0F2FE` | `#0C4A6E` | Rascunho local salvo, avisos orientativos, indicador informativo de modo leitura. |
| **`clinicalAlert`** | `#B91C1C` | `#FFFFFF` | `#FEE2E2` | `#7F1D1D` | Alergias declaradas, comorbidades críticas da anamnese e bloqueio de segurança na prescrição (`RN-DOC-003`). Borda de reforço: `#DC2626`. |

### 3.3 Tokens Semânticos do Odontograma (`OdontogramTokens`)

Todo estado do odontograma (`RF-CLN-003`) combina **cor + padrão gráfico (hachura/borda/ícone) + rótulo de legenda** para acessibilidade em daltonismo e impressão:

| Estado de Domínio (`entry_state`) | Traço / Destaque | Preenchimento | Padrão Gráfico Obrigatório | Rótulo de Legenda |
| :--- | :--- | :--- | :--- | :--- |
| **`PLANNED`** (Aberto / Planejado) | `#DC2626` | `#FEE2E2` | Hachura diagonal vermelha | Aberto / Planejado |
| **`COMPLETED`** (Realizado) | `#075985` | `#BAE6FD` | Preenchimento sólido azul clínico | Realizado |
| **`PRE_EXISTING`** (Pré-existente) | `#475569` | `#E2E8F0` | Contorno pontilhado grafite | Pré-existente |
| **`NOTE`** (Anotação rápida) | `#B45309` | `#FEF3C7` | Selo/pino âmbar com ícone no canto do dente | Anotação |
| **Ausente / Extraído** | `#64748B` | `#F1F5F9` | Marcação explícita em **`X`** sobre o dente | Ausente |
| **Selecionado / Foco** | `#0B6E99` | `#D6EEF9` | Anel de foco `2px` + destaque de face ativa | Selecionado |

### 3.4 Tokens de Status da Agenda (`AgendaStatusTokens`)

Mapeamento completo dos estados de consulta (`RF-AGE-007` e máquina de estados de `MOD-AGE`) usando o padrão **barra lateral (`accent`) + fundo suave (`bg`) + texto/ícone de alto contraste (`fg`)**:

| Status / Evento | `accent` (Barra) | `bg` (Fundo) | `fg` (Texto/Ícone) | Ícone Material Obrigatório |
| :--- | :--- | :--- | :--- | :--- |
| `PRE_SCHEDULED` (Pré-agendada) | `#6366F1` | `#EEF2FF` | `#312E81` | `Icons.schedule_send_outlined` |
| `SCHEDULED` (Agendada) | `#0284C7` | `#E0F2FE` | `#0C4A6E` | `Icons.event_outlined` |
| `CONFIRMED` (Confirmada manual) | `#16A34A` | `#DCFCE7` | `#14532D` | `Icons.check_circle_outline` |
| `CONFIRMED_ONLINE` (Confirmada online — `RF-CRM-003`) | `#0F766E` | `#CCFBF1` | `#134E4A` | `Icons.verified_outlined` |
| `WAITING` (Aguardando / Check-in) | `#D97706` | `#FEF3C7` | `#78350F` | `Icons.hourglass_top_outlined` |
| `IN_PROGRESS` (Em atendimento) | `#0B6E99` | `#D6EEF9` | `#06344A` | `Icons.medical_services_outlined` |
| `COMPLETED` (Finalizada) | `#475569` | `#F1F5F9` | `#334155` | `Icons.task_alt` |
| `RESCHEDULED` (Remarcada) | `#7C3AED` | `#F3E8FF` | `#4C1D95` | `Icons.event_repeat_outlined` |
| `CANCELLED` (Cancelada) | `#64748B` | `#F8FAFC` | `#475569` | `Icons.cancel_outlined` *(+ título tachado)* |
| `NO_SHOW` (Faltou) | `#DC2626` | `#FEE2E2` | `#7F1D1D` | `Icons.person_off_outlined` |
| **Bloqueio (`BLOCK`)** | `#94A3B8` | `#E2E8F0` | `#334155` | `Icons.block` *(+ fundo hachurado diagonal)* |
| **Compromisso/Lembrete (`COMMITMENT`)** | `#64748B` | `#F8FAFC` | `#334155` | `Icons.sticky_note_2_outlined` *(borda tracejada se `is_blocking=false`)* |

> **Modo de cor configurável (`RF-AGE-007`):** quando o usuário alternar a cor dos cards de *Status* (padrão) para *Dentista*, *Especialidade* ou *Particular vs. Convênio*, a barra lateral assume a paleta categórica selecionada (sempre em contraste AA), enquanto o **ícone + rótulo de status** permanecem visíveis no card.

---

## 4. Tipografia e Empacotamento de Fontes

### 4.1 Famílias Oficiais (Embutidas Localmente, Zero CDN Externa)

Para garantir renderização idêntica em Flutter Web, Desktop e Mobile **sem depender de pacotes externos nem de conexão com CDN** (`AGENTS.md` §5):
- **`apps/manager` (UI inteira):** **`Inter`** empacotada em `assets/fonts/inter/` com exatamente **4 pesos essenciais** (`400 Regular`, `500 Medium`, `600 SemiBold`, `700 Bold`), mantendo o bundle Web enxuto e com suporte nativo a `tabularFigures` e diacríticos de `pt-BR`, `es`, `en` e `fr`.
- **`apps/landing-page`:** **`Plus Jakarta Sans`** (`600 SemiBold`, `700 Bold`) para `display*` e `headline*` (títulos de seção e hero) combinada com **`Inter`** (`400`, `500`, `600`) no corpo, botões e tabelas de planos.

### 4.2 Escala Tipográfica Canônica (`TextTheme`)

Use exclusivamente `Theme.of(context).textTheme` (nunca `TextStyle(fontSize: ...)` solto em telas):

| Papel `textTheme` | Tamanho / Altura | Peso | Família (`manager` / `landing`) | Uso Canônico |
| :--- | :--- | :--- | :--- | :--- |
| `displaySmall` | `36sp / 1.20` | `700` | `Inter` / `Plus Jakarta Sans` | Hero principal na `apps/landing-page` |
| `headlineLarge` | `28sp / 1.25` | `700` | `Inter` / `Plus Jakarta Sans` | Títulos de seção na `apps/landing-page` |
| `headlineSmall` | `22sp / 1.30` | `600` | `Inter` / `Plus Jakarta Sans` | Título principal de página no `apps/manager` (*Pacientes*, *Agenda*, nome do paciente no cabeçalho) |
| `titleLarge` | `18sp / 1.35` | `600` | `Inter` | Cabeçalhos de diálogos, *Side Sheets* e grupos principais |
| `titleMedium` | `16sp / 1.40` | `600` | `Inter` | Títulos de cards, seções de formulário e nomes em destaque |
| `titleSmall` | `14sp / 1.40` | `600` | `Inter` | Cabeçalhos de coluna em tabelas, subtítulos de card na agenda |
| `bodyLarge` | `15sp / 1.50` | `400` | `Inter` | Textos clínicos longos (evoluções, anamnese, preview de termos/contratos) |
| `bodyMedium` | `14sp / 1.45` | `400` | `Inter` | Texto padrão da interface, células de tabela, campos de formulário |
| `bodySmall` | `12sp / 1.40` | `400` | `Inter` | Metadados secundários (fuso IANA, timestamps, textos de ajuda e legendas) |
| `labelLarge` | `14sp / 1.20` | `600` | `Inter` | Rótulos de botões (`FilledButton`, `OutlinedButton`) e abas (`TabBar`) |
| `labelMedium` | `12sp / 1.20` | `600` | `Inter` | Badges de status, chips de filtro, indicadores de alerta clínico |
| `labelSmall` | `11sp / 1.20` | `500` | `Inter` | Uso excepcional apenas para micro-rótulos auxiliares (ex.: número de dente no odontograma compacto; nunca para texto corrido) |

- **Números tabulares (`FontFeature.tabularFigures()`):** obrigatório via helper `AppTypography.tabular(TextStyle)` em valores monetários, horários da agenda, cronômetro da sala de espera, números de prontuário (`record_number`) e contadores de dashboard.
- **Contraste e escala:** proibido texto legível com opacidade artificial (`withValues(alpha: 0.3)`); toda composição deve suportar `textScaler` até `1.3x–1.5x` sem cortar rótulos.

---

## 5. Ritmo de Espaçamento, Raios, Elevação e Densidade

### 5.1 Escala de Espaçamento e Raios (Grade de `4px`)

Centralize constantes em `AppSpacing`, `AppRadius` e `AppLayout` dentro de `lib/app/theme/app_tokens.dart`:
- **Espaçamento (`AppSpacing`):** `xxs = 2`, `xs = 4`, `sm = 8`, `md = 12`, `lg = 16`, `xl = 24`, `xxl = 32`, `section = 48`.
- **Raios de borda (`AppRadius`):**
  - `sm = 6px`: micro-badges, marcadores de odontograma e linhas de agenda.
  - `md = 8px`: inputs (`OutlinedInputBorder`), botões compactos, cards de consulta na agenda.
  - `lg = 12px`: cards padrão, botões principais, containers de seção.
  - `xl = 16px`: diálogos, *Side Sheets* e *Bottom Sheets*.
  - `pill = 999px`: chips de filtro, badges de status e alertas clínicos em pílula.
- **Larguras canônicas (`AppLayout`):**
  - Formulário em página: `maxWidth = 720..960px`.
  - *Side Sheet* (desktop): `440px` (detalhes/ações rápidas) ou `560px` (formulários compostos como agendamento completo).
  - *Dialog* de confirmação: `440..520px` (visualizador de PDF até `960px`).
  - Conteúdo máximo de páginas de gestão: `1440px` (Agenda global e Odontograma podem expandir em largura total disponível).

### 5.2 Elevação e Densidade Operacional

- **Superfícies planas com borda (flat + hairline):** cards e containers no `apps/manager` usam `elevation: 0`, fundo `surfaceContainerLowest` (`#FFFFFF`) sobre `surface` (`#F8FAFC`) e `BorderSide(color: colorScheme.outlineVariant, width: 1)`. Sombras suaves ficam restritas a elementos flutuantes (menus, tooltips, *Side Sheets* e diálogos).
- **Densidade confortável-compacta no `apps/manager`:**
  - Inputs com altura confortável (`44px` em desktop, `48px` em touch/compact) e `isDense: false` em telas touch.
  - Linhas de tabela em desktop com altura `48–52px` (espaço limpo para escaneabilidade sem desperdício vertical).
  - Ações interativas sempre preservando área mínima de toque **`48x48dp`** em dispositivos touch/compact (`kMinInteractiveDimension`).

---

## 6. Estrutura Alvo de `lib/app/theme/`

Ao implementar ou evoluir o tema de qualquer app em `apps/*`, organize `lib/app/theme/` em quatro arquivos pequenos e sem dependência de features:

```text
lib/app/theme/
├── app_theme.dart            # Montagem do ThemeData.light() (e ponto de entrada para dark() futuro)
├── app_semantic_colors.dart  # ThemeExtension<AppSemanticColors> (globais + odontograma + agenda)
├── app_tokens.dart           # AppSpacing, AppRadius, AppLayout, AppBreakpoints
└── app_typography.dart       # TextTheme com Inter (+ Plus Jakarta Sans na landing) e tabular()
```
