import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Abstração injetável de relógio UTC para determinismo em testes (`CA-02`, `CA-14`, `CA-15`).
abstract interface class Clock {
  DateTime nowUtc();
}

/// Implementação padrão baseada no relógio do sistema em UTC.
class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime nowUtc() => DateTime.now().toUtc();
}

/// Provider global do relógio UTC injetável.
final clockProvider = Provider<Clock>((ref) => const SystemClock());
