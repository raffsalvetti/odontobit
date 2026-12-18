---
name: design-frontend-odontobit
description: >-
  Define identidade visual, Design System Material 3, tokens de marca (cores,
  tipografia e espaçamentos), catálogo de componentes visuais, layouts
  responsivos, acessibilidade WCAG 2.1 AA e padrões visuais clínicos
  (odontograma, agenda, prontuário) ou comerciais para interfaces do OdontoBit.
  Use sempre que o usuário pedir para definir identidade visual, estilizar
  telas, criar ou evoluir temas, tokens, componentes de interface, layouts
  responsivos, padrões de odontograma/agenda ou revisar UX e acessibilidade.
---

# Design System e UX Multiplataforma — OdontoBit

Esta skill governa a **identidade visual, os tokens de tema, o catálogo de componentes e os padrões visuais de domínio** de todas as interfaces do OdontoBit (workspace clínico `apps/manager`, páginas comerciais `apps/landing-page` / `apps/landingpage` e futuras experiências Desktop/Mobile).

> **Por que manter separada da engenharia?** À medida que o frontend evolui, decisões visuais (tokens de marca, tipografia, componentes customizados, leitura do odontograma, densidade da agenda e hierarquia da landing page) crescem de forma independente da arquitetura de código. Separar esta skill mantém o contexto visual focado e pronto para evoluir como o Design System vivo do produto.

> **Fronteira clara:** esta skill trata de **aparência, ergonomia, responsividade, acessibilidade e padrões visuais**. Para arquitetura Dart 3, Riverpod, GoRouter, portabilidade de APIs de plataforma, testes automatizados e o script `auditar_flutter.py`, use a skill irmã `engenharia-flutter-odontobit`.

---

## Roteamento Sob Demanda (`references/`)

Carregue apenas o documento pertinente à decisão visual da tarefa atual:

| Demanda visual / UX | Referência a carregar |
| :--- | :--- |
| Paleta da marca, `ColorScheme`, `ThemeExtension`, tipografia, espaçamentos, bordas e tema claro/escuro | [identidade-visual-e-tokens.md](./references/identidade-visual-e-tokens.md) |
| Breakpoints (`360px`..widescreen), ergonomia Web/Desktop/Mobile, acessibilidade WCAG 2.1 AA, i18n visual e Manager vs. Landing Page | [layout-responsivo-e-acessibilidade.md](./references/layout-responsivo-e-acessibilidade.md) |
| Catálogo de componentes reutilizáveis e padrões visuais de **odontograma, agenda, prontuário, banners e landing page** | [catalogo-componentes-e-padroes-clinicos.md](./references/catalogo-componentes-e-padroes-clinicos.md) |

---

## Diretrizes Visuais Inegociáveis

1. **Tema como única fonte de verdade visual:** toda cor, tipografia, raio e espaçamento semântico nasce em `lib/app/theme/` (`ThemeData(useMaterial3: true)` + `ColorScheme` + `ThemeExtension`). Nunca espalhe `Color(0x...)` ou `Colors.<cor>` literais em telas e features (exceto `Colors.transparent`).
2. **Design multiplataforma real (`360px` → widescreen):** toda tela se adapta aos 3 intervalos Material 3 (`compact < 600px`, `medium 600..1023px`, `expanded >= 1024px`), preservando produtividade Web/Desktop (`SelectionArea`, `Shortcuts`, hover/focus) e ergonomia Mobile (alvos de toque `>= 48dp`, nenhuma ação crítica escondida apenas em hover).
3. **Semântica acessível e global-ready:** nunca comunique status clínico, alerta ou estado de dente **apenas por cor** (combine ícone + rótulo + contraste WCAG AA). Todos os rótulos vêm de `.arb` com folga para expansão de texto (+35%) e zero hardcode de país/moeda (`ADR-0008`).
4. **Cobertura completa de estados:** toda tela ou componente composto deve definir explicitamente aparência para `loading`, `empty`, `error` (com recuperação), `READ_ONLY` (quando aplicável) e ausência de módulo/permissão.
5. **Evolução disciplinada do Design System:** ao criar um novo padrão visual reutilizável (ex.: widget de odontograma, card de agendamento, tabela adaptativa, bloco de planos na landing page), registre-o em `catalogo-componentes-e-padroes-clinicos.md` e centralize os tokens em `lib/app/theme/` antes de replicar em múltiplas telas.

---

## Checklist Rápido de Revisão Visual (Pré-Entrega)

Antes de considerar uma tela ou componente visual pronto:
1. Conferir ausência de cores/textos mágicos (uso de `colorScheme`, `textTheme`, `ThemeExtension` e `.arb`).
2. Validar visualmente e/ou via teste multi-viewport em `360px` (compact) e `1440px` (expanded) sem `RenderFlex overflow`.
3. Verificar contraste de texto/ícones, `tooltip`/`semanticLabel` em ações de ícone e sobrevivência a `textScaler` aumentado.
4. Confirmar que `READ_ONLY`, `ModuleGate`/`PermissionGate`, alertas de alergia e CID-10 desmarcado por padrão respeitam o destaque visual esperado.
