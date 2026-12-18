import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:odontobit/core/session/session_bootstrap_provider.dart';
import 'package:odontobit/core/time/clock.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Encapsula datas e horários no fuso horário IANA efetivo da unidade (`ADR-0006`).
class ClinicClock {
  ClinicClock({required this.clock, required this.ianaTimezone});

  static bool _timeZonesInitialized = false;

  final Clock clock;
  final String ianaTimezone;

  /// Inicializa a base IANA do pacote `timezone` de forma idempotente.
  static void ensureTimeZonesInitialized() {
    if (!_timeZonesInitialized) {
      tz_data.initializeTimeZones();
      _timeZonesInitialized = true;
    }
  }

  /// Retorna o instante atual convertido para o fuso IANA da unidade.
  tz.TZDateTime now() => fromUtc(clock.nowUtc());

  /// Converte um instante UTC para o fuso IANA da unidade.
  tz.TZDateTime fromUtc(DateTime utcDateTime) {
    ensureTimeZonesInitialized();
    tz.Location location;
    try {
      location = tz.getLocation(ianaTimezone);
    } on tz.LocationNotFoundException {
      location = tz.UTC;
    }
    return tz.TZDateTime.from(utcDateTime.toUtc(), location);
  }
}

/// Provider do relógio da clínica alimentado pelo `timezone` do `sessionBootstrapProvider`.
final clinicClockProvider = Provider<ClinicClock>((ref) {
  final clock = ref.watch(clockProvider);
  final session = ref.watch(sessionBootstrapProvider).valueOrNull;
  final timezone = session?.bootstrap?.timezone ?? 'UTC';
  return ClinicClock(clock: clock, ianaTimezone: timezone);
});
