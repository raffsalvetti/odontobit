# Layout Responsivo, Ergonomia Multiplataforma e Acessibilidade (`apps/*`)

Guia de layout adaptativo e acessibilidade para entregar interfaces confortáveis de `360px` a monitores widescreen (`RNF-USA-001`), preservando ergonomia Web/Desktop e portabilidade Mobile.

---

## 1. Sistema de Breakpoints (`360px` → Widescreen)

Use `LayoutBuilder` (baseado na largura disponível ao componente, nunca em dimensões rígidas de tela) seguindo as 3 classes Material 3:

| Classe | Largura | Navegação Padrão | Disposição de Conteúdo |
| :--- | :--- | :--- | :--- |
| **Compact** (Mobile / janela estreita) | `< 600px` (piso `360px`) | `Drawer` modal ou `NavigationBar` | 1 coluna, formulários empilhados, listas em **cards**, painéis contextuais em `ModalBottomSheet` |
| **Medium** (Tablet / Web reduzido) | `600px .. 1023px` | `NavigationRail` colapsável (inicia recolhido só com ícones + `Tooltip`, expandível com labels) | 2 colunas em formulários/cards, *master-detail* opcional ou *Side/Bottom Sheet* |
| **Expanded** (Desktop / Web widescreen) | `>= 1024px` | `NavigationRail` colapsável com toggle explícito (recolhido só com ícones + `Tooltip` ↔ expandido com ícones + labels para maximizar área de Agenda e Odontograma) | Largura máxima controlada (`ConstrainedBox(maxWidth: 1200..1440)`), tabelas densas e `AppSideSheet` (`440–560px`) para ações contextuais |

**Regras anti-quebra de layout:**
- **Zero `RenderFlex overflow`:** use `Expanded`/`Flexible` em textos variáveis dentro de `Row`, `Wrap` para grupos de chips/botões que podem quebrar linha e containers roláveis (`SingleChildScrollView` / `CustomScrollView`) em áreas de altura dinâmica.
- **Folga para internacionalização (`ADR-0008`):** textos em `pt-BR`, `es` e `en` variam até 35% em largura; nunca fixe `width` rígida em botões ou rótulos traduzíveis. Use `TextOverflow.ellipsis` + `Tooltip` quando houver limite de espaço em tabelas.
- **Largura máxima de leitura:** em monitores `1920px+`, limite formulários a ~`720–960px` e páginas editoriais/landing page a ~`1200–1280px` centralizados.

---

## 2. Ergonomia Web/Desktop Sem Prejudicar Mobile Futuro

- **Mouse e teclado (Web/Desktop):**
  - Envolva o conteúdo principal em `SelectionArea` para cópia rápida de documentos, telefones e códigos na recepção (`RNF-USA-002`).
  - Mantenha `Shortcuts` + `Actions` (`Ctrl+K` abrindo busca rápida global / *Command Palette*, `Esc` fechando modal ou *Side Sheet*) e ordem lógica de `Tab`/`Shift+Tab` com `FocusTraversalGroup`.
  - Prefira componentes Material 3 (`FilledButton`, `OutlinedButton`, `TextButton`, `IconButton`, `InkWell`) que já oferecem estados de *hover*, *focus* e *pressed* consistentes; evite `GestureDetector` cru para ações clicáveis.
- **Toque e portabilidade Mobile:**
  - Preserve área mínima de toque **`48x48dp`** (`kMinInteractiveDimension`) em ações interativas.
  - Nunca esconda ações essenciais **somente** em *hover* (em telas touch não existe hover); exponha ações críticas diretamente ou via menu explícito (`MenuAnchor` / `PopupMenuButton`).
  - Use pickers nativos do Material (`showDatePicker`, `showTimePicker`, `CalendarDatePicker`) parametrizados pelo `locale` ativo (`ADR-0006`).

---

## 3. Acessibilidade (WCAG 2.1 AA)

- **Contraste mínimo:** `4.5:1` para texto normal e `3:1` para texto grande e ícones funcionais. Combine sempre pares do `ColorScheme` (`surface`/`onSurface`, `errorContainer`/`onErrorContainer`).
- **Nunca depender apenas de cor:** todo indicador de estado (status de consulta, face do odontograma, inadimplência, alergia) deve combinar **cor + ícone ou padrão + rótulo textual/tooltip**.
- **Semântica explícita:**
  - Todo `IconButton` precisa de `tooltip` descritivo.
  - Imagens informativas precisam de `semanticLabel`; ilustrações puramente decorativas devem usar `ExcludeSemantics`.
  - Campos de formulário devem possuir `labelText` claro e mensagens de erro acionáveis (nunca apenas borda vermelha sem texto).
- **Escala de fonte:** telas e cards devem suportar aumento de `textScaler` até `1.3x–1.5x` sem cortar botões ou sobrepor textos.

---

## 4. Estados Obrigatórios de Toda Tela

Nenhuma tela está pronta sem desenho explícito dos 5 estados:
1. **Carregamento (`loading`):** indicador não bloqueante ou skeleton estável que evita salto de layout.
2. **Vazio (`empty`):** ícone sutil + explicação clara + 1 CTA primário para criar o primeiro registro (quando o usuário tiver permissão).
3. **Erro (`error`):** mensagem amigável traduzida (sem stack trace nem JSON cru) + botão *Tentar novamente*.
4. **Somente leitura (`READ_ONLY` — `RN-MOD-004`):** banner persistente visível no topo, ações mutáveis desabilitadas (`ReadOnlyActionGuard`) e leitura/exportação legal mantidas acessíveis.
5. **Degradação modular e RBAC (`RF-MOD-003`):** itens de módulos desativados ou sem permissão desaparecem integralmente (`ModuleGate` / `PermissionGate`) sem deixar espaços quebrados ou botões mortos.

---

## 5. Manager Clínico vs. Landing Page Comercial (`apps/*`)

| Dimensão | `apps/manager` (Workspace Clínico) | `apps/landing-page` / `apps/landingpage` |
| :--- | :--- | :--- |
| **Densidade** | Confortável-compacta (`Inter`) para velocidade operacional na recepção e consultório | Respirada, editorial (`Plus Jakarta Sans` + `Inter`), orientada a escaneabilidade e conversão |
| **Navegação** | `AdaptiveAppShell` (`NavigationRail` / `Drawer`), `Ctrl+K` / `Esc` | Header responsivo (menu compacto em `< 600px`), âncoras claras e CTA de assinatura |
| **Localização visual** | `SessionBootstrap.localization` + atualização imediata pós-troca regional | Detecção do idioma do navegador + seletor manual de país/moeda (`GET /public/v1/localization/countries`) |
| **Foco visual** | Clareza de dados clínicos, alertas de segurança e formulários sem fadiga | Proposta de valor, comparativo de planos/módulos e funil de pré-cadastro sem fricção |
