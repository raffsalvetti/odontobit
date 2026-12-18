import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:odontobit/core/auth/auth_token_provider.dart';
import 'package:odontobit/core/config/app_config.dart';
import 'package:odontobit/core/network/dio_interceptors.dart';
import 'package:odontobit/core/network/safe_http_logger.dart';
import 'package:odontobit/core/session/session_bootstrap_provider.dart';
import 'package:odontobit/core/storage/session_id_storage.dart';
import 'package:odontobit/core/time/clock.dart';
import 'package:odontobit/generated/api/export.dart';

/// Cria instância limpa do [Dio] **sem** interceptors de autenticação/sessão
/// para uploads diretos a Signed URLs externas (GCS — `ADR-0005`, `08-US-02-01a`).
Dio createUploadDio() {
  return Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 60),
      receiveTimeout: const Duration(seconds: 60),
    ),
  );
}

/// Cria instância central do [Dio] autenticada com [AuthAndSessionInterceptor].
Dio createAuthenticatedDio({
  required String baseUrl,
  required AuthTokenProvider authTokenProvider,
  required SessionIdStorage sessionIdStorage,
  required Clock clock,
  required String? Function() unitIdReader,
  SafeHttpLogger? logger,
  SessionGateErrorHandler? onSessionGateError,
  AuthFailureCleanupHandler? onAuthFailureCleanup,
  HttpClientAdapter? httpClientAdapter,
}) {
  final baseOptions = BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 30),
    contentType: Headers.jsonContentType,
    headers: const <String, Object>{'Accept': 'application/json'},
  );
  final dio = Dio(baseOptions);
  final retryDio = Dio(baseOptions);
  if (httpClientAdapter != null) {
    dio.httpClientAdapter = httpClientAdapter;
    retryDio.httpClientAdapter = httpClientAdapter;
  }

  dio.interceptors.add(
    AuthAndSessionInterceptor(
      authTokenProvider: authTokenProvider,
      sessionIdStorage: sessionIdStorage,
      clock: clock,
      unitIdReader: unitIdReader,
      retryDio: retryDio,
      logger: logger,
      onSessionGateError: onSessionGateError,
      onAuthFailureCleanup: onAuthFailureCleanup,
    ),
  );
  return dio;
}

/// Provider da instância [Dio] limpa para uploads a Signed URLs externas.
final uploadDioProvider = Provider<Dio>((ref) => createUploadDio());

/// Provider da instância [Dio] autenticada da API OdontoBit.
final authenticatedDioProvider = Provider<Dio>((ref) {
  final config = ref.watch(appConfigProvider);
  final tokenProvider = ref.watch(authTokenProvider);
  final sessionIdStorage = ref.watch(sessionIdStorageProvider);
  final clock = ref.watch(clockProvider);
  final logger = ref.watch(safeHttpLoggerProvider);

  return createAuthenticatedDio(
    baseUrl: config.apiBaseUrl,
    authTokenProvider: tokenProvider,
    sessionIdStorage: sessionIdStorage,
    clock: clock,
    unitIdReader: () =>
        ref.read(sessionBootstrapProvider).valueOrNull?.activeUnitId,
    logger: logger,
    onSessionGateError: (error) =>
        ref.read(sessionBootstrapProvider.notifier).handleApiGateError(error),
    onAuthFailureCleanup: (error) =>
        ref.read(sessionBootstrapProvider.notifier).handleApiGateError(error),
  );
});

/// Provider do cliente OpenAPI raiz gerado em `lib/generated/api/`.
final apiClientProvider = Provider<OdontoBitApiClient>(
  (ref) => OdontoBitApiClient(ref.watch(authenticatedDioProvider)),
);

/// Providers dedicados por cliente Retrofit para facilitar overrides/mocks granulares (`ADR-0007`).
final authClientProvider = Provider<AuthClient>(
  (ref) => ref.watch(apiClientProvider).auth,
);

final clinicClientProvider = Provider<ClinicClient>(
  (ref) => ref.watch(apiClientProvider).clinic,
);

final publicClientProvider = Provider<PublicClient>(
  (ref) => ref.watch(apiClientProvider).public,
);

final modulesClientProvider = Provider<ModulesClient>(
  (ref) => ref.watch(apiClientProvider).modules,
);
