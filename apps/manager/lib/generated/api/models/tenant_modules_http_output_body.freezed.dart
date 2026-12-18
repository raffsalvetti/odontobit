// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'tenant_modules_http_output_body.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$TenantModulesHttpOutputBody {

/// Lista tipada dos módulos do tenant com estado efetivo e dependências.
 List<ModuleEntitlementDto> get modules;/// Código do plano comercial vigente do tenant.
@JsonKey(name: 'plan_code') String get planCode;/// Tetos comerciais efetivos do plano do tenant.
@JsonKey(name: 'plan_limits') BootstrapPlanLimits get planLimits;/// Status operacional da assinatura (PENDING_PAYMENT, ACTIVE, GRACE_PERIOD, READ_ONLY, SUSPENDED).
@JsonKey(name: 'tenant_status') String get tenantStatus;/// Contadores agregados reais de consumo comercial do tenant.
 TenantUsageDto get usage;/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@JsonKey(name: '\$schema') String? get schema;
/// Create a copy of TenantModulesHttpOutputBody
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TenantModulesHttpOutputBodyCopyWith<TenantModulesHttpOutputBody> get copyWith => _$TenantModulesHttpOutputBodyCopyWithImpl<TenantModulesHttpOutputBody>(this as TenantModulesHttpOutputBody, _$identity);

  /// Serializes this TenantModulesHttpOutputBody to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TenantModulesHttpOutputBody&&const DeepCollectionEquality().equals(other.modules, modules)&&(identical(other.planCode, planCode) || other.planCode == planCode)&&(identical(other.planLimits, planLimits) || other.planLimits == planLimits)&&(identical(other.tenantStatus, tenantStatus) || other.tenantStatus == tenantStatus)&&(identical(other.usage, usage) || other.usage == usage)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(modules),planCode,planLimits,tenantStatus,usage,schema);

@override
String toString() {
  return 'TenantModulesHttpOutputBody(modules: $modules, planCode: $planCode, planLimits: $planLimits, tenantStatus: $tenantStatus, usage: $usage, schema: $schema)';
}


}

