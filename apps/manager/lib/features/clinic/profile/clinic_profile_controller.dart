import 'dart:async';

import 'package:dio/dio.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:odontobit/core/auth/permission_codes.dart';
import 'package:odontobit/core/config/app_config.dart';
import 'package:odontobit/core/network/api_exceptions.dart';
import 'package:odontobit/core/network/dio_client.dart';
import 'package:odontobit/core/session/session_bootstrap_provider.dart';
import 'package:odontobit/core/session/session_state.dart';
import 'package:odontobit/core/storage/session_id_storage.dart';
import 'package:odontobit/generated/api/export.dart';

/// Tamanho máximo permitido para logomarcas (2 MiB — `ADR-0005`, `RF-CLI-003`).
const int maxClinicLogoSizeBytes = 2 * 1024 * 1024;

/// Códigos de feedback estruturado exibidos na tela de perfil e branding da clínica.
enum ClinicProfileFeedbackKind {
  none,
  saved,
  logoUpdated,
  invalidLogoFile,
  planLimitExceeded,
  concurrentModification,
  countryDocumentError,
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
    this.errorField,
    this.errorReasonCode,
    this.errorParams,
    this.serverFieldErrors = const <String, String>{},
    this.limitCurrentUsage,
    this.limitMaxAllowed,
  });

  final ClinicProfileDto? profile;
  final bool isSaving;
  final bool isUploadingLogo;
  final ClinicProfileFeedbackKind feedbackKind;
  final String? errorDetail;
  final String? errorField;
  final String? errorReasonCode;
  final Map<String, String>? errorParams;
  final Map<String, String> serverFieldErrors;
  final int? limitCurrentUsage;
  final int? limitMaxAllowed;

  ClinicProfileUiState copyWith({
    ClinicProfileDto? profile,
    bool? isSaving,
    bool? isUploadingLogo,
    ClinicProfileFeedbackKind? feedbackKind,
    String? errorDetail,
    String? errorField,
    String? errorReasonCode,
    Map<String, String>? errorParams,
    Map<String, String>? serverFieldErrors,
    int? limitCurrentUsage,
    int? limitMaxAllowed,
    bool clearFeedback = false,
  }) {
    return ClinicProfileUiState(
      profile: profile ?? this.profile,
      isSaving: isSaving ?? this.isSaving,
      isUploadingLogo: isUploadingLogo ?? this.isUploadingLogo,
      feedbackKind:
          feedbackKind ??
          (clearFeedback ? ClinicProfileFeedbackKind.none : this.feedbackKind),
      errorDetail: clearFeedback ? null : (errorDetail ?? this.errorDetail),
      errorField: clearFeedback ? null : (errorField ?? this.errorField),
      errorReasonCode: clearFeedback
          ? null
          : (errorReasonCode ?? this.errorReasonCode),
      errorParams: clearFeedback ? null : (errorParams ?? this.errorParams),
      serverFieldErrors: clearFeedback
          ? const <String, String>{}
          : (serverFieldErrors ?? this.serverFieldErrors),
      limitCurrentUsage: clearFeedback
          ? null
          : (limitCurrentUsage ?? this.limitCurrentUsage),
      limitMaxAllowed: clearFeedback
          ? null
          : (limitMaxAllowed ?? this.limitMaxAllowed),
    );
  }
}

/// Controller Riverpod da tela Dados da Clínica e Identidade Visual (`US-02-01a`).
class ClinicProfileController extends AsyncNotifier<ClinicProfileUiState> {
  @override
  FutureOr<ClinicProfileUiState> build() async {
    final scope = ref.watch(
      sessionBootstrapProvider.select((asyncState) {
        final session = asyncState.valueOrNull;
        final bootstrap = session?.bootstrap;
        final permissions = session?.permissions ?? const <String>{};
        return (
          isAuthenticated: session?.isAuthenticated ?? false,
          tenantId: bootstrap?.tenantId,
          userId: bootstrap?.user.id,
          activeUnitId: session?.activeUnitId,
          hasClinicView: hasRbacPermission(
            permissions,
            PermissionCodes.clinicView,
          ),
        );
      }),
    );

    if (!scope.isAuthenticated || !scope.hasClinicView) {
      return const ClinicProfileUiState();
    }

    final session = ref.read(sessionBootstrapProvider).valueOrNull;
    try {
      final dto = await _fetchClinicProfile(session);
      return ClinicProfileUiState(profile: dto);
    } on Exception catch (error) {
      return _mapExceptionToState(const ClinicProfileUiState(), error);
    }
  }

  Future<void> reload() async {
    final session = ref.read(sessionBootstrapProvider).valueOrNull;
    final permissions = session?.permissions ?? const <String>{};
    if (!hasRbacPermission(permissions, PermissionCodes.clinicView)) {
      state = const AsyncData(ClinicProfileUiState());
      return;
    }

    final current = state.valueOrNull ?? const ClinicProfileUiState();
    try {
      final dto = await _fetchClinicProfile(session);
      state = AsyncData(ClinicProfileUiState(profile: dto));
    } on Exception catch (error) {
      state = AsyncData(_mapExceptionToState(current, error));
    }
  }

