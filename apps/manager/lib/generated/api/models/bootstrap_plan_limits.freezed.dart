// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'bootstrap_plan_limits.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$BootstrapPlanLimits {

/// Limite máximo de profissionais ativos (null = ilimitado).
@JsonKey(name: 'max_active_dentists') int? get maxActiveDentists;/// Limite máximo de usuários ativos/convidados (null = ilimitado).
@JsonKey(name: 'max_active_users') int? get maxActiveUsers;/// Limite máximo de armazenamento em bytes (null = ilimitado).
@JsonKey(name: 'max_storage_bytes') int? get maxStorageBytes;/// Limite máximo de unidades/filiais (null = ilimitado).
@JsonKey(name: 'max_units') int? get maxUnits;/// Indica se o plano aceita expansão de cota.
@JsonKey(name: 'allow_quota_expansion') bool? get allowQuotaExpansion;/// Limite opcional de arquivos armazenados (null = ilimitado).
@JsonKey(name: 'max_files') int? get maxFiles;/// Limite opcional de pacientes ativos (null = ilimitado).
@JsonKey(name: 'max_patients') int? get maxPatients;
/// Create a copy of BootstrapPlanLimits
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BootstrapPlanLimitsCopyWith<BootstrapPlanLimits> get copyWith => _$BootstrapPlanLimitsCopyWithImpl<BootstrapPlanLimits>(this as BootstrapPlanLimits, _$identity);

  /// Serializes this BootstrapPlanLimits to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BootstrapPlanLimits&&(identical(other.maxActiveDentists, maxActiveDentists) || other.maxActiveDentists == maxActiveDentists)&&(identical(other.maxActiveUsers, maxActiveUsers) || other.maxActiveUsers == maxActiveUsers)&&(identical(other.maxStorageBytes, maxStorageBytes) || other.maxStorageBytes == maxStorageBytes)&&(identical(other.maxUnits, maxUnits) || other.maxUnits == maxUnits)&&(identical(other.allowQuotaExpansion, allowQuotaExpansion) || other.allowQuotaExpansion == allowQuotaExpansion)&&(identical(other.maxFiles, maxFiles) || other.maxFiles == maxFiles)&&(identical(other.maxPatients, maxPatients) || other.maxPatients == maxPatients));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,maxActiveDentists,maxActiveUsers,maxStorageBytes,maxUnits,allowQuotaExpansion,maxFiles,maxPatients);

@override
String toString() {
  return 'BootstrapPlanLimits(maxActiveDentists: $maxActiveDentists, maxActiveUsers: $maxActiveUsers, maxStorageBytes: $maxStorageBytes, maxUnits: $maxUnits, allowQuotaExpansion: $allowQuotaExpansion, maxFiles: $maxFiles, maxPatients: $maxPatients)';
}


}

