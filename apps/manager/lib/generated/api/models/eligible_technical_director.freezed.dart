// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'eligible_technical_director.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$EligibleTechnicalDirector {

/// Nome completo do cirurgião-dentista.
@JsonKey(name: 'full_name') String get fullName;/// Registro de conselho formatado (ex.: CRO-SP 12345).
@JsonKey(name: 'license_formatted') String get licenseFormatted;/// UUID do usuário cirurgião-dentista ativo no tenant.
@JsonKey(name: 'user_id') String get userId;
/// Create a copy of EligibleTechnicalDirector
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EligibleTechnicalDirectorCopyWith<EligibleTechnicalDirector> get copyWith => _$EligibleTechnicalDirectorCopyWithImpl<EligibleTechnicalDirector>(this as EligibleTechnicalDirector, _$identity);

  /// Serializes this EligibleTechnicalDirector to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EligibleTechnicalDirector&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.licenseFormatted, licenseFormatted) || other.licenseFormatted == licenseFormatted)&&(identical(other.userId, userId) || other.userId == userId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,fullName,licenseFormatted,userId);

@override
String toString() {
  return 'EligibleTechnicalDirector(fullName: $fullName, licenseFormatted: $licenseFormatted, userId: $userId)';
}


}

/// @nodoc
abstract mixin class $EligibleTechnicalDirectorCopyWith<$Res>  {
  factory $EligibleTechnicalDirectorCopyWith(EligibleTechnicalDirector value, $Res Function(EligibleTechnicalDirector) _then) = _$EligibleTechnicalDirectorCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'full_name') String fullName,@JsonKey(name: 'license_formatted') String licenseFormatted,@JsonKey(name: 'user_id') String userId
});




}
/// @nodoc
class _$EligibleTechnicalDirectorCopyWithImpl<$Res>
    implements $EligibleTechnicalDirectorCopyWith<$Res> {
  _$EligibleTechnicalDirectorCopyWithImpl(this._self, this._then);

  final EligibleTechnicalDirector _self;
  final $Res Function(EligibleTechnicalDirector) _then;

/// Create a copy of EligibleTechnicalDirector
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? fullName = null,Object? licenseFormatted = null,Object? userId = null,}) {
  return _then(_self.copyWith(
fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,licenseFormatted: null == licenseFormatted ? _self.licenseFormatted : licenseFormatted // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [EligibleTechnicalDirector].
extension EligibleTechnicalDirectorPatterns on EligibleTechnicalDirector {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _EligibleTechnicalDirector value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _EligibleTechnicalDirector() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _EligibleTechnicalDirector value)  $default,){
final _that = this;
switch (_that) {
case _EligibleTechnicalDirector():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _EligibleTechnicalDirector value)?  $default,){
final _that = this;
switch (_that) {
case _EligibleTechnicalDirector() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'full_name')  String fullName, @JsonKey(name: 'license_formatted')  String licenseFormatted, @JsonKey(name: 'user_id')  String userId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _EligibleTechnicalDirector() when $default != null:
return $default(_that.fullName,_that.licenseFormatted,_that.userId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'full_name')  String fullName, @JsonKey(name: 'license_formatted')  String licenseFormatted, @JsonKey(name: 'user_id')  String userId)  $default,) {final _that = this;
switch (_that) {
case _EligibleTechnicalDirector():
return $default(_that.fullName,_that.licenseFormatted,_that.userId);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'full_name')  String fullName, @JsonKey(name: 'license_formatted')  String licenseFormatted, @JsonKey(name: 'user_id')  String userId)?  $default,) {final _that = this;
switch (_that) {
case _EligibleTechnicalDirector() when $default != null:
return $default(_that.fullName,_that.licenseFormatted,_that.userId);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _EligibleTechnicalDirector implements EligibleTechnicalDirector {
  const _EligibleTechnicalDirector({@JsonKey(name: 'full_name') required this.fullName, @JsonKey(name: 'license_formatted') required this.licenseFormatted, @JsonKey(name: 'user_id') required this.userId});
  factory _EligibleTechnicalDirector.fromJson(Map<String, dynamic> json) => _$EligibleTechnicalDirectorFromJson(json);

/// Nome completo do cirurgião-dentista.
@override@JsonKey(name: 'full_name') final  String fullName;
/// Registro de conselho formatado (ex.: CRO-SP 12345).
@override@JsonKey(name: 'license_formatted') final  String licenseFormatted;
/// UUID do usuário cirurgião-dentista ativo no tenant.
@override@JsonKey(name: 'user_id') final  String userId;

/// Create a copy of EligibleTechnicalDirector
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EligibleTechnicalDirectorCopyWith<_EligibleTechnicalDirector> get copyWith => __$EligibleTechnicalDirectorCopyWithImpl<_EligibleTechnicalDirector>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$EligibleTechnicalDirectorToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _EligibleTechnicalDirector&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.licenseFormatted, licenseFormatted) || other.licenseFormatted == licenseFormatted)&&(identical(other.userId, userId) || other.userId == userId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,fullName,licenseFormatted,userId);

@override
String toString() {
  return 'EligibleTechnicalDirector(fullName: $fullName, licenseFormatted: $licenseFormatted, userId: $userId)';
}


}

/// @nodoc
abstract mixin class _$EligibleTechnicalDirectorCopyWith<$Res> implements $EligibleTechnicalDirectorCopyWith<$Res> {
  factory _$EligibleTechnicalDirectorCopyWith(_EligibleTechnicalDirector value, $Res Function(_EligibleTechnicalDirector) _then) = __$EligibleTechnicalDirectorCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'full_name') String fullName,@JsonKey(name: 'license_formatted') String licenseFormatted,@JsonKey(name: 'user_id') String userId
});




}
/// @nodoc
class __$EligibleTechnicalDirectorCopyWithImpl<$Res>
    implements _$EligibleTechnicalDirectorCopyWith<$Res> {
  __$EligibleTechnicalDirectorCopyWithImpl(this._self, this._then);

  final _EligibleTechnicalDirector _self;
  final $Res Function(_EligibleTechnicalDirector) _then;

/// Create a copy of EligibleTechnicalDirector
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? fullName = null,Object? licenseFormatted = null,Object? userId = null,}) {
  return _then(_EligibleTechnicalDirector(
fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,licenseFormatted: null == licenseFormatted ? _self.licenseFormatted : licenseFormatted // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
