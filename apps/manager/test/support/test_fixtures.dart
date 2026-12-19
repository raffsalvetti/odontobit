import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:odontobit/app/odontobit_app.dart';
import 'package:odontobit/app/router/app_router.dart';
import 'package:odontobit/app/router/route_paths.dart';
import 'package:odontobit/core/auth/auth_token_provider.dart';
import 'package:odontobit/core/auth/permission_codes.dart';
import 'package:odontobit/core/config/app_config.dart';
import 'package:odontobit/core/modules/module_codes.dart';
import 'package:odontobit/core/network/dio_client.dart';
import 'package:odontobit/core/network/safe_http_logger.dart';
import 'package:odontobit/core/storage/session_id_storage.dart';
import 'package:odontobit/core/storage/session_storage_backend.dart';
import 'package:odontobit/core/time/clock.dart';
import 'package:odontobit/generated/api/export.dart';

class FakeClock implements Clock {
  FakeClock(DateTime initialUtc) : _nowUtc = initialUtc.toUtc();

  DateTime _nowUtc;

  @override
  DateTime nowUtc() => _nowUtc;

  void advance(Duration duration) {
    _nowUtc = _nowUtc.add(duration);
  }

  void setNow(DateTime utc) {
    _nowUtc = utc.toUtc();
  }
}

class MockAuthTokenProvider extends Mock implements AuthTokenProvider {}

class MockAuthClient extends Mock implements AuthClient {}

class MockClinicClient extends Mock implements ClinicClient {}

class MockPublicClient extends Mock implements PublicClient {}

class MockModulesClient extends Mock implements ModulesClient {}

class RecordedLogEntry {
  const RecordedLogEntry({
    required this.method,
    required this.path,
    required this.statusCode,
    required this.errorCode,
    required this.requestId,
    required this.metadata,
  });

  final String method;
  final String path;
  final int? statusCode;
  final String? errorCode;
  final String? requestId;
  final Map<String, Object?> metadata;

  String serializeForInspection() {
    return '$method $path $statusCode $errorCode $requestId $metadata';
  }
}

class SpySafeHttpLogger implements SafeHttpLogger {
  final List<RecordedLogEntry> entries = <RecordedLogEntry>[];

  @override
  void logError({
    required String method,
    required String path,
    required int? statusCode,
    required String? errorCode,
    required String? requestId,
    Map<String, Object?> metadata = const <String, Object?>{},
  }) {
    entries.add(
      RecordedLogEntry(
        method: method,
        path: path,
        statusCode: statusCode,
        errorCode: errorCode,
        requestId: requestId,
        metadata: Map<String, Object?>.unmodifiable(metadata),
      ),
    );
  }
}

typedef FakeHttpHandler =
    Future<ResponseBody> Function(RequestOptions options, int attemptIndex);

/// Adaptador Dio determinístico em memória para testar interceptors sem rede real.
class FakeHttpClientAdapter implements HttpClientAdapter {
  FakeHttpClientAdapter(this._handler);

  final FakeHttpHandler _handler;
  final List<RequestOptions> recordedRequests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final attempt = recordedRequests.length;
    recordedRequests.add(
      options.copyWith(headers: Map<String, dynamic>.from(options.headers)),
    );
    return _handler(options, attempt);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody buildJsonResponseBody(
  Object body, {
  int statusCode = 200,
  Map<String, List<String>>? headers,
}) {
  final effectiveHeaders = <String, List<String>>{
    Headers.contentTypeHeader: <String>['application/json'],
    ...?headers,
  };
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: effectiveHeaders,
  );
}

