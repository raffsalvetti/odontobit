import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:odontobit/core/auth/permission_codes.dart';
import 'package:odontobit/core/session/session_bootstrap_provider.dart';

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
    final permissions = ref.watch(permissionsProvider);
    final canViewClinicalData =
        ref.watch(sessionBootstrapProvider).valueOrNull?.canViewClinicalData ??
        false;

    final hasPermission = hasRbacPermission(permissions, permission);
    final hasClinicalAccess =
        !requireClinicalAccess ||
        hasClinicalSecrecyAccess(
          canViewClinicalData: canViewClinicalData,
          permissions: permissions,
        );

    if (hasPermission && hasClinicalAccess) {
      return child;
    }
    return fallback;
  }
}
