import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Renderiza [child] somente quando o usuário possui [permission] em `permissionsProvider`
/// e, quando [requireClinicalAccess] é `true`, atende ao sigilo clínico (`RF-PER-005`, `RN-PER-003`).
class PermissionGate extends ConsumerWidget {
  const PermissionGate({
    required this.permission,
    required this.child,
    this.requireClinicalAccess = false,
    this.fallback = const SizedBox.shrink(),
    super.key,
  });

  final String permission;
  final Widget child;
  final bool requireClinicalAccess;
  final Widget fallback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    throw UnimplementedError('PermissionGate.build');
  }
}