ResponseBody buildProblemDetailResponseBody({
  required int statusCode,
  required String code,
  String title = 'Erro de domínio',
  String detail = 'Operação rejeitada pela política de segurança.',
  String requestId = 'req-test-001',
  Map<String, Object?> extraFields = const <String, Object?>{},
  Map<String, List<String>> headers = const <String, List<String>>{},
}) {
  final payload = <String, Object?>{
    'type': 'https://api.odontobit.com/errors/${code.toLowerCase()}',
    'title': title,
    'status': statusCode,
    'detail': detail,
    'code': code,
    'request_id': requestId,
    ...extraFields,
  };
  return ResponseBody.fromString(
    jsonEncode(payload),
    statusCode,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>['application/problem+json'],
      ...headers,
    },
  );
}

DioException buildProblemDioException({
  required int statusCode,
  required String code,
  String path = '/api/v1/auth/sessions',
  String title = 'Erro de domínio',
  String detail = 'Operação rejeitada.',
  String requestId = 'req-test-err',
  Map<String, Object?> extraFields = const <String, Object?>{},
  Map<String, List<String>> headers = const <String, List<String>>{},
}) {
  final requestOptions = RequestOptions(path: path);
  final payload = <String, Object?>{
    'type': 'https://api.odontobit.com/errors/${code.toLowerCase()}',
    'title': title,
    'status': statusCode,
    'detail': detail,
    'code': code,
    'request_id': requestId,
    ...extraFields,
  };
  return DioException(
    requestOptions: requestOptions,
    type: DioExceptionType.badResponse,
    response: Response<Map<String, Object?>>(
      requestOptions: requestOptions,
      statusCode: statusCode,
      data: payload,
      headers: Headers.fromMap(<String, List<String>>{
        Headers.contentTypeHeader: <String>['application/problem+json'],
        ...headers,
      }),
    ),
  );
}

ClientLocalizationMetadata buildLocalizationMetadata({
  String countryCode = 'BR',
  String moduleCode = 'MOD-LOC-BR',
  bool isGenericFallback = false,
  String locale = 'pt-BR',
  String currencyCode = 'BRL',
  String defaultTimezone = 'America/Sao_Paulo',
}) {
  return ClientLocalizationMetadata(
    addressSchema: const AddressSchemaMetadata(
      districtVisible: true,
      fallbackPostalCodeLabel: 'Código Postal',
      fallbackStateLabel: 'Estado',
      postalCodeLabelKey: 'addressPostalCode',
      stateLabelKey: 'addressState',
      supportsPostalLookup: false,
    ),
    capabilities: const CapabilitiesMetadata(
      controlledPrescription: false,
      postalLookup: false,
      referenceCatalogSystems: <String>[],
      taxExports: <String>[],
    ),
    clinicTaxIdTypes: const <ClinicTaxIdTypeSpec>[],
    compliance: const CompliancePolicy(
      ageOfMajority: 18,
      privacyFramework: 'GENERIC',
      requiresLicenseOnClinicalDocs: true,
      retentionYears: 20,
    ),
    countryCode: countryCode,
    currencyCode: currencyCode,
    currencyMinorUnits: 2,
    defaultTimezone: defaultTimezone,
    extraClinicFields: const <ExtraClinicFieldSpec>[],
    isGenericFallback: isGenericFallback,
    licenseSchema: const LicenseSchemaMetadata(
      allowedRegions: <String>[],
      authorityDefault: 'COUNCIL',
      authorityLabelKey: 'licenseAuthority',
      fallbackAuthorityLabel: 'Conselho',
      fallbackRegionLabel: 'Região',
      regionLabelKey: 'licenseRegion',
      regionRequired: false,
    ),
    locale: locale,
    moduleCode: moduleCode,
    paperSizes: const <String>['A4', 'A5'],
    paymentMethods: const <PaymentMethodSpec>[],
    personDocumentTypes: const <PersonDocumentTypeSpec>[],
    supportedLocales: const <String>['pt-BR'],
    toothNotation: 'FDI',
  );
}

