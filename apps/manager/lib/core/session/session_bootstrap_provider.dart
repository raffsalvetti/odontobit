import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:odontobit/core/auth/auth_token_provider.dart';
import 'package:odontobit/core/network/api_exceptions.dart';
import 'package:odontobit/core/network/dio_client.dart';
import 'package:odontobit/core/session/session_state.dart';
import 'package:odontobit/core/storage/session_draft_storage.dart';
import 'package:odontobit/core/storage/session_id_storage.dart';
import 'package:odontobit/generated/api/export.dart';

/// Notifier central da sessão autenticada (`POST /api/v1/auth/sessions`, `GET /api/v1/auth/me`,
/// `PUT /api/v1/auth/password`, `POST /api/v1/clinic/legal-acceptances`, `DELETE /api/v1/auth/sessions/current`).
class SessionBootstrapNotifier extends AsyncNotifier<SessionState> {
  bool _suppressAuthFailureDuringLock = false;

  @override
  FutureOr<SessionState> build() async {
    final sessionIdStorage = ref.read(sessionIdStorageProvider);
    final sessionId = sessionIdStorage.readSessionId();
    if (sessionId == null || sessionId.isEmpty) {
      return const SessionState.unauthenticated();
    }

    final token = await ref.read(authTokenProvider).getIdToken();
    if (token == null || token.isEmpty) {
      sessionIdStorage.clearSessionId();
      return const SessionState.unauthenticated();
    }

    try {
      final bootstrap = await ref
          .read(authClientProvider)
          .getAuthMe(xSessionId: sessionId);
      sessionIdStorage.writeSessionId(bootstrap.sessionId);
      return SessionState(
        isAuthenticated: true,
        bootstrap: bootstrap,
        activeUnitId: bootstrap.unit.id,
      );
    } on Exception catch (error) {
      final apiError = _unwrapApiException(error);
      sessionIdStorage.clearSessionId();
      if (apiError is SessionRevokedException) {
        ref.read(sessionDraftStorageProvider).clearAll();
        return const SessionState.unauthenticated(
          notice: SessionGateNotice.sessionRevoked,
        );
      }
      if (apiError is AuthTokenInvalidException) {
        ref.read(sessionDraftStorageProvider).clearAll();
        return const SessionState.unauthenticated(
          notice: SessionGateNotice.authTokenInvalid,
        );
      }
      return const SessionState.unauthenticated();
    }
  }

  /// Autentica no IdP, executa `POST /api/v1/auth/sessions` e armazena `X-Session-Id` + contexto.
  Future<void> signInAndBootstrap({
    required String email,
    required String password,
  }) async {
    final sessionIdStorage = ref.read(sessionIdStorageProvider);
    try {
      await ref
          .read(authTokenProvider)
          .signInWithEmailAndPassword(email: email, password: password);
      final bootstrap = await ref
          .read(authClientProvider)
          .createAuthSession(xUnitId: state.valueOrNull?.activeUnitId);
      sessionIdStorage.writeSessionId(bootstrap.sessionId);
      state = AsyncData(
        SessionState(
          isAuthenticated: true,
          bootstrap: bootstrap,
          activeUnitId: bootstrap.unit.id,
        ),
      );
    } on Exception catch (error) {
      final apiError = _unwrapApiException(error);
      sessionIdStorage.clearSessionId();
      if (apiError is EmailNotVerifiedException) {
        state = const AsyncData(
          SessionState.unauthenticated(
            notice: SessionGateNotice.emailNotVerified,
          ),
        );
        return;
      }
      if (apiError is SessionRevokedException) {
        state = const AsyncData(
          SessionState.unauthenticated(
            notice: SessionGateNotice.sessionRevoked,
          ),
        );
        return;
      }
      if (apiError is AuthTokenInvalidException) {
        state = const AsyncData(
          SessionState.unauthenticated(
            notice: SessionGateNotice.authTokenInvalid,
          ),
        );
        return;
      }
      state = const AsyncData(SessionState.unauthenticated());
      rethrow;
    }
  }

