import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:odontobit/app/keys/widget_keys.dart';
import 'package:odontobit/app/router/route_paths.dart';
import 'package:odontobit/app/theme/app_tokens.dart';
import 'package:odontobit/core/auth/permission_codes.dart';
import 'package:odontobit/core/modules/module_codes.dart';
import 'package:odontobit/core/session/session_bootstrap_provider.dart';
import 'package:odontobit/generated/l10n/app_localizations.dart';

/// Tela de entrada do módulo `MOD-CORE` (Clínica), conectando as configurações institucionais e regionais.
class ClinicPlaceholderScreen extends ConsumerWidget {
  const ClinicPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final permissions = ref.watch(permissionsProvider);
    final hasClinicView = hasRbacPermission(
      permissions,
      PermissionCodes.clinicView,
    );

    return SingleChildScrollView(
      key: AppWidgetKeys.clinicScreen,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l10n.navClinic,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(l10n.placeholderModuleDescription(ModuleCodes.core)),
          if (hasClinicView) ...<Widget>[
            const SizedBox(height: AppSpacing.xl),
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: <Widget>[
                SizedBox(
                  width: 340,
                  child: Card(
                    child: ListTile(
                      leading: const Icon(Icons.business_outlined),
                      title: Text(l10n.clinicProfileTitle),
                      subtitle: Text(l10n.clinicProfileShortcutDescription),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.go(RoutePaths.clinicProfileSettings),
                    ),
                  ),
                ),
                SizedBox(
                  width: 340,
                  child: Card(
                    child: ListTile(
                      leading: const Icon(Icons.language_outlined),
                      title: Text(l10n.localizationSettingsTitle),
                      subtitle: Text(
                        l10n.clinicLocalizationShortcutDescription,
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.go(RoutePaths.localizationSettings),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
