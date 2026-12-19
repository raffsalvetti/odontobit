import 'package:flutter/foundation.dart';
import 'package:odontobit/app/router/route_paths.dart';
import 'package:odontobit/core/auth/permission_codes.dart';
import 'package:odontobit/core/modules/module_codes.dart';
import 'package:odontobit/core/session/session_state.dart';

/// Metadados declarativos de proteção por rota (módulo, permissão RBAC, sigilo clínico e `READ_ONLY`).
@immutable
class RouteMetadata {
  const RouteMetadata({
    required this.path,
    this.requiredModule,
    this.requiredPermission,
    this.requiresClinicalAccess = false,
    this.allowInReadOnly = true,
    this.allowDuringLegalAcceptanceInReadOnly = false,
  });

  final String path;
  final String? requiredModule;
  final String? requiredPermission;
  final bool requiresClinicalAccess;
  final bool allowInReadOnly;
  final bool allowDuringLegalAcceptanceInReadOnly;
}

/// Registro declarativo das rotas operacionais e seus requisitos de segurança.
const Map<String, RouteMetadata> appRouteMetadata = <String, RouteMetadata>{
  RoutePaths.dashboard: RouteMetadata(
    path: RoutePaths.dashboard,
    requiredModule: ModuleCodes.core,
  ),
  RoutePaths.clinic: RouteMetadata(
    path: RoutePaths.clinic,
    requiredModule: ModuleCodes.core,
  ),
  RoutePaths.patients: RouteMetadata(
    path: RoutePaths.patients,
    requiredModule: ModuleCodes.patients,
  ),
  RoutePaths.agenda: RouteMetadata(
    path: RoutePaths.agenda,
    requiredModule: ModuleCodes.agenda,
  ),
  RoutePaths.services: RouteMetadata(
    path: RoutePaths.services,
    requiredModule: ModuleCodes.services,
  ),
  RoutePaths.clinical: RouteMetadata(
    path: RoutePaths.clinical,
    requiredModule: ModuleCodes.clinical,
    requiredPermission: PermissionCodes.clinicalEvolutionsView,
    requiresClinicalAccess: true,
  ),
  RoutePaths.financial: RouteMetadata(
    path: RoutePaths.financial,
    requiredModule: ModuleCodes.financial,
  ),
  RoutePaths.reports: RouteMetadata(
    path: RoutePaths.reports,
    requiredModule: ModuleCodes.reports,
  ),
  RoutePaths.legalExports: RouteMetadata(
    path: RoutePaths.legalExports,
    requiredModule: ModuleCodes.core,
    allowDuringLegalAcceptanceInReadOnly: true,
  ),
  RoutePaths.localizationSettings: RouteMetadata(
    path: RoutePaths.localizationSettings,
    requiredModule: ModuleCodes.core,
  ),
  RoutePaths.clinicProfileSettings: RouteMetadata(
    path: RoutePaths.clinicProfileSettings,
    requiredModule: ModuleCodes.core,
    requiredPermission: PermissionCodes.clinicView,
  ),
};

/// Entrada pura para avaliação determinística do resolvedor de redirecionamento do `GoRouter` (`CA-04`).
@immutable
class RouteGuardInput {
  const RouteGuardInput({
    required this.isAuthenticated,
    required this.isLocked,
    required this.tenantStatus,
    required this.passwordExpired,
    required this.legalAcceptancePending,
    required this.targetLocation,
    this.enabledModules = const <String>{ModuleCodes.core},
    this.permissions = const <String>{},
    this.canViewClinicalData = false,
  });

  factory RouteGuardInput.fromSessionState({
    required SessionState session,
    required String targetLocation,
  }) {
    return RouteGuardInput(
      isAuthenticated: session.isAuthenticated,
      isLocked: session.isLocked,
      tenantStatus: session.tenantStatus,
      passwordExpired: session.passwordExpired,
      legalAcceptancePending: session.hasPendingLegalAcceptances,
      targetLocation: targetLocation,
      enabledModules: session.enabledModules,
      permissions: session.permissions,
      canViewClinicalData: session.canViewClinicalData,
    );
  }