  /// Recarrega `GET /api/v1/auth/me` atualizando entitlements, permissões, status e localização em tempo real.
  Future<void> refreshSession() async {
    final current = state.valueOrNull;
    final sessionIdStorage = ref.read(sessionIdStorageProvider);
    final sessionId = sessionIdStorage.readSessionId();
    final bootstrap = await ref
        .read(authClientProvider)
        .getAuthMe(xSessionId: sessionId, xUnitId: current?.activeUnitId);
    sessionIdStorage.writeSessionId(bootstrap.sessionId);
    state = AsyncData(
      SessionState(
        isAuthenticated: true,
        isLocked: current?.isLocked ?? false,
        bootstrap: bootstrap,
        activeUnitId: bootstrap.unit.id,
      ),
    );
  }

  /// Conclui troca obrigatória de senha (`PUT /api/v1/auth/password`), reautentica no IdP
  /// preservando `X-Session-Id` e recarrega `GET /api/v1/auth/me` (`CA-07`).
  Future<void> completePasswordChange({required String newPassword}) async {
    final current = state.valueOrNull;
    final sessionId = ref.read(sessionIdStorageProvider).readSessionId();
    await ref
        .read(authClientProvider)
        .updateAuthPassword(
          body: UpdatePasswordHttpInputBody(newPassword: newPassword),
          xSessionId: sessionId,
          xUnitId: current?.activeUnitId,
        );

    final email =
        current?.bootstrap?.user.email ??
        ref.read(authTokenProvider).currentUserEmail;
    if (email != null && email.isNotEmpty) {
      await ref
          .read(authTokenProvider)
          .signInWithEmailAndPassword(email: email, password: newPassword);
    }
    await refreshSession();
  }

  /// Envia `POST /api/v1/clinic/legal-acceptances` e recarrega `sessionBootstrapProvider` (`CA-09`).
  Future<void> acceptPendingLegalDocuments(
    List<AcceptLegalDocumentInput> documents,
  ) async {
    final current = state.valueOrNull;
    final sessionId = ref.read(sessionIdStorageProvider).readSessionId();
    await ref
        .read(clinicClientProvider)
        .recordClinicLegalAcceptances(
          body: RecordLegalAcceptancesHttpInputBody(documents: documents),
          xSessionId: sessionId,
          xUnitId: current?.activeUnitId,
        );
    await refreshSession();
  }

  /// Acionado pelo `InactivityLockController`: apaga rascunhos locais, solicita revogação server-side
  /// (melhor esforço) e retém o usuário em `/locked` (`CA-14`).
  Future<void> lockByInactivity() async {
    final current = state.valueOrNull;
    if (current == null || !current.isAuthenticated) {
      return;
    }

    _clearDraftsForState(current);

    final sessionIdStorage = ref.read(sessionIdStorageProvider);
    _suppressAuthFailureDuringLock = true;
    try {
      final sessionId = sessionIdStorage.readSessionId();
      if (sessionId != null && sessionId.isNotEmpty) {
        try {
          await ref
              .read(authClientProvider)
              .deleteCurrentAuthSession(
                xSessionId: sessionId,
                xUnitId: current.activeUnitId,
              );
        } on Exception {
          // Melhor esforço: sessão pode já ter sido revogada no servidor (`401 SESSION_REVOKED`).
        }
      }
      sessionIdStorage.clearSessionId();
    } finally {
      _suppressAuthFailureDuringLock = false;
    }

    state = AsyncData(
      current.copyWith(
        isAuthenticated: true,
        isLocked: true,
        clearNotice: true,
      ),
    );
  }

