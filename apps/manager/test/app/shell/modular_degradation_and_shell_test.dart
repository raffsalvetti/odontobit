import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:odontobit/app/keys/widget_keys.dart';
import 'package:odontobit/app/router/app_router.dart';
import 'package:odontobit/app/router/route_paths.dart';
import 'package:odontobit/core/auth/permission_codes.dart';
import 'package:odontobit/core/modules/module_codes.dart';
import 'package:odontobit/core/network/api_exceptions.dart';
import 'package:odontobit/core/session/session_bootstrap_provider.dart';
import 'package:odontobit/generated/l10n/app_localizations.dart';

import '../../support/test_fixtures.dart';

void main() {
  testWidgets(
    'CA-16 — Shell e dashboard com MOD-FIN e MOD-SERV ativos renderizam menus e cards correspondentes',
    (tester) async {
      final bootstrap = buildSessionBootstrap(
        enabledModules: const <String>[
          ModuleCodes.core,
          ModuleCodes.patients,
          ModuleCodes.agenda,
          ModuleCodes.clinical,
          ModuleCodes.services,
          ModuleCodes.financial,
          ModuleCodes.reports,
        ],
      );

      await pumpTestOdontoBitApp(
        tester,
        initialAuthenticatedBootstrap: bootstrap,
      );

      expect(tester.takeException(), isNull);
      expect(find.byKey(AppWidgetKeys.appShell), findsOneWidget);
      expect(find.byKey(AppWidgetKeys.dashboardScreen), findsOneWidget);

      // Menus de MOD-CORE, MOD-PAC, MOD-AGE, MOD-SERV e MOD-FIN presentes
      expect(find.byKey(AppWidgetKeys.navItemClinic), findsOneWidget);
      expect(find.byKey(AppWidgetKeys.navItemPatients), findsOneWidget);
      expect(find.byKey(AppWidgetKeys.navItemAgenda), findsOneWidget);
      expect(find.byKey(AppWidgetKeys.navItemServices), findsOneWidget);
      expect(find.byKey(AppWidgetKeys.navItemFinancial), findsOneWidget);

      // Cards do dashboard correspondentes presentes
      expect(find.byKey(AppWidgetKeys.dashboardCardClinic), findsOneWidget);
      expect(find.byKey(AppWidgetKeys.dashboardCardPatients), findsOneWidget);
      expect(find.byKey(AppWidgetKeys.dashboardCardAgenda), findsOneWidget);
      expect(find.byKey(AppWidgetKeys.dashboardCardServices), findsOneWidget);
      expect(find.byKey(AppWidgetKeys.dashboardCardFinancial), findsOneWidget);
    },
  );

  testWidgets(
    'CA-17 — Shell e dashboard com MOD-FIN e MOD-SERV desativados ocultam integralmente seus elementos sem erros',
    (tester) async {
      final bootstrap = buildSessionBootstrap();

      final harness = await pumpTestOdontoBitApp(
        tester,
        initialAuthenticatedBootstrap: bootstrap,
      );

      expect(tester.takeException(), isNull);
      expect(find.byKey(AppWidgetKeys.navItemFinancial), findsNothing);
      expect(find.byKey(AppWidgetKeys.navItemServices), findsNothing);
      expect(find.byKey(AppWidgetKeys.dashboardCardFinancial), findsNothing);
      expect(find.byKey(AppWidgetKeys.dashboardCardServices), findsNothing);

      // Navegação entre MOD-CORE, MOD-PAC e MOD-AGE funciona sem exceções
      harness.container.read(appRouterProvider).go(RoutePaths.patients);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(AppWidgetKeys.patientsScreen), findsOneWidget);
      expect(find.byKey(AppWidgetKeys.navItemFinancial), findsNothing);
      expect(find.byKey(AppWidgetKeys.navItemServices), findsNothing);

      harness.container.read(appRouterProvider).go(RoutePaths.agenda);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(AppWidgetKeys.agendaScreen), findsOneWidget);
      expect(find.byKey(AppWidgetKeys.navItemFinancial), findsNothing);
      expect(find.byKey(AppWidgetKeys.navItemServices), findsNothing);
    },
  );

  group(
    'CA-18 — Acesso direto por URL a rota de módulo desativado é bloqueado pelo GoRouter guard',
    () {
      final cases = <({String moduleCode, String route, Key forbiddenKey})>[
        (
          moduleCode: ModuleCodes.financial,
          route: RoutePaths.financial,
          forbiddenKey: AppWidgetKeys.financialScreen,
        ),
        (
          moduleCode: ModuleCodes.services,
          route: RoutePaths.services,
          forbiddenKey: AppWidgetKeys.servicesScreen,
        ),
      ];

      for (final testCase in cases) {
        testWidgets(
          'CA-18 — Deep link para ${testCase.route} com ${testCase.moduleCode} desativado redireciona para /dashboard',
          (tester) async {
            final bootstrap = buildSessionBootstrap();

            await pumpTestOdontoBitApp(
              tester,
              initialAuthenticatedBootstrap: bootstrap,
              initialLocation: testCase.route,
            );

            expect(find.byKey(testCase.forbiddenKey), findsNothing);
            expect(find.byKey(AppWidgetKeys.dashboardScreen), findsOneWidget);
          },
        );
      }
    },
  );

  testWidgets(
    'CA-19 — Perfil sem permissão RBAC ou sem acesso por sigilo clínico é bloqueado em rotas e controles de MOD-CLIN',
    (tester) async {
      final receptionistBootstrap = buildSessionBootstrap(
        enabledModules: const <String>[
          ModuleCodes.core,
          ModuleCodes.patients,
          ModuleCodes.agenda,
          ModuleCodes.clinical,
        ],
        roleCode: 'RECEPTIONIST',
        roleName: 'Recepcionista',
        canViewClinicalData: false,
        isDentist: false,
        permissions: const <String>[
          PermissionCodes.patientsView,
          PermissionCodes.agendaView,
        ],
      );

      final harness = await pumpTestOdontoBitApp(
        tester,
        initialAuthenticatedBootstrap: receptionistBootstrap,
      );

      // Nenhum menu, card ou botão clínico protegido por PermissionGate visível
      expect(find.byKey(AppWidgetKeys.navItemClinical), findsNothing);
      expect(find.byKey(AppWidgetKeys.dashboardCardClinical), findsNothing);
      expect(
        find.byKey(AppWidgetKeys.dashboardClinicalActionButton),
        findsNothing,
      );

      // Tentativa de acesso direto à URL /prontuario é bloqueada pelo GoRouter guard
      harness.container.read(appRouterProvider).go(RoutePaths.clinical);
      await tester.pumpAndSettle();

      expect(find.byKey(AppWidgetKeys.clinicalScreen), findsNothing);
      expect(find.byKey(AppWidgetKeys.dashboardScreen), findsOneWidget);
    },
  );

  testWidgets(
    'CA-20 — Desativação de módulo em tempo real atualiza entitlements e oculta elementos sem reload completo',
    (tester) async {
      final initialBootstrap = buildSessionBootstrap(
        enabledModules: const <String>[
          ModuleCodes.core,
          ModuleCodes.patients,
          ModuleCodes.agenda,
          ModuleCodes.financial,
        ],
      );
      final updatedBootstrap = buildSessionBootstrap();

      final authClient = MockAuthClient();
      final harness = await pumpTestOdontoBitApp(
        tester,
        initialAuthenticatedBootstrap: initialBootstrap,
        initialLocation: RoutePaths.financial,
        authClient: authClient,
      );

      expect(find.byKey(AppWidgetKeys.financialScreen), findsOneWidget);
      expect(find.byKey(AppWidgetKeys.navItemFinancial), findsOneWidget);

      // Backend passa a retornar MOD-FIN removido no GET /api/v1/auth/me
      when(
        () => authClient.getAuthMe(
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
        ),
      ).thenAnswer((_) async => updatedBootstrap);

      await harness.container
          .read(sessionBootstrapProvider.notifier)
          .handleApiGateError(
            const ModuleDisabledException(
              statusCode: 403,
              code: ApiErrorCodes.moduleDisabled,
              title: 'Módulo desativado',
              detail: 'O módulo MOD-FIN foi desativado.',
              requestId: 'req-ca-20',
              moduleCode: ModuleCodes.financial,
            ),
          );
      await tester.pumpAndSettle();

      // Permanece autenticado na mesma sessão, mas MOD-FIN some de entitlements e da árvore
      expect(
        harness.container
            .read(sessionBootstrapProvider)
            .valueOrNull
            ?.isAuthenticated,
        isTrue,
      );
      expect(
        harness.container.read(entitlementsProvider),
        isNot(contains(ModuleCodes.financial)),
      );
      expect(find.byKey(AppWidgetKeys.financialScreen), findsNothing);
      expect(find.byKey(AppWidgetKeys.dashboardScreen), findsOneWidget);
      expect(find.byKey(AppWidgetKeys.navItemFinancial), findsNothing);
      expect(find.byKey(AppWidgetKeys.dashboardCardFinancial), findsNothing);
    },
  );

  group(
    'CA-21 — Shell alterna entre NavigationRail e Drawer conforme a largura da tela sem overflow',
    () {
      testWidgets(
        'CA-21 — Viewport 1280x800 renderiza NavigationRail sem overflow',
        (tester) async {
          final bootstrap = buildSessionBootstrap();

          await pumpTestOdontoBitApp(
            tester,
            initialAuthenticatedBootstrap: bootstrap,
          );

          expect(tester.takeException(), isNull);
          expect(find.byType(NavigationRail), findsOneWidget);
          expect(find.byType(Drawer), findsNothing);
        },
      );

      testWidgets(
        'CA-21 — Viewport 360x800 renderiza Drawer sem NavigationRail e sem overflow',
        (tester) async {
          final bootstrap = buildSessionBootstrap();

          await pumpTestOdontoBitApp(
            tester,
            initialAuthenticatedBootstrap: bootstrap,
            viewportSize: const Size(360, 800),
          );

          expect(tester.takeException(), isNull);
          expect(find.byType(NavigationRail), findsNothing);

          final scaffoldFinder = find.descendant(
            of: find.byKey(AppWidgetKeys.appShell),
            matching: find.byType(Scaffold),
          );
          expect(scaffoldFinder, findsOneWidget);
          final scaffoldState = tester.state<ScaffoldState>(scaffoldFinder);
          expect(scaffoldState.hasDrawer, isTrue);

          scaffoldState.openDrawer();
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.byType(Drawer), findsOneWidget);
        },
      );
    },
  );

  testWidgets(
    'CA-22 — Menu do avatar do usuário na AppBar concentra "Informações do Sistema" com região, moeda e pacote ativo sem faixa fixa abaixo da AppBar',
    (tester) async {
      final boliviaGenericBootstrap = buildSessionBootstrap(
        countryCode: 'BO',
        currencyCode: 'BOB',
        timezone: 'America/La_Paz',
        isGenericFallback: true,
        localizationModuleCode: '',
        clinicName: 'Clínica Andina',
      );
      final brazilBootstrap = buildSessionBootstrap(
        clinicName: 'Clínica Andina',
      );

      final authClient = MockAuthClient();
      final harness = await pumpTestOdontoBitApp(
        tester,
        initialAuthenticatedBootstrap: boliviaGenericBootstrap,
        authClient: authClient,
      );

      final l10n = AppLocalizations.of(
        tester.element(find.byKey(AppWidgetKeys.appShell)),
      );

      // Rótulos vêm do AppLocalizations (.arb pt_BR)
      expect(find.text(l10n.dashboardTitle), findsOneWidget);
      expect(find.text(l10n.navPatients), findsWidgets);

      // Nenhuma faixa horizontal fixa de contexto regional abaixo da AppBar
      expect(
        find.byKey(AppWidgetKeys.shellRegionalContextHeader),
        findsNothing,
      );

      // Abre o menu do avatar do usuário na AppBar -> "Informações do Sistema"
      expect(find.byKey(AppWidgetKeys.shellUserAvatarButton), findsOneWidget);
      await tester.tap(find.byKey(AppWidgetKeys.shellUserAvatarButton));
      await tester.pumpAndSettle();

      expect(find.byKey(AppWidgetKeys.shellMenuSystemInfoItem), findsOneWidget);
      expect(
        find.byKey(AppWidgetKeys.shellMenuLocalizationItem),
        findsOneWidget,
      );
      expect(find.byKey(AppWidgetKeys.shellLogoutButton), findsOneWidget);

      await tester.tap(find.byKey(AppWidgetKeys.shellMenuSystemInfoItem));
      await tester.pumpAndSettle();

      // Painel "Informações do Sistema" reflete dinamicamente BO, BOB, America/La_Paz e GENERIC
      final systemInfoDialog = find.byKey(AppWidgetKeys.shellSystemInfoDialog);
      expect(systemInfoDialog, findsOneWidget);
      expect(
        find.descendant(
          of: systemInfoDialog,
          matching: find.textContaining('BO'),
        ),
        findsWidgets,
      );
      expect(
        find.descendant(
          of: systemInfoDialog,
          matching: find.textContaining('BOB'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: systemInfoDialog,
          matching: find.textContaining('America/La_Paz'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: systemInfoDialog,
          matching: find.textContaining(l10n.genericPackLabel),
        ),
        findsOneWidget,
      );

      // Zero literais fixos de país/moeda brasileiros na árvore inteira
      const forbiddenLiterals = <String>['BRL', r'R$', 'CPF', 'CNPJ', 'CRO'];
      final textWidgets = tester.widgetList<Text>(find.byType(Text));
      for (final textWidget in textWidgets) {
        final content =
            textWidget.data ?? textWidget.textSpan?.toPlainText() ?? '';
        for (final forbidden in forbiddenLiterals) {
          expect(
            content,
            isNot(contains(forbidden)),
            reason:
                'Literal proibido "$forbidden" encontrado na UI sob contexto BO/BOB/GENERIC: "$content"',
          );
        }
      }

      // Fecha painel, simula atualização reativa do bootstrap para BR e reabre confirmando reatividade
      await tester.tap(find.text(l10n.closeButton));
      await tester.pumpAndSettle();

      when(
        () => authClient.getAuthMe(
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
        ),
      ).thenAnswer((_) async => brazilBootstrap);
      await harness.container
          .read(sessionBootstrapProvider.notifier)
          .refreshSession();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(AppWidgetKeys.shellUserAvatarButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(AppWidgetKeys.shellMenuSystemInfoItem));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(AppWidgetKeys.shellSystemInfoDialog),
          matching: find.textContaining('MOD-LOC-BR'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(AppWidgetKeys.shellSystemInfoDialog),
          matching: find.textContaining('BRL'),
        ),
        findsOneWidget,
      );
    },
  );
}
