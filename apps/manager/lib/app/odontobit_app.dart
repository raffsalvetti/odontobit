import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:odontobit/app/router/app_router.dart';
import 'package:odontobit/app/theme/app_theme.dart';
import 'package:odontobit/core/config/app_config.dart';
import 'package:odontobit/core/session/session_bootstrap_provider.dart';
import 'package:odontobit/core/widgets/app_toast.dart';
import 'package:odontobit/generated/l10n/app_localizations.dart';

/// Analisa uma tag BCP 47 (ex.: `pt-BR`, `es-BO`) em [Locale] sem depender de literais fixos.
Locale? parseBcp47Locale(String? bcp47Locale) {
  if (bcp47Locale == null || bcp47Locale.trim().isEmpty) {
    return null;
  }
  final parts = bcp47Locale
      .trim()
      .split(RegExp('[-_]'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) {
    return null;
  }

  final languageCode = parts.first.toLowerCase();
  String? countryCode;
  if (parts.length >= 2) {
    final candidate = parts[1].length == 4 && parts.length >= 3
        ? parts[2]
        : parts[1];
    if (candidate.length == 2 || candidate.length == 3) {
      countryCode = candidate.toUpperCase();
    }
  }

  return Locale(languageCode, countryCode);
}

/// Resolve um identificador BCP 47 (ex.: `pt-BR`, `es-AR`) contra [supportedLocales]
/// sem literais fixos de país ou idioma no núcleo (`ADR-0008`).
Locale? resolveSupportedUiLocale(
  String? bcp47Locale, {
  List<Locale> supportedLocales = AppLocalizations.supportedLocales,
}) {
  final parsed = parseBcp47Locale(bcp47Locale);
  if (parsed == null) {
    return null;
  }

  final languageCode = parsed.languageCode.toLowerCase();
  final countryCode = parsed.countryCode?.toUpperCase();

  for (final supported in supportedLocales) {
    if (supported.languageCode.toLowerCase() == languageCode &&
        (supported.countryCode ?? '').toUpperCase() == (countryCode ?? '')) {
      return supported;
    }
  }
  for (final supported in supportedLocales) {
    if (supported.languageCode.toLowerCase() == languageCode &&
        (supported.countryCode == null || supported.countryCode!.isEmpty)) {
      return supported;
    }
  }
  for (final supported in supportedLocales) {
    if (supported.languageCode.toLowerCase() == languageCode) {
      return supported;
    }
  }
  return null;
}

/// Callback de resolução para [MaterialApp.localeResolutionCallback], degradando tags
/// ainda não traduzidas no MVP (ex.: `en-US`, `es-BO`) para o locale regional padrão suportado.
Locale resolveUiLocaleWithFallback(
  Locale? locale,
  Iterable<Locale> supportedLocales,
) {
  final list = supportedLocales.toList(growable: false);
  if (list.isEmpty) {
    return AppLocalizations.supportedLocales.firstWhere(
      (supported) => supported.countryCode?.isNotEmpty ?? false,
      orElse: () => AppLocalizations.supportedLocales.first,
    );
  }

  if (locale != null) {
    final requestedLang = locale.languageCode.toLowerCase();
    final requestedCountry = (locale.countryCode ?? '').toUpperCase();

    for (final supported in list) {
      if (supported.languageCode.toLowerCase() == requestedLang &&
          (supported.countryCode ?? '').toUpperCase() == requestedCountry) {
        return supported;
      }
    }
    for (final supported in list) {
      if (supported.languageCode.toLowerCase() == requestedLang &&
          (supported.countryCode?.isNotEmpty ?? false)) {
        return supported;
      }
    }
    for (final supported in list) {
      if (supported.languageCode.toLowerCase() == requestedLang) {
        return supported;
      }
    }
  }

  for (final supported in list) {
    if (supported.countryCode?.isNotEmpty ?? false) {
      return supported;
    }
  }
  return list.first;
}

/// Raiz modular da aplicação OdontoBit Manager (`ADR-0006`).
class OdontoBitApp extends ConsumerWidget {
  const OdontoBitApp({super.key, this.config});

  final AppConfig? config;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionAsync = ref.watch(sessionBootstrapProvider);
    final effectiveUiLocale =
        sessionAsync.valueOrNull?.bootstrap?.effectiveUiLocale;
    final desiredLocale =
        resolveSupportedUiLocale(effectiveUiLocale) ??
        parseBcp47Locale(effectiveUiLocale);

    if (!sessionAsync.hasValue && !sessionAsync.hasError) {
      return MaterialApp(
        onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        locale: desiredLocale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        localeResolutionCallback: resolveUiLocaleWithFallback,
        builder: (context, child) =>
            AppToastHost(child: child ?? const SizedBox.shrink()),
        home: const Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }

    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      locale: desiredLocale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      localeResolutionCallback: resolveUiLocaleWithFallback,
      builder: (context, child) =>
          AppToastHost(child: child ?? const SizedBox.shrink()),
      routerConfig: router,
    );
  }
}