  /// Retomada a partir de `/locked`: reautentica no IdP e executa novo `POST /api/v1/auth/sessions`
  /// substituindo `X-Session-Id` (`CA-24`).
  Future<void> unlockWithReauthentication({
    required String email,
    required String password,
  }) async {
    final current = state.valueOrNull;
    final sessionIdStorage = ref.read(sessionIdStorageProvider);
    await ref
        .read(authTokenProvider)
        .signInWithEmailAndPassword(email: email, password: password);
    final bootstrap = await ref
        .read(authClientProvider)
        .createAuthSession(xUnitId: current?.activeUnitId);
    sessionIdStorage.writeSessionId(bootstrap.sessionId);
    state = AsyncData(
      SessionState(
        isAuthenticated: true,
        bootstrap: bootstrap,
        activeUnitId: bootstrap.unit.id,
      ),
    );
  }

  /// Logout explícito: limpa rascunhos e `X-Session-Id`, revoga sessão na API tolerando
  /// `401 SESSION_REVOKED`/ausência de `X-Session-Id` e encerra sessão no IdP (`CA-23`).
  Future<void> logout() async {
    final current = state.valueOrNull;
    _clearDraftsForState(current);

    final sessionIdStorage = ref.read(sessionIdStorageProvider);
    final sessionId = sessionIdStorage.readSessionId();
    if (sessionId != null && sessionId.isNotEmpty) {
      try {
        await ref
            .read(authClientProvider)
            .deleteCurrentAuthSession(
              xSessionId: sessionId,
              xUnitId: current?.activeUnitId,
            );
      } on Exception {
        // Tolera `401 SESSION_REVOKED` ou falhas transitórias ao encerrar sessão já expirada.
      }
    }
    sessionIdStorage.clearSessionId();

    try {
      await ref.read(authTokenProvider).signOut();
    } on Exception {
      // Garante limpeza local mesmo se o SDK de auth falhar ao encerrar.
    }

    state = const AsyncData(SessionState.unauthenticated());
  }

  /// Reação determinística aos erros RFC 9457 recebidos pelo interceptor Dio.
  Future<void> handleApiGateError(ApiException error) async {
    if (_suppressAuthFailureDuringLock &&
        (error is SessionRevokedException ||
            error is AuthTokenInvalidException)) {
      return;
    }
    final current = state.valueOrNull;
    final sessionIdStorage = ref.read(sessionIdStorageProvider);

    switch (error) {
      case AuthTokenInvalidException():
        _clearDraftsForState(current);
        sessionIdStorage.clearSessionId();
        try {
          await ref.read(authTokenProvider).signOut();
        } on Exception {
          // Ignora falha de signOut local após expiração definitiva.
        }
        state = const AsyncData(
          SessionState.unauthenticated(
            notice: SessionGateNotice.authTokenInvalid,
          ),
        );
      case SessionRevokedException():
        _clearDraftsForState(current);
        sessionIdStorage.clearSessionId();
        try {
          await ref.read(authTokenProvider).signOut();
        } on Exception {
          // Ignora falha de signOut local após revogação.
        }
        state = const AsyncData(
          SessionState.unauthenticated(
            notice: SessionGateNotice.sessionRevoked,
          ),
        );
      case EmailNotVerifiedException():
        sessionIdStorage.clearSessionId();
        state = const AsyncData(
          SessionState.unauthenticated(
            notice: SessionGateNotice.emailNotVerified,
          ),
        );
      case PasswordExpiredException():
        final bootstrap = current?.bootstrap;
        if (current != null && bootstrap != null) {
          state = AsyncData(
            current.copyWith(
              bootstrap: bootstrap.copyWith(passwordExpired: true),
            ),
          );
        }
      case LegalAcceptanceRequiredException():
        try {
          await refreshSession();
        } on Exception {
          // Mantém estado atual se a recarga falhar.
        }
      case TenantSuspendedException():
        final bootstrap = current?.bootstrap;
        if (current != null && bootstrap != null) {
          state = AsyncData(
            current.copyWith(
              bootstrap: bootstrap.copyWith(
                tenantStatus: TenantStatus.suspended.apiValue,
              ),
            ),
          );
        }
      case TenantReadOnlyException():
        final bootstrap = current?.bootstrap;
        if (current != null && bootstrap != null) {
          state = AsyncData(
            current.copyWith(
              bootstrap: bootstrap.copyWith(
                tenantStatus: TenantStatus.readOnly.apiValue,
              ),
            ),
          );
        }
      case ModuleDisabledException():
        try {
          await refreshSession();
        } on Exception {
          final bootstrap = current?.bootstrap;
          final moduleCode = error.moduleCode;
          if (current != null && bootstrap != null && moduleCode != null) {
            final updatedModules = bootstrap.enabledModules
                .where((m) => m != moduleCode)
                .toList();
            state = AsyncData(
              current.copyWith(
                bootstrap: bootstrap.copyWith(enabledModules: updatedModules),
                notice: SessionGateNotice.moduleDisabled,
              ),
            );
          }
        }
      case PermissionDeniedException():
        try {
          await refreshSession();
        } on Exception {
          if (current != null) {
            state = AsyncData(
              current.copyWith(notice: SessionGateNotice.permissionDenied),
            );
          }
        }
      case PlanLimitExceededException():
      case ConcurrentModificationFailure():
      case RateLimitExceededException():
      case UnexpectedApiException():
        break;
    }
  }

