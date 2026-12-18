import 'dart:async';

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

  ClinicLocalizationUiState copyWith({
    ClinicLocalizationDto? data,
    bool? isSavingRegional,
    bool? isSavingPersonalLocale,
    bool? hasConcurrentConflict,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ClinicLocalizationUiState(
      data: data ?? this.data,
      isSavingRegional: isSavingRegional ?? this.isSavingRegional,
      isSavingPersonalLocale:
          isSavingPersonalLocale ?? this.isSavingPersonalLocale,
      hasConcurrentConflict:
          hasConcurrentConflict ?? this.hasConcurrentConflict,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Controller Riverpod da tela Configurações -> Localização e Idioma (`US-01-06b`).
class ClinicLocalizationController
    extends AsyncNotifier<ClinicLocalizationUiState> {
  @override
  FutureOr<ClinicLocalizationUiState> build() async {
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
      return const ClinicLocalizationUiState();
    }

    final session = ref.read(sessionBootstrapProvider).valueOrNull;
    try {
      final dto = await _fetchClinicLocalization(session);
      return ClinicLocalizationUiState(data: dto);
    } on Exception catch (error) {
      final apiError = unwrapApiException(error);
      return ClinicLocalizationUiState(
        errorMessage: apiError?.detail ?? error.toString(),
      );
    }
  }

  Future<void> reload() async {
    final session = ref.read(sessionBootstrapProvider).valueOrNull;
    final permissions = session?.permissions ?? const <String>{};
    if (!hasRbacPermission(permissions, PermissionCodes.clinicView)) {
      state = const AsyncData(ClinicLocalizationUiState());
      return;
    }

    final current = state.valueOrNull ?? const ClinicLocalizationUiState();
    try {
      final dto = await _fetchClinicLocalization(session);
      state = AsyncData(ClinicLocalizationUiState(data: dto));
    } on Exception catch (error) {
      final apiError = unwrapApiException(error);
      state = AsyncData(
        current.copyWith(errorMessage: apiError?.detail ?? error.toString()),
      );
    }
  }

  Future<bool> saveRegionalLocalization({
    required String countryCode,
    required String locale,
    required String currencyCode,
    required String timezone,
  }) async {
    final currentState = state.valueOrNull;
    final currentData = currentState?.data;
    if (currentState == null || currentData == null) {
      return false;
    }

    final session = ref.read(sessionBootstrapProvider).valueOrNull;
    final sessionId = ref.read(sessionIdStorageProvider).readSessionId();

    state = AsyncData(
      currentState.copyWith(
        isSavingRegional: true,
        hasConcurrentConflict: false,
        clearError: true,
      ),
    );

    try {
      final updatedDto = await ref
          .read(clinicClientProvider)
          .updateClinicLocalization(
            body: UpdateClinicLocalizationHttpInputBody(
              countryCode: countryCode.trim().toUpperCase(),
              locale: locale.trim(),
              currencyCode: currencyCode.trim().toUpperCase(),
              timezone: timezone.trim(),
              confirmImpact: true,
            ),
            xSessionId: sessionId,
            xUnitId: session?.activeUnitId,
            ifMatch: formatEtag(currentData.version),
          );

      state = AsyncData(ClinicLocalizationUiState(data: updatedDto));
      try {
        await ref.read(sessionBootstrapProvider.notifier).refreshSession();
      } on Exception {
        // Falha transitória ao recarregar /auth/me não deve regredir `state`
        // (que já reflete `updatedDto` persistido pelo PUT 200).
      }
      return true;
    } on Exception catch (error) {
      final apiError = unwrapApiException(error);
      if (apiError is ConcurrentModificationFailure) {
        state = AsyncData(
          currentState.copyWith(
            isSavingRegional: false,
            hasConcurrentConflict: true,
            errorMessage: apiError.detail,
          ),
        );
        return false;
      }
      state = AsyncData(
        currentState.copyWith(
          isSavingRegional: false,
          errorMessage: apiError?.detail ?? error.toString(),
        ),
      );
      return false;
    }
  }

  Future<bool> updatePersonalLocale(String? preferredLocale) async {
    final currentState = state.valueOrNull ?? const ClinicLocalizationUiState();
    final session = ref.read(sessionBootstrapProvider).valueOrNull;
    final sessionId = ref.read(sessionIdStorageProvider).readSessionId();

    state = AsyncData(
      currentState.copyWith(isSavingPersonalLocale: true, clearError: true),
    );

    try {
      final updatedBootstrap = await ref
          .read(authClientProvider)
          .updateAuthMe(
            body: UpdateAuthMeHttpInputBody(preferredLocale: preferredLocale),
            xSessionId: sessionId,
            xUnitId: session?.activeUnitId,
          );
      ref
          .read(sessionBootstrapProvider.notifier)
          .applyBootstrap(updatedBootstrap);

      final updatedData = currentState.data?.copyWith(
        userPreferredLocale: updatedBootstrap.userPreferredLocale,
        effectiveUiLocale: updatedBootstrap.effectiveUiLocale,
        localization: updatedBootstrap.localization,
      );
      state = AsyncData(
        currentState.copyWith(
          data: updatedData,
          isSavingPersonalLocale: false,
          clearError: true,
        ),
      );
      return true;
    } on Exception catch (error) {
      final apiError = unwrapApiException(error);
      state = AsyncData(
        currentState.copyWith(
          isSavingPersonalLocale: false,
          errorMessage: apiError?.detail ?? error.toString(),
        ),
      );
      return false;
    }
  }

  Future<ClinicLocalizationDto> _fetchClinicLocalization(
    SessionState? session,
  ) {
    final sessionId = ref.read(sessionIdStorageProvider).readSessionId();
    return ref
        .read(clinicClientProvider)
        .getClinicLocalization(
          xSessionId: sessionId,
          xUnitId: session?.activeUnitId,
        );
  }
}

/// Provider do controller de localização regional da clínica e preferência pessoal de idioma.
final clinicLocalizationControllerProvider =
    AsyncNotifierProvider<
      ClinicLocalizationController,
      ClinicLocalizationUiState
    >(ClinicLocalizationController.new);