  Future<bool> saveProfile(UpdateClinicProfileHttpInputBody body) async {
    final currentState = state.valueOrNull;
    final currentProfile = currentState?.profile;
    if (currentState == null || currentProfile == null) {
      return false;
    }

    final session = ref.read(sessionBootstrapProvider).valueOrNull;
    final sessionId = ref.read(sessionIdStorageProvider).readSessionId();

    state = AsyncData(
      currentState.copyWith(isSaving: true, clearFeedback: true),
    );

    try {
      final updatedDto = await ref
          .read(clinicClientProvider)
          .updateClinicProfile(
            body: body,
            xSessionId: sessionId,
            xUnitId: session?.activeUnitId,
            ifMatch: formatEtag(currentProfile.version),
          );

      state = AsyncData(
        ClinicProfileUiState(
          profile: updatedDto,
          feedbackKind: ClinicProfileFeedbackKind.saved,
        ),
      );
      return true;
    } on Exception catch (error) {
      state = AsyncData(
        _mapExceptionToState(currentState.copyWith(isSaving: false), error),
      );
      return false;
    }
  }

  Future<bool> uploadLogo({
    required CreateClinicLogoUploadUrlhttpInputBodyVariant variant,
    required XFile file,
  }) async {
    final currentState = state.valueOrNull;
    final currentProfile = currentState?.profile;
    if (currentState == null || currentProfile == null) {
      return false;
    }

    final Uint8List bytes;
    try {
      bytes = await file.readAsBytes();
    } on Exception {
      state = AsyncData(
        currentState.copyWith(
          feedbackKind: ClinicProfileFeedbackKind.invalidLogoFile,
          clearFeedback: true,
        ),
      );
      return false;
    }

    final contentType = _detectAndValidateClientLogoMime(
      declaredMime: file.mimeType,
      bytes: bytes,
    );
    if (contentType == null) {
      state = AsyncData(
        currentState.copyWith(
          feedbackKind: ClinicProfileFeedbackKind.invalidLogoFile,
          clearFeedback: true,
        ),
      );
      return false;
    }

    final session = ref.read(sessionBootstrapProvider).valueOrNull;
    final sessionId = ref.read(sessionIdStorageProvider).readSessionId();

    state = AsyncData(
      currentState.copyWith(isUploadingLogo: true, clearFeedback: true),
    );

    try {
      final clinicClient = ref.read(clinicClientProvider);
      final uploadUrlResp = await clinicClient.createClinicLogoUploadUrl(
        body: CreateClinicLogoUploadUrlhttpInputBody(
          contentType: contentType,
          sizeBytes: bytes.length,
          variant: variant,
        ),
        xSessionId: sessionId,
        xUnitId: session?.activeUnitId,
      );

      final uploadHeaders = Map<String, dynamic>.from(
        uploadUrlResp.requiredHeaders,
      );
      final headerContentType =
          _removeCaseInsensitiveHeader(uploadHeaders, 'content-type') ??
          contentType;

      await ref
          .read(uploadDioProvider)
          .put<Object?>(
            uploadUrlResp.uploadUrl,
            data: bytes,
            options: Options(
              headers: uploadHeaders,
              contentType: headerContentType,
            ),
          );

      final confirmVariant =
          variant == CreateClinicLogoUploadUrlhttpInputBodyVariant.monochrome
          ? ConfirmClinicLogoUploadHttpInputBodyVariant.monochrome
          : ConfirmClinicLogoUploadHttpInputBodyVariant.primary;

      final confirmResp = await clinicClient.confirmClinicLogoUpload(
        body: ConfirmClinicLogoUploadHttpInputBody(
          uploadId: uploadUrlResp.uploadId,
          variant: confirmVariant,
        ),
        xSessionId: sessionId,
        xUnitId: session?.activeUnitId,
        ifMatch: formatEtag(currentProfile.version),
      );

      final updatedProfile = currentProfile.copyWith(
        version: confirmResp.version,
        logoUrl: confirmResp.logoUrl ?? currentProfile.logoUrl,
        logoMonoUrl: confirmResp.logoMonoUrl ?? currentProfile.logoMonoUrl,
      );

      state = AsyncData(
        ClinicProfileUiState(
          profile: updatedProfile,
          feedbackKind: ClinicProfileFeedbackKind.logoUpdated,
        ),
      );
      return true;
    } on Exception catch (error) {
      state = AsyncData(
        _mapExceptionToState(
          currentState.copyWith(isUploadingLogo: false),
          error,
        ),
      );
      return false;
    }
  }

  Future<ClinicProfileDto> _fetchClinicProfile(SessionState? session) {
    final sessionId = ref.read(sessionIdStorageProvider).readSessionId();
    return ref
        .read(clinicClientProvider)
        .getClinicProfile(
          xSessionId: sessionId,
          xUnitId: session?.activeUnitId,
        );
  }

