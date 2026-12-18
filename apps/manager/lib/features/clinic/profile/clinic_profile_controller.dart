import 'dart:async';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:odontobit/generated/api/export.dart';

/// Códigos de feedback estruturado exibidos na tela de perfil e branding da clínica.
enum ClinicProfileFeedbackKind {
  none,
  saved,
  logoUpdated,
  invalidLogoFile,
  planLimitExceeded,
  concurrentModification,
  validationError,
  genericError,
}

/// Estado reativo da tela Configurações -> Dados da Clínica e Identidade Visual (`US-02-01a`).
@immutable
class ClinicProfileUiState {
  const ClinicProfileUiState({
    this.profile,
    this.isSaving = false,
    this.isUploadingLogo = false,
    this.feedbackKind = ClinicProfileFeedbackKind.none,
    this.errorDetail,
    this.limitCurrentUsage,
    this.limitMaxAllowed,
  });

  final ClinicProfileDto? profile;
  final bool isSaving;
  final bool isUploadingLogo;
  final ClinicProfileFeedbackKind feedbackKind;
  final String? errorDetail;
  final int? limitCurrentUsage;
  final int? limitMaxAllowed;

  ClinicProfileUiState copyWith({
    ClinicProfileDto? profile,
    bool? isSaving,
    bool? isUploadingLogo,
    ClinicProfileFeedbackKind? feedbackKind,
    String? errorDetail,
    int? limitCurrentUsage,
    int? limitMaxAllowed,
    bool clearFeedback = false,
  }) {
    return ClinicProfileUiState(
      profile: profile ?? this.profile,
      isSaving: isSaving ?? this.isSaving,
      isUploadingLogo: isUploadingLogo ?? this.isUploadingLogo,
      feedbackKind: clearFeedback
          ? ClinicProfileFeedbackKind.none
          : (feedbackKind ?? this.feedbackKind),
      errorDetail: clearFeedback ? null : (errorDetail ?? this.errorDetail),
      limitCurrentUsage: clearFeedback
          ? null
          : (limitCurrentUsage ?? this.limitCurrentUsage),
      limitMaxAllowed: clearFeedback
          ? null
          : (limitMaxAllowed ?? this.limitMaxAllowed),
    );
  }
}

/// Controller Riverpod (contrato/stub Red) da tela Dados da Clínica e Identidade Visual (`US-02-01a`).
class ClinicProfileController extends AsyncNotifier<ClinicProfileUiState> {
  @override
  FutureOr<ClinicProfileUiState> build() async {
    return const ClinicProfileUiState();
  }

  Future<void> reload() async {
    throw UnimplementedError('reload not implemented');
  }

  Future<bool> saveProfile(UpdateClinicProfileHttpInputBody body) async {
    throw UnimplementedError('saveProfile not implemented');
  }

  Future<bool> uploadLogo({
    required CreateClinicLogoUploadUrlhttpInputBodyVariant variant,
    required XFile file,
  }) async {
    throw UnimplementedError('uploadLogo not implemented');
  }
}

/// Provider do controller de perfil institucional e branding da clínica.
final clinicProfileControllerProvider =
    AsyncNotifierProvider<ClinicProfileController, ClinicProfileUiState>(
      ClinicProfileController.new,
    );
