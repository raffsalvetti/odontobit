import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:odontobit/core/network/dio_client.dart';
import 'package:odontobit/core/session/inactivity_lock_controller.dart';
import 'package:odontobit/core/session/session_bootstrap_provider.dart';
import 'package:odontobit/core/storage/session_draft_storage.dart';
import 'package:odontobit/core/storage/session_id_storage.dart';
import 'package:odontobit/core/storage/session_storage_backend.dart';
import 'package:odontobit/core/time/clock.dart';

import '../../support/test_fixtures.dart';

void main() {
  test(
    'CA-15 — Interação do usuário antes do vencimento reinicia o temporizador de inatividade',
    () async {
      final clock = FakeClock(DateTime.utc(2026, 12, 18, 12));
      final rawStorage = InMemorySessionStorage();
      final draftStorage = ScopedSessionDraftStorage(rawStorage);
      const scope = DraftScope(tenantId: 'tenant-1', userId: 'user-A');

      draftStorage.saveDraft(
        scope: scope,
        draftKey: 'clinical-evolution',
        payload: '{"text":"Rascunho em andamento"}',
      );

      var locked = false;
      final controller = InactivityLockController(
        clock: clock,
        timeoutMinutes: 5,
        onLockTriggered: () {
          locked = true;
          draftStorage.clearForScope(scope);
        },
      );
      addTearDown(controller.dispose);

      clock.advance(const Duration(minutes: 4));
      controller.registerInteraction();
      clock.advance(const Duration(minutes: 3));

      final triggered = await controller.checkInactivity();

      expect(triggered, isFalse);
      expect(locked, isFalse);
      expect(controller.isLocked, isFalse);
      expect(
        draftStorage.readDraft(scope: scope, draftKey: 'clinical-evolution'),
        '{"text":"Rascunho em andamento"}',
      );
    },
  );

  test(
    'CA-23 — Logout explícito revoga sessão na API e limpa rascunhos; armazenamento local segrega chaves por tenant_id e user_id',
    () async {
      final clock = FakeClock(DateTime.utc(2026, 12, 18, 12));
      final rawStorage = InMemorySessionStorage();
      final authTokenMock = MockAuthTokenProvider();
      final authClientMock = MockAuthClient();

      final bootstrapUserA = buildSessionBootstrap(
        sessionId: 'sess-user-a',
        userId: 'user-A',
        userEmail: 'usera@clinica.test',
      );

      rawStorage.write(BrowserSessionIdStorage.storageKey, 'sess-user-a');
      when(
        () => authTokenMock.currentUserEmail,
      ).thenReturn('usera@clinica.test');
      when(
        () =>
            authTokenMock.getIdToken(forceRefresh: any(named: 'forceRefresh')),
      ).thenAnswer((_) async => 'token-user-a');
      when(authTokenMock.signOut).thenAnswer((_) async {});
      when(
        () => authClientMock.getAuthMe(
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
        ),
      ).thenAnswer((_) async => bootstrapUserA);
      when(
        () => authClientMock.deleteCurrentAuthSession(
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
        ),
      ).thenAnswer((_) async {});

      final container = ProviderContainer(
        overrides: <Override>[
          clockProvider.overrideWithValue(clock),
          rawSessionStorageProvider.overrideWithValue(rawStorage),
          authTokenProviderOverride(authTokenMock),
          authClientProvider.overrideWithValue(authClientMock),
        ],
      );
      addTearDown(container.dispose);

      final initialState = await container.read(
        sessionBootstrapProvider.future,
      );
      expect(initialState.isAuthenticated, isTrue);

      final draftStorage = container.read(sessionDraftStorageProvider);
      final sessionIdStorage = container.read(sessionIdStorageProvider);

      const scopeTenant1UserA = DraftScope(
        tenantId: 'tenant-1',
        userId: 'user-A',
      );
      const scopeTenant1UserB = DraftScope(
        tenantId: 'tenant-1',
        userId: 'user-B',
      );
      const scopeTenant2UserA = DraftScope(
        tenantId: 'tenant-2',
        userId: 'user-A',
      );

      draftStorage.saveDraft(
        scope: scopeTenant1UserA,
        draftKey: 'form-1',
        payload: 'segredo-tenant1-userA',
      );

      // Segregação estrita antes mesmo do logout: outro user ou outro tenant nunca lê o rascunho de (tenant-1, user-A)
      expect(
        draftStorage.readDraft(scope: scopeTenant1UserB, draftKey: 'form-1'),
        isNull,
      );
      expect(
        draftStorage.readDraft(scope: scopeTenant2UserA, draftKey: 'form-1'),
        isNull,
      );

      // Salva rascunho de outro par para validar que a segregação por escopo funciona nos dois sentidos
      draftStorage.saveDraft(
        scope: scopeTenant1UserB,
        draftKey: 'form-1',
        payload: 'segredo-tenant1-userB',
      );
      expect(
        draftStorage.readDraft(scope: scopeTenant1UserA, draftKey: 'form-1'),
        'segredo-tenant1-userA',
      );

      // Logout explícito do Usuário A
      await container.read(sessionBootstrapProvider.notifier).logout();

      verify(
        () => authClientMock.deleteCurrentAuthSession(
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
        ),
      ).called(1);
      verify(authTokenMock.signOut).called(1);
      expect(sessionIdStorage.readSessionId(), isNull);
      expect(
        draftStorage.readDraft(scope: scopeTenant1UserA, draftKey: 'form-1'),
        isNull,
      );

      final afterLogout = container.read(sessionBootstrapProvider).valueOrNull;
      expect(afterLogout?.isAuthenticated, isFalse);
    },
  );
}