/// @nodoc
abstract mixin class $TenantModulesHttpOutputBodyCopyWith<$Res>  {
  factory $TenantModulesHttpOutputBodyCopyWith(TenantModulesHttpOutputBody value, $Res Function(TenantModulesHttpOutputBody) _then) = _$TenantModulesHttpOutputBodyCopyWithImpl;
@useResult
$Res call({
 List<ModuleEntitlementDto> modules,@JsonKey(name: 'plan_code') String planCode,@JsonKey(name: 'plan_limits') BootstrapPlanLimits planLimits,@JsonKey(name: 'tenant_status') String tenantStatus, TenantUsageDto usage,@JsonKey(name: '\$schema') String? schema
});


$BootstrapPlanLimitsCopyWith<$Res> get planLimits;$TenantUsageDtoCopyWith<$Res> get usage;

}
/// @nodoc
class _$TenantModulesHttpOutputBodyCopyWithImpl<$Res>
    implements $TenantModulesHttpOutputBodyCopyWith<$Res> {
  _$TenantModulesHttpOutputBodyCopyWithImpl(this._self, this._then);

  final TenantModulesHttpOutputBody _self;
  final $Res Function(TenantModulesHttpOutputBody) _then;

/// Create a copy of TenantModulesHttpOutputBody
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? modules = null,Object? planCode = null,Object? planLimits = null,Object? tenantStatus = null,Object? usage = null,Object? schema = freezed,}) {
  return _then(_self.copyWith(
modules: null == modules ? _self.modules : modules // ignore: cast_nullable_to_non_nullable
as List<ModuleEntitlementDto>,planCode: null == planCode ? _self.planCode : planCode // ignore: cast_nullable_to_non_nullable
as String,planLimits: null == planLimits ? _self.planLimits : planLimits // ignore: cast_nullable_to_non_nullable
as BootstrapPlanLimits,tenantStatus: null == tenantStatus ? _self.tenantStatus : tenantStatus // ignore: cast_nullable_to_non_nullable
as String,usage: null == usage ? _self.usage : usage // ignore: cast_nullable_to_non_nullable
as TenantUsageDto,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of TenantModulesHttpOutputBody
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BootstrapPlanLimitsCopyWith<$Res> get planLimits {
  
  return $BootstrapPlanLimitsCopyWith<$Res>(_self.planLimits, (value) {
    return _then(_self.copyWith(planLimits: value));
  });
}/// Create a copy of TenantModulesHttpOutputBody
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TenantUsageDtoCopyWith<$Res> get usage {
  
  return $TenantUsageDtoCopyWith<$Res>(_self.usage, (value) {
    return _then(_self.copyWith(usage: value));
  });
}
}


/// Adds pattern-matching-related methods to [TenantModulesHttpOutputBody].
extension TenantModulesHttpOutputBodyPatterns on TenantModulesHttpOutputBody {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TenantModulesHttpOutputBody value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TenantModulesHttpOutputBody() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TenantModulesHttpOutputBody value)  $default,){
final _that = this;
switch (_that) {
case _TenantModulesHttpOutputBody():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TenantModulesHttpOutputBody value)?  $default,){
final _that = this;
switch (_that) {
case _TenantModulesHttpOutputBody() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<ModuleEntitlementDto> modules, @JsonKey(name: 'plan_code')  String planCode, @JsonKey(name: 'plan_limits')  BootstrapPlanLimits planLimits, @JsonKey(name: 'tenant_status')  String tenantStatus,  TenantUsageDto usage, @JsonKey(name: '\$schema')  String? schema)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TenantModulesHttpOutputBody() when $default != null:
return $default(_that.modules,_that.planCode,_that.planLimits,_that.tenantStatus,_that.usage,_that.schema);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<ModuleEntitlementDto> modules, @JsonKey(name: 'plan_code')  String planCode, @JsonKey(name: 'plan_limits')  BootstrapPlanLimits planLimits, @JsonKey(name: 'tenant_status')  String tenantStatus,  TenantUsageDto usage, @JsonKey(name: '\$schema')  String? schema)  $default,) {final _that = this;
switch (_that) {
case _TenantModulesHttpOutputBody():
return $default(_that.modules,_that.planCode,_that.planLimits,_that.tenantStatus,_that.usage,_that.schema);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<ModuleEntitlementDto> modules, @JsonKey(name: 'plan_code')  String planCode, @JsonKey(name: 'plan_limits')  BootstrapPlanLimits planLimits, @JsonKey(name: 'tenant_status')  String tenantStatus,  TenantUsageDto usage, @JsonKey(name: '\$schema')  String? schema)?  $default,) {final _that = this;
switch (_that) {
case _TenantModulesHttpOutputBody() when $default != null:
return $default(_that.modules,_that.planCode,_that.planLimits,_that.tenantStatus,_that.usage,_that.schema);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TenantModulesHttpOutputBody implements TenantModulesHttpOutputBody {
  const _TenantModulesHttpOutputBody({required final  List<ModuleEntitlementDto> modules, @JsonKey(name: 'plan_code') required this.planCode, @JsonKey(name: 'plan_limits') required this.planLimits, @JsonKey(name: 'tenant_status') required this.tenantStatus, required this.usage, @JsonKey(name: '\$schema') this.schema}): _modules = modules;
  factory _TenantModulesHttpOutputBody.fromJson(Map<String, dynamic> json) => _$TenantModulesHttpOutputBodyFromJson(json);

/// Lista tipada dos módulos do tenant com estado efetivo e dependências.
 final  List<ModuleEntitlementDto> _modules;
/// Lista tipada dos módulos do tenant com estado efetivo e dependências.
@override List<ModuleEntitlementDto> get modules {
  if (_modules is EqualUnmodifiableListView) return _modules;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_modules);
}

/// Código do plano comercial vigente do tenant.
@override@JsonKey(name: 'plan_code') final  String planCode;
/// Tetos comerciais efetivos do plano do tenant.
@override@JsonKey(name: 'plan_limits') final  BootstrapPlanLimits planLimits;
/// Status operacional da assinatura (PENDING_PAYMENT, ACTIVE, GRACE_PERIOD, READ_ONLY, SUSPENDED).
@override@JsonKey(name: 'tenant_status') final  String tenantStatus;
/// Contadores agregados reais de consumo comercial do tenant.
@override final  TenantUsageDto usage;
/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@override@JsonKey(name: '\$schema') final  String? schema;

/// Create a copy of TenantModulesHttpOutputBody
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TenantModulesHttpOutputBodyCopyWith<_TenantModulesHttpOutputBody> get copyWith => __$TenantModulesHttpOutputBodyCopyWithImpl<_TenantModulesHttpOutputBody>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TenantModulesHttpOutputBodyToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _TenantModulesHttpOutputBody&&const DeepCollectionEquality().equals(other._modules, _modules)&&(identical(other.planCode, planCode) || other.planCode == planCode)&&(identical(other.planLimits, planLimits) || other.planLimits == planLimits)&&(identical(other.tenantStatus, tenantStatus) || other.tenantStatus == tenantStatus)&&(identical(other.usage, usage) || other.usage == usage)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_modules),planCode,planLimits,tenantStatus,usage,schema);

