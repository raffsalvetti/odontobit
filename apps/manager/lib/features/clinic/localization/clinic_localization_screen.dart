import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:odontobit/app/keys/widget_keys.dart';
import 'package:odontobit/generated/l10n/app_localizations.dart';

/// Tela Configurações -> Localização e Idioma (stub mínimo da fase Red — `US-01-06b`).
class ClinicLocalizationScreen extends ConsumerWidget {
  const ClinicLocalizationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      key: AppWidgetKeys.clinicLocalizationScreen,
      body: Center(child: Text(l10n.localizationSettingsTitle)),
    );
  }
}
