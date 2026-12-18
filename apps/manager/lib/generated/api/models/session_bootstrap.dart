// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

import 'bootstrap_plan_limits.dart';
import 'bootstrap_unit.dart';
import 'bootstrap_user.dart';
import 'client_localization_metadata.dart';
import 'legal_document_spec.dart';

part 'session_bootstrap.freezed.dart';
part 'session_bootstrap.g.dart';

@Freezed()
abstract class SessionBootstrap with _$SessionBootstrap {
  const factory SessionBootstrap({
    /// Código ISO 3166-1 alpha-2 efetivo (coalesce unit/tenant).
    @JsonKey(name: 'country_code') required String countryCode,

    /// Código de moeda ISO 4217 efetivo (coalesce unit/tenant).
    @JsonKey(name: 'currency_code') required String currencyCode,

    /// Idioma BCP 47 efetivo da interface (coalesce user/unit/tenant).
    @JsonKey(name: 'effective_ui_locale') required String effectiveUiLocale,

    /// Módulos efetivamente ativos (contracted_enabled AND operational_enabled) no tenant.
    @JsonKey(name: 'enabled_modules') required List<String> enabledModules,

    /// Locale BCP 47 efetivo da unidade/clínica (coalesce unit/tenant).
    required String locale,

    /// Metadados tipados do CountryPack efetivo resolvido no idioma effective_ui_locale.
    required ClientLocalizationMetadata localization,

    /// Indica se a senha do usuário está expirada segundo a política opcional do tenant.
    @JsonKey(name: 'password_expired') required bool passwordExpired,

    /// Documentos legais vigentes pendentes de aceite pelo Administrador da Clínica.
    @JsonKey(name: 'pending_legal_acceptances')
    required List<LegalDocumentSpec> pendingLegalAcceptances,

    /// Permissões RBAC efetivas do usuário lidas do PostgreSQL.
    required List<String> permissions,

    /// Tetos comerciais efetivos do plano do tenant.
    @JsonKey(name: 'plan_limits') required BootstrapPlanLimits planLimits,

    /// Identificador da sessão ativa (usado no cabeçalho X-Session-Id).
    @JsonKey(name: 'session_id') required String sessionId,

    /// UUID do tenant autenticado (extraído exclusivamente do ID Token).
    @JsonKey(name: 'tenant_id') required String tenantId,

    /// Status da assinatura do tenant (PENDING_PAYMENT, ACTIVE, GRACE_PERIOD, READ_ONLY, SUSPENDED).
    @JsonKey(name: 'tenant_status') required String tenantStatus,

    /// Fuso horário IANA efetivo da unidade.
    required String timezone,

    /// Unidade de atendimento ativa na sessão.
    required BootstrapUnit unit,

    /// Dados do usuário autenticado e perfil RBAC efetivo.
    required BootstrapUser user,

    /// Idioma BCP 47 preferido do usuário (null quando herda da unidade/clínica).
    @JsonKey(name: 'user_preferred_locale')
    required String? userPreferredLocale,

    /// A URL to the JSON Schema for this object.
    /// Incorrect name has been replaced. Original name: `$schema`.
    @JsonKey(name: '\$schema') String? schema,
  }) = _SessionBootstrap;

  factory SessionBootstrap.fromJson(Map<String, Object?> json) =>
      _$SessionBootstrapFromJson(json);
}
