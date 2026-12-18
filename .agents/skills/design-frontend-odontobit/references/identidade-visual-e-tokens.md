# Identidade Visual e Tokens de Marca — OdontoBit

Fonte de verdade dos tokens visuais Material 3 compartilháveis entre qualquer app Flutter em `apps/*` (`apps/manager`, `apps/landing-page` / `apps/landingpage` e clientes futuros).

---

## 1. Personalidade Visual da Marca

O OdontoBit transmite **confiança clínica, clareza operacional e modernidade serena**:
- **Workspace clínico (`apps/manager`):** superfícies limpas de alto contraste para uso prolongado (8h/dia na recepção e consultório), sem ruído visual nem excesso de cores saturadas competindo com alertas clínicos reais.
- **Captação comercial (`apps/landing-page`):** mesma linguagem de marca e tipografia, com maior respiração vertical, hierarquia editorial nítida e CTA primário inequívoco.

---

## 2. Sistema de Cores (Material 3 + Tokens Semânticos)

- **Semente oficial da marca (já adotada em `apps/manager/lib/app/theme/app_theme.dart`):**
  - `brandSeedColor = Color(0xFF0B6E99)` *(Azul Clínico OdontoBit — serenidade, saúde e precisão técnica)*.
  - Gerar `ColorScheme.fromSeed(seedColor: brandSeedColor, brightness: ...)` com `useMaterial3: true`.
- **Uso disciplinado dos papéis `ColorScheme`:**
  - `primary` / `onPrimary`: ação principal da tela (máximo 1 botão `FilledButton` dominante por contexto).
  - `primaryContainer` / `onPrimaryContainer`: seleção ativa em navegação (`NavigationRail`/`Drawer`), badges positivos sutis e destaques de seção.
  - `surface` e `surfaceContainerLowest`..`surfaceContainerHighest`: hierarquia de profundidade entre fundo da página, painéis laterais e cards (prefira contraste de superfície + borda `outlineVariant` em vez de sombras pesadas).
  - `error` / `onError` e `errorContainer` / `onErrorContainer`: erros de validação, alertas críticos de alergia e ações destrutivas (inativação/cancelamento).
- **Tokens semânticos de domínio via `ThemeExtension<AppSemanticColors>`:**
  Quando o `ColorScheme` padrão não bastar, defina em `lib/app/theme/` um `ThemeExtension` tipado (suportando tema claro e futuro tema escuro):
  - `success` / `onSuccess` / `successContainer`: pagamento confirmado, paciente atendido, sincronizado.
  - `warning` / `onWarning` / `warningContainer`: `GRACE_PERIOD`, `READ_ONLY`, conflito `412`, pendências de documentação.
  - `info` / `onInfo` / `infoContainer`: avisos orientativos, rascunhos salvos localmente, modo somente leitura informativo.
  - `clinicalAlert` / `onClinicalAlert`: alergias declaradas e condições críticas de anamnese (sempre com ícone + rótulo explícito).

> **Regra:** nenhum widget em `lib/features/` ou `lib/app/shell/` deve instanciar `Color(0x...)` ou `Colors.<cor>` (exceto `Colors.transparent`). Se um papel visual novo surgir, adicione o token em `lib/app/theme/`.

---

## 3. Tipografia

Use exclusivamente os papéis de `Theme.of(context).textTheme` com hierarquia consistente:

| Papel `textTheme` | Uso canônico no OdontoBit |
| :--- | :--- |
| `displaySmall` / `headlineLarge` | Hero e títulos de seção na `apps/landing-page` |
| `headlineSmall` | Título principal de página no `apps/manager` (ex.: *Pacientes*, *Agenda*) |
| `titleMedium` / `titleLarge` | Cabeçalhos de cards, seções de formulário, diálogos e nome do paciente em destaque |
| `bodyLarge` / `bodyMedium` | Conteúdo principal, evoluções clínicas, descrições e células de tabela |
| `bodySmall` | Metadados secundários (fuso horário, data/hora, legendas, texto de ajuda em campos) |
| `labelLarge` / `labelMedium` | Botões, abas, chips de filtro e badges de status |

- **Números tabulares (`FontFeature.tabularFigures()`):** aplique em colunas de valores monetários, horários de agenda, números de prontuário e contadores para manter alinhamento vertical limpo.
- **Legibilidade clínica:** evite texto funcional abaixo de `12sp` (`bodySmall` / `labelSmall`) e nunca substitua contraste por opacidade exagerada (`withValues(alpha: 0.3)` em texto legível é proibido).

---

## 4. Ritmo de Espaçamento, Raios e Elevação

Centralize constantes em `AppSpacing` / `AppRadius` dentro de `lib/app/theme/` seguindo grade de `4px`:
- **Espaçamento (`AppSpacing`):** `xs = 4`, `sm = 8`, `md = 12`, `lg = 16`, `xl = 24`, `xxl = 32`, `section = 48`.
- **Raios de borda (`AppRadius`):** inputs e badges compactos `8px`, cards e botões padrão `12px`, modais e sheets `16–20px`, pílulas/chips `999px`.
- **Elevação:** favoreça cards com `elevation: 0` + `BorderSide(color: colorScheme.outlineVariant)` sobre fundo `surfaceContainerLowest`/`surface` no workspace clínico (mais nítido em monitores de consultório e Web CanvasKit).

---

## 5. Estrutura Alvo de `lib/app/theme/`

Ao evoluir a identidade visual de qualquer app em `apps/*`, organize `lib/app/theme/` em arquivos pequenos:
```text
lib/app/theme/
├── app_theme.dart            # Montagem do ThemeData light() (e dark() futuro)
├── app_semantic_colors.dart  # ThemeExtension com tokens de status/domínio clínico
├── app_tokens.dart           # AppSpacing, AppRadius, AppBreakpoints
└── app_typography.dart       # Refinamentos de TextTheme e tabularFigures
```
