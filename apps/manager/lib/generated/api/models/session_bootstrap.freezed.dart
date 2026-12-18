// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'session_bootstrap.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SessionBootstrap {

/// Código ISO 3166-1 alpha-2 efetivo (coalesce unit/tenant).
@JsonKey(name: 'country_code') String get countryCode;/// Código de moeda ISO 4217 efetivo (coalesce unit/tenant).
@JsonKey(name: 'currency_code') String get currencyCode;/// Idioma BCP 47 efetivo da interface (coalesce user/unit/tenant).
@JsonKey(name: 'effective_ui_locale') String get effectiveUiLocale;/// Módulos efetivamente ativos (contracted_enabled AND operational_enabled) no tenant.
@JsonKey(name: 'enabled_modules') List<String> get enabledModules;/// Locale BCP 47 efetivo da unidade/clínica (coalesce unit/tenant).
 String get locale;/// Metadados tipados do CountryPack efetivo resolvido no idioma effective_ui_locale.
 ClientLocalizationMetadata get localization;/// Indica se a senha do usuário está expirada segundo a política opcional do tenant.
@JsonKey(name: 'password_expired') bool get passwordExpired;/// Documentos legais vigentes pendentes de aceite pelo Administrador da Clínica.
@JsonKey(name: 'pending_legal_acceptances') List<LegalDocumentSpec> get pendingLegalAcceptances;/// Permissões RBAC efetivas do usuário lidas do PostgreSQL.
 List<String> get permissions;/// Tetos comerciais efetivos do plano do tenant.
@JsonKey(name: 'plan_limits') BootstrapPlanLimits get planLimits;/// Identificador da sessão ativa (usado no cabeçalho X-Session-Id).
@JsonKey(name: 'session_id') String get sessionId;/// UUID do tenant autenticado (extraído exclusivamente do ID Token).
@JsonKey(name: 'tenant_id') String get tenantId;/// Status da assinatura do tenant (PENDING_PAYMENT, ACTIVE, GRACE_PERIOD, READ_ONLY, SUSPENDED).
@JsonKey(name: 'tenant_status') String get tenantStatus;/// Fuso horário IANA efetivo da unidade.
 String get timezone;/// Unidade de atendimento ativa na sessão.
 BootstrapUnit get unit;/// Dados do usuário autenticado e perfil RBAC efetivo.
 BootstrapUser get user;/// Idioma BCP 47 preferido do usuário (null quando herda da unidade/clínica).
@JsonKey(name: 'user_preferred_locale') String? get userPreferredLocale;/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@JsonKey(name: '\$schema') String? get schema;
/// Create a copy of SessionBootstrap
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SessionBootstrapCopyWith<SessionBootstrap> get copyWith => _$SessionBootstrapCopyWithImpl<SessionBootstrap>(this as SessionBootstrap, _$identity);

  /// Serializes this SessionBootstrap to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionBootstrap&&(identical(other.countryCode, countryCode) || other.countryCode == countryCode)&&(identical(other.currencyCode, currencyCode) || other.currencyCode == currencyCode)&&(identical(other.effectiveUiLocale, effectiveUiLocale) || other.effectiveUiLocale == effectiveUiLocale)&&const DeepCollectionEquality().equals(other.enabledModules, enabledModules)&&(identical(other.locale, locale) || other.locale == locale)&&(identical(other.localization, localization) || other.localization == localization)&&(identical(other.passwordExpired, passwordExpired) || other.passwordExpired == passwordExpired)&&const DeepCollectionEquality().equals(other.pendingLegalAcceptances, pendingLegalAcceptances)&&const DeepCollectionEquality().equals(other.permissions, permissions)&&(identical(other.planLimits, planLimits) || other.planLimits == planLimits)&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.tenantId, tenantId) || other.tenantId == tenantId)&&(identical(other.tenantStatus, tenantStatus) || other.tenantStatus == tenantStatus)&&(identical(other.timezone, timezone) || other.timezone == timezone)&&(identical(other.unit, unit) || other.unit == unit)&&(identical(other.user, user) || other.user == user)&&(identical(other.userPreferredLocale, userPreferredLocale) || other.userPreferredLocale == userPreferredLocale)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,countryCode,currencyCode,effectiveUiLocale,const DeepCollectionEquality().hash(enabledModules),locale,localization,passwordExpired,const DeepCollectionEquality().hash(pendingLegalAcceptances),const DeepCollectionEquality().hash(permissions),planLimits,sessionId,tenantId,tenantStatus,timezone,unit,user,userPreferredLocale,schema);

