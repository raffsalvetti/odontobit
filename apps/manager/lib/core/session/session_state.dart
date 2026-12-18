import 'package:flutter/foundation.dart';
import 'package:odontobit/core/storage/session_draft_storage.dart';
import 'package:odontobit/generated/api/export.dart';

/// Status oficiais da assinatura do tenant (`RN-MOD-004`).
enum TenantStatus {
  pendingPayment('PENDING_PAYMENT'),
  active('ACTIVE'),
  gracePeriod('GRACE_PERIOD'),
  readOnly('READ_ONLY'),
  suspended('SUSPENDED');

  const TenantStatus(this.apiValue);

  final String apiValue;

  static TenantStatus fromApi(String? value) {
    return switch (value) {
      'PENDING_PAYMENT' => TenantStatus.pendingPayment,
      'ACTIVE' => TenantStatus.active,
      'GRACE_PERIOD' => TenantStatus.gracePeriod,
      'READ_ONLY' => TenantStatus.readOnly,
      'SUSPENDED' => TenantStatus.suspended,
      _ => TenantStatus.suspended,
    };
  }
}

/// Aviso contextual de transição de sessão exibido via chaves `.arb` (sem texto hardcoded).
enum SessionGateNotice {
  sessionRevoked,
  authTokenInvalid,
  emailNotVerified,
  moduleDisabled,
  permissionDenied,
}

/// Estado central reativo da sessão autenticada no `sessionBootstrapProvider` (`ADR-0006`).
@immutable
class SessionState {
  const SessionState({
    required this.isAuthenticated,
    this.isLocked = false,
    this.bootstrap,
    this.activeUnitId,
    this.notice,
  });

  const SessionState.unauthenticated({this.notice})
    : isAuthenticated = false,
      isLocked = false,
      bootstrap = null,
      activeUnitId = null;

  final bool isAuthenticated;
  final bool isLocked;
  final SessionBootstrap? bootstrap;
  final String? activeUnitId;
  final SessionGateNotice? notice;

  TenantStatus get tenantStatus => bootstrap != null
      ? TenantStatus.fromApi(bootstrap!.tenantStatus)
      : TenantStatus.active;

  bool get passwordExpired => bootstrap?.passwordExpired ?? false;

  bool get hasPendingLegalAcceptances =>
      bootstrap?.pendingLegalAcceptances.isNotEmpty ?? false;

  Set<String> get enabledModules =>
      bootstrap?.enabledModules.toSet() ?? const <String>{};

  Set<String> get permissions =>
      bootstrap?.permissions.toSet() ?? const <String>{};

  bool get canViewClinicalData => bootstrap?.user.canViewClinicalData ?? false;

  ClientLocalizationMetadata? get localization => bootstrap?.localization;

  DraftScope? get draftScope {
    final data = bootstrap;
    if (data == null) {
      return null;
    }
    return DraftScope(tenantId: data.tenantId, userId: data.user.id);
  }

  SessionState copyWith({
    bool? isAuthenticated,
    bool? isLocked,
    SessionBootstrap? bootstrap,
    bool clearBootstrap = false,
    String? activeUnitId,
    bool clearActiveUnitId = false,
    SessionGateNotice? notice,
    bool clearNotice = false,
  }) {
    return SessionState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isLocked: isLocked ?? this.isLocked,
      bootstrap: clearBootstrap ? null : (bootstrap ?? this.bootstrap),
      activeUnitId: clearActiveUnitId
          ? null
          : (activeUnitId ?? this.activeUnitId),
      notice: clearNotice ? null : (notice ?? this.notice),
    );
  }
}