SessionBootstrap buildSessionBootstrap({
  String sessionId = 'sess-01',
  String tenantId = 'tenant-1',
  String tenantStatus = 'ACTIVE',
  bool passwordExpired = false,
  List<LegalDocumentSpec> pendingLegalAcceptances = const <LegalDocumentSpec>[],
  String countryCode = 'BR',
  String locale = 'pt-BR',
  String effectiveUiLocale = 'pt-BR',
  String currencyCode = 'BRL',
  String timezone = 'America/Sao_Paulo',
  bool isGenericFallback = false,
  String? localizationModuleCode,
  ClientLocalizationMetadata? localizationOverride,
  List<String> enabledModules = const <String>[
    ModuleCodes.core,
    ModuleCodes.patients,
    ModuleCodes.agenda,
  ],
  List<String> permissions = const <String>[
    PermissionCodes.clinicView,
    PermissionCodes.clinicConfigure,
    PermissionCodes.patientsView,
    PermissionCodes.patientsCreate,
    PermissionCodes.patientsExport,
    PermissionCodes.agendaView,
    PermissionCodes.servicesView,
    PermissionCodes.clinicalEvolutionsView,
    PermissionCodes.financialView,
    PermissionCodes.reportsView,
  ],
  String unitId = 'unit-01',
  String unitName = 'Matriz',
  String clinicName = 'Clínica Aurora',
  int inactivityTimeoutMin = 15,
  String userId = 'user-1',
  String userEmail = 'admin@clinica.test',
  String roleCode = 'ADMIN',
  String roleName = 'Administrador',
  bool canViewClinicalData = true,
  bool isDentist = true,
}) {
  final effectiveModuleCode =
      localizationModuleCode ??
      (isGenericFallback ? '' : 'MOD-LOC-$countryCode');
  return SessionBootstrap(
    countryCode: countryCode,
    currencyCode: currencyCode,
    effectiveUiLocale: effectiveUiLocale,
    enabledModules: enabledModules,
    locale: locale,
    localization:
        localizationOverride ??
        buildLocalizationMetadata(
          countryCode: isGenericFallback ? 'GENERIC' : countryCode,
          moduleCode: effectiveModuleCode,
          isGenericFallback: isGenericFallback,
          locale: locale,
          currencyCode: currencyCode,
          defaultTimezone: timezone,
        ),
    passwordExpired: passwordExpired,
    pendingLegalAcceptances: pendingLegalAcceptances,
    permissions: permissions,
    planLimits: const BootstrapPlanLimits(
      maxActiveDentists: 5,
      maxActiveUsers: 10,
      maxStorageBytes: 1073741824,
      maxUnits: 1,
    ),
    sessionId: sessionId,
    tenantId: tenantId,
    tenantStatus: tenantStatus,
    timezone: timezone,
    unit: BootstrapUnit(
      clinicName: clinicName,
      id: unitId,
      inactivityTimeoutMin: inactivityTimeoutMin,
      name: unitName,
    ),
    user: BootstrapUser(
      canViewClinicalData: canViewClinicalData,
      dataScope: 'TENANT',
      displayName: roleName,
      email: userEmail,
      fullName: '$roleName OdontoBit',
      id: userId,
      isDentist: isDentist,
      roleCode: roleCode,
      roleName: roleName,
      status: 'ACTIVE',
    ),
    userPreferredLocale: null,
  );
}

/// Harness de teste que monta [OdontoBitApp] dentro de [ProviderScope] com dependências injetadas.
class TestAppHarness {
  TestAppHarness({
    required this.container,
    required this.clock,
    required this.rawStorage,
    required this.authTokenProvider,
    required this.authClient,
    required this.clinicClient,
    required this.publicClient,
  });

  final ProviderContainer container;
  final FakeClock clock;
  final InMemorySessionStorage rawStorage;
  final MockAuthTokenProvider authTokenProvider;
  final MockAuthClient authClient;
  final MockClinicClient clinicClient;
  final MockPublicClient publicClient;
}