  ClinicProfileUiState _mapExceptionToState(
    ClinicProfileUiState base,
    Exception error,
  ) {
    final apiError = unwrapApiException(error);
    return switch (apiError) {
      PlanLimitExceededException() => base.copyWith(
        isSaving: false,
        isUploadingLogo: false,
        feedbackKind: ClinicProfileFeedbackKind.planLimitExceeded,
        errorDetail: apiError.detail,
        limitCurrentUsage: apiError.currentUsage,
        limitMaxAllowed: apiError.maxAllowed,
      ),
      ConcurrentModificationFailure() => base.copyWith(
        isSaving: false,
        isUploadingLogo: false,
        feedbackKind: ClinicProfileFeedbackKind.concurrentModification,
        errorDetail: apiError.detail,
      ),
      InvalidCountryDocumentException() => base.copyWith(
        isSaving: false,
        isUploadingLogo: false,
        feedbackKind: ClinicProfileFeedbackKind.countryDocumentError,
        errorDetail: apiError.detail,
        errorField: apiError.field,
        errorReasonCode: apiError.reasonCode,
        errorParams: apiError.params,
      ),
      ValidationFailureException() => base.copyWith(
        isSaving: false,
        isUploadingLogo: false,
        feedbackKind: ClinicProfileFeedbackKind.validationError,
        errorDetail: apiError.detail,
        errorField: apiError.field,
        serverFieldErrors: _extractValidationFieldErrors(apiError),
      ),
      ApiException(statusCode: 422) => base.copyWith(
        isSaving: false,
        isUploadingLogo: false,
        feedbackKind: ClinicProfileFeedbackKind.validationError,
        errorDetail: apiError.detail,
        errorField: apiError.problemDetail?.field,
        errorReasonCode: apiError.problemDetail?.reasonCode,
        errorParams: apiError.problemDetail?.params,
      ),
      ApiException() => base.copyWith(
        isSaving: false,
        isUploadingLogo: false,
        feedbackKind: ClinicProfileFeedbackKind.genericError,
        errorDetail: apiError.detail,
      ),
      null => base.copyWith(
        isSaving: false,
        isUploadingLogo: false,
        feedbackKind: ClinicProfileFeedbackKind.genericError,
        errorDetail: error.toString(),
      ),
    };
  }
}

String? _detectAndValidateClientLogoMime({
  required String? declaredMime,
  required Uint8List bytes,
}) {
  if (bytes.isEmpty || bytes.length > maxClinicLogoSizeBytes) {
    return null;
  }

  final normalizedDeclared = declaredMime
      ?.split(';')
      .first
      .trim()
      .toLowerCase();
  if (normalizedDeclared != null &&
      normalizedDeclared.isNotEmpty &&
      normalizedDeclared != 'image/png' &&
      normalizedDeclared != 'image/jpeg') {
    return null;
  }

  final detected = _detectMagicMime(bytes);
  if (detected == null) {
    return null;
  }
  if (normalizedDeclared != null &&
      normalizedDeclared.isNotEmpty &&
      normalizedDeclared != detected) {
    return null;
  }
  return detected;
}

String? _detectMagicMime(Uint8List bytes) {
  if (bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47 &&
      bytes[4] == 0x0D &&
      bytes[5] == 0x0A &&
      bytes[6] == 0x1A &&
      bytes[7] == 0x0A) {
    return 'image/png';
  }
  if (bytes.length >= 3 &&
      bytes[0] == 0xFF &&
      bytes[1] == 0xD8 &&
      bytes[2] == 0xFF) {
    return 'image/jpeg';
  }
  return null;
}

Map<String, String> _extractValidationFieldErrors(
  ValidationFailureException apiError,
) {
  final result = <String, String>{};
  final rawField = apiError.field?.trim();
  if (rawField != null && rawField.isNotEmpty && apiError.detail.isNotEmpty) {
    result[_normalizeProblemFieldPath(rawField)] = apiError.detail;
  }
  final details = apiError.errors;
  if (details != null) {
    for (final item in details) {
      final loc = item.location?.trim();
      final msg = item.message?.trim();
      if (loc != null && loc.isNotEmpty && msg != null && msg.isNotEmpty) {
        result[_normalizeProblemFieldPath(loc)] = msg;
      }
    }
  }
  return result;
}

String _normalizeProblemFieldPath(String rawPath) {
  var cleaned = rawPath.trim();
  if (cleaned.startsWith('body.')) {
    cleaned = cleaned.substring('body.'.length);
  }
  return cleaned;
}

String? _removeCaseInsensitiveHeader(
  Map<String, dynamic> headers,
  String targetLower,
) {
  String? removedValue;
  final keysToRemove = headers.keys
      .where((k) => k.toLowerCase() == targetLower)
      .toList();
  for (final key in keysToRemove) {
    final val = headers.remove(key);
    removedValue ??= val?.toString();
  }
  return removedValue;
}

/// Provider do controller de perfil institucional e branding da clínica.
final clinicProfileControllerProvider =
    AsyncNotifierProvider<ClinicProfileController, ClinicProfileUiState>(
      ClinicProfileController.new,
    );
