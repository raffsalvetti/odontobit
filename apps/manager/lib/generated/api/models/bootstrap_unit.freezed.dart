// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'bootstrap_unit.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$BootstrapUnit {

/// Nome fantasia ou razão social da clínica nesta unidade.
@JsonKey(name: 'clinic_name') String get clinicName;/// UUID da unidade de atendimento ativa.
 String get id;/// Timeout de inatividade da unidade em minutos (RF-CLI-007).
@JsonKey(name: 'inactivity_timeout_min') int get inactivityTimeoutMin;/// Nome da unidade de atendimento.
 String get name;
/// Create a copy of BootstrapUnit
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BootstrapUnitCopyWith<BootstrapUnit> get copyWith => _$BootstrapUnitCopyWithImpl<BootstrapUnit>(this as BootstrapUnit, _$identity);

  /// Serializes this BootstrapUnit to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BootstrapUnit&&(identical(other.clinicName, clinicName) || other.clinicName == clinicName)&&(identical(other.id, id) || other.id == id)&&(identical(other.inactivityTimeoutMin, inactivityTimeoutMin) || other.inactivityTimeoutMin == inactivityTimeoutMin)&&(identical(other.name, name) || other.name == name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,clinicName,id,inactivityTimeoutMin,name);

@override
String toString() {
  return 'BootstrapUnit(clinicName: $clinicName, id: $id, inactivityTimeoutMin: $inactivityTimeoutMin, name: $name)';
}


}

/// @nodoc
abstract mixin class $BootstrapUnitCopyWith<$Res>  {
  factory $BootstrapUnitCopyWith(BootstrapUnit value, $Res Function(BootstrapUnit) _then) = _$BootstrapUnitCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'clinic_name') String clinicName, String id,@JsonKey(name: 'inactivity_timeout_min') int inactivityTimeoutMin, String name
});




}
/// @nodoc
class _$BootstrapUnitCopyWithImpl<$Res>
    implements $BootstrapUnitCopyWith<$Res> {
  _$BootstrapUnitCopyWithImpl(this._self, this._then);

  final BootstrapUnit _self;
  final $Res Function(BootstrapUnit) _then;

/// Create a copy of BootstrapUnit
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? clinicName = null,Object? id = null,Object? inactivityTimeoutMin = null,Object? name = null,}) {
  return _then(_self.copyWith(
clinicName: null == clinicName ? _self.clinicName : clinicName // ignore: cast_nullable_to_non_nullable
as String,id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,inactivityTimeoutMin: null == inactivityTimeoutMin ? _self.inactivityTimeoutMin : inactivityTimeoutMin // ignore: cast_nullable_to_non_nullable
as int,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [BootstrapUnit].
extension BootstrapUnitPatterns on BootstrapUnit {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BootstrapUnit value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BootstrapUnit() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BootstrapUnit value)  $default,){
final _that = this;
switch (_that) {
case _BootstrapUnit():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BootstrapUnit value)?  $default,){
final _that = this;
switch (_that) {
case _BootstrapUnit() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'clinic_name')  String clinicName,  String id, @JsonKey(name: 'inactivity_timeout_min')  int inactivityTimeoutMin,  String name)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BootstrapUnit() when $default != null:
return $default(_that.clinicName,_that.id,_that.inactivityTimeoutMin,_that.name);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'clinic_name')  String clinicName,  String id, @JsonKey(name: 'inactivity_timeout_min')  int inactivityTimeoutMin,  String name)  $default,) {final _that = this;
switch (_that) {
case _BootstrapUnit():
return $default(_that.clinicName,_that.id,_that.inactivityTimeoutMin,_that.name);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'clinic_name')  String clinicName,  String id, @JsonKey(name: 'inactivity_timeout_min')  int inactivityTimeoutMin,  String name)?  $default,) {final _that = this;
switch (_that) {
case _BootstrapUnit() when $default != null:
return $default(_that.clinicName,_that.id,_that.inactivityTimeoutMin,_that.name);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _BootstrapUnit implements BootstrapUnit {
  const _BootstrapUnit({@JsonKey(name: 'clinic_name') required this.clinicName, required this.id, @JsonKey(name: 'inactivity_timeout_min') required this.inactivityTimeoutMin, required this.name});
  factory _BootstrapUnit.fromJson(Map<String, dynamic> json) => _$BootstrapUnitFromJson(json);

/// Nome fantasia ou razão social da clínica nesta unidade.
@override@JsonKey(name: 'clinic_name') final  String clinicName;
/// UUID da unidade de atendimento ativa.
@override final  String id;
/// Timeout de inatividade da unidade em minutos (RF-CLI-007).
@override@JsonKey(name: 'inactivity_timeout_min') final  int inactivityTimeoutMin;
/// Nome da unidade de atendimento.
@override final  String name;

/// Create a copy of BootstrapUnit
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BootstrapUnitCopyWith<_BootstrapUnit> get copyWith => __$BootstrapUnitCopyWithImpl<_BootstrapUnit>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BootstrapUnitToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _BootstrapUnit&&(identical(other.clinicName, clinicName) || other.clinicName == clinicName)&&(identical(other.id, id) || other.id == id)&&(identical(other.inactivityTimeoutMin, inactivityTimeoutMin) || other.inactivityTimeoutMin == inactivityTimeoutMin)&&(identical(other.name, name) || other.name == name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,clinicName,id,inactivityTimeoutMin,name);

@override
String toString() {
  return 'BootstrapUnit(clinicName: $clinicName, id: $id, inactivityTimeoutMin: $inactivityTimeoutMin, name: $name)';
}


}

/// @nodoc
abstract mixin class _$BootstrapUnitCopyWith<$Res> implements $BootstrapUnitCopyWith<$Res> {
  factory _$BootstrapUnitCopyWith(_BootstrapUnit value, $Res Function(_BootstrapUnit) _then) = __$BootstrapUnitCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'clinic_name') String clinicName, String id,@JsonKey(name: 'inactivity_timeout_min') int inactivityTimeoutMin, String name
});




}
/// @nodoc
class __$BootstrapUnitCopyWithImpl<$Res>
    implements _$BootstrapUnitCopyWith<$Res> {
  __$BootstrapUnitCopyWithImpl(this._self, this._then);

  final _BootstrapUnit _self;
  final $Res Function(_BootstrapUnit) _then;

/// Create a copy of BootstrapUnit
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? clinicName = null,Object? id = null,Object? inactivityTimeoutMin = null,Object? name = null,}) {
  return _then(_BootstrapUnit(
clinicName: null == clinicName ? _self.clinicName : clinicName // ignore: cast_nullable_to_non_nullable
as String,id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,inactivityTimeoutMin: null == inactivityTimeoutMin ? _self.inactivityTimeoutMin : inactivityTimeoutMin // ignore: cast_nullable_to_non_nullable
as int,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