/// @nodoc
abstract mixin class $BootstrapPlanLimitsCopyWith<$Res>  {
  factory $BootstrapPlanLimitsCopyWith(BootstrapPlanLimits value, $Res Function(BootstrapPlanLimits) _then) = _$BootstrapPlanLimitsCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'max_active_dentists') int? maxActiveDentists,@JsonKey(name: 'max_active_users') int? maxActiveUsers,@JsonKey(name: 'max_storage_bytes') int? maxStorageBytes,@JsonKey(name: 'max_units') int? maxUnits,@JsonKey(name: 'allow_quota_expansion') bool? allowQuotaExpansion,@JsonKey(name: 'max_files') int? maxFiles,@JsonKey(name: 'max_patients') int? maxPatients
});




}
/// @nodoc
class _$BootstrapPlanLimitsCopyWithImpl<$Res>
    implements $BootstrapPlanLimitsCopyWith<$Res> {
  _$BootstrapPlanLimitsCopyWithImpl(this._self, this._then);

  final BootstrapPlanLimits _self;
  final $Res Function(BootstrapPlanLimits) _then;

/// Create a copy of BootstrapPlanLimits
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? maxActiveDentists = freezed,Object? maxActiveUsers = freezed,Object? maxStorageBytes = freezed,Object? maxUnits = freezed,Object? allowQuotaExpansion = freezed,Object? maxFiles = freezed,Object? maxPatients = freezed,}) {
  return _then(_self.copyWith(
maxActiveDentists: freezed == maxActiveDentists ? _self.maxActiveDentists : maxActiveDentists // ignore: cast_nullable_to_non_nullable
as int?,maxActiveUsers: freezed == maxActiveUsers ? _self.maxActiveUsers : maxActiveUsers // ignore: cast_nullable_to_non_nullable
as int?,maxStorageBytes: freezed == maxStorageBytes ? _self.maxStorageBytes : maxStorageBytes // ignore: cast_nullable_to_non_nullable
as int?,maxUnits: freezed == maxUnits ? _self.maxUnits : maxUnits // ignore: cast_nullable_to_non_nullable
as int?,allowQuotaExpansion: freezed == allowQuotaExpansion ? _self.allowQuotaExpansion : allowQuotaExpansion // ignore: cast_nullable_to_non_nullable
as bool?,maxFiles: freezed == maxFiles ? _self.maxFiles : maxFiles // ignore: cast_nullable_to_non_nullable
as int?,maxPatients: freezed == maxPatients ? _self.maxPatients : maxPatients // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [BootstrapPlanLimits].
extension BootstrapPlanLimitsPatterns on BootstrapPlanLimits {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BootstrapPlanLimits value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BootstrapPlanLimits() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BootstrapPlanLimits value)  $default,){
final _that = this;
switch (_that) {
case _BootstrapPlanLimits():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BootstrapPlanLimits value)?  $default,){
final _that = this;
switch (_that) {
case _BootstrapPlanLimits() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'max_active_dentists')  int? maxActiveDentists, @JsonKey(name: 'max_active_users')  int? maxActiveUsers, @JsonKey(name: 'max_storage_bytes')  int? maxStorageBytes, @JsonKey(name: 'max_units')  int? maxUnits, @JsonKey(name: 'allow_quota_expansion')  bool? allowQuotaExpansion, @JsonKey(name: 'max_files')  int? maxFiles, @JsonKey(name: 'max_patients')  int? maxPatients)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BootstrapPlanLimits() when $default != null:
return $default(_that.maxActiveDentists,_that.maxActiveUsers,_that.maxStorageBytes,_that.maxUnits,_that.allowQuotaExpansion,_that.maxFiles,_that.maxPatients);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'max_active_dentists')  int? maxActiveDentists, @JsonKey(name: 'max_active_users')  int? maxActiveUsers, @JsonKey(name: 'max_storage_bytes')  int? maxStorageBytes, @JsonKey(name: 'max_units')  int? maxUnits, @JsonKey(name: 'allow_quota_expansion')  bool? allowQuotaExpansion, @JsonKey(name: 'max_files')  int? maxFiles, @JsonKey(name: 'max_patients')  int? maxPatients)  $default,) {final _that = this;
switch (_that) {
case _BootstrapPlanLimits():
return $default(_that.maxActiveDentists,_that.maxActiveUsers,_that.maxStorageBytes,_that.maxUnits,_that.allowQuotaExpansion,_that.maxFiles,_that.maxPatients);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'max_active_dentists')  int? maxActiveDentists, @JsonKey(name: 'max_active_users')  int? maxActiveUsers, @JsonKey(name: 'max_storage_bytes')  int? maxStorageBytes, @JsonKey(name: 'max_units')  int? maxUnits, @JsonKey(name: 'allow_quota_expansion')  bool? allowQuotaExpansion, @JsonKey(name: 'max_files')  int? maxFiles, @JsonKey(name: 'max_patients')  int? maxPatients)?  $default,) {final _that = this;
switch (_that) {
case _BootstrapPlanLimits() when $default != null:
return $default(_that.maxActiveDentists,_that.maxActiveUsers,_that.maxStorageBytes,_that.maxUnits,_that.allowQuotaExpansion,_that.maxFiles,_that.maxPatients);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _BootstrapPlanLimits implements BootstrapPlanLimits {
  const _BootstrapPlanLimits({@JsonKey(name: 'max_active_dentists') required this.maxActiveDentists, @JsonKey(name: 'max_active_users') required this.maxActiveUsers, @JsonKey(name: 'max_storage_bytes') required this.maxStorageBytes, @JsonKey(name: 'max_units') required this.maxUnits, @JsonKey(name: 'allow_quota_expansion') this.allowQuotaExpansion, @JsonKey(name: 'max_files') this.maxFiles, @JsonKey(name: 'max_patients') this.maxPatients});
  factory _BootstrapPlanLimits.fromJson(Map<String, dynamic> json) => _$BootstrapPlanLimitsFromJson(json);

/// Limite máximo de profissionais ativos (null = ilimitado).
@override@JsonKey(name: 'max_active_dentists') final  int? maxActiveDentists;
/// Limite máximo de usuários ativos/convidados (null = ilimitado).
@override@JsonKey(name: 'max_active_users') final  int? maxActiveUsers;
/// Limite máximo de armazenamento em bytes (null = ilimitado).
@override@JsonKey(name: 'max_storage_bytes') final  int? maxStorageBytes;
/// Limite máximo de unidades/filiais (null = ilimitado).
@override@JsonKey(name: 'max_units') final  int? maxUnits;
/// Indica se o plano aceita expansão de cota.
@override@JsonKey(name: 'allow_quota_expansion') final  bool? allowQuotaExpansion;
/// Limite opcional de arquivos armazenados (null = ilimitado).
@override@JsonKey(name: 'max_files') final  int? maxFiles;
/// Limite opcional de pacientes ativos (null = ilimitado).
@override@JsonKey(name: 'max_patients') final  int? maxPatients;

/// Create a copy of BootstrapPlanLimits
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BootstrapPlanLimitsCopyWith<_BootstrapPlanLimits> get copyWith => __$BootstrapPlanLimitsCopyWithImpl<_BootstrapPlanLimits>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BootstrapPlanLimitsToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _BootstrapPlanLimits&&(identical(other.maxActiveDentists, maxActiveDentists) || other.maxActiveDentists == maxActiveDentists)&&(identical(other.maxActiveUsers, maxActiveUsers) || other.maxActiveUsers == maxActiveUsers)&&(identical(other.maxStorageBytes, maxStorageBytes) || other.maxStorageBytes == maxStorageBytes)&&(identical(other.maxUnits, maxUnits) || other.maxUnits == maxUnits)&&(identical(other.allowQuotaExpansion, allowQuotaExpansion) || other.allowQuotaExpansion == allowQuotaExpansion)&&(identical(other.maxFiles, maxFiles) || other.maxFiles == maxFiles)&&(identical(other.maxPatients, maxPatients) || other.maxPatients == maxPatients));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,maxActiveDentists,maxActiveUsers,maxStorageBytes,maxUnits,allowQuotaExpansion,maxFiles,maxPatients);

@override
String toString() {
  return 'BootstrapPlanLimits(maxActiveDentists: $maxActiveDentists, maxActiveUsers: $maxActiveUsers, maxStorageBytes: $maxStorageBytes, maxUnits: $maxUnits, allowQuotaExpansion: $allowQuotaExpansion, maxFiles: $maxFiles, maxPatients: $maxPatients)';
}


}

