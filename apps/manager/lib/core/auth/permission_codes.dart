/// Códigos canônicos de permissões RBAC avaliados pela interface (`ADR-0003`, `contratos-api-mvp.md`).
abstract final class PermissionCodes {
  static const String clinicView = 'core:clinic:view';
  static const String clinicEdit = 'core:clinic:edit';
  static const String clinicConfigure = 'core:clinic:configure';
  static const String patientsView = 'patients:records:view';
  static const String patientsCreate = 'patients:records:create';
  static const String patientsExport = 'patients:records:export';
  static const String agendaView = 'agenda:appointments:view';
  static const String servicesView = 'services:catalog:view';
  static const String clinicalPrefix = 'clinical:';
  static const String clinicalEvolutionsView = 'clinical:evolutions:view';
  static const String financialView = 'financial:entries:view';
  static const String reportsView = 'reports:dashboard:view';
}

/// Verifica se o conjunto de permissões atende à permissão solicitada (suportando wildcard `domain:*`).
bool hasRbacPermission(Set<String> permissions, String requiredPermission) {
  if (permissions.contains('*') || permissions.contains(requiredPermission)) {
    return true;
  }
  for (final granted in permissions) {
    if (granted.endsWith(':*')) {
      final prefix = granted.substring(0, granted.length - 1);
      if (requiredPermission.startsWith(prefix)) {
        return true;
      }
    }
  }
  return false;
}

/// Verifica sigilo clínico (`RF-PER-005`): exige flag `canViewClinicalData` e permissão `clinical:*`.
bool hasClinicalSecrecyAccess({
  required bool canViewClinicalData,
  required Set<String> permissions,
}) {
  if (!canViewClinicalData) {
    return false;
  }
  return permissions.contains('*') ||
      permissions.any((p) => p.startsWith(PermissionCodes.clinicalPrefix));
}