@override
String toString() {
  return 'SessionBootstrap(countryCode: $countryCode, currencyCode: $currencyCode, effectiveUiLocale: $effectiveUiLocale, enabledModules: $enabledModules, locale: $locale, localization: $localization, passwordExpired: $passwordExpired, pendingLegalAcceptances: $pendingLegalAcceptances, permissions: $permissions, planLimits: $planLimits, sessionId: $sessionId, tenantId: $tenantId, tenantStatus: $tenantStatus, timezone: $timezone, unit: $unit, user: $user, userPreferredLocale: $userPreferredLocale, schema: $schema)';
}


}

/// @nodoc
abstract mixin class $SessionBootstrapCopyWith<$Res>  {
  factory $SessionBootstrapCopyWith(SessionBootstrap value, $Res Function(SessionBootstrap) _then) = _$SessionBootstrapCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'country_code') String countryCode,@JsonKey(name: 'currency_code') String currencyCode,@JsonKey(name: 'effective_ui_locale') String effectiveUiLocale,@JsonKey(name: 'enabled_modules') List<String> enabledModules, String locale, ClientLocalizationMetadata localization,@JsonKey(name: 'password_expired') bool passwordExpired,@JsonKey(name: 'pending_legal_acceptances') List<LegalDocumentSpec> pendingLegalAcceptances, List<String> permissions,@JsonKey(name: 'plan_limits') BootstrapPlanLimits planLimits,@JsonKey(name: 'session_id') String sessionId,@JsonKey(name: 'tenant_id') String tenantId,@JsonKey(name: 'tenant_status') String tenantStatus, String timezone, BootstrapUnit unit, BootstrapUser user,@JsonKey(name: 'user_preferred_locale') String? userPreferredLocale,@JsonKey(name: '\$schema') String? schema
});


