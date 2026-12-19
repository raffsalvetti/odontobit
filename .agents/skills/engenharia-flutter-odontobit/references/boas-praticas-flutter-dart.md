# Boas Práticas de Engenharia Flutter e Dart 3 (`apps/*`)

Guia prático para manter qualquer aplicação Flutter em `apps/*` idiomática, performática, modular e pronta para rodar em **Web, Desktop e Mobile** sem reescrita.

---

## 1. Composição de Widgets e Performance de Rebuild

- **Prefira classes `Widget` pequenas em vez de métodos `_buildX(BuildContext)`:** classes `StatelessWidget` / `ConsumerWidget` participam da árvore de `Element`, aceitam `const` e isolam `InheritedWidget`/`ref.watch` para que apenas a subárvore afetada seja reconstruída.
- **Use `const` agressivamente:** marque construtores e widgets estáticos com `const` para reduzir pressão de GC e rebuilds desnecessários (especialmente em Flutter Web/CanvasKit).
- **`build()` sempre puro e barato:**
  - Nunca dispare chamadas HTTP, `Future`s soltos, `showDialog`, toasts (`appToastProvider`) ou navegação dentro de `build()`.
  - Não faça ordenações, filtros pesados ou formatações caras em listas grandes diretamente no `build()` — derive via provider memoizado ou pré-compute no estado.
- **Listas longas sempre *lazy*:** use `ListView.builder` / `SliverList.builder` / `GridView.builder` em vez de `Column(children: items.map(...).toList())` quando o número de itens puder crescer.
- **Evite chaves instáveis:** use `ValueKey(item.id)` (nunca `UniqueKey()` dentro de `build()`) em itens reordenáveis ou editáveis; em elementos testáveis, centralize `Key`s estáveis em `lib/app/keys/`.

---

## 2. Dart 3 Idiomático e Tipagem Estrita

- **Modele estados finitos com `sealed class` e `switch` exaustivo:** ideal para estados de tela, fluxos de onboarding, tipos de documento ou resultados de formulário — o compilador impede esquecer um estado novo.
- **Classes de utilitários/namespaces:** use `abstract final class` (como `AppTheme`, `RoutePaths`, `ModuleCodes`) para impedir instanciação ou herança acidental.
- **Zero `dynamic` em código novo:** mantenha `strict-casts`, `strict-inference` e `strict-raw-types` ativos em `analysis_options.yaml`. DTOs imutáveis usam `Freezed` ou classes imutáveis com campos `final`.
- **Valores monetários exatos (`AGENTS.md` §4):** nunca declare preço, saldo, desconto ou total como `double`; represente sempre como inteiro em *minor units* (`int amountMinorUnits` + `currencyCode` + `minorUnits`).

---

## 3. Estado Reativo (Riverpod) e Navegação (GoRouter)

- **Escopo de leitura fino com `.select()`:** em vez de `ref.watch(sessionBootstrapProvider)` no topo de uma tela grande quando só precisa do nome da clínica, use `ref.watch(sessionBootstrapProvider.select((s) => s.valueOrNull?.clinicName))`.
- **Efeitos colaterais exclusivamente em `ref.listen` ou callbacks de evento:** exibir notificações flutuantes pós-ação (sempre via `ref.read(appToastProvider.notifier)` + `AppToastHost` em `lib/core/widgets/app_toast.dart`, nunca `ScaffoldMessenger.of(context).showSnackBar` avulso), abrir modal de erro ou navegar após salvar deve acontecer em `ref.listen(...)` ou no `onPressed` (verificando `context.mounted` após `await`).
- **AsyncNotifier / Notifier modernos:** prefira `AsyncNotifier` / `AutoDisposeAsyncNotifier` (ou `Notifier`) em vez dos legados `StateNotifier` / `ChangeNotifier` para novos estados.
- **Cancelamento e ciclo de vida:** libere `TextEditingController`, `FocusNode`, `ScrollController`, `Timer` e `StreamSubscription` em `dispose()` (ou `ref.onDispose()`). Em chamadas assíncronas com `Dio`, propague `CancelToken` quando o provider for descartado.
- **Rotas declarativas e *deep linking* (GoRouter):**
  - Toda tela navegável deve ter rota URL limpa (essencial para Flutter Web, F5 no navegador e compartilhamento de link).
  - Centralize caminhos em `RoutePaths` e guards em `route_guard.dart` (sessão, `tenant_status`, módulo ativo e permissão RBAC no `apps/manager`; validação de etapa/idioma na `apps/landing-page`).
  - **Não** coloque lógica de autorização apenas escondendo botões: o guard de rota protege a navegação e o backend continua sendo a autoridade definitiva.

