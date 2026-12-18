// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'tenant_usage_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$TenantUsageDto {

/// Total atual de profissionais ativos/convidados no tenant.
@JsonKey(name: 'active_dentists') int get activeDentists;/// Total atual de unidades ativas no tenant.
@JsonKey(name: 'active_units') int get activeUnits;/// Total atual de usuários ativos e convidados (ACTIVE + INVITED) no tenant.
@JsonKey(name: 'active_users') int get activeUsers;/// Armazenamento consumido em bytes (tenants.storage_used_bytes).
@JsonKey(name: 'storage_used_bytes') int get storageUsedBytes;
/// Create a copy of TenantUsageDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TenantUsageDtoCopyWith<TenantUsageDto> get copyWith => _$TenantUsageDtoCopyWithImpl<TenantUsageDto>(this as TenantUsageDto, _$identity);

  /// Serializes this TenantUsageDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TenantUsageDto&&(identical(other.activeDentists, activeDentists) || other.activeDentists == activeDentists)&&(identical(other.activeUnits, activeUnits) || other.activeUnits == activeUnits)&&(identical(other.activeUsers, activeUsers) || other.activeUsers == activeUsers)&&(identical(other.storageUsedBytes, storageUsedBytes) || other.storageUsedBytes == storageUsedBytes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,activeDentists,activeUnits,activeUsers,storageUsedBytes);

@override
String toString() {
  return 'TenantUsageDto(activeDentists: $activeDentists, activeUnits: $activeUnits, activeUsers: $activeUsers, storageUsedBytes: $storageUsedBytes)';
}


}