$ClientLocalizationMetadataCopyWith<$Res> get localization;$BootstrapPlanLimitsCopyWith<$Res> get planLimits;$BootstrapUnitCopyWith<$Res> get unit;$BootstrapUserCopyWith<$Res> get user;

}
/// @nodoc
class _$SessionBootstrapCopyWithImpl<$Res>
    implements $SessionBootstrapCopyWith<$Res> {
  _$SessionBootstrapCopyWithImpl(this._self, this._then);

  final SessionBootstrap _self;
  final $Res Function(SessionBootstrap) _then;

/// Create a copy of SessionBootstrap
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? countryCode = null,Object? currencyCode = null,Object? effectiveUiLocale = null,Object? enabledModules = null,Object? locale = null,Object? localization = null,Object? passwordExpired = null,Object? pendingLegalAcceptances = null,Object? permissions = null,Object? planLimits = null,Object? sessionId = null,Object? tenantId = null,Object? tenantStatus = null,Object? timezone = null,Object? unit = null,Object? user = null,Object? userPreferredLocale = freezed,Object? schema = freezed,}) {
  return _then(_self.copyWith(
countryCode: null == countryCode ? _self.countryCode : countryCode // ignore: cast_nullable_to_non_nullable
as String,currencyCode: null == currencyCode ? _self.currencyCode : currencyCode // ignore: cast_nullable_to_non_nullable
as String,effectiveUiLocale: null == effectiveUiLocale ? _self.effectiveUiLocale : effectiveUiLocale // ignore: cast_nullable_to_non_nullable
as String,enabledModules: null == enabledModules ? _self.enabledModules : enabledModules // ignore: cast_nullable_to_non_nullable
as List<String>,locale: null == locale ? _self.locale : locale // ignore: cast_nullable_to_non_nullable
as String,localization: null == localization ? _self.localization : localization // ignore: cast_nullable_to_non_nullable
as ClientLocalizationMetadata,passwordExpired: null == passwordExpired ? _self.passwordExpired : passwordExpired // ignore: cast_nullable_to_non_nullable
as bool,pendingLegalAcceptances: null == pendingLegalAcceptances ? _self.pendingLegalAcceptances : pendingLegalAcceptances // ignore: cast_nullable_to_non_nullable
as List<LegalDocumentSpec>,permissions: null == permissions ? _self.permissions : permissions // ignore: cast_nullable_to_non_nullable
as List<String>,planLimits: null == planLimits ? _self.planLimits : planLimits // ignore: cast_nullable_to_non_nullable
as BootstrapPlanLimits,sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,tenantId: null == tenantId ? _self.tenantId : tenantId // ignore: cast_nullable_to_non_nullable
as String,tenantStatus: null == tenantStatus ? _self.tenantStatus : tenantStatus // ignore: cast_nullable_to_non_nullable
as String,timezone: null == timezone ? _self.timezone : timezone // ignore: cast_nullable_to_non_nullable
as String,unit: null == unit ? _self.unit : unit // ignore: cast_nullable_to_non_nullable
as BootstrapUnit,user: null == user ? _self.user : user // ignore: cast_nullable_to_non_nullable
as BootstrapUser,userPreferredLocale: freezed == userPreferredLocale ? _self.userPreferredLocale : userPreferredLocale // ignore: cast_nullable_to_non_nullable
as String?,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of SessionBootstrap
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClientLocalizationMetadataCopyWith<$Res> get localization {
  
  return $ClientLocalizationMetadataCopyWith<$Res>(_self.localization, (value) {
    return _then(_self.copyWith(localization: value));
  });
}/// Create a copy of SessionBootstrap
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BootstrapPlanLimitsCopyWith<$Res> get planLimits {
  
  return $BootstrapPlanLimitsCopyWith<$Res>(_self.planLimits, (value) {
    return _then(_self.copyWith(planLimits: value));
  });
}/// Create a copy of SessionBootstrap
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BootstrapUnitCopyWith<$Res> get unit {
  
  return $BootstrapUnitCopyWith<$Res>(_self.unit, (value) {
    return _then(_self.copyWith(unit: value));
  });
}/// Create a copy of SessionBootstrap
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BootstrapUserCopyWith<$Res> get user {
  
  return $BootstrapUserCopyWith<$Res>(_self.user, (value) {
    return _then(_self.copyWith(user: value));
  });
}
}


/// Adds pattern-matching-related methods to [SessionBootstrap].
extension SessionBootstrapPatterns on SessionBootstrap {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SessionBootstrap value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SessionBootstrap() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SessionBootstrap value)  $default,){
final _that = this;
switch (_that) {
case _SessionBootstrap():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SessionBootstrap value)?  $default,){
final _that = this;
switch (_that) {
case _SessionBootstrap() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'country_code')  String countryCode, @JsonKey(name: 'currency_code')  String currencyCode, @JsonKey(name: 'effective_ui_locale')  String effectiveUiLocale, @JsonKey(name: 'enabled_modules')  List<String> enabledModules,  String locale,  ClientLocalizationMetadata localization, @JsonKey(name: 'password_expired')  bool passwordExpired, @JsonKey(name: 'pending_legal_acceptances')  List<LegalDocumentSpec> pendingLegalAcceptances,  List<String> permissions, @JsonKey(name: 'plan_limits')  BootstrapPlanLimits planLimits, @JsonKey(name: 'session_id')  String sessionId, @JsonKey(name: 'tenant_id')  String tenantId, @JsonKey(name: 'tenant_status')  String tenantStatus,  String timezone,  BootstrapUnit unit,  BootstrapUser user, @JsonKey(name: 'user_preferred_locale')  String? userPreferredLocale, @JsonKey(name: '\$schema')  String? schema)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SessionBootstrap() when $default != null:
return $default(_that.countryCode,_that.currencyCode,_that.effectiveUiLocale,_that.enabledModules,_that.locale,_that.localization,_that.passwordExpired,_that.pendingLegalAcceptances,_that.permissions,_that.planLimits,_that.sessionId,_that.tenantId,_that.tenantStatus,_that.timezone,_that.unit,_that.user,_that.userPreferredLocale,_that.schema);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'country_code')  String countryCode, @JsonKey(name: 'currency_code')  String currencyCode, @JsonKey(name: 'effective_ui_locale')  String effectiveUiLocale, @JsonKey(name: 'enabled_modules')  List<String> enabledModules,  String locale,  ClientLocalizationMetadata localization, @JsonKey(name: 'password_expired')  bool passwordExpired, @JsonKey(name: 'pending_legal_acceptances')  List<LegalDocumentSpec> pendingLegalAcceptances,  List<String> permissions, @JsonKey(name: 'plan_limits')  BootstrapPlanLimits planLimits, @JsonKey(name: 'session_id')  String sessionId, @JsonKey(name: 'tenant_id')  String tenantId, @JsonKey(name: 'tenant_status')  String tenantStatus,  String timezone,  BootstrapUnit unit,  BootstrapUser user, @JsonKey(name: 'user_preferred_locale')  String? userPreferredLocale, @JsonKey(name: '\$schema')  String? schema)  $default,) {final _that = this;
switch (_that) {
case _SessionBootstrap():
return $default(_that.countryCode,_that.currencyCode,_that.effectiveUiLocale,_that.enabledModules,_that.locale,_that.localization,_that.passwordExpired,_that.pendingLegalAcceptances,_that.permissions,_that.planLimits,_that.sessionId,_that.tenantId,_that.tenantStatus,_that.timezone,_that.unit,_that.user,_that.userPreferredLocale,_that.schema);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'country_code')  String countryCode, @JsonKey(name: 'currency_code')  String currencyCode, @JsonKey(name: 'effective_ui_locale')  String effectiveUiLocale, @JsonKey(name: 'enabled_modules')  List<String> enabledModules,  String locale,  ClientLocalizationMetadata localization, @JsonKey(name: 'password_expired')  bool passwordExpired, @JsonKey(name: 'pending_legal_acceptances')  List<LegalDocumentSpec> pendingLegalAcceptances,  List<String> permissions, @JsonKey(name: 'plan_limits')  BootstrapPlanLimits planLimits, @JsonKey(name: 'session_id')  String sessionId, @JsonKey(name: 'tenant_id')  String tenantId, @JsonKey(name: 'tenant_status')  String tenantStatus,  String timezone,  BootstrapUnit unit,  BootstrapUser user, @JsonKey(name: 'user_preferred_locale')  String? userPreferredLocale, @JsonKey(name: '\$schema')  String? schema)?  $default,) {final _that = this;
switch (_that) {
case _SessionBootstrap() when $default != null:
return $default(_that.countryCode,_that.currencyCode,_that.effectiveUiLocale,_that.enabledModules,_that.locale,_that.localization,_that.passwordExpired,_that.pendingLegalAcceptances,_that.permissions,_that.planLimits,_that.sessionId,_that.tenantId,_that.tenantStatus,_that.timezone,_that.unit,_that.user,_that.userPreferredLocale,_that.schema);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SessionBootstrap implements SessionBootstrap {
  const _SessionBootstrap({@JsonKey(name: 'country_code') required this.countryCode, @JsonKey(name: 'currency_code') required this.currencyCode, @JsonKey(name: 'effective_ui_locale') required this.effectiveUiLocale, @JsonKey(name: 'enabled_modules') required final  List<String> enabledModules, required this.locale, required this.localization, @JsonKey(name: 'password_expired') required this.passwordExpired, @JsonKey(name: 'pending_legal_acceptances') required final  List<LegalDocumentSpec> pendingLegalAcceptances, required final  List<String> permissions, @JsonKey(name: 'plan_limits') required this.planLimits, @JsonKey(name: 'session_id') required this.sessionId, @JsonKey(name: 'tenant_id') required this.tenantId, @JsonKey(name: 'tenant_status') required this.tenantStatus, required this.timezone, required this.unit, required this.user, @JsonKey(name: 'user_preferred_locale') required this.userPreferredLocale, @JsonKey(name: '\$schema') this.schema}): _enabledModules = enabledModules,_pendingLegalAcceptances = pendingLegalAcceptances,_permissions = permissions;
  factory _SessionBootstrap.fromJson(Map<String, dynamic> json) => _$SessionBootstrapFromJson(json);

/// Código ISO 3166-1 alpha-2 efetivo (coalesce unit/tenant).
@override@JsonKey(name: 'country_code') final  String countryCode;
/// Código de moeda ISO 4217 efetivo (coalesce unit/tenant).
@override@JsonKey(name: 'currency_code') final  String currencyCode;
/// Idioma BCP 47 efetivo da interface (coalesce user/unit/tenant).
@override@JsonKey(name: 'effective_ui_locale') final  String effectiveUiLocale;
/// Módulos efetivamente ativos (contracted_enabled AND operational_enabled) no tenant.
 final  List<String> _enabledModules;
/// Módulos efetivamente ativos (contracted_enabled AND operational_enabled) no tenant.
@override@JsonKey(name: 'enabled_modules') List<String> get enabledModules {
  if (_enabledModules is EqualUnmodifiableListView) return _enabledModules;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_enabledModules);
}

/// Locale BCP 47 efetivo da unidade/clínica (coalesce unit/tenant).
@override final  String locale;
/// Metadados tipados do CountryPack efetivo resolvido no idioma effective_ui_locale.
@override final  ClientLocalizationMetadata localization;
/// Indica se a senha do usuário está expirada segundo a política opcional do tenant.
@override@JsonKey(name: 'password_expired') final  bool passwordExpired;
/// Documentos legais vigentes pendentes de aceite pelo Administrador da Clínica.
 final  List<LegalDocumentSpec> _pendingLegalAcceptances;
/// Documentos legais vigentes pendentes de aceite pelo Administrador da Clínica.
@override@JsonKey(name: 'pending_legal_acceptances') List<LegalDocumentSpec> get pendingLegalAcceptances {
  if (_pendingLegalAcceptances is EqualUnmodifiableListView) return _pendingLegalAcceptances;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_pendingLegalAcceptances);
}

/// Permissões RBAC efetivas do usuário lidas do PostgreSQL.
 final  List<String> _permissions;
/// Permissões RBAC efetivas do usuário lidas do PostgreSQL.
@override List<String> get permissions {
  if (_permissions is EqualUnmodifiableListView) return _permissions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_permissions);
}

