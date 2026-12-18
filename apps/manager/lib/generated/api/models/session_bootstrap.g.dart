// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'session_bootstrap.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SessionBootstrap _$SessionBootstrapFromJson(Map<String, dynamic> json) =>
    _SessionBootstrap(
      countryCode: json['country_code'] as String,
      currencyCode: json['currency_code'] as String,
      effectiveUiLocale: json['effective_ui_locale'] as String,
      enabledModules: (json['enabled_modules'] as List<dynamic>)
          .map((e) => e as String)
          .toList(),
      locale: json['locale'] as String,
      localization: ClientLocalizationMetadata.fromJson(
        json['localization'] as Map<String, dynamic>,
      ),
      passwordExpired: json['password_expired'] as bool,
      pendingLegalAcceptances:
          (json['pending_legal_acceptances'] as List<dynamic>)
              .map((e) => LegalDocumentSpec.fromJson(e as Map<String, dynamic>))
              .toList(),
      permissions: (json['permissions'] as List<dynamic>)
          .map((e) => e as String)
          .toList(),
      planLimits: BootstrapPlanLimits.fromJson(
        json['plan_limits'] as Map<String, dynamic>,
      ),
      sessionId: json['session_id'] as String,
      tenantId: json['tenant_id'] as String,
      tenantStatus: json['tenant_status'] as String,
      timezone: json['timezone'] as String,
      unit: BootstrapUnit.fromJson(json['unit'] as Map<String, dynamic>),
      user: BootstrapUser.fromJson(json['user'] as Map<String, dynamic>),
      userPreferredLocale: json['user_preferred_locale'] as String?,
      schema: json[r'$schema'] as String?,
    );

Map<String, dynamic> _$SessionBootstrapToJson(_SessionBootstrap instance) =>
    <String, dynamic>{
      'country_code': instance.countryCode,
      'currency_code': instance.currencyCode,
      'effective_ui_locale': instance.effectiveUiLocale,
      'enabled_modules': instance.enabledModules,
      'locale': instance.locale,
      'localization': instance.localization,
      'password_expired': instance.passwordExpired,
      'pending_legal_acceptances': instance.pendingLegalAcceptances,
      'permissions': instance.permissions,
      'plan_limits': instance.planLimits,
      'session_id': instance.sessionId,
      'tenant_id': instance.tenantId,
      'tenant_status': instance.tenantStatus,
      'timezone': instance.timezone,
      'unit': instance.unit,
      'user': instance.user,
      'user_preferred_locale': instance.userPreferredLocale,
      r'$schema': instance.schema,
    };
