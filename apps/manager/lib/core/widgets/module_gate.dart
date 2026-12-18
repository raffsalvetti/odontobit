import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:odontobit/core/session/session_bootstrap_provider.dart';

/// Renderiza [child] somente quando [moduleCode] está ativo em `entitlementsProvider` (`RF-MOD-003`).
class ModuleGate extends ConsumerWidget {
  const ModuleGate({
    required this.moduleCode,
    required this.child,
    this.fallback = const SizedBox.shrink(),
    super.key,
  });

  final String moduleCode;
  final Widget child;
  final Widget fallback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabledModules = ref.watch(entitlementsProvider);
    if (enabledModules.contains(moduleCode)) {
      return child;
    }
    return fallback;
  }
}