Future<TestAppHarness> pumpTestOdontoBitApp(
  WidgetTester tester, {
  SessionBootstrap? initialAuthenticatedBootstrap,
  String initialLocation = RoutePaths.dashboard,
  FakeClock? clock,
  InMemorySessionStorage? rawStorage,
  MockAuthTokenProvider? authTokenProvider,
  MockAuthClient? authClient,
  MockClinicClient? clinicClient,
  MockPublicClient? publicClient,
  List<Override> extraOverrides = const <Override>[],
  Size viewportSize = const Size(1280, 800),
}) async {
  tester.view.physicalSize = viewportSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final effectiveClock = clock ?? FakeClock(DateTime.utc(2026, 12, 18, 12));
  final effectiveStorage = rawStorage ?? InMemorySessionStorage();
  final effectiveTokenProvider = authTokenProvider ?? MockAuthTokenProvider();
  final effectiveAuthClient = authClient ?? MockAuthClient();
  final effectiveClinicClient = clinicClient ?? MockClinicClient();
  final effectivePublicClient = publicClient ?? MockPublicClient();

  if (initialAuthenticatedBootstrap != null) {
    effectiveStorage.write(
      BrowserSessionIdStorage.storageKey,
      initialAuthenticatedBootstrap.sessionId,
    );
    when(
      () => effectiveTokenProvider.currentUserEmail,
    ).thenReturn(initialAuthenticatedBootstrap.user.email);
    when(
      () => effectiveTokenProvider.getIdToken(
        forceRefresh: any(named: 'forceRefresh'),
      ),
    ).thenAnswer((_) async => 'valid-id-token');
    when(effectiveTokenProvider.getTokenSnapshot).thenAnswer(
      (_) async => AuthTokenSnapshot(
        token: 'valid-id-token',
        expiresAtUtc: effectiveClock.nowUtc().add(const Duration(minutes: 45)),
      ),
    );
    when(
      () => effectiveAuthClient.getAuthMe(
        xSessionId: any(named: 'xSessionId'),
        xUnitId: any(named: 'xUnitId'),
      ),
    ).thenAnswer((_) async => initialAuthenticatedBootstrap);
  } else {
    when(() => effectiveTokenProvider.currentUserEmail).thenReturn(null);
    when(
      () => effectiveTokenProvider.getIdToken(
        forceRefresh: any(named: 'forceRefresh'),
      ),
    ).thenAnswer((_) async => null);
    when(effectiveTokenProvider.getTokenSnapshot).thenAnswer((_) async => null);
  }

  when(effectiveTokenProvider.signOut).thenAnswer((_) async {});
  when(
    () => effectiveAuthClient.deleteCurrentAuthSession(
      xSessionId: any(named: 'xSessionId'),
      xUnitId: any(named: 'xUnitId'),
    ),
  ).thenAnswer((_) async {});

  const config = AppConfig(
    apiBaseUrl: 'http://localhost:8080',
    useFirebaseEmulator: true,
    firebaseProjectId: 'demo-odontobit',
  );

  final container = ProviderContainer(
    overrides: <Override>[
      appConfigProvider.overrideWithValue(config),
      clockProvider.overrideWithValue(effectiveClock),
      rawSessionStorageProvider.overrideWithValue(effectiveStorage),
      authTokenProviderOverride(effectiveTokenProvider),
      authClientProvider.overrideWithValue(effectiveAuthClient),
      clinicClientProvider.overrideWithValue(effectiveClinicClient),
      publicClientProvider.overrideWithValue(effectivePublicClient),
      initialRouteLocationProvider.overrideWithValue(initialLocation),
      ...extraOverrides,
    ],
  );
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const OdontoBitApp(config: config),
    ),
  );
  await tester.pumpAndSettle();

  return TestAppHarness(
    container: container,
    clock: effectiveClock,
    rawStorage: effectiveStorage,
    authTokenProvider: effectiveTokenProvider,
    authClient: effectiveAuthClient,
    clinicClient: effectiveClinicClient,
    publicClient: effectivePublicClient,
  );
}

Override authTokenProviderOverride(AuthTokenProvider provider) {
  return authTokenProvider.overrideWithValue(provider);
}
