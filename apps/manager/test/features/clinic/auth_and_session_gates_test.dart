import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:odontobit/app/keys/widget_keys.dart';
import 'package:odontobit/app/router/app_router.dart';
import 'package:odontobit/app/router/route_paths.dart';
import 'package:odontobit/core/auth/permission_codes.dart';
import 'package:odontobit/core/network/api_exceptions.dart';
import 'package:odontobit/core/session/session_bootstrap_provider.dart';
import 'package:odontobit/core/storage/session_draft_storage.dart';
import 'package:odontobit/core/storage/session_id_storage.dart';
import 'package:odontobit/generated/api/export.dart';
import 'package:odontobit/generated/l10n/app_localizations.dart';

import '../../support/test_fixtures.dart';

void main() {
  setUpAll(() {
    registerFallbackValue(const UpdatePasswordHttpInputBody(newPassword: ''));
    registerFallbackValue(
      const RecordLegalAcceptancesHttpInputBody(
        documents: <AcceptLegalDocumentInput>[],
      ),
    );
    registerFallbackValue(DocumentType.termsOfUse);
  });

  testWidgets(
    'CA-01 — Login autenticado executa bootstrap da sessão e renderiza o shell modular',
    (tester) async {
      final tokenProvider = MockAuthTokenProvider();
      final authClient = MockAuthClient();

      final bootstrap = buildSessionBootstrap();

      when(
        () => tokenProvider.signInWithEmailAndPassword(
          email: 'admin@clinica.test',
          password: 'SenhaValida!2026',
        ),
      ).thenAnswer((_) async {});
      when(
        () => authClient.createAuthSession(xUnitId: any(named: 'xUnitId')),
      ).thenAnswer((_) async => bootstrap);

      final harness = await pumpTestOdontoBitApp(
        tester,
        authTokenProvider: tokenProvider,
        authClient: authClient,
      );

      expect(find.byKey(AppWidgetKeys.loginScreen), findsOneWidget);

      await tester.enterText(
        find.byKey(AppWidgetKeys.loginEmailField),
        'admin@clinica.test',
      );
      await tester.enterText(
        find.byKey(AppWidgetKeys.loginPasswordField),
        'SenhaValida!2026',
      );
      await tester.tap(find.byKey(AppWidgetKeys.loginSubmitButton));
      await tester.pumpAndSettle();

      final sessionState = harness.container
          .read(sessionBootstrapProvider)
          .valueOrNull;
      expect(sessionState?.isAuthenticated, isTrue);
      expect(sessionState?.bootstrap?.sessionId, 'sess-01');
      expect(
        harness.container.read(sessionIdStorageProvider).readSessionId(),
        'sess-01',
      );
      expect(find.byKey(AppWidgetKeys.appShell), findsOneWidget);
      expect(find.byKey(AppWidgetKeys.dashboardScreen), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(AppWidgetKeys.shellAppBarClinicTitle),
          matching: find.textContaining('Clínica Aurora'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'CA-03 — Bootstrap rejeitado com 403 EMAIL_NOT_VERIFIED impede entrada no shell',
    (tester) async {
      final tokenProvider = MockAuthTokenProvider();
      final authClient = MockAuthClient();

      when(
        () => tokenProvider.signInWithEmailAndPassword(
          email: 'nao-verificado@clinica.test',
          password: 'SenhaValida!2026',
        ),
      ).thenAnswer((_) async {});

      final problemError = buildProblemDioException(
        statusCode: 403,
        code: ApiErrorCodes.emailNotVerified,
        title: 'E-mail não verificado',
        detail: 'Confirme seu e-mail antes de acessar.',
      );
      when(
        () => authClient.createAuthSession(xUnitId: any(named: 'xUnitId')),
      ).thenThrow(
        DioException(
          requestOptions: problemError.requestOptions,
          response: problemError.response,
          type: DioExceptionType.badResponse,
          error: const EmailNotVerifiedException(
            statusCode: 403,
            code: ApiErrorCodes.emailNotVerified,
            title: 'E-mail não verificado',
            detail: 'Confirme seu e-mail antes de acessar.',
            requestId: 'req-ca-03',
          ),
        ),
      );

      await pumpTestOdontoBitApp(
        tester,
        authTokenProvider: tokenProvider,
        authClient: authClient,
      );

      final l10n = AppLocalizations.of(
        tester.element(find.byKey(AppWidgetKeys.loginScreen)),
      );

      await tester.enterText(
        find.byKey(AppWidgetKeys.loginEmailField),
        'nao-verificado@clinica.test',
      );
      await tester.enterText(
        find.byKey(AppWidgetKeys.loginPasswordField),
        'SenhaValida!2026',
      );
      await tester.tap(find.byKey(AppWidgetKeys.loginSubmitButton));
      await tester.pumpAndSettle();

      expect(find.byKey(AppWidgetKeys.appShell), findsNothing);
      expect(find.byKey(AppWidgetKeys.loginScreen), findsOneWidget);
      expect(find.byKey(AppWidgetKeys.loginErrorBanner), findsOneWidget);
      expect(find.text(l10n.errorEmailNotVerified), findsOneWidget);
    },
  );

  testWidgets(
    'CA-06 — 403 PASSWORD_EXPIRED bloqueia o shell e redireciona para troca obrigatória de senha',
    (tester) async {
      final bootstrap = buildSessionBootstrap();
      final harness = await pumpTestOdontoBitApp(
        tester,
        initialAuthenticatedBootstrap: bootstrap,
      );

      expect(find.byKey(AppWidgetKeys.dashboardScreen), findsOneWidget);

      await harness.container
          .read(sessionBootstrapProvider.notifier)
          .handleApiGateError(
            const PasswordExpiredException(
              statusCode: 403,
              code: ApiErrorCodes.passwordExpired,
              title: 'Senha expirada',
              detail: 'Defina uma nova senha.',
              requestId: 'req-ca-06',
            ),
          );
      await tester.pumpAndSettle();

      expect(find.byKey(AppWidgetKeys.changePasswordScreen), findsOneWidget);
      expect(find.byKey(AppWidgetKeys.appShell), findsNothing);

      // Tentativa de contornar via URL direta para /pacientes volta para /auth/change-password
      harness.container.read(appRouterProvider).go(RoutePaths.patients);
      await tester.pumpAndSettle();

      expect(find.byKey(AppWidgetKeys.changePasswordScreen), findsOneWidget);
      expect(
        find.byKey(AppWidgetKeys.changePasswordLogoutButton),
        findsOneWidget,
      );
      expect(find.byKey(AppWidgetKeys.patientsScreen), findsNothing);
      expect(find.byKey(AppWidgetKeys.appShell), findsNothing);
    },
  );

  testWidgets(
    'CA-07 — Conclusão da troca obrigatória de senha consome PUT /api/v1/auth/password, reautentica no IdP e libera o shell',
    (tester) async {
      final expiredBootstrap = buildSessionBootstrap(passwordExpired: true);
      final activeBootstrap = buildSessionBootstrap();

      final tokenProvider = MockAuthTokenProvider();
      final authClient = MockAuthClient();

      when(
        () => authClient.updateAuthPassword(
          body: any(named: 'body'),
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
        ),
      ).thenAnswer((_) async {});
      when(
        () => tokenProvider.signInWithEmailAndPassword(
          email: 'admin@clinica.test',
          password: 'NovaSenhaForte!2026',
        ),
      ).thenAnswer((_) async {});

      final harness = await pumpTestOdontoBitApp(
        tester,
        initialAuthenticatedBootstrap: expiredBootstrap,
        authTokenProvider: tokenProvider,
        authClient: authClient,
      );

      expect(find.byKey(AppWidgetKeys.changePasswordScreen), findsOneWidget);

      // Próximo GET /api/v1/auth/me após troca retorna senha sem pendência
      when(
        () => authClient.getAuthMe(
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
        ),
      ).thenAnswer((_) async => activeBootstrap);

      await tester.enterText(
        find.byKey(AppWidgetKeys.changePasswordNewField),
        'NovaSenhaForte!2026',
      );
      await tester.enterText(
        find.byKey(AppWidgetKeys.changePasswordConfirmField),
        'NovaSenhaForte!2026',
      );
      await tester.tap(find.byKey(AppWidgetKeys.changePasswordSubmitButton));
      await tester.pumpAndSettle();

      verify(
        () => authClient.updateAuthPassword(
          body: const UpdatePasswordHttpInputBody(
            newPassword: 'NovaSenhaForte!2026',
          ),
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
        ),
      ).called(1);
      verify(
        () => tokenProvider.signInWithEmailAndPassword(
          email: 'admin@clinica.test',
          password: 'NovaSenhaForte!2026',
        ),
      ).called(1);
      expect(
        harness.container.read(sessionIdStorageProvider).readSessionId(),
        'sess-01',
      );
      expect(find.byKey(AppWidgetKeys.dashboardScreen), findsOneWidget);
      expect(find.byKey(AppWidgetKeys.appShell), findsOneWidget);
    },
  );

  group(
    'CA-08 — Tela de bloqueio LEGAL_ACCEPTANCE_REQUIRED adapta ações ao perfil do usuário',
    () {
      const pendingTerms = LegalDocumentSpec(
        documentType: 'TERMS_OF_USE',
        documentVersion: '2026-01',
        documentSha256:
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
        contentUrl: '/public/v1/legal/documents/TERMS_OF_USE/2026-01',
      );
      const pendingDpa = LegalDocumentSpec(
        documentType: 'DPA',
        documentVersion: '2026-01',
        documentSha256:
            'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb',
        contentUrl: '/public/v1/legal/documents/DPA/2026-01',
      );

      testWidgets(
        'CA-08 — Administrador (core:clinic:configure) visualiza formulário de aceite e documentos oficiais',
        (tester) async {
          final clinicClient = MockClinicClient();
          final publicClient = MockPublicClient();

          when(
            () => clinicClient.listClinicLegalAcceptances(
              xSessionId: any(named: 'xSessionId'),
              xUnitId: any(named: 'xUnitId'),
            ),
          ).thenAnswer(
            (_) async => const LegalAcceptancesView(
              currentDocuments: <LegalDocumentSpec>[pendingTerms, pendingDpa],
              history: <LegalAcceptanceRecord>[],
              pendingDocuments: <LegalDocumentSpec>[pendingTerms, pendingDpa],
            ),
          );
          when(
            () => publicClient.getPublicLegalDocument(
              documentType: DocumentType.termsOfUse,
              version: '2026-01',
            ),
          ).thenAnswer(
            (_) async => const PublicLegalDocumentHttpOutputBody(
              contentMarkdown: '# Termos de Uso Oficiais',
              documentSha256:
                  'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
              documentType: 'TERMS_OF_USE',
              documentVersion: '2026-01',
              title: 'Termos de Uso',
            ),
          );
          when(
            () => publicClient.getPublicLegalDocument(
              documentType: DocumentType.dpa,
              version: '2026-01',
            ),
          ).thenAnswer(
            (_) async => const PublicLegalDocumentHttpOutputBody(
              contentMarkdown: '# Acordo DPA Oficial',
              documentSha256:
                  'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb',
              documentType: 'DPA',
              documentVersion: '2026-01',
              title: 'DPA',
            ),
          );

          final adminBootstrap = buildSessionBootstrap(
            pendingLegalAcceptances: const <LegalDocumentSpec>[
              pendingTerms,
              pendingDpa,
            ],
            permissions: const <String>[
              PermissionCodes.clinicView,
              PermissionCodes.clinicConfigure,
            ],
          );

          await pumpTestOdontoBitApp(
            tester,
            initialAuthenticatedBootstrap: adminBootstrap,
            clinicClient: clinicClient,
            publicClient: publicClient,
          );

          expect(
            find.byKey(AppWidgetKeys.legalAcceptanceScreen),
            findsOneWidget,
          );
          expect(
            find.byKey(AppWidgetKeys.legalAcceptanceLogoutButton),
            findsOneWidget,
          );
          expect(find.byKey(AppWidgetKeys.legalAcceptanceForm), findsOneWidget);
          expect(
            find.byKey(AppWidgetKeys.legalAcceptanceNonAdminNotice),
            findsNothing,
          );
          verify(
            () => clinicClient.listClinicLegalAcceptances(
              xSessionId: any(named: 'xSessionId'),
              xUnitId: any(named: 'xUnitId'),
            ),
          ).called(1);
          verify(
            () => publicClient.getPublicLegalDocument(
              documentType: DocumentType.termsOfUse,
              version: '2026-01',
            ),
          ).called(1);
        },
      );

      testWidgets(
        'CA-08 — Recepcionista sem core:clinic:configure/view vê aviso bloqueante sem formulário e sem disparar GET 403',
        (tester) async {
          final clinicClient = MockClinicClient();
          final publicClient = MockPublicClient();

          final receptionistBootstrap = buildSessionBootstrap(
            pendingLegalAcceptances: const <LegalDocumentSpec>[pendingTerms],
            roleCode: 'RECEPTIONIST',
            roleName: 'Recepcionista',
            canViewClinicalData: false,
            isDentist: false,
            permissions: const <String>[
              PermissionCodes.patientsView,
              PermissionCodes.agendaView,
            ],
          );

          await pumpTestOdontoBitApp(
            tester,
            initialAuthenticatedBootstrap: receptionistBootstrap,
            clinicClient: clinicClient,
            publicClient: publicClient,
          );

          expect(
            find.byKey(AppWidgetKeys.legalAcceptanceScreen),
            findsOneWidget,
          );
          expect(
            find.byKey(AppWidgetKeys.legalAcceptanceLogoutButton),
            findsOneWidget,
          );
          expect(find.byKey(AppWidgetKeys.legalAcceptanceForm), findsNothing);
          expect(
            find.byKey(AppWidgetKeys.legalAcceptanceNonAdminNotice),
            findsOneWidget,
          );
          verifyNever(
            () => clinicClient.listClinicLegalAcceptances(
              xSessionId: any(named: 'xSessionId'),
              xUnitId: any(named: 'xUnitId'),
            ),
          );
        },
      );
    },
  );

  testWidgets(
    'CA-09 — Aceite de Termos/DPA pelo Administrador envia POST /api/v1/clinic/legal-acceptances e libera o shell',
    (tester) async {
      const pendingTerms = LegalDocumentSpec(
        documentType: 'TERMS_OF_USE',
        documentVersion: '2026-01',
        documentSha256:
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
        contentUrl: '/public/v1/legal/documents/TERMS_OF_USE/2026-01',
      );

      final authClient = MockAuthClient();
      final clinicClient = MockClinicClient();
      final publicClient = MockPublicClient();

      when(
        () => clinicClient.listClinicLegalAcceptances(
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
        ),
      ).thenAnswer(
        (_) async => const LegalAcceptancesView(
          currentDocuments: <LegalDocumentSpec>[pendingTerms],
          history: <LegalAcceptanceRecord>[],
          pendingDocuments: <LegalDocumentSpec>[pendingTerms],
        ),
      );
      when(
        () => publicClient.getPublicLegalDocument(
          documentType: DocumentType.termsOfUse,
          version: '2026-01',
        ),
      ).thenAnswer(
        (_) async => const PublicLegalDocumentHttpOutputBody(
          contentMarkdown: '# Termos de Uso 2026',
          documentSha256:
              'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
          documentType: 'TERMS_OF_USE',
          documentVersion: '2026-01',
          title: 'Termos de Uso',
        ),
      );
      when(
        () => clinicClient.recordClinicLegalAcceptances(
          body: any(named: 'body'),
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
        ),
      ).thenAnswer(
        (_) async => RecordLegalAcceptancesResult(
          accepted: <LegalAcceptanceRecord>[
            LegalAcceptanceRecord(
              acceptedAt: DateTime.utc(2026, 12, 18, 12),
              acceptedByUserId: 'user-1',
              documentSha256: pendingTerms.documentSha256,
              documentType: 'TERMS_OF_USE',
              documentVersion: '2026-01',
              id: 'acc-1',
            ),
          ],
          pendingDocuments: const <LegalDocumentSpec>[],
        ),
      );

      final pendingBootstrap = buildSessionBootstrap(
        pendingLegalAcceptances: const <LegalDocumentSpec>[pendingTerms],
      );
      final acceptedBootstrap = buildSessionBootstrap();

      await pumpTestOdontoBitApp(
        tester,
        initialAuthenticatedBootstrap: pendingBootstrap,
        authClient: authClient,
        clinicClient: clinicClient,
        publicClient: publicClient,
      );

      expect(find.byKey(AppWidgetKeys.legalAcceptanceForm), findsOneWidget);

      when(
        () => authClient.getAuthMe(
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
        ),
      ).thenAnswer((_) async => acceptedBootstrap);

      await tester.tap(find.byKey(AppWidgetKeys.legalAcceptanceCheckbox));
      await tester.pump();
      await tester.tap(find.byKey(AppWidgetKeys.legalAcceptanceSubmitButton));
      await tester.pumpAndSettle();

      verify(
        () => clinicClient.recordClinicLegalAcceptances(
          body: const RecordLegalAcceptancesHttpInputBody(
            documents: <AcceptLegalDocumentInput>[
              AcceptLegalDocumentInput(
                documentSha256:
                    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
                documentType: AcceptLegalDocumentInputDocumentType.termsOfUse,
                documentVersion: '2026-01',
              ),
            ],
          ),
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
        ),
      ).called(1);
      expect(find.byKey(AppWidgetKeys.dashboardScreen), findsOneWidget);
      expect(find.byKey(AppWidgetKeys.appShell), findsOneWidget);
    },
  );

  group(
    'CA-10 — Tenant em SUSPENDED ou PENDING_PAYMENT bloqueia acesso ao shell operacional',
    () {
      for (final status in const <String>['SUSPENDED', 'PENDING_PAYMENT']) {
        testWidgets(
          'CA-10 — tenant_status = $status redireciona para /suspended sem menus operacionais',
          (tester) async {
            final bootstrap = buildSessionBootstrap(tenantStatus: status);

            await pumpTestOdontoBitApp(
              tester,
              initialAuthenticatedBootstrap: bootstrap,
            );

            expect(find.byKey(AppWidgetKeys.suspendedScreen), findsOneWidget);
            expect(find.byKey(AppWidgetKeys.appShell), findsNothing);
            expect(find.byType(NavigationRail), findsNothing);
            expect(find.byType(Drawer), findsNothing);
            expect(find.byKey(AppWidgetKeys.navItemPatients), findsNothing);
          },
        );
      }
    },
  );

  testWidgets(
    'CA-11 — Modo READ_ONLY exibe banner persistente, desabilita mutações e preserva leituras e exportação legal',
    (tester) async {
      final activeBootstrap = buildSessionBootstrap();
      final harness = await pumpTestOdontoBitApp(
        tester,
        initialAuthenticatedBootstrap: activeBootstrap,
      );

      await harness.container
          .read(sessionBootstrapProvider.notifier)
          .handleApiGateError(
            const TenantReadOnlyException(
              statusCode: 403,
              code: ApiErrorCodes.tenantReadOnly,
              title: 'Modo somente leitura',
              detail: 'Assinatura em modo somente leitura.',
              requestId: 'req-ca-11',
            ),
          );
      await tester.pumpAndSettle();

      final l10n = AppLocalizations.of(
        tester.element(find.byKey(AppWidgetKeys.appShell)),
      );

      expect(find.byKey(AppWidgetKeys.bannerReadOnly), findsOneWidget);
      expect(find.text(l10n.readOnlyBannerMessage), findsOneWidget);

      final mutateButton = tester.widget<ButtonStyleButton>(
        find.byKey(AppWidgetKeys.dashboardMutateActionButton),
      );
      expect(mutateButton.onPressed, isNull);

      final readButton = tester.widget<ButtonStyleButton>(
        find.byKey(AppWidgetKeys.dashboardReadActionButton),
      );
      expect(readButton.onPressed, isNotNull);

      final legalExportButton = tester.widget<ButtonStyleButton>(
        find.byKey(AppWidgetKeys.dashboardLegalExportActionButton),
      );
      expect(legalExportButton.onPressed, isNotNull);

      // Navegação direta para /exports/legal continua acessível e habilitada em READ_ONLY
      harness.container.read(appRouterProvider).go(RoutePaths.legalExports);
      await tester.pumpAndSettle();

      expect(find.byKey(AppWidgetKeys.legalExportsScreen), findsOneWidget);
      final triggerButton = tester.widget<ButtonStyleButton>(
        find.byKey(AppWidgetKeys.legalExportsTriggerButton),
      );
      expect(triggerButton.onPressed, isNotNull);
    },
  );

  testWidgets(
    'CA-12 — Modo GRACE_PERIOD exibe banner persistente de carência mantendo escrita habilitada',
    (tester) async {
      final graceBootstrap = buildSessionBootstrap(
        tenantStatus: 'GRACE_PERIOD',
      );
      await pumpTestOdontoBitApp(
        tester,
        initialAuthenticatedBootstrap: graceBootstrap,
      );

      final l10n = AppLocalizations.of(
        tester.element(find.byKey(AppWidgetKeys.appShell)),
      );

      expect(find.byKey(AppWidgetKeys.bannerGracePeriod), findsOneWidget);
      expect(find.text(l10n.gracePeriodBannerMessage), findsOneWidget);

      final readButton = tester.widget<ButtonStyleButton>(
        find.byKey(AppWidgetKeys.dashboardReadActionButton),
      );
      expect(readButton.onPressed, isNotNull);

      final mutateButton = tester.widget<ButtonStyleButton>(
        find.byKey(AppWidgetKeys.dashboardMutateActionButton),
      );
      expect(mutateButton.onPressed, isNotNull);
    },
  );

  testWidgets(
    'CA-14 — Inatividade acima do timeout configurado bloqueia a tela e apaga rascunhos locais',
    (tester) async {
      final bootstrap = buildSessionBootstrap(inactivityTimeoutMin: 5);
      final harness = await pumpTestOdontoBitApp(
        tester,
        initialAuthenticatedBootstrap: bootstrap,
      );

      const scope = DraftScope(tenantId: 'tenant-1', userId: 'user-1');
      final draftStorage = harness.container.read(sessionDraftStorageProvider);
      draftStorage.saveDraft(
        scope: scope,
        draftKey: 'evolution-draft',
        payload: 'texto clínico sensível',
      );
      expect(
        draftStorage.readDraft(scope: scope, draftKey: 'evolution-draft'),
        isNotNull,
      );

      // Avança relógio de teste 5 minutos sem interação do usuário e permite disparo do verificador
      harness.clock.advance(const Duration(minutes: 5));
      await tester.pump(const Duration(seconds: 31));
      await tester.pumpAndSettle();

      expect(
        draftStorage.readDraft(scope: scope, draftKey: 'evolution-draft'),
        isNull,
      );
      expect(find.byKey(AppWidgetKeys.appShell), findsNothing);
      expect(find.byKey(AppWidgetKeys.lockedScreen), findsOneWidget);
      expect(find.byKey(AppWidgetKeys.lockedReauthButton), findsOneWidget);
      expect(find.byKey(AppWidgetKeys.lockedLogoutButton), findsOneWidget);
    },
  );

  testWidgets(
    'CA-24 — Retomada a partir de /locked exige reautenticação no IdP e novo bootstrap POST /api/v1/auth/sessions',
    (tester) async {
      final oldBootstrap = buildSessionBootstrap(
        sessionId: 'sess-old',
        inactivityTimeoutMin: 5,
      );
      final newBootstrap = buildSessionBootstrap(
        sessionId: 'sess-new',
        inactivityTimeoutMin: 5,
      );

      final tokenProvider = MockAuthTokenProvider();
      final authClient = MockAuthClient();

      when(
        () => tokenProvider.signInWithEmailAndPassword(
          email: 'admin@clinica.test',
          password: 'SenhaValida!2026',
        ),
      ).thenAnswer((_) async {});
      when(
        () => authClient.createAuthSession(xUnitId: any(named: 'xUnitId')),
      ).thenAnswer((_) async => newBootstrap);

      final harness = await pumpTestOdontoBitApp(
        tester,
        initialAuthenticatedBootstrap: oldBootstrap,
        authTokenProvider: tokenProvider,
        authClient: authClient,
      );

      // Bloqueia a sessão retendo em /locked com sess-old expirada
      await harness.container
          .read(sessionBootstrapProvider.notifier)
          .lockByInactivity();
      await tester.pumpAndSettle();

      expect(find.byKey(AppWidgetKeys.lockedScreen), findsOneWidget);

      await tester.enterText(
        find.byKey(AppWidgetKeys.lockedEmailField),
        'admin@clinica.test',
      );
      await tester.enterText(
        find.byKey(AppWidgetKeys.lockedPasswordField),
        'SenhaValida!2026',
      );
      await tester.tap(find.byKey(AppWidgetKeys.lockedReauthButton));
      await tester.pumpAndSettle();

      verify(
        () => tokenProvider.signInWithEmailAndPassword(
          email: 'admin@clinica.test',
          password: 'SenhaValida!2026',
        ),
      ).called(1);
      verify(
        () => authClient.createAuthSession(xUnitId: any(named: 'xUnitId')),
      ).called(1);

      final currentSessionId = harness.container
          .read(sessionIdStorageProvider)
          .readSessionId();
      expect(currentSessionId, 'sess-new');
      expect(currentSessionId, isNot('sess-old'));
      expect(find.byKey(AppWidgetKeys.appShell), findsOneWidget);
      expect(find.byKey(AppWidgetKeys.dashboardScreen), findsOneWidget);
    },
  );
}