---

## 4. Isolamento Modular e Fronteira de Camadas

Em apps estruturados por features (`lib/features/<mod>/`):

- **Regra de dependência unidirecional:**
  - `lib/features/<A>/` pode importar `lib/core/`, `lib/app/` (tema/l10n/rotas) e `lib/generated/`.
  - `lib/features/<A>/` **nunca** importa `lib/features/<B>/` diretamente.
  - `lib/core/` **nunca** importa `lib/features/`.
- **Integração entre módulos opcionais (`RN-MOD-001`):** pontos de extensão (ex.: botão de recebimento financeiro em tela clínica/agenda) devem usar abstrações/gates em `lib/core/` (`ModuleGate`, `PermissionGate`, `ReadOnlyActionGuard`) e desaparecer completamente quando o módulo alvo estiver desabilitado.
- **Contratos gerados (`lib/generated/`):** nunca edite arquivos gerados manualmente (`swagger_parser`, `freezed`, `retrofit`, `gen-l10n`). Altere a fonte canônica (`docs/api/openapi.yaml` ou `.arb`) e regenere.

---

## 5. Portabilidade Web → Desktop → Mobile

Mesmo quando o MVP de um app roda primeiro em **Flutter Web**, todo código de `lib/features/` e `lib/app/` deve compilar e rodar sem mudanças em Desktop (Linux/macOS/Windows) e Mobile (Android/iOS):

- **Adaptadores de plataforma com *conditional import* (`lib/core/` apenas):**
  ```dart
  import 'package:meu_app/core/storage/platform_stub.dart'
      if (dart.library.js_interop) 'package:meu_app/core/storage/platform_web.dart'
      as platform_impl;
  ```
- **API Web moderna:** quando precisar de recursos do navegador dentro de `lib/core/**/*_web.dart`, use exclusivamente `package:web/web.dart` + `dart:js_interop` (compatível com Wasm/SkWasm). Nunca use `dart:html`, `dart:js` ou `dart:js_util`.
- **Arquivos e mídia:** use `file_selector` + `XFile` (`readAsBytes()` / `openRead()`), nunca `File(path)` de `dart:io`.
- **Tempo e fuso horário:** em telas operacionais do consultório (`apps/manager`), nunca use `DateTime.now().toLocal()` diretamente para exibir agendamentos ou registros clínicos — use `ClinicClock` alimentado pelo fuso IANA do tenant/unidade (`ADR-0006`).
- **Privacidade e logs:** zero `print()` em produção; evite `debugPrint()` com objetos inteiros que possam conter PII, documentos, prontuários ou tokens JWT.

---

## 6. Padrão Mínimo de `analysis_options.yaml` para Novos Apps em `apps/*`

Todo novo app Flutter (incluindo `apps/landing-page/` ou `apps/landingpage/`) deve nascer com a mesma base de segurança do `apps/manager/analysis_options.yaml`:
- `strict-casts: true`, `strict-inference: true`, `strict-raw-types: true`;
- `avoid_web_libraries_in_flutter: true`;
- `avoid_print: error`, `avoid_dynamic_calls: error`, `cancel_subscriptions: error`, `close_sinks: error`, `unawaited_futures: error`, `discarded_futures: error`, `use_build_context_synchronously: error`;
- exclusão explícita de `lib/generated/**`, `**/*.g.dart`, `**/*.freezed.dart` e `build/**`.