@override
String toString() {
  return 'TenantModulesHttpOutputBody(modules: $modules, planCode: $planCode, planLimits: $planLimits, tenantStatus: $tenantStatus, usage: $usage, schema: $schema)';
}


}

/// @nodoc
abstract mixin class _$TenantModulesHttpOutputBodyCopyWith<$Res> implements $TenantModulesHttpOutputBodyCopyWith<$Res> {
  factory _$TenantModulesHttpOutputBodyCopyWith(_TenantModulesHttpOutputBody value, $Res Function(_TenantModulesHttpOutputBody) _then) = __$TenantModulesHttpOutputBodyCopyWithImpl;
@override @useResult
$Res call({
 List<ModuleEntitlementDto> modules,@JsonKey(name: 'plan_code') String planCode,@JsonKey(name: 'plan_limits') BootstrapPlanLimits planLimits,@JsonKey(name: 'tenant_status') String tenantStatus, TenantUsageDto usage,@JsonKey(name: '\$schema') String? schema
});


@override $BootstrapPlanLimitsCopyWith<$Res> get planLimits;@override $TenantUsageDtoCopyWith<$Res> get usage;

}
/// @nodoc
class __$TenantModulesHttpOutputBodyCopyWithImpl<$Res>
    implements _$TenantModulesHttpOutputBodyCopyWith<$Res> {
  __$TenantModulesHttpOutputBodyCopyWithImpl(this._self, this._then);

  final _TenantModulesHttpOutputBody _self;
  final $Res Function(_TenantModulesHttpOutputBody) _then;

/// Create a copy of TenantModulesHttpOutputBody
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? modules = null,Object? planCode = null,Object? planLimits = null,Object? tenantStatus = null,Object? usage = null,Object? schema = freezed,}) {
  return _then(_TenantModulesHttpOutputBody(
modules: null == modules ? _self._modules : modules // ignore: cast_nullable_to_non_nullable
as List<ModuleEntitlementDto>,planCode: null == planCode ? _self.planCode : planCode // ignore: cast_nullable_to_non_nullable
as String,planLimits: null == planLimits ? _self.planLimits : planLimits // ignore: cast_nullable_to_non_nullable
as BootstrapPlanLimits,tenantStatus: null == tenantStatus ? _self.tenantStatus : tenantStatus // ignore: cast_nullable_to_non_nullable
as String,usage: null == usage ? _self.usage : usage // ignore: cast_nullable_to_non_nullable
as TenantUsageDto,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of TenantModulesHttpOutputBody
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BootstrapPlanLimitsCopyWith<$Res> get planLimits {
  
  return $BootstrapPlanLimitsCopyWith<$Res>(_self.planLimits, (value) {
    return _then(_self.copyWith(planLimits: value));
  });
}/// Create a copy of TenantModulesHttpOutputBody
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TenantUsageDtoCopyWith<$Res> get usage {
  
  return $TenantUsageDtoCopyWith<$Res>(_self.usage, (value) {
    return _then(_self.copyWith(usage: value));
  });
}
}

// dart format on
