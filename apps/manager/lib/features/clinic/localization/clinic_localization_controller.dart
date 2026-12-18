import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:odontobit/generated/api/export.dart';

/// Estado reativo da tela Configurações -> Localização e Idioma (`US-01-06b`).
@immutable
class ClinicLocalizationUiState {
  const ClinicLocalizationUiState({
    this.data,
    this.isSavingRegional = false,
    this.isSavingPersonalLocale = false,
    this.hasConcurrentConflict = false,
    this.errorMessage,
  });

  final ClinicLocalizationDto? data;
  final bool isSavingRegional;
  final bool isSavingPersonalLocale;
  final bool hasConcurrentConflict;
  final String? errorMessage;
}

/// Controller Riverpod da tela Configurações -> Localização e Idioma (stub da fase Red).
class ClinicLocalizationController
    extends AsyncNotifier<ClinicLocalizationUiState> {
  @override
  FutureOr<ClinicLocalizationUiState> build() {
    return const ClinicLocalizationUiState();
  }

  Future<void> reload() async {
    throw UnimplementedError(
      'ClinicLocalizationController.reload not implemented',
    );
  }

  Future<void> saveRegionalLocalization({
    required String countryCode,
    required String locale,
    required String currencyCode,
    required String timezone,
  }) async {
    throw UnimplementedError(
      'ClinicLocalizationController.saveRegionalLocalization not implemented',
    );
  }

  Future<void> updatePersonalLocale(String? preferredLocale) async {
    throw UnimplementedError(
      'ClinicLocalizationController.updatePersonalLocale not implemented',
    );
  }
}

/// Provider do controller de localização regional da clínica e preferência pessoal de idioma.
final clinicLocalizationControllerProvider =
    AsyncNotifierProvider<
      ClinicLocalizationController,
      ClinicLocalizationUiState
    >(ClinicLocalizationController.new);
