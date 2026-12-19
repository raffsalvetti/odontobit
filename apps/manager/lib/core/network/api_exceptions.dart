import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:odontobit/generated/api/export.dart';

/// Códigos canônicos de erro RFC 9457 emitidos pelo `services/api/` (`contratos-api-mvp.md` §2.3).
abstract final class ApiErrorCodes {
  static const String authTokenInvalid = 'AUTH_TOKEN_INVALID';
  static const String sessionRevoked = 'SESSION_REVOKED';
  static const String emailNotVerified = 'EMAIL_NOT_VERIFIED';
  static const String passwordExpired = 'PASSWORD_EXPIRED';
  static const String legalAcceptanceRequired = 'LEGAL_ACCEPTANCE_REQUIRED';
  static const String tenantSuspended = 'TENANT_SUSPENDED';
  static const String tenantReadOnly = 'TENANT_READ_ONLY';
  static const String moduleDisabled = 'MODULE_DISABLED';
  static const String permissionDenied = 'PERMISSION_DENIED';
  static const String planLimitExceeded = 'PLAN_LIMIT_EXCEEDED';
  static const String concurrentModification = 'CONCURRENT_MODIFICATION';
  static const String rateLimitExceeded = 'RATE_LIMIT_EXCEEDED';
  static const String invalidCountryDocument = 'INVALID_COUNTRY_DOCUMENT';
  static const String validationError = 'VALIDATION_ERROR';
}

/// Exceção tipada base mapeada a partir de respostas RFC 9457 (`application/problem+json`).
sealed class ApiException implements Exception {
  const ApiException({
    required this.statusCode,
    required this.code,
    required this.title,
    required this.detail,
    required this.requestId,
    this.problemDetail,
  });

  final int statusCode;
  final String code;
  final String title;
  final String detail;
  final String requestId;
  final ProblemDetail? problemDetail;

  @override
  String toString() =>
      'ApiException(statusCode: $statusCode, code: $code, requestId: $requestId)';
}

final class AuthTokenInvalidException extends ApiException {
  const AuthTokenInvalidException({
    required super.statusCode,
    required super.code,
    required super.title,
    required super.detail,
    required super.requestId,
    super.problemDetail,
  });
}

final class SessionRevokedException extends ApiException {
  const SessionRevokedException({
    required super.statusCode,
    required super.code,
    required super.title,
    required super.detail,
    required super.requestId,
    super.problemDetail,
  });
}

final class EmailNotVerifiedException extends ApiException {
  const EmailNotVerifiedException({
    required super.statusCode,
    required super.code,
    required super.title,
    required super.detail,
    required super.requestId,
    super.problemDetail,
  });
}

final class PasswordExpiredException extends ApiException {
  const PasswordExpiredException({
    required super.statusCode,
    required super.code,
    required super.title,
    required super.detail,
    required super.requestId,
    super.problemDetail,
  });
}

final class LegalAcceptanceRequiredException extends ApiException {
  const LegalAcceptanceRequiredException({
    required super.statusCode,
    required super.code,
    required super.title,
    required super.detail,
    required super.requestId,
    super.problemDetail,
  });
}

final class TenantSuspendedException extends ApiException {
  const TenantSuspendedException({
    required super.statusCode,
    required super.code,
    required super.title,
    required super.detail,
    required super.requestId,
    super.problemDetail,
  });
}

final class TenantReadOnlyException extends ApiException {
  const TenantReadOnlyException({
    required super.statusCode,
    required super.code,
    required super.title,
    required super.detail,
    required super.requestId,
    super.problemDetail,
  });
}

final class ModuleDisabledException extends ApiException {
  const ModuleDisabledException({
    required super.statusCode,
    required super.code,
    required super.title,
    required super.detail,
    required super.requestId,
    this.moduleCode,
    super.problemDetail,
  });

  final String? moduleCode;
}

final class PermissionDeniedException extends ApiException {
  const PermissionDeniedException({
    required super.statusCode,
    required super.code,
    required super.title,
    required super.detail,
    required super.requestId,
    super.problemDetail,
  });
}

final class PlanLimitExceededException extends ApiException {
  const PlanLimitExceededException({
    required super.statusCode,
    required super.code,
    required super.title,
    required super.detail,
    required super.requestId,
    this.limitKey,
    this.currentUsage,
    this.maxAllowed,
    super.problemDetail,
  });

  final String? limitKey;
  final int? currentUsage;
  final int? maxAllowed;
}

final class ConcurrentModificationFailure extends ApiException {
  const ConcurrentModificationFailure({
    required super.statusCode,
    required super.code,
    required super.title,
    required super.detail,
    required super.requestId,
    this.expectedEtag,
    this.currentEtag,
    super.problemDetail,
  });

  final String? expectedEtag;
  final String? currentEtag;
}

final class RateLimitExceededException extends ApiException {
  const RateLimitExceededException({
    required super.statusCode,
    required super.code,
    required super.title,
    required super.detail,
    required super.requestId,
    this.retryAfterSeconds,
    super.problemDetail,
  });

  final int? retryAfterSeconds;
}

final class InvalidCountryDocumentException extends ApiException {
  const InvalidCountryDocumentException({
    required super.statusCode,
    required super.code,
    required super.title,
    required super.detail,
    required super.requestId,
    this.field,
    this.reasonCode,
    this.params,
    super.problemDetail,
  });

  final String? field;
  final String? reasonCode;
  final Map<String, String>? params;
}

final class ValidationFailureException extends ApiException {
  const ValidationFailureException({
    required super.statusCode,
    required super.code,
    required super.title,
    required super.detail,
    required super.requestId,
    this.field,
    this.errors,
    super.problemDetail,
  });

