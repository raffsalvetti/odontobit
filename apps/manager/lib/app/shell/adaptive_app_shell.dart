import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Shell modular adaptativo (`NavigationRail` em desktop/tablet >= 600px, `Drawer` em < 600px / 360px),
/// envolvido em `SelectionArea`, com `Shortcuts`/`Actions` (`Ctrl+K`, `Esc`), `AppBar` com clínica/unidade,
/// cabeçalho regional agnóstico de país e banners persistentes de `READ_ONLY`/`GRACE_PERIOD`.
class AdaptiveAppShell extends ConsumerWidget {
  const AdaptiveAppShell({
    required this.currentLocation,
    required this.child,
    super.key,
  });

  static const double navigationRailBreakpoint = 600;

  final String currentLocation;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    throw UnimplementedError('AdaptiveAppShell.build');
  }
}
