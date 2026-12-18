import 'package:flutter/material.dart';
import 'package:odontobit/app/keys/widget_keys.dart';
import 'package:odontobit/core/modules/module_codes.dart';
import 'package:odontobit/generated/l10n/app_localizations.dart';

/// Tela placeholder segura do módulo `MOD-SERV` (Catálogo de Serviços).
class ServicesPlaceholderScreen extends StatelessWidget {
  const ServicesPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      key: AppWidgetKeys.servicesScreen,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l10n.navServices,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(l10n.placeholderModuleDescription(ModuleCodes.services)),
        ],
      ),
    );
  }
}