/// Tetos comerciais efetivos do plano do tenant.
@override@JsonKey(name: 'plan_limits') final  BootstrapPlanLimits planLimits;
/// Identificador da sessão ativa (usado no cabeçalho X-Session-Id).
@override@JsonKey(name: 'session_id') final  String sessionId;
/// UUID do tenant autenticado (extraído exclusivamente do ID Token).
@override@JsonKey(name: 'tenant_id') final  String tenantId;
/// Status da assinatura do tenant (PENDING_PAYMENT, ACTIVE, GRACE_PERIOD, READ_ONLY, SUSPENDED).
@override@JsonKey(name: 'tenant_status') final  String tenantStatus;
/// Fuso horário IANA efetivo da unidade.
@override final  String timezone;
/// Unidade de atendimento ativa na sessão.
@override final  BootstrapUnit unit;
/// Dados do usuário autenticado e perfil RBAC efetivo.
@override final  BootstrapUser user;
/// Idioma BCP 47 preferido do usuário (null quando herda da unidade/clínica).
@override@JsonKey(name: 'user_preferred_locale') final  String? userPreferredLocale;
/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@override@JsonKey(name: '\$schema') final  String? schema;

/// Create a copy of SessionBootstrap
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SessionBootstrapCopyWith<_SessionBootstrap> get copyWith => __$SessionBootstrapCopyWithImpl<_SessionBootstrap>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SessionBootstrapToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SessionBootstrap&&(identical(other.countryCode, countryCode) || other.countryCode == countryCode)&&(identical(other.currencyCode, currencyCode) || other.currencyCode == currencyCode)&&(identical(other.effectiveUiLocale, effectiveUiLocale) || other.effectiveUiLocale == effectiveUiLocale)&&const DeepCollectionEquality().equals(other._enabledModules, _enabledModules)&&(identical(other.locale, locale) || other.locale == locale)&&(identical(other.localization, localization) || other.localization == localization)&&(identical(other.passwordExpired, passwordExpired) || other.passwordExpired == passwordExpired)&&const DeepCollectionEquality().equals(other._pendingLegalAcceptances, _pendingLegalAcceptances)&&const DeepCollectionEquality().equals(other._permissions, _permissions)&&(identical(other.planLimits, planLimits) || other.planLimits == planLimits)&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.tenantId, tenantId) || other.tenantId == tenantId)&&(identical(other.tenantStatus, tenantStatus) || other.tenantStatus == tenantStatus)&&(identical(other.timezone, timezone) || other.timezone == timezone)&&(identical(other.unit, unit) || other.unit == unit)&&(identical(other.user, user) || other.user == user)&&(identical(other.userPreferredLocale, userPreferredLocale) || other.userPreferredLocale == userPreferredLocale)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,countryCode,currencyCode,effectiveUiLocale,const DeepCollectionEquality().hash(_enabledModules),locale,localization,passwordExpired,const DeepCollectionEquality().hash(_pendingLegalAcceptances),const DeepCollectionEquality().hash(_permissions),planLimits,sessionId,tenantId,tenantStatus,timezone,unit,user,userPreferredLocale,schema);

