import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:odontobit/app/keys/widget_keys.dart';
import 'package:odontobit/app/theme/app_semantic_colors.dart';
import 'package:odontobit/app/theme/app_theme.dart';
import 'package:odontobit/app/theme/app_tokens.dart';
import 'package:odontobit/core/widgets/app_toast.dart';
import 'package:odontobit/generated/l10n/app_localizations.dart';

Widget _buildToastHarness({
  required ProviderContainer container,
  Widget? body,
}) {
  return UncontrolledProviderScope(
    container: container,
    child: MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('pt', 'BR'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (context, child) =>
          AppToastHost(child: child ?? const SizedBox.shrink()),
      home: Scaffold(body: body ?? const SizedBox.expand()),
    ),
  );
}

void main() {
  group('AppToastHost e AppToastController', () {
    testWidgets(
      'renderiza as 4 criticidades com fundo suave, borda 1.5px e ícone semântico obrigatório',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(_buildToastHarness(container: container));
        final theme = AppTheme.light();
        final scheme = theme.colorScheme;
        const semantic = AppSemanticColors.light;

        final cases =
            <
              ({
                AppToastSeverity severity,
                String message,
                Color bg,
                Color border,
                IconData icon,
              })
            >[
              (
                severity: AppToastSeverity.error,
                message: 'Falha ao salvar registro',
                bg: scheme.errorContainer,
                border: scheme.error,
                icon: Icons.error_outline,
              ),
              (
                severity: AppToastSeverity.warning,
                message: 'Conflito de versão detectado',
                bg: semantic.warning.container,
                border: semantic.warning.effectiveBorder,
                icon: Icons.warning_amber_rounded,
              ),
              (
                severity: AppToastSeverity.info,
                message: 'Rascunho salvo localmente',
                bg: semantic.info.container,
                border: semantic.info.effectiveBorder,
                icon: Icons.info_outline,
              ),
              (
                severity: AppToastSeverity.success,
                message: 'Dados salvos com sucesso',
                bg: semantic.success.container,
                border: semantic.success.effectiveBorder,
                icon: Icons.check_circle_outline,
              ),
            ];

        for (final testCase in cases) {
          final id = container
              .read(appToastProvider.notifier)
              .show(severity: testCase.severity, message: testCase.message);
          await tester.pumpAndSettle();

          final cardFinder = find.byKey(AppWidgetKeys.toastCard(id));
          expect(cardFinder, findsOneWidget);
          expect(find.text(testCase.message), findsOneWidget);
          expect(
            find.descendant(
              of: cardFinder,
              matching: find.byIcon(testCase.icon),
            ),
            findsOneWidget,
          );

          final decoratedBox = tester.widget<DecoratedBox>(
            find
                .descendant(of: cardFinder, matching: find.byType(DecoratedBox))
                .first,
          );
          final decoration = decoratedBox.decoration as BoxDecoration;
          expect(decoration.color, testCase.bg);
          final border = decoration.border! as Border;
          expect(border.top.color, testCase.border);
          expect(border.top.width, AppLayout.toastBorderWidth);

          container.read(appToastProvider.notifier).clearAll();
          await tester.pumpAndSettle();
        }
      },
    );

    testWidgets(
      'respeita auto-fechamento por criticidade (erro 8s, atenção 6s, info/sucesso 4s)',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(_buildToastHarness(container: container));

        // Erro: 8 segundos
        container.read(appToastProvider.notifier).showError('Erro 8s');
        await tester.pump();
        expect(find.text('Erro 8s'), findsOneWidget);
        await tester.pump(const Duration(seconds: 7));
        expect(find.text('Erro 8s'), findsOneWidget);
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('Erro 8s'), findsNothing);

        // Atenção: 6 segundos
        container.read(appToastProvider.notifier).showWarning('Atenção 6s');
        await tester.pump();
        await tester.pump(const Duration(seconds: 5));
        expect(find.text('Atenção 6s'), findsOneWidget);
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('Atenção 6s'), findsNothing);

        // Informação: 4 segundos
        container.read(appToastProvider.notifier).showInfo('Info 4s');
        await tester.pump();
        await tester.pump(const Duration(seconds: 3));
        expect(find.text('Info 4s'), findsOneWidget);
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('Info 4s'), findsNothing);

        // Sucesso: 4 segundos
        container.read(appToastProvider.notifier).showSuccess('Sucesso 4s');
        await tester.pump();
        await tester.pump(const Duration(seconds: 3));
        expect(find.text('Sucesso 4s'), findsOneWidget);
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('Sucesso 4s'), findsNothing);
      },
    );

    testWidgets(
      'pausa o temporizador durante hover e retoma ao sair sem erro de Overlay no tooltip',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(_buildToastHarness(container: container));
        final id = container
            .read(appToastProvider.notifier)
            .showSuccess('Pausa no hover');
        await tester.pumpAndSettle();

        final cardFinder = find.byKey(AppWidgetKeys.toastCard(id));
        final closeFinder = find.byKey(AppWidgetKeys.toastDismissButton(id));
        expect(cardFinder, findsOneWidget);

        // Avança 2s dos 4s totais
        await tester.pump(const Duration(seconds: 2));
        expect(cardFinder, findsOneWidget);

        // Hover sobre o botão fechar do toast (exercita MouseRegion + Tooltip/Overlay)
        final gesture = await tester.createGesture(
          kind: PointerDeviceKind.mouse,
        );
        addTearDown(gesture.removePointer);
        await gesture.addPointer(location: Offset.zero);
        await tester.pump();
        await gesture.moveTo(tester.getCenter(closeFinder));
        await tester.pump();

        // Mesmo após 10s sob hover, o toast não deve fechar
        await tester.pump(const Duration(seconds: 10));
        expect(cardFinder, findsOneWidget);

        // Sai do card: retoma os ~2s restantes e fecha
        await gesture.moveTo(const Offset(10, 500));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(cardFinder, findsOneWidget);
        await tester.pump(const Duration(seconds: 2));
        expect(cardFinder, findsNothing);
      },
    );

    testWidgets(
      'suporta fechamento manual, ação opcional, empilhamento máximo de 3 e deduplicação',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);
        var actionCalls = 0;

        await tester.pumpWidget(_buildToastHarness(container: container));
        final notifier = container.read(appToastProvider.notifier);

        final firstId = notifier.showInfo('Mensagem 1');
        notifier.showInfo('Mensagem 1'); // duplicada: substitui sem duplicar
        expect(container.read(appToastProvider), hasLength(1));

        notifier.showWarning(
          'Mensagem 2',
          action: AppToastAction(
            label: 'Recarregar',
            onPressed: () => actionCalls++,
          ),
        );
        final thirdId = notifier.showError('Mensagem 3');
        final fourthId = notifier.showSuccess('Mensagem 4');
        await tester.pumpAndSettle();

        // Máximo de 3 simultâneos (Mensagem 1 descartada por exceder limite)
        expect(find.byType(AppToastCard), findsNWidgets(3));
        expect(find.byKey(AppWidgetKeys.toastCard(firstId)), findsNothing);
        expect(find.text('Mensagem 1'), findsNothing);
        expect(find.text('Mensagem 2'), findsOneWidget);
        expect(find.text('Mensagem 3'), findsOneWidget);
        expect(find.text('Mensagem 4'), findsOneWidget);

        // Mais recente aparece no topo
        final topMostY = tester
            .getTopLeft(find.byKey(AppWidgetKeys.toastCard(fourthId)))
            .dy;
        final secondY = tester
            .getTopLeft(find.byKey(AppWidgetKeys.toastCard(thirdId)))
            .dy;
        expect(topMostY, lessThan(secondY));

        // Fechamento manual pelo botão X
        await tester.tap(find.byKey(AppWidgetKeys.toastDismissButton(thirdId)));
        await tester.pumpAndSettle();
        expect(find.text('Mensagem 3'), findsNothing);

        // Ação opcional dispara callback e fecha o toast
        await tester.tap(find.text('Recarregar'));
        await tester.pumpAndSettle();
        expect(actionCalls, 1);
        expect(find.text('Mensagem 2'), findsNothing);
      },
    );

    testWidgets(
      'posiciona no canto superior direito em 1440px, centraliza no topo em 360px e não bloqueia cliques atrás',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);
        var backgroundClicks = 0;

        final body = Center(
          child: FilledButton(
            key: const Key('background-action-button'),
            onPressed: () => backgroundClicks++,
            child: const Text('Ação de fundo'),
          ),
        );

        // Desktop 1440x900: canto superior direito
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          _buildToastHarness(container: container, body: body),
        );
        final desktopId = container
            .read(appToastProvider.notifier)
            .showSuccess('Salvo no desktop');
        await tester.pumpAndSettle();

        final desktopRect = tester.getRect(
          find.byKey(AppWidgetKeys.toastCard(desktopId)),
        );
        expect(desktopRect.right, closeTo(1440 - AppSpacing.lg, 1.0));
        expect(desktopRect.top, closeTo(AppLayout.toastTopOffset, 1.0));

        // Cliques no conteúdo atrás continuam funcionando normalmente
        await tester.tap(find.byKey(const Key('background-action-button')));
        await tester.pump();
        expect(backgroundClicks, 1);

        // Mobile 360x780: topo centralizado abaixo da AppBar sem overflow
        tester.view.physicalSize = const Size(360, 780);
        await tester.pumpAndSettle();

        final mobileRect = tester.getRect(
          find.byKey(AppWidgetKeys.toastCard(desktopId)),
        );
        expect(mobileRect.top, closeTo(AppLayout.toastTopOffset, 1.0));
        expect(mobileRect.left, greaterThanOrEqualTo(AppSpacing.lg - 1.0));
        expect(mobileRect.right, lessThanOrEqualTo(360 - AppSpacing.lg + 1.0));
        expect(mobileRect.center.dx, closeTo(180, 1.0));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
