import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:odontobit/core/auth/auth_token_provider.dart';
import 'package:odontobit/core/auth/permission_codes.dart';
import 'package:odontobit/core/config/app_config.dart';
import 'package:odontobit/core/network/dio_client.dart';
import 'package:odontobit/core/session/session_bootstrap_provider.dart';
import 'package:odontobit/core/storage/session_id_storage.dart';
import 'package:odontobit/core/storage/session_storage_backend.dart';
import 'package:odontobit/core/time/clock.dart';
import 'package:odontobit/features/clinic/localization/clinic_localization_controller.dart';
import 'package:odontobit/generated/api/export.dart';

import '../../support/test_fixtures.dart';

ClinicLocalizationDto _buildLocalizationDto({
  required String unitId,
  required int version,
  required String countryCode,
  required String locale,
  required String currencyCode,
  required String timezone,
  String dataRegion = 'southamerica-east1',
  bool isGenericFallback = false,
}) {
  return ClinicLocalizationDto(
    activePack: ActiveLocalizationPackDto(
      countryCode: isGenericFallback ? 'GENERIC' : countryCode,
      isGenericFallback: isGenericFallback,
      moduleCode: isGenericFallback ? '' : 'MOD-LOC-$countryCode',
    ),
    availablePackages: const <AvailableLocalizationPackageDto>[
      AvailableLocalizationPackageDto(
        countryCode: 'GENERIC',
        defaultCurrency: 'USD',
        defaultLocale: 'en',
        defaultTimezone: 'UTC',
        includedInPlan: true,
        isGenericFallback: true,
        moduleCode: '',
        supportedLocales: <String>['en'],
      ),
    ],
    countryCode: countryCode,
    currencyCode: currencyCode,
    dataRegion: dataRegion,
    effectiveUiLocale: locale,
    locale: locale,
    localization: buildLocalizationMetadata(
      countryCode: isGenericFallback ? 'GENERIC' : countryCode,
      moduleCode: isGenericFallback ? '' : 'MOD-LOC-$countryCode',
      isGenericFallback: isGenericFallback,
      locale: locale,
      currencyCode: currencyCode,
      defaultTimezone: timezone,
    ),
    timezone: timezone,
    unitId: unitId,
    userPreferredLocale: null,
    version: version,
  );
}

ProviderContainer _createTestContainer({
  required SessionBootstrap initialBootstrap,
  required MockAuthTokenProvider authToken,
  required MockAuthClient authClient,
  required MockClinicClient clinicClient,
  required InMemorySessionStorage storage,
}) {
  final clock = FakeClock(DateTime.utc(2026, 12, 18, 12));
  storage.write(BrowserSessionIdStorage.storageKey, initialBootstrap.sessionId);

  when(
    () => authToken.getIdToken(forceRefresh: any(named: 'forceRefresh')),
  ).thenAnswer((_) async => 'valid-token');
  when(authToken.getTokenSnapshot).thenAnswer(
    (_) async => AuthTokenSnapshot(
      token: 'valid-token',
      expiresAtUtc: clock.nowUtc().add(const Duration(minutes: 45)),
    ),
  );
  when(authToken.signOut).thenAnswer((_) async {});
  when(
    () => authClient.getAuthMe(
      xSessionId: any(named: 'xSessionId'),
      xUnitId: any(named: 'xUnitId'),
    ),
  ).thenAnswer((_) async => initialBootstrap);
  when(
    () => authClient.deleteCurrentAuthSession(
      xSessionId: any(named: 'xSessionId'),
      xUnitId: any(named: 'xUnitId'),
    ),
  ).thenAnswer((_) async {});

  const config = AppConfig(
    apiBaseUrl: 'http://localhost:8080',
    useFirebaseEmulator: true,
    firebaseProjectId: 'demo-odontobit',
  );

  return ProviderContainer(
    overrides: <Override>[
      appConfigProvider.overrideWithValue(config),
      clockProvider.overrideWithValue(clock),
      rawSessionStorageProvider.overrideWithValue(storage),
      authTokenProviderOverride(authToken),
      authClientProvider.overrideWithValue(authClient),
      clinicClientProvider.overrideWithValue(clinicClient),
    ],
  );
}

