import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:odontobit/app/router/route_guard.dart';
import 'package:odontobit/app/router/route_paths.dart';
import 'package:odontobit/app/shell/adaptive_app_shell.dart';
import 'package:odontobit/core/session/session_bootstrap_provider.dart';
import 'package:odontobit/core/session/session_state.dart';
import 'package:odontobit/features/agenda/presentation/agenda_placeholder_screen.dart';
import 'package:odontobit/features/clinic/localization/clinic_localization_screen.dart';
import 'package:odontobit/features/clinic/presentation/change_password_screen.dart';
import 'package:odontobit/features/clinic/presentation/clinic_placeholder_screen.dart';
import 'package:odontobit/features/clinic/presentation/dashboard_screen.dart';
import 'package:odontobit/features/clinic/presentation/legal_acceptance_screen.dart';
import 'package:odontobit/features/clinic/presentation/legal_exports_screen.dart';
import 'package:odontobit/features/clinic/presentation/locked_screen.dart';
import 'package:odontobit/features/clinic/presentation/login_screen.dart';
import 'package:odontobit/features/clinic/presentation/suspended_screen.dart';
import 'package:odontobit/features/clinic/profile/clinic_profile_screen.dart';
import 'package:odontobit/features/clinical/presentation/clinical_placeholder_screen.dart';
import 'package:odontobit/features/financial/presentation/financial_placeholder_screen.dart';
import 'package:odontobit/features/patients/presentation/patients_placeholder_screen.dart';
import 'package:odontobit/features/reports/presentation/reports_placeholder_screen.dart';
import 'package:odontobit/features/services/presentation/services_placeholder_screen.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  void notify() {
    notifyListeners();
  }
}

/// Provider da localização inicial do `GoRouter` (sobrescrevível em testes de deep link).
final initialRouteLocationProvider = Provider<String>(
  (ref) => RoutePaths.dashboard,
);

/// Constrói o `GoRouter` modular com guards declarativos de sessão, assinatura, módulo e RBAC.
final appRouterProvider = Provider<GoRouter>((ref) {
  final initialLocation = ref.watch(initialRouteLocationProvider);
  final refreshNotifier = _RouterRefreshNotifier();

  ref.listen<AsyncValue<SessionState>>(
    sessionBootstrapProvider,
    (_, _) => refreshNotifier.notify(),
  );
  ref.onDispose(refreshNotifier.dispose);

  final router = GoRouter(
    initialLocation: initialLocation,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final sessionAsync = ref.read(sessionBootstrapProvider);
      if (sessionAsync.isLoading && !sessionAsync.hasValue) {
        return null;
      }
      final session =
          sessionAsync.valueOrNull ?? const SessionState.unauthenticated();
      return resolveRouteRedirect(
        RouteGuardInput.fromSessionState(
          session: session,
          targetLocation: state.uri.path,
        ),
      );
    },
    routes: <RouteBase>[
      GoRoute(
        path: RoutePaths.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: RoutePaths.locked,
        builder: (context, state) => const LockedScreen(),
      ),
      GoRoute(
        path: RoutePaths.suspended,
        builder: (context, state) => const SuspendedScreen(),
      ),
      GoRoute(
        path: RoutePaths.changePassword,
        builder: (context, state) => const ChangePasswordScreen(),
      ),
      GoRoute(
        path: RoutePaths.legalAcceptance,
        builder: (context, state) => const LegalAcceptanceScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            AdaptiveAppShell(currentLocation: state.uri.path, child: child),
        routes: <RouteBase>[
          GoRoute(
            path: RoutePaths.dashboard,
            builder: (context, state) => const DashboardScreen(),
          ),
          GoRoute(
            path: RoutePaths.clinic,
            builder: (context, state) => const ClinicPlaceholderScreen(),
          ),
          GoRoute(
            path: RoutePaths.patients,
            builder: (context, state) => const PatientsPlaceholderScreen(),
          ),
          GoRoute(
            path: RoutePaths.agenda,
            builder: (context, state) => const AgendaPlaceholderScreen(),
          ),
          GoRoute(
            path: RoutePaths.services,
            builder: (context, state) => const ServicesPlaceholderScreen(),
          ),
          GoRoute(
            path: RoutePaths.clinical,
            builder: (context, state) => const ClinicalPlaceholderScreen(),
          ),
          GoRoute(
            path: RoutePaths.financial,
            builder: (context, state) => const FinancialPlaceholderScreen(),
          ),
          GoRoute(
            path: RoutePaths.reports,
            builder: (context, state) => const ReportsPlaceholderScreen(),
          ),
          GoRoute(
            path: RoutePaths.legalExports,
            builder: (context, state) => const LegalExportsScreen(),
          ),
          GoRoute(
            path: RoutePaths.localizationSettings,
            builder: (context, state) => const ClinicLocalizationScreen(),
          ),
          GoRoute(
            path: RoutePaths.clinicProfileSettings,
            builder: (context, state) => const ClinicProfileScreen(),
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
