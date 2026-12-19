import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:odontobit/core/auth/auth_token_provider.dart';
import 'package:odontobit/core/network/api_exceptions.dart';
import 'package:odontobit/core/network/safe_http_logger.dart';
import 'package:odontobit/core/storage/session_id_storage.dart';
import 'package:odontobit/core/time/clock.dart';
import 'package:odontobit/generated/api/export.dart';
import 'package:uuid/uuid.dart';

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

  static const Uuid _uuid = Uuid();

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      final skipAuth =
          options.extra[OdontoBitRequestExtra.skipAuth] == true ||
          options.path.startsWith('/public/');

      if (!skipAuth) {
        final token = await _resolveActiveIdToken();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }

        final sessionId = sessionIdStorage.readSessionId();
        if (sessionId != null && sessionId.isNotEmpty) {
          options.headers.putIfAbsent('X-Session-Id', () => sessionId);
        }

        final unitId = unitIdReader();
        if (unitId != null && unitId.isNotEmpty) {
          options.headers.putIfAbsent('X-Unit-Id', () => unitId);
        }
      }

      if (options.extra[OdontoBitRequestExtra.requiresIdempotencyKey] == true) {
        final hasIdempotencyKey = options.headers.keys.any(
          (key) => key.toLowerCase() == 'idempotency-key',
        );
        if (!hasIdempotencyKey) {
          options.headers['Idempotency-Key'] = _uuid.v4();
        }
      }

      handler.next(options);
    } on Exception catch (error, stackTrace) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final apiException = _extractApiException(err);
    if (apiException == null) {
      logger?.logError(
        method: err.requestOptions.method,
        path: err.requestOptions.path,
        statusCode: err.response?.statusCode,
        errorCode: null,
        requestId: null,
      );
      handler.next(err);
      return;
    }

    _logApiException(err.requestOptions, apiException);

    if (apiException is AuthTokenInvalidException) {
      final retryAttempted =
          err.requestOptions.extra[OdontoBitRequestExtra.authRetryAttempted] ==
          true;
      if (!retryAttempted) {
        try {
          final refreshedToken = await authTokenProvider.getIdToken(
            forceRefresh: true,
          );
          if (refreshedToken != null && refreshedToken.isNotEmpty) {
            final retryHeaders = Map<String, dynamic>.from(
              err.requestOptions.headers,
            );
            retryHeaders['Authorization'] = 'Bearer $refreshedToken';
            final retryExtra = Map<String, dynamic>.from(
              err.requestOptions.extra,
            );
            retryExtra[OdontoBitRequestExtra.authRetryAttempted] = true;

            final retryOptions = err.requestOptions.copyWith(
              headers: retryHeaders,
              extra: retryExtra,
            );

            try {
              final response = await retryDio.fetch<dynamic>(retryOptions);
              handler.resolve(response);
              return;
            } on DioException catch (retryErr) {
              final retryApiException =
                  _extractApiException(retryErr) ?? apiException;
              _logApiException(retryErr.requestOptions, retryApiException);
              await _dispatchSideEffects(retryApiException);
              handler.reject(
                DioException(
                  requestOptions: retryErr.requestOptions,
                  response: retryErr.response,
                  type: retryErr.type,
                  error: retryApiException,
                ),
              );
              return;
            }
          }
        } on Exception catch (refreshErr, stackTrace) {
          logger?.logError(
            method: err.requestOptions.method,
            path: err.requestOptions.path,
            statusCode: err.response?.statusCode,
            errorCode: apiException.code,
            requestId: apiException.requestId,
            metadata: <String, Object?>{'refresh_error': refreshErr.toString()},
          );
          await _dispatchSideEffects(apiException);
          handler.reject(
            DioException(
              requestOptions: err.requestOptions,
              response: err.response,
              type: err.type,
              error: apiException,
              stackTrace: stackTrace,
            ),
          );
          return;
        }
      }
    }

    await _dispatchSideEffects(apiException);
    handler.reject(
      DioException(
        requestOptions: err.requestOptions,
        response: err.response,
        type: err.type,
        error: apiException,
      ),
    );
  }

  Future<String?> _resolveActiveIdToken() async {
    final snapshot = await authTokenProvider.getTokenSnapshot();
    if (snapshot == null) {
      return authTokenProvider.getIdToken();
    }
    final remaining = snapshot.expiresAtUtc.difference(clock.nowUtc());
    if (remaining <= tokenRefreshLeeway) {
      final refreshed = await authTokenProvider.getIdToken(forceRefresh: true);
      if (refreshed != null && refreshed.isNotEmpty) {
        return refreshed;
      }
    }
    return snapshot.token;
  }

  ApiException? _extractApiException(DioException err) {
    if (err.error is ApiException) {
      return err.error! as ApiException;
    }
    final response = err.response;
    if (response == null) {
      return null;
    }
    final problem = _parseProblemDetail(response.data);
    if (problem == null) {
      return null;
    }

    String? expectedEtag;
    for (final entry in err.requestOptions.headers.entries) {
      if (entry.key.toLowerCase() == 'if-match') {
        expectedEtag = entry.value?.toString();
        break;
      }
    }

    return mapProblemDetailToException(
      statusCode: response.statusCode ?? problem.status,
      problem: problem,
      retryAfterHeader: response.headers.value('Retry-After'),
      expectedEtag: expectedEtag,
      currentEtag: response.headers.value('ETag'),
    );
  }

  ProblemDetail? _parseProblemDetail(Object? data) {
    if (data == null) {
      return null;
    }
    Map<String, Object?>? map;
    if (data is Map<String, Object?>) {
      map = data;
    } else if (data is Map) {
      map = data.map(
        (key, value) => MapEntry<String, Object?>(key.toString(), value),
      );
    } else if (data is String && data.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(data);
        if (decoded is Map) {
          map = decoded.map(
            (key, value) => MapEntry<String, Object?>(key.toString(), value),
          );
        }
      } on FormatException {
        return null;
      }
    }

    if (map == null || !map.containsKey('code')) {
      return null;
    }
    try {
      return ProblemDetail.fromJson(map);
    } on Exception {
      return null;
    }
  }

  void _logApiException(RequestOptions options, ApiException exception) {
    final metadata = <String, Object?>{};
    if (exception is PlanLimitExceededException) {
      if (exception.limitKey != null) {
        metadata['limit_key'] = exception.limitKey;
      }
      if (exception.currentUsage != null) {
        metadata['current_usage'] = exception.currentUsage;
      }
      if (exception.maxAllowed != null) {
        metadata['max_allowed'] = exception.maxAllowed;
      }
    } else if (exception is RateLimitExceededException &&
        exception.retryAfterSeconds != null) {
      metadata['retry_after_seconds'] = exception.retryAfterSeconds;
    } else if (exception is ModuleDisabledException &&
        exception.moduleCode != null) {
      metadata['module'] = exception.moduleCode;
    }
    logger?.logError(
      method: options.method,
      path: options.path,
      statusCode: exception.statusCode,
      errorCode: exception.code,
      requestId: exception.requestId,
      metadata: metadata,
    );
  }

  Future<void> _dispatchSideEffects(ApiException exception) async {
    switch (exception) {
      case AuthTokenInvalidException():
      case SessionRevokedException():
        await onAuthFailureCleanup?.call(exception);
      case PasswordExpiredException():
      case LegalAcceptanceRequiredException():
      case TenantSuspendedException():
      case TenantReadOnlyException():
      case ModuleDisabledException():
      case PermissionDeniedException():
        await onSessionGateError?.call(exception);
      case EmailNotVerifiedException():
      case PlanLimitExceededException():
      case ConcurrentModificationFailure():
      case RateLimitExceededException():
      case InvalidCountryDocumentException():
      case ValidationFailureException():
      case UnexpectedApiException():
        break;
    }
  }
}