  final bool isAuthenticated;
  final bool isLocked;
  final TenantStatus tenantStatus;
  final bool passwordExpired;
  final bool legalAcceptancePending;
  final String targetLocation;
  final Set<String> enabledModules;
  final Set<String> permissions;
  final bool canViewClinicalData;
}

/// Avalia a precedência determinística de gates sem loops (`ADR-0003`, `ADR-0006`, `CA-04`).
///
/// Retorna o novo destino de redirecionamento ou `null` quando a rota [RouteGuardInput.targetLocation]
/// deve ser mantida (sem loop).
String? resolveRouteRedirect(RouteGuardInput input) {
  final target = input.targetLocation;

  // 1. Não autenticado -> /login
  if (!input.isAuthenticated) {
    return target == RoutePaths.login ? null : RoutePaths.login;
  }

  // 2. Tela bloqueada por inatividade -> /locked
  if (input.isLocked) {
    return target == RoutePaths.locked ? null : RoutePaths.locked;
  }

  // 3. Tenant PENDING_PAYMENT / SUSPENDED -> /suspended
  if (input.tenantStatus == TenantStatus.suspended ||
      input.tenantStatus == TenantStatus.pendingPayment) {
    return target == RoutePaths.suspended ? null : RoutePaths.suspended;
  }

  // 4. PASSWORD_EXPIRED -> /auth/change-password
  if (input.passwordExpired) {
    return target == RoutePaths.changePassword
        ? null
        : RoutePaths.changePassword;
  }

  // 5. LEGAL_ACCEPTANCE_REQUIRED -> /legal-acceptance
  // (preservando acesso a rotas de exportação legal quando também estiver em READ_ONLY)
  final metadata = appRouteMetadata[target];
  if (input.legalAcceptancePending) {
    final allowExportInReadOnly =
        input.tenantStatus == TenantStatus.readOnly &&
        (metadata?.allowDuringLegalAcceptanceInReadOnly ?? false);
    if (!allowExportInReadOnly) {
      return target == RoutePaths.legalAcceptance
          ? null
          : RoutePaths.legalAcceptance;
    }
  }

  // Rotas exclusivas de gates redirecionam para o shell quando nenhum gate bloqueia
  if (target == RoutePaths.login ||
      target == RoutePaths.locked ||
      target == RoutePaths.suspended ||
      target == RoutePaths.changePassword ||
      target == RoutePaths.legalAcceptance) {
    return RoutePaths.dashboard;
  }

  if (metadata == null) {
    return RoutePaths.dashboard;
  }

  // 6. Módulo da rota desativado -> rota segura (/dashboard)
  final requiredModule = metadata.requiredModule;
  if (requiredModule != null &&
      !input.enabledModules.contains(requiredModule)) {
    return target == RoutePaths.dashboard ? null : RoutePaths.dashboard;
  }

  // 7. Sigilo clínico e permissão RBAC -> rota segura (/dashboard)
  if (metadata.requiresClinicalAccess &&
      !hasClinicalSecrecyAccess(
        canViewClinicalData: input.canViewClinicalData,
        permissions: input.permissions,
      )) {
    return target == RoutePaths.dashboard ? null : RoutePaths.dashboard;
  }

  final requiredPermission = metadata.requiredPermission;
  if (requiredPermission != null &&
      !hasRbacPermission(input.permissions, requiredPermission)) {
    return target == RoutePaths.dashboard ? null : RoutePaths.dashboard;
  }

  if (!metadata.allowInReadOnly &&
      input.tenantStatus == TenantStatus.readOnly) {
    return target == RoutePaths.dashboard ? null : RoutePaths.dashboard;
  }

  return null;
}

/// Resolve o destino efetivo final (útil para asserções de tabela `CA-04`: `redirect ?? targetLocation`).
String resolveEffectiveDestination(RouteGuardInput input) {
  return resolveRouteRedirect(input) ?? input.targetLocation;
}