void main() {
  setUpAll(() {
    registerFallbackValue(
      const UpdateClinicLocalizationHttpInputBody(
        confirmImpact: true,
        countryCode: 'BO',
        currencyCode: 'BOB',
        locale: 'es-BO',
        timezone: 'America/La_Paz',
      ),
    );
  });

  test(
    'P1 — Logout descarta ClinicLocalizationDto da memória e novo login/unidade/permissão recarrega contexto isolado',
    () async {
      final tenantABootstrap = buildSessionBootstrap(
        sessionId: 'sess-A',
        tenantId: 'tenant-A',
        userId: 'user-A',
        unitId: 'unit-A',
      );
      final tenantBBootstrap = buildSessionBootstrap(
        sessionId: 'sess-B',
        tenantId: 'tenant-B',
        userId: 'user-B',
        unitId: 'unit-B',
        countryCode: 'BO',
        locale: 'es-BO',
        effectiveUiLocale: 'es-BO',
        currencyCode: 'BOB',
        timezone: 'America/La_Paz',
        isGenericFallback: true,
        localizationModuleCode: '',
      );
      final tenantBUnit2Bootstrap = buildSessionBootstrap(
        sessionId: 'sess-B',
        tenantId: 'tenant-B',
        userId: 'user-B',
        unitId: 'unit-B2',
      );
      final restrictedUserBootstrap = buildSessionBootstrap(
        sessionId: 'sess-R',
        tenantId: 'tenant-A',
        userId: 'user-R',
        unitId: 'unit-A',
        roleCode: 'AUXILIAR_SEM_CLINIC_VIEW',
        permissions: const <String>[PermissionCodes.patientsView],
      );

      final dtoA = _buildLocalizationDto(
        unitId: 'unit-A',
        version: 1,
        countryCode: 'BR',
        locale: 'pt-BR',
        currencyCode: 'BRL',
        timezone: 'America/Sao_Paulo',
      );
      final dtoB = _buildLocalizationDto(
        unitId: 'unit-B',
        version: 3,
        countryCode: 'BO',
        locale: 'es-BO',
        currencyCode: 'BOB',
        timezone: 'America/La_Paz',
        dataRegion: 'us-central1',
        isGenericFallback: true,
      );
      final dtoBUnit2 = _buildLocalizationDto(
        unitId: 'unit-B2',
        version: 5,
        countryCode: 'BR',
        locale: 'pt-BR',
        currencyCode: 'BRL',
        timezone: 'America/Sao_Paulo',
        dataRegion: 'us-central1',
      );

      final authToken = MockAuthTokenProvider();
      final authClient = MockAuthClient();
      final clinicClient = MockClinicClient();
      final storage = InMemorySessionStorage();

      when(
        () => clinicClient.getClinicLocalization(
          xSessionId: any(named: 'xSessionId'),
          xUnitId: 'unit-A',
        ),
      ).thenAnswer((_) async => dtoA);
      when(
        () => clinicClient.getClinicLocalization(
          xSessionId: any(named: 'xSessionId'),
          xUnitId: 'unit-B',
        ),
      ).thenAnswer((_) async => dtoB);
      when(
        () => clinicClient.getClinicLocalization(
          xSessionId: any(named: 'xSessionId'),
          xUnitId: 'unit-B2',
        ),
      ).thenAnswer((_) async => dtoBUnit2);

      final container = _createTestContainer(
        initialBootstrap: tenantABootstrap,
        authToken: authToken,
        authClient: authClient,
        clinicClient: clinicClient,
        storage: storage,
      );
      addTearDown(container.dispose);

      // Mantém listener ativo durante o ciclo de vida, como na UI
      final sub = container.listen(
        clinicLocalizationControllerProvider,
        (_, _) {},
      );
      addTearDown(sub.close);

      await container.read(sessionBootstrapProvider.future);
      final initialState = await container.read(
        clinicLocalizationControllerProvider.future,
      );
      expect(initialState.data?.unitId, 'unit-A');
      expect(initialState.data?.countryCode, 'BR');

      // 1. Logout limpa imediatamente o DTO em memória (PC compartilhado)
      await container.read(sessionBootstrapProvider.notifier).logout();
      final afterLogout = await container.read(
        clinicLocalizationControllerProvider.future,
      );
      expect(afterLogout.data, isNull);

      // 2. Login de usuário sem core:clinic:view não vaza dados antigos nem dispara GET
      when(
        () => authToken.signInWithEmailAndPassword(
          email: 'aux@clinica.test',
          password: 'secret',
        ),
      ).thenAnswer((_) async {});
      when(
        () => authClient.createAuthSession(xUnitId: any(named: 'xUnitId')),
      ).thenAnswer((_) async => restrictedUserBootstrap);

      await container
          .read(sessionBootstrapProvider.notifier)
          .signInAndBootstrap(email: 'aux@clinica.test', password: 'secret');
      final restrictedState = await container.read(
        clinicLocalizationControllerProvider.future,
      );
      expect(restrictedState.data, isNull);

      // 3. Login no Tenant B (com core:clinic:view) carrega dados do Tenant B
      when(
        () => authToken.signInWithEmailAndPassword(
          email: 'admin@tenantb.test',
          password: 'secret',
        ),
      ).thenAnswer((_) async {});
      when(
        () => authClient.createAuthSession(xUnitId: any(named: 'xUnitId')),
      ).thenAnswer((_) async => tenantBBootstrap);

      await container
          .read(sessionBootstrapProvider.notifier)
          .signInAndBootstrap(email: 'admin@tenantb.test', password: 'secret');
      final tenantBState = await container.read(
        clinicLocalizationControllerProvider.future,
      );
      expect(tenantBState.data?.unitId, 'unit-B');
      expect(tenantBState.data?.countryCode, 'BO');
      expect(tenantBState.data?.dataRegion, 'us-central1');

      // 4. Troca de activeUnitId (unit-B -> unit-B2) recarrega DTO da nova unidade
      when(
        () => authClient.getAuthMe(
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
        ),
      ).thenAnswer((_) async => tenantBUnit2Bootstrap);
      await container.read(sessionBootstrapProvider.notifier).refreshSession();
      final unit2State = await container.read(
        clinicLocalizationControllerProvider.future,
      );
      expect(unit2State.data?.unitId, 'unit-B2');
      expect(unit2State.data?.countryCode, 'BR');
    },
  );

  test(
    'P2 — Falha transitória em refreshSession após PUT 200 preserva updatedDto sem regredir versão',
    () async {
      final initialBootstrap = buildSessionBootstrap();
      final v1Dto = _buildLocalizationDto(
        unitId: 'unit-01',
        version: 1,
        countryCode: 'BR',
        locale: 'pt-BR',
        currencyCode: 'BRL',
        timezone: 'America/Sao_Paulo',
      );
      final v2Dto = _buildLocalizationDto(
        unitId: 'unit-01',
        version: 2,
        countryCode: 'BO',
        locale: 'es-BO',
        currencyCode: 'BOB',
        timezone: 'America/La_Paz',
        isGenericFallback: true,
      );

      final authToken = MockAuthTokenProvider();
      final authClient = MockAuthClient();
      final clinicClient = MockClinicClient();
      final storage = InMemorySessionStorage();

      when(
        () => clinicClient.getClinicLocalization(
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
        ),
      ).thenAnswer((_) async => v1Dto);
      when(
        () => clinicClient.updateClinicLocalization(
          body: any(named: 'body'),
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
          ifMatch: '"v1"',
        ),
      ).thenAnswer((_) async {
        // Simula falha transitória no GET /api/v1/auth/me chamado após o PUT 200
        when(
          () => authClient.getAuthMe(
            xSessionId: any(named: 'xSessionId'),
            xUnitId: any(named: 'xUnitId'),
          ),
        ).thenThrow(
          buildProblemDioException(
            statusCode: 503,
            code: 'SERVICE_UNAVAILABLE',
            path: '/api/v1/auth/me',
            detail: 'Falha transitória ao atualizar sessão.',
          ),
        );
        return v2Dto;
      });

      final container = _createTestContainer(
        initialBootstrap: initialBootstrap,
        authToken: authToken,
        authClient: authClient,
        clinicClient: clinicClient,
        storage: storage,
      );
      addTearDown(container.dispose);

      final sub = container.listen(
        clinicLocalizationControllerProvider,
        (_, _) {},
      );
      addTearDown(sub.close);

      await container.read(sessionBootstrapProvider.future);
      await container.read(clinicLocalizationControllerProvider.future);

      final saved = await container
          .read(clinicLocalizationControllerProvider.notifier)
          .saveRegionalLocalization(
            countryCode: 'BO',
            locale: 'es-BO',
            currencyCode: 'BOB',
            timezone: 'America/La_Paz',
          );

      expect(saved, isTrue);
      final afterSave = container
          .read(clinicLocalizationControllerProvider)
          .valueOrNull;
      expect(afterSave?.data?.version, 2);
      expect(afterSave?.data?.countryCode, 'BO');
      expect(afterSave?.data?.currencyCode, 'BOB');
      expect(afterSave?.errorMessage, isNull);
    },
  );
}
