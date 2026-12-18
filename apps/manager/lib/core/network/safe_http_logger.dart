import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Logger HTTP seguro que nunca registra tokens, cabeçalhos sensíveis ou dados clínicos (`RNF-SEG-004`).
abstract interface class SafeHttpLogger {
  void logError({
    required String method,
    required String path,
    required int? statusCode,
    required String? errorCode,
    required String? requestId,
    Map<String, Object?> metadata = const <String, Object?>{},
  });
}

/// Implementação padrão que redige segredos/tokens e jamais invoca `print()`.
class RedactingHttpLogger implements SafeHttpLogger {
  RedactingHttpLogger({void Function(String line)? sink}) : _sink = sink;

  final void Function(String line)? _sink;

  void Function(String line)? get sink => _sink;

  static final RegExp _bearerPattern = RegExp(
    r'Bearer\s+[A-Za-z0-9\-._~+/]+=*',
    caseSensitive: false,
  );
  static final RegExp _jwtPattern = RegExp(
    r'eyJ[A-Za-z0-9_-]+(?:\.[A-Za-z0-9_-]+)+',
  );
  static const Set<String> _sensitiveKeys = <String>{
    'authorization',
    'token',
    'id_token',
    'access_token',
    'refresh_token',
    'password',
    'secret',
  };

  /// Sanitiza qualquer texto removendo credenciais Bearer/JWT antes de emitir registro.
  static String redactSensitive(String input) {
    return input
        .replaceAll(_bearerPattern, 'Bearer [REDACTED]')
        .replaceAll(_jwtPattern, '[REDACTED_JWT]');
  }

  @override
  void logError({
    required String method,
    required String path,
    required int? statusCode,
    required String? errorCode,
    required String? requestId,
    Map<String, Object?> metadata = const <String, Object?>{},
  }) {
    final sanitizedMetadata = <String, Object?>{};
    for (final entry in metadata.entries) {
      if (_sensitiveKeys.contains(entry.key.toLowerCase())) {
        sanitizedMetadata[entry.key] = '[REDACTED]';
      } else if (entry.value is String) {
        sanitizedMetadata[entry.key] = redactSensitive(entry.value! as String);
      } else {
        sanitizedMetadata[entry.key] = entry.value;
      }
    }
    final sanitizedPath = redactSensitive(path);
    final sanitizedCode = errorCode != null ? redactSensitive(errorCode) : null;
    final sanitizedRequestId = requestId != null
        ? redactSensitive(requestId)
        : null;
    _sink?.call(
      'HTTP_ERROR method=$method path=$sanitizedPath status=${statusCode ?? '-'} '
      'code=${sanitizedCode ?? '-'} requestId=${sanitizedRequestId ?? '-'} '
      'meta=$sanitizedMetadata',
    );
  }
}

/// Provider global do logger HTTP seguro.
final safeHttpLoggerProvider = Provider<SafeHttpLogger>(
  (ref) => RedactingHttpLogger(),
);