@override
String toString() {
  return 'SessionBootstrap(countryCode: $countryCode, currencyCode: $currencyCode, effectiveUiLocale: $effectiveUiLocale, enabledModules: $enabledModules, locale: $locale, localization: $localization, passwordExpired: $passwordExpired, pendingLegalAcceptances: $pendingLegalAcceptances, permissions: $permissions, planLimits: $planLimits, sessionId: $sessionId, tenantId: $tenantId, tenantStatus: $tenantStatus, timezone: $timezone, unit: $unit, user: $user, userPreferredLocale: $userPreferredLocale, schema: $schema)';
}


}

/// @nodoc
abstract mixin class _$SessionBootstrapCopyWith<$Res> implements $SessionBootstrapCopyWith<$Res> {
  factory _$SessionBootstrapCopyWith(_SessionBootstrap value, $Res Function(_SessionBootstrap) _then) = __$SessionBootstrapCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'country_code') String countryCode,@JsonKey(name: 'currency_code') String currencyCode,@JsonKey(name: 'effective_ui_locale') String effectiveUiLocale,@JsonKey(name: 'enabled_modules') List<String> enabledModules, String locale, ClientLocalizationMetadata localization,@JsonKey(name: 'password_expired') bool passwordExpired,@JsonKey(name: 'pending_legal_acceptances') List<LegalDocumentSpec> pendingLegalAcceptances, List<String> permissions,@JsonKey(name: 'plan_limits') BootstrapPlanLimits planLimits,@JsonKey(name: 'session_id') String sessionId,@JsonKey(name: 'tenant_id') String tenantId,@JsonKey(name: 'tenant_status') String tenantStatus, String timezone, BootstrapUnit unit, BootstrapUser user,@JsonKey(name: 'user_preferred_locale') String? userPreferredLocale,@JsonKey(name: '\$schema') String? schema
});


