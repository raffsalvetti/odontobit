import 'package:flutter/material.dart';

/// Escala tipográfica canônica do OdontoBit Manager usando a fonte `Inter`
/// embutida localmente (`assets/fonts/inter/`).
abstract final class AppTypography {
  static const String fontFamily = 'Inter';

  /// Constrói o [TextTheme] completo conforme a escala oficial da marca.
  static TextTheme textTheme({
    required ColorScheme colorScheme,
    String fontFamily = AppTypography.fontFamily,
    String? displayFontFamily,
  }) {
    final effectiveDisplayFamily = displayFontFamily ?? fontFamily;

    return TextTheme(
      displaySmall: TextStyle(
        fontFamily: effectiveDisplayFamily,
        fontSize: 36,
        height: 1.20,
        fontWeight: FontWeight.w700,
        color: colorScheme.onSurface,
      ),
      headlineLarge: TextStyle(
        fontFamily: effectiveDisplayFamily,
        fontSize: 28,
        height: 1.25,
        fontWeight: FontWeight.w700,
        color: colorScheme.onSurface,
      ),
      headlineSmall: TextStyle(
        fontFamily: effectiveDisplayFamily,
        fontSize: 22,
        height: 1.30,
        fontWeight: FontWeight.w600,
        color: colorScheme.onSurface,
      ),
      titleLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 18,
        height: 1.35,
        fontWeight: FontWeight.w600,
        color: colorScheme.onSurface,
      ),
      titleMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 16,
        height: 1.40,
        fontWeight: FontWeight.w600,
        color: colorScheme.onSurface,
      ),
      titleSmall: TextStyle(
        fontFamily: fontFamily,
        fontSize: 14,
        height: 1.40,
        fontWeight: FontWeight.w600,
        color: colorScheme.onSurface,
      ),
      bodyLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 15,
        height: 1.50,
        fontWeight: FontWeight.w400,
        color: colorScheme.onSurface,
      ),
      bodyMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 14,
        height: 1.45,
        fontWeight: FontWeight.w400,
        color: colorScheme.onSurface,
      ),
      bodySmall: TextStyle(
        fontFamily: fontFamily,
        fontSize: 12,
        height: 1.40,
        fontWeight: FontWeight.w400,
        color: colorScheme.onSurfaceVariant,
      ),
      labelLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 14,
        height: 1.20,
        fontWeight: FontWeight.w600,
        color: colorScheme.onSurface,
      ),
      labelMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 12,
        height: 1.20,
        fontWeight: FontWeight.w600,
        color: colorScheme.onSurface,
      ),
      labelSmall: TextStyle(
        fontFamily: fontFamily,
        fontSize: 11,
        height: 1.20,
        fontWeight: FontWeight.w500,
        color: colorScheme.onSurfaceVariant,
      ),
    );
  }

  /// Aplica `FontFeature.tabularFigures()` sem perder recursos tipográficos
  /// pré-existentes no [style]. Obrigatório em valores monetários, horários da
  /// agenda, cronômetros da sala de espera, `record_number` e contadores.
  static TextStyle tabular(TextStyle style) {
    final existing = style.fontFeatures ?? const <FontFeature>[];
    final hasTabular = existing.any(
      (feature) => feature.feature == 'tnum' && feature.value == 1,
    );
    if (hasTabular) {
      return style;
    }
    return style.copyWith(
      fontFeatures: <FontFeature>[
        ...existing,
        const FontFeature.tabularFigures(),
      ],
    );
  }
}