  void _clearDraftsForState(SessionState? current) {
    final draftStorage = ref.read(sessionDraftStorageProvider);
    final scope = current?.draftScope;
    if (scope != null) {
      draftStorage.clearForScope(scope);
    } else {
      draftStorage.clearAll();
    }
  }

  ApiException? _unwrapApiException(Object error) {
    if (error is ApiException) {
      return error;
    }
    if (error is DioException) {
      if (error.error is ApiException) {
        return error.error! as ApiException;
      }
      final response = error.response;
      if (response != null) {
        final data = response.data;
        Map<String, Object?>? map;
        if (data is Map<String, Object?>) {
          map = data;
        } else if (data is Map) {
          map = data.map(
            (key, value) => MapEntry<String, Object?>(key.toString(), value),
          );
        } else if (data is String && data.trim().isNotEmpty) {
          try {
            final decoded = jsonDecode(data);
            if (decoded is Map) {
              map = decoded.map(
                (key, value) =>
                    MapEntry<String, Object?>(key.toString(), value),
              );
            }
          } on FormatException {
            return null;
          }
        }
        if (map != null && map.containsKey('code')) {
          try {
            final problem = ProblemDetail.fromJson(map);
            return mapProblemDetailToException(
              statusCode: response.statusCode ?? problem.status,
              problem: problem,
              retryAfterHeader: response.headers.value('Retry-After'),
              currentEtag: response.headers.value('ETag'),
            );
          } on Exception {
            return null;
          }
        }
      }
    }
    return null;
  }
}

/// Provider central da sessão autenticada e bootstrap (`ADR-0006`).
final sessionBootstrapProvider =
    AsyncNotifierProvider<SessionBootstrapNotifier, SessionState>(
      SessionBootstrapNotifier.new,
    );

/// Provider derivado dos módulos efetivamente habilitados no tenant (`RF-MOD-003`).
final entitlementsProvider = Provider<Set<String>>((ref) {
  final state = ref.watch(sessionBootstrapProvider).valueOrNull;
  return state?.enabledModules ?? const <String>{};
});

/// Provider derivado das permissões RBAC efetivas do usuário (`RN-PER-003`).
final permissionsProvider = Provider<Set<String>>((ref) {
  final state = ref.watch(sessionBootstrapProvider).valueOrNull;
  return state?.permissions ?? const <String>{};
});

/// Provider derivado dos metadados regionais (`CountryPack`) do bootstrap (`ADR-0008`).
final localizationProvider = Provider<ClientLocalizationMetadata?>((ref) {
  final state = ref.watch(sessionBootstrapProvider).valueOrNull;
  return state?.localization;
});

/// Provider derivado do status operacional da assinatura do tenant (`RN-MOD-004`).
final tenantStatusProvider = Provider<TenantStatus>((ref) {
  final state = ref.watch(sessionBootstrapProvider).valueOrNull;
  return state?.tenantStatus ?? TenantStatus.active;
});