/// @nodoc
abstract mixin class _$BootstrapPlanLimitsCopyWith<$Res> implements $BootstrapPlanLimitsCopyWith<$Res> {
  factory _$BootstrapPlanLimitsCopyWith(_BootstrapPlanLimits value, $Res Function(_BootstrapPlanLimits) _then) = __$BootstrapPlanLimitsCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'max_active_dentists') int? maxActiveDentists,@JsonKey(name: 'max_active_users') int? maxActiveUsers,@JsonKey(name: 'max_storage_bytes') int? maxStorageBytes,@JsonKey(name: 'max_units') int? maxUnits,@JsonKey(name: 'allow_quota_expansion') bool? allowQuotaExpansion,@JsonKey(name: 'max_files') int? maxFiles,@JsonKey(name: 'max_patients') int? maxPatients
});




}
/// @nodoc
class __$BootstrapPlanLimitsCopyWithImpl<$Res>
    implements _$BootstrapPlanLimitsCopyWith<$Res> {
  __$BootstrapPlanLimitsCopyWithImpl(this._self, this._then);

  final _BootstrapPlanLimits _self;
  final $Res Function(_BootstrapPlanLimits) _then;

/// Create a copy of BootstrapPlanLimits
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? maxActiveDentists = freezed,Object? maxActiveUsers = freezed,Object? maxStorageBytes = freezed,Object? maxUnits = freezed,Object? allowQuotaExpansion = freezed,Object? maxFiles = freezed,Object? maxPatients = freezed,}) {
  return _then(_BootstrapPlanLimits(
maxActiveDentists: freezed == maxActiveDentists ? _self.maxActiveDentists : maxActiveDentists // ignore: cast_nullable_to_non_nullable
as int?,maxActiveUsers: freezed == maxActiveUsers ? _self.maxActiveUsers : maxActiveUsers // ignore: cast_nullable_to_non_nullable
as int?,maxStorageBytes: freezed == maxStorageBytes ? _self.maxStorageBytes : maxStorageBytes // ignore: cast_nullable_to_non_nullable
as int?,maxUnits: freezed == maxUnits ? _self.maxUnits : maxUnits // ignore: cast_nullable_to_non_nullable
as int?,allowQuotaExpansion: freezed == allowQuotaExpansion ? _self.allowQuotaExpansion : allowQuotaExpansion // ignore: cast_nullable_to_non_nullable
as bool?,maxFiles: freezed == maxFiles ? _self.maxFiles : maxFiles // ignore: cast_nullable_to_non_nullable
as int?,maxPatients: freezed == maxPatients ? _self.maxPatients : maxPatients // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

// dart format on
