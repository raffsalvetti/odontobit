// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'update_password_http_input_body.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$UpdatePasswordHttpInputBody {

/// Nova senha validada contra NIST SP 800-63B e tenants.password_policy_json.
@JsonKey(name: 'new_password') String get newPassword;/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@JsonKey(name: '\$schema') String? get schema;
/// Create a copy of UpdatePasswordHttpInputBody
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UpdatePasswordHttpInputBodyCopyWith<UpdatePasswordHttpInputBody> get copyWith => _$UpdatePasswordHttpInputBodyCopyWithImpl<UpdatePasswordHttpInputBody>(this as UpdatePasswordHttpInputBody, _$identity);

  /// Serializes this UpdatePasswordHttpInputBody to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UpdatePasswordHttpInputBody&&(identical(other.newPassword, newPassword) || other.newPassword == newPassword)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,newPassword,schema);

@override
String toString() {
  return 'UpdatePasswordHttpInputBody(newPassword: $newPassword, schema: $schema)';
}


}

/// @nodoc
abstract mixin class $UpdatePasswordHttpInputBodyCopyWith<$Res>  {
  factory $UpdatePasswordHttpInputBodyCopyWith(UpdatePasswordHttpInputBody value, $Res Function(UpdatePasswordHttpInputBody) _then) = _$UpdatePasswordHttpInputBodyCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'new_password') String newPassword,@JsonKey(name: '\$schema') String? schema
});




}
/// @nodoc
class _$UpdatePasswordHttpInputBodyCopyWithImpl<$Res>
    implements $UpdatePasswordHttpInputBodyCopyWith<$Res> {
  _$UpdatePasswordHttpInputBodyCopyWithImpl(this._self, this._then);

  final UpdatePasswordHttpInputBody _self;
  final $Res Function(UpdatePasswordHttpInputBody) _then;

/// Create a copy of UpdatePasswordHttpInputBody
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? newPassword = null,Object? schema = freezed,}) {
  return _then(_self.copyWith(
newPassword: null == newPassword ? _self.newPassword : newPassword // ignore: cast_nullable_to_non_nullable
as String,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [UpdatePasswordHttpInputBody].
extension UpdatePasswordHttpInputBodyPatterns on UpdatePasswordHttpInputBody {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UpdatePasswordHttpInputBody value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UpdatePasswordHttpInputBody() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UpdatePasswordHttpInputBody value)  $default,){
final _that = this;
switch (_that) {
case _UpdatePasswordHttpInputBody():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UpdatePasswordHttpInputBody value)?  $default,){
final _that = this;
switch (_that) {
case _UpdatePasswordHttpInputBody() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'new_password')  String newPassword, @JsonKey(name: '\$schema')  String? schema)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UpdatePasswordHttpInputBody() when $default != null:
return $default(_that.newPassword,_that.schema);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'new_password')  String newPassword, @JsonKey(name: '\$schema')  String? schema)  $default,) {final _that = this;
switch (_that) {
case _UpdatePasswordHttpInputBody():
return $default(_that.newPassword,_that.schema);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'new_password')  String newPassword, @JsonKey(name: '\$schema')  String? schema)?  $default,) {final _that = this;
switch (_that) {
case _UpdatePasswordHttpInputBody() when $default != null:
return $default(_that.newPassword,_that.schema);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _UpdatePasswordHttpInputBody implements UpdatePasswordHttpInputBody {
  const _UpdatePasswordHttpInputBody({@JsonKey(name: 'new_password') required this.newPassword, @JsonKey(name: '\$schema') this.schema});
  factory _UpdatePasswordHttpInputBody.fromJson(Map<String, dynamic> json) => _$UpdatePasswordHttpInputBodyFromJson(json);

/// Nova senha validada contra NIST SP 800-63B e tenants.password_policy_json.
@override@JsonKey(name: 'new_password') final  String newPassword;
/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@override@JsonKey(name: '\$schema') final  String? schema;

/// Create a copy of UpdatePasswordHttpInputBody
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UpdatePasswordHttpInputBodyCopyWith<_UpdatePasswordHttpInputBody> get copyWith => __$UpdatePasswordHttpInputBodyCopyWithImpl<_UpdatePasswordHttpInputBody>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$UpdatePasswordHttpInputBodyToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _UpdatePasswordHttpInputBody&&(identical(other.newPassword, newPassword) || other.newPassword == newPassword)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,newPassword,schema);

@override
String toString() {
  return 'UpdatePasswordHttpInputBody(newPassword: $newPassword, schema: $schema)';
}


}

/// @nodoc
abstract mixin class _$UpdatePasswordHttpInputBodyCopyWith<$Res> implements $UpdatePasswordHttpInputBodyCopyWith<$Res> {
  factory _$UpdatePasswordHttpInputBodyCopyWith(_UpdatePasswordHttpInputBody value, $Res Function(_UpdatePasswordHttpInputBody) _then) = __$UpdatePasswordHttpInputBodyCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'new_password') String newPassword,@JsonKey(name: '\$schema') String? schema
});




}
/// @nodoc
class __$UpdatePasswordHttpInputBodyCopyWithImpl<$Res>
    implements _$UpdatePasswordHttpInputBodyCopyWith<$Res> {
  __$UpdatePasswordHttpInputBodyCopyWithImpl(this._self, this._then);

  final _UpdatePasswordHttpInputBody _self;
  final $Res Function(_UpdatePasswordHttpInputBody) _then;

/// Create a copy of UpdatePasswordHttpInputBody
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? newPassword = null,Object? schema = freezed,}) {
  return _then(_UpdatePasswordHttpInputBody(
newPassword: null == newPassword ? _self.newPassword : newPassword // ignore: cast_nullable_to_non_nullable
as String,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
