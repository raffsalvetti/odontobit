import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:odontobit/app/router/route_guard.dart';
import 'package:odontobit/app/router/route_paths.dart';
import 'package:odontobit/core/auth/permission_codes.dart';
import 'package:odontobit/core/modules/module_codes.dart';
import 'package:odontobit/core/network/api_exceptions.dart';
import 'package:odontobit/core/network/dio_client.dart';
import 'package:odontobit/core/session/inactivity_lock_controller.dart';
import 'package:odontobit/core/session/session_bootstrap_provider.dart';
import 'package:odontobit/core/session/session_state.dart';
import 'package:odontobit/core/storage/session_id_storage.dart';
import 'package:odontobit/core/storage/session_storage_backend.dart';
import 'package:odontobit/core/time/clock.dart';
import 'package:odontobit/core/widgets/permission_gate.dart';

import '../../support/test_fixtures.dart';

void main() {
  group('P0 — Sigilo clínico (hasClinicalSecrecyAccess, RouteGuard e UI)', () {
    test(
      'hasClinicalSecrecyAccess exige canViewClinicalData=true mesmo com wildcard *',
      () {
        expect(
          hasClinicalSecrecyAccess(
            canViewClinicalData: false,
            permissions: const <String>{'*'},
          ),
          isFalse,
        );
        expect(
          hasClinicalSecrecyAccess(
            canViewClinicalData: false,
            permissions: const <String>{'clinical:*'},
          ),
          isFalse,
        );
        expect(
          hasClinicalSecrecyAccess(
            canViewClinicalData: false,
            permissions: const <String>{PermissionCodes.clinicalEvolutionsView},
          ),
          isFalse,
        );
        expect(
          hasClinicalSecrecyAccess(
            canViewClinicalData: true,
            permissions: const <String>{
              PermissionCodes.patientsView,
              PermissionCodes.agendaView,
            },
          ),
          isFalse,
        );
        expect(
          hasClinicalSecrecyAccess(
            canViewClinicalData: true,
            permissions: const <String>{'clinical:*'},
          ),
          isTrue,
        );
        expect(
          hasClinicalSecrecyAccess(
            canViewClinicalData: true,
            permissions: const <String>{'*'},
          ),
          isTrue,
        );
      },
    );

    test(
      'resolveRouteRedirect bloqueia /prontuario quando canViewClinicalData=false mesmo com * ou clinical:evolutions:view',
      () {
        for (final perms in const <Set<String>>[
          <String>{'*'},
          <String>{PermissionCodes.clinicalEvolutionsView},
        ]) {
          final redirect = resolveRouteRedirect(
            RouteGuardInput(
              isAuthenticated: true,
              isLocked: false,
              tenantStatus: TenantStatus.active,
              passwordExpired: false,
              legalAcceptancePending: false,
              targetLocation: RoutePaths.clinical,
              enabledModules: const <String>{
                ModuleCodes.core,
                ModuleCodes.clinical,
              },
              permissions: perms,
            ),
          );

          expect(redirect, RoutePaths.dashboard);
        }
      },
    );

    testWidgets(
      'PermissionGate com requireClinicalAccess=true oculta filho com * quando canViewClinicalData=false e exibe quando true',
      (tester) async {
        Future<void> pumpGate({required bool canViewClinicalData}) async {
          final rawStorage = InMemorySessionStorage()
            ..write(BrowserSessionIdStorage.storageKey, 'sess-sec');
          final tokenProvider = MockAuthTokenProvider();
          final authClient = MockAuthClient();

          when(() => tokenProvider.currentUserEmail).thenReturn('u@clinica.br');
          when(
            () => tokenProvider.getIdToken(
              forceRefresh: any(named: 'forceRefresh'),
            ),
          ).thenAnswer((_) async => 'tok');
          when(
            () => authClient.getAuthMe(
              xSessionId: any(named: 'xSessionId'),
              xUnitId: any(named: 'xUnitId'),
            ),
          ).thenAnswer(
            (_) async => buildSessionBootstrap(
              sessionId: 'sess-sec',
              canViewClinicalData: canViewClinicalData,
              permissions: const <String>['*'],
            ),
          );

          final container = ProviderContainer(
            overrides: <Override>[
              rawSessionStorageProvider.overrideWithValue(rawStorage),
              authTokenProviderOverride(tokenProvider),
              authClientProvider.overrideWithValue(authClient),
            ],
          );
          addTearDown(container.dispose);

          await container.read(sessionBootstrapProvider.future);

          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: const MaterialApp(
                home: Scaffold(
                  body: PermissionGate(
                    permission: PermissionCodes.clinicalEvolutionsView,
                    requireClinicalAccess: true,
                    child: Text('Conteúdo clínico sigiloso'),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
        }

        await pumpGate(canViewClinicalData: false);
        expect(find.text('Conteúdo clínico sigiloso'), findsNothing);

        await pumpGate(canViewClinicalData: true);
        expect(find.text('Conteúdo clínico sigiloso'), findsOneWidget);
      },
    );
  });

  group('P2 — Resiliência de inatividade (RF-CLI-007)', () {
    test(
      'InactivityLockController com timeoutMinutes <= 0 permanece desabilitado sem disparar onLock',
      () async {
        for (final timeout in const <int>[0, -1]) {
          final clock = FakeClock(DateTime.utc(2026, 12, 18, 12));
          var triggered = false;
          final controller = InactivityLockController(
            clock: clock,
            timeoutMinutes: timeout,
            onLockTriggered: () {
              triggered = true;
            },
          );
          addTearDown(controller.dispose);

          expect(controller.isEnabled, isFalse);
          controller.start();
          clock.advance(const Duration(hours: 8));
          final locked = await controller.checkInactivity();

          expect(locked, isFalse);
          expect(triggered, isFalse);
          expect(controller.isLocked, isFalse);
        }
      },
    );

    test(
      'lockByInactivity tolera 401 SESSION_REVOKED sem transicionar sessão para unauthenticated nem chamar signOut',
      () async {
        final clock = FakeClock(DateTime.utc(2026, 12, 18, 12));
        final rawStorage = InMemorySessionStorage()
          ..write(BrowserSessionIdStorage.storageKey, 'sess-lock-401');
        final authTokenMock = MockAuthTokenProvider();
        final authClientMock = MockAuthClient();

        final bootstrap = buildSessionBootstrap(sessionId: 'sess-lock-401');

        when(
          () => authTokenMock.currentUserEmail,
        ).thenReturn(bootstrap.user.email);
        when(
          () => authTokenMock.getIdToken(
            forceRefresh: any(named: 'forceRefresh'),
          ),
        ).thenAnswer((_) async => 'token-valido');
        when(authTokenMock.signOut).thenAnswer((_) async {});
        when(
          () => authClientMock.getAuthMe(
            xSessionId: any(named: 'xSessionId'),
            xUnitId: any(named: 'xUnitId'),
          ),
        ).thenAnswer((_) async => bootstrap);

        final container = ProviderContainer(
          overrides: <Override>[
            clockProvider.overrideWithValue(clock),
            rawSessionStorageProvider.overrideWithValue(rawStorage),
            authTokenProviderOverride(authTokenMock),
            authClientProvider.overrideWithValue(authClientMock),
          ],
        );
        addTearDown(container.dispose);

        await container.read(sessionBootstrapProvider.future);

        when(
          () => authClientMock.deleteCurrentAuthSession(
            xSessionId: any(named: 'xSessionId'),
            xUnitId: any(named: 'xUnitId'),
          ),
        ).thenAnswer((_) async {
          await container
              .read(sessionBootstrapProvider.notifier)
              .handleApiGateError(
                const SessionRevokedException(
                  statusCode: 401,
                  code: ApiErrorCodes.sessionRevoked,
                  title: 'Sessão revogada',
                  detail: 'Sessão já expirada por inatividade.',
                  requestId: 'req-lock-401',
                ),
              );
          throw buildProblemDioException(
            statusCode: 401,
            code: ApiErrorCodes.sessionRevoked,
            path: '/api/v1/auth/sessions/current',
          );
        });

        await container
            .read(sessionBootstrapProvider.notifier)
            .lockByInactivity();

        final state = container.read(sessionBootstrapProvider).valueOrNull;
        expect(state?.isAuthenticated, isTrue);
        expect(state?.isLocked, isTrue);
        expect(
          container.read(sessionIdStorageProvider).readSessionId(),
          isNull,
        );
        verifyNever(authTokenMock.signOut);
      },
    );
  });
}
