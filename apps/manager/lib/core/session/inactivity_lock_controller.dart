import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:odontobit/core/session/session_bootstrap_provider.dart';
import 'package:odontobit/core/time/clock.dart';

/// Controlador de bloqueio automático de tela por inatividade (`RF-CLI-007`, `ADR-0006`).
///
/// Usa relógio injetável ([Clock]) para determinismo e imunidade ao throttling de `Timer`
/// em abas inativas (`visibilitychange`), tratando `timeoutMinutes <= 0` como desabilitado.
class InactivityLockController {
  InactivityLockController({
    required this.clock,
    required this.timeoutMinutes,
    required this.onLockTriggered,
    this.checkInterval = const Duration(seconds: 30),
  }) : _lastInteractionUtc = clock.nowUtc();

  final Clock clock;
  final int timeoutMinutes;
  final FutureOr<void> Function() onLockTriggered;
  final Duration checkInterval;

  DateTime _lastInteractionUtc;
  bool _isLocked = false;
  Timer? _timer;

  DateTime get lastInteractionUtc => _lastInteractionUtc;
  bool get isLocked => _isLocked;
  bool get isEnabled => timeoutMinutes > 0;

  /// Inicia o monitoramento periódico de inatividade.
  void start() {
    _timer?.cancel();
    _timer = null;
    if (!isEnabled || _isLocked) {
      return;
    }
    _timer = Timer.periodic(checkInterval, (_) {
      unawaited(checkInactivity());
    });
  }

  /// Registra interação de ponteiro ou teclado reiniciando o contador (`CA-15`).
  void registerInteraction() {
    if (!isEnabled || _isLocked) {
      return;
    }
    _lastInteractionUtc = clock.nowUtc();
  }

  /// Reavalia o tempo decorrido quando a visibilidade da aba muda (`visibilitychange`).
  Future<void> onVisibilityChanged({required bool isVisible}) async {
    if (!isVisible) {
      return;
    }
    await checkInactivity();
  }

  /// Avalia se o tempo decorrido atingiu [timeoutMinutes] e dispara [onLockTriggered] uma única vez.
  Future<bool> checkInactivity() async {
    if (!isEnabled || _isLocked) {
      return false;
    }
    final elapsed = clock.nowUtc().difference(_lastInteractionUtc);
    if (elapsed >= Duration(minutes: timeoutMinutes)) {
      _isLocked = true;
      _timer?.cancel();
      _timer = null;
      await onLockTriggered();
      return true;
    }
    return false;
  }

  /// Reativa o controlador após reautenticação em `/locked`.
  void resetAfterUnlock() {
    _isLocked = false;
    _lastInteractionUtc = clock.nowUtc();
    start();
  }

  /// Libera timers e listeners associados.
  void dispose() {
    _timer?.cancel();
    _timer = null;
  }
}

/// Provider do controlador de bloqueio por inatividade conectado à sessão ativa.
final inactivityLockControllerProvider =
    Provider.autoDispose<InactivityLockController>((ref) {
      final clock = ref.watch(clockProvider);
      final timeoutMinutes = ref.watch(
        sessionBootstrapProvider.select(
          (s) => s.valueOrNull?.bootstrap?.unit.inactivityTimeoutMin ?? 0,
        ),
      );

      final controller = InactivityLockController(
        clock: clock,
        timeoutMinutes: timeoutMinutes,
        onLockTriggered: () =>
            ref.read(sessionBootstrapProvider.notifier).lockByInactivity(),
      );
      ref.onDispose(controller.dispose);
      return controller;
    });

/// Listener opcional para testes de ciclo de vida/visibilidade.
@visibleForTesting
typedef VisibilityCallback = Future<void> Function({required bool isVisible});
