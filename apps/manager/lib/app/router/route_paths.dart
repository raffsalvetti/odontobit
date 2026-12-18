/// Caminhos canônicos das rotas declarativas no `GoRouter` (`06-US-01-03a`, `ADR-0006`).
abstract final class RoutePaths {
  static const String login = '/login';
  static const String locked = '/locked';
  static const String suspended = '/suspended';
  static const String changePassword = '/auth/change-password';
  static const String legalAcceptance = '/legal-acceptance';
  static const String dashboard = '/dashboard';
  static const String clinic = '/clinica';
  static const String patients = '/pacientes';
  static const String agenda = '/agenda';
  static const String services = '/servicos';
  static const String clinical = '/prontuario';
  static const String financial = '/financeiro';
  static const String reports = '/relatorios';
  static const String legalExports = '/exports/legal';
  static const String localizationSettings = '/settings/localization';
  static const String clinicProfileSettings = '/settings/clinic-profile';
}
