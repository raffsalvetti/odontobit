import 'dart:async';

import 'package:dio/dio.dart';
import 'package:odontobit/core/auth/auth_token_provider.dart';
import 'package:odontobit/core/network/api_exceptions.dart';
import 'package:odontobit/core/network/safe_http_logger.dart';
import 'package:odontobit/core/storage/session_id_storage.dart';
import 'package:odontobit/core/time/clock.dart';

/// Chaves padronizadas usadas em `RequestOptions.extra` para sinalizar comportamento do interceptor.
abstract final class OdontoBitRequestExtra {
  /// Quando `true`, o interceptor gera e anexa `Idempotency-Key` (UUID v4) caso ausente.
  static const String requiresIdempotencyKey = 'requires_idempotency_key';

  /// Quando `true`, não anexa cabeçalhos de autenticação/sessão (ex.: endpoints `/public/v1/*`).
  static const String skipAuth = 'skip_auth';

  /// Marca interna para limitar o retry de `401 AUTH_TOKEN_INVALID` a exatamente 1 tentativa.
  static const String authRetryAttempted = '_auth_retry_attempted';
}

/// Callback disparado quando a API responde com um gate de sessão/assinatura/módulo RFC 9457.
typedef SessionGateErrorHandler = FutureOr<void> Function(ApiException error);

/// Callback para limpeza imediata de sessão/rascunhos em falha definitiva `401`.
typedef AuthFailureCleanupHandler = FutureOr<void> Function(ApiException error);

/// Interceptor Dio central de autenticação, `X-Session-Id`, `X-Unit-Id`, `Idempotency-Key` e RFC 9457.
///
/// Invariante (`ADR-0006`): **nunca** injeta nem duplica `If-Match` (enviado explicitamente via
/// `@Header('If-Match')` formatado por `formatEtag(version)`).
class AuthAndSessionInterceptor extends QueuedInterceptor {
  AuthAndSessionInterceptor({
    required this.authTokenProvider,
    required this.sessionIdStorage,
    required this.clock,
    required this.unitIdReader,
    required this.retryDio,
    this.logger,
    this.onSessionGateError,
    this.onAuthFailureCleanup,
    this.tokenRefreshLeeway = const Duration(minutes: 5),
  });

  final AuthTokenProvider authTokenProvider;
  final SessionIdStorage sessionIdStorage;
  final Clock clock;
  final String? Function() unitIdReader;
  final Dio retryDio;
  final SafeHttpLogger? logger;
  final SessionGateErrorHandler? onSessionGateError;
  final AuthFailureCleanupHandler? onAuthFailureCleanup;
  final Duration tokenRefreshLeeway;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    handler.reject(
      DioException(
        requestOptions: options,
        error: UnimplementedError('AuthAndSessionInterceptor.onRequest'),
      ),
    );
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    handler.reject(
      DioException(
        requestOptions: err.requestOptions,
        response: err.response,
        error: UnimplementedError('AuthAndSessionInterceptor.onError'),
      ),
    );
  }
}