  final String? field;
  final List<ErrorDetail>? errors;
}

final class UnexpectedApiException extends ApiException {
  const UnexpectedApiException({
    required super.statusCode,
    required super.code,
    required super.title,
    required super.detail,
    required super.requestId,
    super.problemDetail,
  });
}

/// Decodifica um payload RFC 9457 (`ProblemDetail`) e headers HTTP na exceção tipada correspondente.
ApiException mapProblemDetailToException({
  required int statusCode,
  required ProblemDetail problem,
  String? retryAfterHeader,
  String? expectedEtag,
  String? currentEtag,
}) {
  return switch (problem.code) {
    ApiErrorCodes.authTokenInvalid => AuthTokenInvalidException(
      statusCode: statusCode,
      code: problem.code,
      title: problem.title,
      detail: problem.detail,
      requestId: problem.requestId,
      problemDetail: problem,
    ),
    ApiErrorCodes.sessionRevoked => SessionRevokedException(
      statusCode: statusCode,
      code: problem.code,
      title: problem.title,
      detail: problem.detail,
      requestId: problem.requestId,
      problemDetail: problem,
    ),
    ApiErrorCodes.emailNotVerified => EmailNotVerifiedException(
      statusCode: statusCode,
      code: problem.code,
      title: problem.title,
      detail: problem.detail,
      requestId: problem.requestId,
      problemDetail: problem,
    ),
    ApiErrorCodes.passwordExpired => PasswordExpiredException(
      statusCode: statusCode,
      code: problem.code,
      title: problem.title,
      detail: problem.detail,
      requestId: problem.requestId,
      problemDetail: problem,
    ),
    ApiErrorCodes.legalAcceptanceRequired => LegalAcceptanceRequiredException(
      statusCode: statusCode,
      code: problem.code,
      title: problem.title,
      detail: problem.detail,
      requestId: problem.requestId,
      problemDetail: problem,
    ),
    ApiErrorCodes.tenantSuspended => TenantSuspendedException(
      statusCode: statusCode,
      code: problem.code,
      title: problem.title,
      detail: problem.detail,
      requestId: problem.requestId,
      problemDetail: problem,
    ),
    ApiErrorCodes.tenantReadOnly => TenantReadOnlyException(
      statusCode: statusCode,
      code: problem.code,
      title: problem.title,
      detail: problem.detail,
      requestId: problem.requestId,
      problemDetail: problem,
    ),
    ApiErrorCodes.moduleDisabled => ModuleDisabledException(
      statusCode: statusCode,
      code: problem.code,
      title: problem.title,
      detail: problem.detail,
      requestId: problem.requestId,
      moduleCode: problem.module,
      problemDetail: problem,
    ),
    ApiErrorCodes.permissionDenied => PermissionDeniedException(
      statusCode: statusCode,
      code: problem.code,
      title: problem.title,
      detail: problem.detail,
      requestId: problem.requestId,
      problemDetail: problem,
    ),
    ApiErrorCodes.planLimitExceeded => PlanLimitExceededException(
      statusCode: statusCode,
      code: problem.code,
      title: problem.title,
      detail: problem.detail,
      requestId: problem.requestId,
      limitKey: problem.limitKey,
      currentUsage: problem.currentUsage,
      maxAllowed: problem.maxAllowed,
      problemDetail: problem,
    ),
    ApiErrorCodes.concurrentModification => ConcurrentModificationFailure(
      statusCode: statusCode,
      code: problem.code,
      title: problem.title,
      detail: problem.detail,
      requestId: problem.requestId,
      expectedEtag: expectedEtag,
      currentEtag: currentEtag,
      problemDetail: problem,
    ),
    ApiErrorCodes.rateLimitExceeded => RateLimitExceededException(
      statusCode: statusCode,
      code: problem.code,
      title: problem.title,
      detail: problem.detail,
      requestId: problem.requestId,
      retryAfterSeconds: retryAfterHeader != null
          ? int.tryParse(retryAfterHeader.trim())
          : null,
      problemDetail: problem,
    ),
    ApiErrorCodes.invalidCountryDocument => InvalidCountryDocumentException(
      statusCode: statusCode,
      code: problem.code,
      title: problem.title,
      detail: problem.detail,
      requestId: problem.requestId,
      field: problem.field,
      reasonCode: problem.reasonCode,
      params: problem.params,
      problemDetail: problem,
    ),
    ApiErrorCodes.validationError => ValidationFailureException(
      statusCode: statusCode,
      code: problem.code,
      title: problem.title,
      detail: problem.detail,
      requestId: problem.requestId,
      field: problem.field,
      errors: problem.errors,
      problemDetail: problem,
    ),
    _ => UnexpectedApiException(
      statusCode: statusCode,
      code: problem.code,
      title: problem.title,
      detail: problem.detail,
      requestId: problem.requestId,
      problemDetail: problem,
    ),
  };
}

/// Extrai [ApiException] tipada a partir de uma exceção arbitrária (incluindo [DioException] com RFC 9457).
ApiException? unwrapApiException(Object error) {
  if (error is ApiException) {
    return error;
  }
  if (error is DioException) {
    if (error.error is ApiException) {
      return error.error! as ApiException;
    }
    final response = error.response;
    if (response != null) {
      final data = response.data;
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
      if (map != null && map.containsKey('code')) {
        try {
          final problem = ProblemDetail.fromJson(map);
          return mapProblemDetailToException(
            statusCode: response.statusCode ?? problem.status,
            problem: problem,
            retryAfterHeader: response.headers.value('Retry-After'),
            currentEtag: response.headers.value('ETag'),
          );
        } on Exception {
          return null;
        }
      }
    }
  }
  return null;
}
