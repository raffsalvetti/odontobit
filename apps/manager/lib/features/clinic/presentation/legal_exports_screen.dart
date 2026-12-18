import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:odontobit/app/keys/widget_keys.dart';
import 'package:odontobit/core/widgets/read_only_action_guard.dart';
import 'package:odontobit/generated/l10n/app_localizations.dart';

/// Hub placeholder `/exports/legal` marcado com `allowInReadOnly: true` (`RF-PAC-009`, `RN-MOD-004`).
class LegalExportsScreen extends ConsumerWidget {
  const LegalExportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return SingleChildScrollView(
      key: AppWidgetKeys.legalExportsScreen,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l10n.legalExportsTitle,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.legalExportsDescription,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 20),
          ReadOnlyActionGuard(
            allowInReadOnly: true,
            builder: (context, {required isEnabled}) => FilledButton.icon(
              key: AppWidgetKeys.legalExportsTriggerButton,
              onPressed: isEnabled ? () {} : null,
              icon: const Icon(Icons.file_download_outlined),
              label: Text(l10n.legalExportsTriggerButton),
            ),
          ),
        ],
      ),
    );
  }
}
