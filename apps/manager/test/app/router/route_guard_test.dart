import 'package:flutter_test/flutter_test.dart';
import 'package:odontobit/app/router/route_guard.dart';
import 'package:odontobit/app/router/route_paths.dart';
import 'package:odontobit/core/modules/module_codes.dart';
import 'package:odontobit/core/session/session_state.dart';

void main() {
  group('CA-04 — Precedência determinística de gates no GoRouter', () {
    final cases =
        <
          ({
            String label,
            bool auth,
            bool locked,
            TenantStatus tenantStatus,
            bool pwdExp,
            bool legalPending,
            String targetLocation,
            String expectedDestination,
            bool expectNoRedirectLoop,
          })
        >[
          (
            label: 'nao autenticado -> /login',
            auth: false,
            locked: false,
            tenantStatus: TenantStatus.active,
            pwdExp: false,
            legalPending: false,
            targetLocation: RoutePaths.dashboard,
            expectedDestination: RoutePaths.login,
            expectNoRedirectLoop: false,
          ),
          (
            label: 'bloqueado por inatividade -> /locked',
            auth: true,
            locked: true,
            tenantStatus: TenantStatus.active,
            pwdExp: false,
            legalPending: false,
            targetLocation: RoutePaths.dashboard,
            expectedDestination: RoutePaths.locked,
            expectNoRedirectLoop: false,
          ),
          (
            label:
                'SUSPENDED prevalece sobre PASSWORD_EXPIRED e LEGAL_ACCEPTANCE',
            auth: true,
            locked: false,
            tenantStatus: TenantStatus.suspended,
            pwdExp: true,
            legalPending: true,
            targetLocation: RoutePaths.dashboard,
            expectedDestination: RoutePaths.suspended,
            expectNoRedirectLoop: false,
          ),
          (
            label: 'PASSWORD_EXPIRED prevalece sobre LEGAL_ACCEPTANCE',
            auth: true,
            locked: false,
            tenantStatus: TenantStatus.active,
            pwdExp: true,
            legalPending: true,
            targetLocation: RoutePaths.dashboard,
            expectedDestination: RoutePaths.changePassword,
            expectNoRedirectLoop: false,
          ),
          (
            label: 'LEGAL_ACCEPTANCE pendente -> /legal-acceptance',
            auth: true,
            locked: false,
            tenantStatus: TenantStatus.active,
            pwdExp: false,
            legalPending: true,
            targetLocation: RoutePaths.dashboard,
            expectedDestination: RoutePaths.legalAcceptance,
            expectNoRedirectLoop: false,
          ),
          (
            label:
                'READ_ONLY + LEGAL_ACCEPTANCE preserva rota de exportação legal /exports/legal',
            auth: true,
            locked: false,
            tenantStatus: TenantStatus.readOnly,
            pwdExp: false,
            legalPending: true,
            targetLocation: RoutePaths.legalExports,
            expectedDestination: RoutePaths.legalExports,
            expectNoRedirectLoop: true,
          ),
          (
            label: 'PASSWORD_EXPIRED já na rota /auth/change-password sem loop',
            auth: true,
            locked: false,
            tenantStatus: TenantStatus.active,
            pwdExp: true,
            legalPending: false,
            targetLocation: RoutePaths.changePassword,
            expectedDestination: RoutePaths.changePassword,
            expectNoRedirectLoop: true,
          ),
        ];

    for (final testCase in cases) {
      test(
        'CA-04 — Resolvedor de redirecionamento do GoRouter (${testCase.label})',
        () {
          final input = RouteGuardInput(
            isAuthenticated: testCase.auth,
            isLocked: testCase.locked,
            tenantStatus: testCase.tenantStatus,
            passwordExpired: testCase.pwdExp,
            legalAcceptancePending: testCase.legalPending,
            targetLocation: testCase.targetLocation,
            enabledModules: const <String>{
              ModuleCodes.core,
              ModuleCodes.patients,
              ModuleCodes.agenda,
            },
          );

          final redirect = resolveRouteRedirect(input);
          final destination = resolveEffectiveDestination(input);

          expect(destination, testCase.expectedDestination);
          if (testCase.expectNoRedirectLoop) {
            expect(redirect, isNull);
          } else {
            expect(redirect, testCase.expectedDestination);
          }
        },
      );
    }
  });
}