@override $ClientLocalizationMetadataCopyWith<$Res> get localization;@override $BootstrapPlanLimitsCopyWith<$Res> get planLimits;@override $BootstrapUnitCopyWith<$Res> get unit;@override $BootstrapUserCopyWith<$Res> get user;

}
/// @nodoc
class __$SessionBootstrapCopyWithImpl<$Res>
    implements _$SessionBootstrapCopyWith<$Res> {
  __$SessionBootstrapCopyWithImpl(this._self, this._then);

  final _SessionBootstrap _self;
  final $Res Function(_SessionBootstrap) _then;

/// Create a copy of SessionBootstrap
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? countryCode = null,Object? currencyCode = null,Object? effectiveUiLocale = null,Object? enabledModules = null,Object? locale = null,Object? localization = null,Object? passwordExpired = null,Object? pendingLegalAcceptances = null,Object? permissions = null,Object? planLimits = null,Object? sessionId = null,Object? tenantId = null,Object? tenantStatus = null,Object? timezone = null,Object? unit = null,Object? user = null,Object? userPreferredLocale = freezed,Object? schema = freezed,}) {
  return _then(_SessionBootstrap(
countryCode: null == countryCode ? _self.countryCode : countryCode // ignore: cast_nullable_to_non_nullable
as String,currencyCode: null == currencyCode ? _self.currencyCode : currencyCode // ignore: cast_nullable_to_non_nullable
as String,effectiveUiLocale: null == effectiveUiLocale ? _self.effectiveUiLocale : effectiveUiLocale // ignore: cast_nullable_to_non_nullable
as String,enabledModules: null == enabledModules ? _self._enabledModules : enabledModules // ignore: cast_nullable_to_non_nullable
as List<String>,locale: null == locale ? _self.locale : locale // ignore: cast_nullable_to_non_nullable
as String,localization: null == localization ? _self.localization : localization // ignore: cast_nullable_to_non_nullable
as ClientLocalizationMetadata,passwordExpired: null == passwordExpired ? _self.passwordExpired : passwordExpired // ignore: cast_nullable_to_non_nullable
as bool,pendingLegalAcceptances: null == pendingLegalAcceptances ? _self._pendingLegalAcceptances : pendingLegalAcceptances // ignore: cast_nullable_to_non_nullable
as List<LegalDocumentSpec>,permissions: null == permissions ? _self._permissions : permissions // ignore: cast_nullable_to_non_nullable
as List<String>,planLimits: null == planLimits ? _self.planLimits : planLimits // ignore: cast_nullable_to_non_nullable
as BootstrapPlanLimits,sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,tenantId: null == tenantId ? _self.tenantId : tenantId // ignore: cast_nullable_to_non_nullable
as String,tenantStatus: null == tenantStatus ? _self.tenantStatus : tenantStatus // ignore: cast_nullable_to_non_nullable
as String,timezone: null == timezone ? _self.timezone : timezone // ignore: cast_nullable_to_non_nullable
as String,unit: null == unit ? _self.unit : unit // ignore: cast_nullable_to_non_nullable
as BootstrapUnit,user: null == user ? _self.user : user // ignore: cast_nullable_to_non_nullable
as BootstrapUser,userPreferredLocale: freezed == userPreferredLocale ? _self.userPreferredLocale : userPreferredLocale // ignore: cast_nullable_to_non_nullable
as String?,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of SessionBootstrap
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClientLocalizationMetadataCopyWith<$Res> get localization {
  
  return $ClientLocalizationMetadataCopyWith<$Res>(_self.localization, (value) {
    return _then(_self.copyWith(localization: value));
  });
}/// Create a copy of SessionBootstrap
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BootstrapPlanLimitsCopyWith<$Res> get planLimits {
  
  return $BootstrapPlanLimitsCopyWith<$Res>(_self.planLimits, (value) {
    return _then(_self.copyWith(planLimits: value));
  });
}/// Create a copy of SessionBootstrap
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BootstrapUnitCopyWith<$Res> get unit {
  
  return $BootstrapUnitCopyWith<$Res>(_self.unit, (value) {
    return _then(_self.copyWith(unit: value));
  });
}/// Create a copy of SessionBootstrap
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BootstrapUserCopyWith<$Res> get user {
  
  return $BootstrapUserCopyWith<$Res>(_self.user, (value) {
    return _then(_self.copyWith(user: value));
  });
}
}

// dart format on
