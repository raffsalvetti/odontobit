import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:odontobit/app/router/app_router.dart';
import 'package:odontobit/app/theme/app_theme.dart';
import 'package:odontobit/core/config/app_config.dart';
import 'package:odontobit/core/session/session_bootstrap_provider.dart';
import 'package:odontobit/generated/l10n/app_localizations.dart';

/// Raiz modular da aplicação OdontoBit Manager (`ADR-0006`).
class OdontoBitApp extends ConsumerWidget {
  const OdontoBitApp({super.key, this.config});

  final AppConfig? config;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionAsync = ref.watch(sessionBootstrapProvider);
    if (!sessionAsync.hasValue && !sessionAsync.hasError) {
      return MaterialApp(
        onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        locale: const Locale('pt', 'BR'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }

    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      locale: const Locale('pt', 'BR'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: router,
    );
  }
}
