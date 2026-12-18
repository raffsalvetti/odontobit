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

  /// Sanitiza qualquer texto removendo credenciais Bearer/JWT antes de emitir registro.
  static String redactSensitive(String input) {
    throw UnimplementedError('RedactingHttpLogger.redactSensitive');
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
    throw UnimplementedError('RedactingHttpLogger.logError');
  }
}

/// Provider global do logger HTTP seguro.
final safeHttpLoggerProvider = Provider<SafeHttpLogger>(
  (ref) => RedactingHttpLogger(),
);
