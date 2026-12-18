import 'package:flutter/material.dart';
import 'package:odontobit/app/theme/app_semantic_colors.dart';
import 'package:odontobit/app/theme/app_tokens.dart';
import 'package:odontobit/app/theme/app_typography.dart';

/// Tema Material 3 oficial do OdontoBit Manager (`ADR-0006`).
///
/// Personalidade **Clínico Moderno & Sereno**, Modo Claro no MVP (com contrato
/// preparado em [ColorScheme] + [AppSemanticColors] para introdução futura de
/// `dark()` sem refatoração nas features).
abstract final class AppTheme {
  static const Color brandSeedColor = Color(0xFF0B6E99);

  /// [ColorScheme] oficial do Modo Claro com superfícies frias de alto
  /// contraste WCAG 2.1 AA.
  static ColorScheme lightColorScheme() {
    return ColorScheme.fromSeed(seedColor: brandSeedColor).copyWith(
      primary: brandSeedColor,
      onPrimary: const Color(0xFFFFFFFF),
      primaryContainer: const Color(0xFFD6EEF9),
      onPrimaryContainer: const Color(0xFF06344A),
      secondary: const Color(0xFF0F766E),
      onSecondary: const Color(0xFFFFFFFF),
      secondaryContainer: const Color(0xFFD3F3EE),
      onSecondaryContainer: const Color(0xFF093B36),
      surface: const Color(0xFFF8FAFC),
      surfaceContainerLowest: const Color(0xFFFFFFFF),
      surfaceContainerLow: const Color(0xFFF1F5F9),
      surfaceContainer: const Color(0xFFE8EEF4),
      surfaceContainerHighest: const Color(0xFFDCE4EE),
      onSurface: const Color(0xFF0F172A),
      onSurfaceVariant: const Color(0xFF475569),
      outline: const Color(0xFF64748B),
      outlineVariant: const Color(0xFFCBD5E1),
      error: const Color(0xFFB91C1C),
      onError: const Color(0xFFFFFFFF),
      errorContainer: const Color(0xFFFEE2E2),
      onErrorContainer: const Color(0xFF7F1D1D),
    );
  }

  /// Monta o [ThemeData] oficial do Modo Claro para o OdontoBit Manager.
  static ThemeData light() {
    final colorScheme = lightColorScheme();
    final textTheme = AppTypography.textTheme(colorScheme: colorScheme);
    final hairlineBorder = BorderSide(color: colorScheme.outlineVariant);

    OutlineInputBorder inputBorder(Color color, {double width = 1}) {
      return OutlineInputBorder(
        borderRadius: AppRadius.borderMd,
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      fontFamily: AppTypography.fontFamily,
      textTheme: textTheme,
      extensions: const <ThemeExtension<dynamic>>[AppSemanticColors.light],
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        backgroundColor: colorScheme.surfaceContainerLowest,
        foregroundColor: colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textTheme.titleLarge,
        shape: Border(bottom: hairlineBorder),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: colorScheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.borderLg,
          side: hairlineBorder,
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: colorScheme.surfaceContainerLow,
        indicatorColor: colorScheme.primaryContainer,
        selectedIconTheme: IconThemeData(color: colorScheme.onPrimaryContainer),
        unselectedIconTheme: IconThemeData(color: colorScheme.onSurfaceVariant),
        selectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: colorScheme.onPrimaryContainer,
        ),
        unselectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: colorScheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 2,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: colorScheme.onSurfaceVariant,
        selectedColor: colorScheme.onPrimaryContainer,
        selectedTileColor: colorScheme.primaryContainer,
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        thickness: AppLayout.hairlineBorderWidth,
        space: AppLayout.hairlineBorderWidth,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerLowest,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        labelStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
        floatingLabelStyle: textTheme.bodySmall?.copyWith(
          color: colorScheme.primary,
          fontWeight: FontWeight.w600,
        ),
        helperStyle: textTheme.bodySmall,
        errorStyle: textTheme.bodySmall?.copyWith(color: colorScheme.error),
        border: inputBorder(colorScheme.outline),
        enabledBorder: inputBorder(colorScheme.outline),
        focusedBorder: inputBorder(
          colorScheme.primary,
          width: AppLayout.focusRingWidth,
        ),
        errorBorder: inputBorder(colorScheme.error),
        focusedErrorBorder: inputBorder(
          colorScheme.error,
          width: AppLayout.focusRingWidth,
        ),
        disabledBorder: inputBorder(colorScheme.outlineVariant),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, AppLayout.inputHeightDesktop),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.borderLg),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, AppLayout.inputHeightDesktop),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          side: BorderSide(color: colorScheme.outline),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.borderLg),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, AppLayout.inputHeightDesktop),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.borderMd),
          textStyle: textTheme.labelLarge,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.borderXl,
          side: hairlineBorder,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colorScheme.surfaceContainerLow,
        selectedColor: colorScheme.primaryContainer,
        side: hairlineBorder,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.borderPill),
        labelStyle: textTheme.labelMedium,
      ),
      tabBarTheme: TabBarThemeData(
        labelStyle: textTheme.labelLarge,
        unselectedLabelStyle: textTheme.labelLarge,
        labelColor: colorScheme.primary,
        unselectedLabelColor: colorScheme.onSurfaceVariant,
        indicatorColor: colorScheme.primary,
        dividerColor: colorScheme.outlineVariant,
      ),
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll<Color>(
          colorScheme.surfaceContainerHighest,
        ),
        headingTextStyle: textTheme.titleSmall,
        dataTextStyle: textTheme.bodyMedium,
        dataRowMinHeight: AppLayout.tableRowHeight,
        dataRowMaxHeight: AppLayout.tableRowHeight,
        dividerThickness: AppLayout.hairlineBorderWidth,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.borderMd),
      ),
    );
  }
}
