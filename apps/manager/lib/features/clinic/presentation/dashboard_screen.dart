import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:odontobit/app/keys/widget_keys.dart';
import 'package:odontobit/app/router/route_paths.dart';
import 'package:odontobit/core/auth/permission_codes.dart';
import 'package:odontobit/core/modules/module_codes.dart';
import 'package:odontobit/core/widgets/module_gate.dart';
import 'package:odontobit/core/widgets/permission_gate.dart';
import 'package:odontobit/core/widgets/read_only_action_guard.dart';
import 'package:odontobit/generated/l10n/app_localizations.dart';

/// Painel inicial adaptativo com cards protegidos por `ModuleGate`, `PermissionGate` e `ReadOnlyActionGuard`.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return SingleChildScrollView(
      key: AppWidgetKeys.dashboardScreen,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l10n.dashboardTitle,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              OutlinedButton.icon(
                key: AppWidgetKeys.dashboardReadActionButton,
                onPressed: () {},
                icon: const Icon(Icons.visibility_outlined),
                label: Text(l10n.actionViewDetails),
              ),
              ReadOnlyActionGuard(
                builder: (context, {required isEnabled}) => FilledButton.icon(
                  key: AppWidgetKeys.dashboardMutateActionButton,
                  onPressed: isEnabled ? () {} : null,
                  icon: const Icon(Icons.add),
                  label: Text(l10n.actionCreateRecord),
                ),
              ),
              ReadOnlyActionGuard(
                allowInReadOnly: true,
                builder: (context, {required isEnabled}) => OutlinedButton.icon(
                  key: AppWidgetKeys.dashboardLegalExportActionButton,
                  onPressed: isEnabled
                      ? () => context.go(RoutePaths.legalExports)
                      : null,
                  icon: const Icon(Icons.file_download_outlined),
                  label: Text(l10n.legalExportsTriggerButton),
                ),
              ),
              ModuleGate(
                moduleCode: ModuleCodes.clinical,
                child: PermissionGate(
                  permission: PermissionCodes.clinicalEvolutionsView,
                  requireClinicalAccess: true,
                  child: OutlinedButton.icon(
                    key: AppWidgetKeys.dashboardClinicalActionButton,
                    onPressed: () => context.go(RoutePaths.clinical),
                    icon: const Icon(Icons.assignment_outlined),
                    label: Text(l10n.navClinical),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: <Widget>[
              ModuleGate(
                moduleCode: ModuleCodes.core,
                child: _DashboardModuleCard(
                  key: AppWidgetKeys.dashboardCardClinic,
                  title: l10n.dashboardClinicCardTitle,
                  icon: Icons.local_hospital_outlined,
                  onTap: () => context.go(RoutePaths.clinic),
                ),
              ),
              ModuleGate(
                moduleCode: ModuleCodes.patients,
                child: _DashboardModuleCard(
                  key: AppWidgetKeys.dashboardCardPatients,
                  title: l10n.dashboardPatientsCardTitle,
                  icon: Icons.people_outline,
                  onTap: () => context.go(RoutePaths.patients),
                ),
              ),
              ModuleGate(
                moduleCode: ModuleCodes.agenda,
                child: _DashboardModuleCard(
                  key: AppWidgetKeys.dashboardCardAgenda,
                  title: l10n.dashboardAgendaCardTitle,
                  icon: Icons.calendar_today_outlined,
                  onTap: () => context.go(RoutePaths.agenda),
                ),
              ),
              ModuleGate(
                moduleCode: ModuleCodes.services,
                child: _DashboardModuleCard(
                  key: AppWidgetKeys.dashboardCardServices,
                  title: l10n.dashboardServicesCardTitle,
                  icon: Icons.medical_services_outlined,
                  onTap: () => context.go(RoutePaths.services),
                ),
              ),
              ModuleGate(
                moduleCode: ModuleCodes.clinical,
                child: PermissionGate(
                  permission: PermissionCodes.clinicalEvolutionsView,
                  requireClinicalAccess: true,
                  child: _DashboardModuleCard(
                    key: AppWidgetKeys.dashboardCardClinical,
                    title: l10n.dashboardClinicalCardTitle,
                    icon: Icons.assignment_outlined,
                    onTap: () => context.go(RoutePaths.clinical),
                  ),
                ),
              ),
              ModuleGate(
                moduleCode: ModuleCodes.financial,
                child: _DashboardModuleCard(
                  key: AppWidgetKeys.dashboardCardFinancial,
                  title: l10n.dashboardFinancialCardTitle,
                  icon: Icons.account_balance_wallet_outlined,
                  onTap: () => context.go(RoutePaths.financial),
                ),
              ),
              ModuleGate(
                moduleCode: ModuleCodes.reports,
                child: _DashboardModuleCard(
                  key: AppWidgetKeys.dashboardCardReports,
                  title: l10n.dashboardReportsCardTitle,
                  icon: Icons.bar_chart_outlined,
                  onTap: () => context.go(RoutePaths.reports),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DashboardModuleCard extends StatelessWidget {
  const _DashboardModuleCard({
    required this.title,
    required this.icon,
    required this.onTap,
    super.key,
  });

  final String title;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 240,
      child: Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(icon, size: 28),
                const SizedBox(height: 12),
                Text(title, style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
