import 'package:flutter/material.dart';

/// Tema responsivo base do OdontoBit Manager (`ADR-0006`).
abstract final class AppTheme {
  static const Color brandSeedColor = Color(0xFF0B6E99);

  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: brandSeedColor),
    );
  }
}