/// @nodoc
abstract mixin class $TenantUsageDtoCopyWith<$Res>  {
  factory $TenantUsageDtoCopyWith(TenantUsageDto value, $Res Function(TenantUsageDto) _then) = _$TenantUsageDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'active_dentists') int activeDentists,@JsonKey(name: 'active_units') int activeUnits,@JsonKey(name: 'active_users') int activeUsers,@JsonKey(name: 'storage_used_bytes') int storageUsedBytes
});




}
/// @nodoc
class _$TenantUsageDtoCopyWithImpl<$Res>
    implements $TenantUsageDtoCopyWith<$Res> {
  _$TenantUsageDtoCopyWithImpl(this._self, this._then);

  final TenantUsageDto _self;
  final $Res Function(TenantUsageDto) _then;

/// Create a copy of TenantUsageDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? activeDentists = null,Object? activeUnits = null,Object? activeUsers = null,Object? storageUsedBytes = null,}) {
  return _then(_self.copyWith(
activeDentists: null == activeDentists ? _self.activeDentists : activeDentists // ignore: cast_nullable_to_non_nullable
as int,activeUnits: null == activeUnits ? _self.activeUnits : activeUnits // ignore: cast_nullable_to_non_nullable
as int,activeUsers: null == activeUsers ? _self.activeUsers : activeUsers // ignore: cast_nullable_to_non_nullable
as int,storageUsedBytes: null == storageUsedBytes ? _self.storageUsedBytes : storageUsedBytes // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [TenantUsageDto].
extension TenantUsageDtoPatterns on TenantUsageDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TenantUsageDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TenantUsageDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TenantUsageDto value)  $default,){
final _that = this;
switch (_that) {
case _TenantUsageDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TenantUsageDto value)?  $default,){
final _that = this;
switch (_that) {
case _TenantUsageDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'active_dentists')  int activeDentists, @JsonKey(name: 'active_units')  int activeUnits, @JsonKey(name: 'active_users')  int activeUsers, @JsonKey(name: 'storage_used_bytes')  int storageUsedBytes)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TenantUsageDto() when $default != null:
return $default(_that.activeDentists,_that.activeUnits,_that.activeUsers,_that.storageUsedBytes);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'active_dentists')  int activeDentists, @JsonKey(name: 'active_units')  int activeUnits, @JsonKey(name: 'active_users')  int activeUsers, @JsonKey(name: 'storage_used_bytes')  int storageUsedBytes)  $default,) {final _that = this;
switch (_that) {
case _TenantUsageDto():
return $default(_that.activeDentists,_that.activeUnits,_that.activeUsers,_that.storageUsedBytes);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'active_dentists')  int activeDentists, @JsonKey(name: 'active_units')  int activeUnits, @JsonKey(name: 'active_users')  int activeUsers, @JsonKey(name: 'storage_used_bytes')  int storageUsedBytes)?  $default,) {final _that = this;
switch (_that) {
case _TenantUsageDto() when $default != null:
return $default(_that.activeDentists,_that.activeUnits,_that.activeUsers,_that.storageUsedBytes);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TenantUsageDto implements TenantUsageDto {
  const _TenantUsageDto({@JsonKey(name: 'active_dentists') required this.activeDentists, @JsonKey(name: 'active_units') required this.activeUnits, @JsonKey(name: 'active_users') required this.activeUsers, @JsonKey(name: 'storage_used_bytes') required this.storageUsedBytes});
  factory _TenantUsageDto.fromJson(Map<String, dynamic> json) => _$TenantUsageDtoFromJson(json);

/// Total atual de profissionais ativos/convidados no tenant.
@override@JsonKey(name: 'active_dentists') final  int activeDentists;
/// Total atual de unidades ativas no tenant.
@override@JsonKey(name: 'active_units') final  int activeUnits;
/// Total atual de usuários ativos e convidados (ACTIVE + INVITED) no tenant.
@override@JsonKey(name: 'active_users') final  int activeUsers;
/// Armazenamento consumido em bytes (tenants.storage_used_bytes).
@override@JsonKey(name: 'storage_used_bytes') final  int storageUsedBytes;

/// Create a copy of TenantUsageDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TenantUsageDtoCopyWith<_TenantUsageDto> get copyWith => __$TenantUsageDtoCopyWithImpl<_TenantUsageDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TenantUsageDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _TenantUsageDto&&(identical(other.activeDentists, activeDentists) || other.activeDentists == activeDentists)&&(identical(other.activeUnits, activeUnits) || other.activeUnits == activeUnits)&&(identical(other.activeUsers, activeUsers) || other.activeUsers == activeUsers)&&(identical(other.storageUsedBytes, storageUsedBytes) || other.storageUsedBytes == storageUsedBytes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,activeDentists,activeUnits,activeUsers,storageUsedBytes);

@override
String toString() {
  return 'TenantUsageDto(activeDentists: $activeDentists, activeUnits: $activeUnits, activeUsers: $activeUsers, storageUsedBytes: $storageUsedBytes)';
}


}

/// @nodoc
abstract mixin class _$TenantUsageDtoCopyWith<$Res> implements $TenantUsageDtoCopyWith<$Res> {
  factory _$TenantUsageDtoCopyWith(_TenantUsageDto value, $Res Function(_TenantUsageDto) _then) = __$TenantUsageDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'active_dentists') int activeDentists,@JsonKey(name: 'active_units') int activeUnits,@JsonKey(name: 'active_users') int activeUsers,@JsonKey(name: 'storage_used_bytes') int storageUsedBytes
});




}
/// @nodoc
class __$TenantUsageDtoCopyWithImpl<$Res>
    implements _$TenantUsageDtoCopyWith<$Res> {
  __$TenantUsageDtoCopyWithImpl(this._self, this._then);

  final _TenantUsageDto _self;
  final $Res Function(_TenantUsageDto) _then;

/// Create a copy of TenantUsageDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? activeDentists = null,Object? activeUnits = null,Object? activeUsers = null,Object? storageUsedBytes = null,}) {
  return _then(_TenantUsageDto(
activeDentists: null == activeDentists ? _self.activeDentists : activeDentists // ignore: cast_nullable_to_non_nullable
as int,activeUnits: null == activeUnits ? _self.activeUnits : activeUnits // ignore: cast_nullable_to_non_nullable
as int,activeUsers: null == activeUsers ? _self.activeUsers : activeUsers // ignore: cast_nullable_to_non_nullable
as int,storageUsedBytes: null == storageUsedBytes ? _self.storageUsedBytes : storageUsedBytes // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
