---
name: engenharia-flutter-odontobit
description: >-
  Define guardrails técnicos de arquitetura Dart 3, Riverpod, GoRouter,
  performance de rebuild, isolamento modular, portabilidade Web para
  Desktop/Mobile, testes automatizados e auditoria estática (auditar_flutter.py)
  para apps Flutter em apps/*. Use sempre que o usuário pedir para estruturar
  código Dart, criar providers, rotas, adaptadores de plataforma, testes de
  widget/unitários ou auditar arquitetura e portabilidade em apps/*.
---

# Engenharia Flutter e Portabilidade Multiplataforma (`apps/*`)

Esta skill define os guardrails **técnicos e arquiteturais** para qualquer aplicação Flutter em `apps/*` (`apps/manager/`, futura `apps/landing-page/` / `apps/landingpage/` e próximos alvos Desktop/Mobile).

> **Fronteira clara:** esta skill trata de **arquitetura, estado, rotas, portabilidade de plataforma, testes e auditoria estática**. Para identidade visual, tokens Material 3, catálogo de componentes, responsividade e padrões visuais clínicos (odontograma, agenda, prontuário) ou comerciais, use a skill irmã `design-frontend-odontobit`. Para orquestração de fatias `US-*` em 3 subagentes, use `execucao-fatia-odontobit`.

---

## Roteamento Sob Demanda (`references/`)

Carregue apenas o guia necessário para a tarefa atual:

| Tipo de tarefa em `apps/*` | Referência a carregar |
| :--- | :--- |
| Widgets, Dart 3, Riverpod, GoRouter, isolamento entre features, adaptadores Web/Desktop/Mobile ou novo app | [boas-praticas-flutter-dart.md](./references/boas-praticas-flutter-dart.md) |
| Widget Tests comportamentais, multi-viewport, acessibilidade, `ProviderContainer` + `mocktail` ou `ADR-0007` | [testes-ui-flutter.md](./references/testes-ui-flutter.md) |

---

## Regras-Âncora (Sempre Ativas em `apps/*`)

1. **Portabilidade Web → Desktop → Mobile:** zero `dart:html`/`dart:js`/`dart:js_util`; `package:web` ou `dart:io` apenas em adaptadores isolados sob `lib/core/` com *conditional import* (`if (dart.library.js_interop)`); arquivos do usuário sempre via `file_selector` + `XFile`.
2. **Isolamento e contratos:** `lib/features/<A>/` nunca importa `lib/features/<B>/`; `lib/generated/` nunca é editado à mão; `Widget.build()` nunca executa HTTP ou regra de negócio.
3. **Domínio e privacidade:** zero `print()` em produção, zero `double` para valores monetários (`int` minor units), zero hardcode de país/moeda (`R$`/`BRL`) fora de localização (`ADR-0008`).
4. **Scaffolding de novo app em `apps/*`:** todo novo app Flutter deve nascer com `analysis_options.yaml` estrito (base de `apps/manager/analysis_options.yaml`), `l10n.yaml` + `.arb` e separação `lib/app/`, `lib/core/` e `lib/features/`.

---

## Verificação Determinística Obrigatória

Execute dentro do diretório do app Flutter alterado (`cd apps/<app>`):

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test
```

E execute o auditor estático multi-app na raiz do monorepo:

```bash
# Audita um app específico
python3 .agents/skills/engenharia-flutter-odontobit/scripts/auditar_flutter.py --app apps/<app> --strict

# Ou descobre e audita todos os apps Flutter em apps/*
python3 .agents/skills/engenharia-flutter-odontobit/scripts/auditar_flutter.py --all --strict
```

- Corrija todos os erros e avisos antes de finalizar ou abrir PR.
- Para exceções raras tecnicamente justificadas, use apenas `// auditar-flutter: ignore <CODE> — <motivo>` na linha exata, nunca desabilitando regras globalmente.
