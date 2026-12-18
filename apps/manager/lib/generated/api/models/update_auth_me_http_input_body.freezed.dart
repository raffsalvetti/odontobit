// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'update_auth_me_http_input_body.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$UpdateAuthMeHttpInputBody {

/// Tag BCP 47 de idioma pessoal da interface, ou null para herdar da unidade/clínica.
@JsonKey(name: 'preferred_locale') String? get preferredLocale;/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@JsonKey(name: '\$schema') String? get schema;
/// Create a copy of UpdateAuthMeHttpInputBody
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UpdateAuthMeHttpInputBodyCopyWith<UpdateAuthMeHttpInputBody> get copyWith => _$UpdateAuthMeHttpInputBodyCopyWithImpl<UpdateAuthMeHttpInputBody>(this as UpdateAuthMeHttpInputBody, _$identity);

  /// Serializes this UpdateAuthMeHttpInputBody to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UpdateAuthMeHttpInputBody&&(identical(other.preferredLocale, preferredLocale) || other.preferredLocale == preferredLocale)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,preferredLocale,schema);

@override
String toString() {
  return 'UpdateAuthMeHttpInputBody(preferredLocale: $preferredLocale, schema: $schema)';
}


}

/// @nodoc
abstract mixin class $UpdateAuthMeHttpInputBodyCopyWith<$Res>  {
  factory $UpdateAuthMeHttpInputBodyCopyWith(UpdateAuthMeHttpInputBody value, $Res Function(UpdateAuthMeHttpInputBody) _then) = _$UpdateAuthMeHttpInputBodyCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'preferred_locale') String? preferredLocale,@JsonKey(name: '\$schema') String? schema
});




}
/// @nodoc
class _$UpdateAuthMeHttpInputBodyCopyWithImpl<$Res>
    implements $UpdateAuthMeHttpInputBodyCopyWith<$Res> {
  _$UpdateAuthMeHttpInputBodyCopyWithImpl(this._self, this._then);

  final UpdateAuthMeHttpInputBody _self;
  final $Res Function(UpdateAuthMeHttpInputBody) _then;

/// Create a copy of UpdateAuthMeHttpInputBody
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? preferredLocale = freezed,Object? schema = freezed,}) {
  return _then(_self.copyWith(
preferredLocale: freezed == preferredLocale ? _self.preferredLocale : preferredLocale // ignore: cast_nullable_to_non_nullable
as String?,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [UpdateAuthMeHttpInputBody].
extension UpdateAuthMeHttpInputBodyPatterns on UpdateAuthMeHttpInputBody {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UpdateAuthMeHttpInputBody value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UpdateAuthMeHttpInputBody() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UpdateAuthMeHttpInputBody value)  $default,){
final _that = this;
switch (_that) {
case _UpdateAuthMeHttpInputBody():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UpdateAuthMeHttpInputBody value)?  $default,){
final _that = this;
switch (_that) {
case _UpdateAuthMeHttpInputBody() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'preferred_locale')  String? preferredLocale, @JsonKey(name: '\$schema')  String? schema)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UpdateAuthMeHttpInputBody() when $default != null:
return $default(_that.preferredLocale,_that.schema);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'preferred_locale')  String? preferredLocale, @JsonKey(name: '\$schema')  String? schema)  $default,) {final _that = this;
switch (_that) {
case _UpdateAuthMeHttpInputBody():
return $default(_that.preferredLocale,_that.schema);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'preferred_locale')  String? preferredLocale, @JsonKey(name: '\$schema')  String? schema)?  $default,) {final _that = this;
switch (_that) {
case _UpdateAuthMeHttpInputBody() when $default != null:
return $default(_that.preferredLocale,_that.schema);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _UpdateAuthMeHttpInputBody implements UpdateAuthMeHttpInputBody {
  const _UpdateAuthMeHttpInputBody({@JsonKey(name: 'preferred_locale') required this.preferredLocale, @JsonKey(name: '\$schema') this.schema});
  factory _UpdateAuthMeHttpInputBody.fromJson(Map<String, dynamic> json) => _$UpdateAuthMeHttpInputBodyFromJson(json);

/// Tag BCP 47 de idioma pessoal da interface, ou null para herdar da unidade/clínica.
@override@JsonKey(name: 'preferred_locale') final  String? preferredLocale;
/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@override@JsonKey(name: '\$schema') final  String? schema;

/// Create a copy of UpdateAuthMeHttpInputBody
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UpdateAuthMeHttpInputBodyCopyWith<_UpdateAuthMeHttpInputBody> get copyWith => __$UpdateAuthMeHttpInputBodyCopyWithImpl<_UpdateAuthMeHttpInputBody>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$UpdateAuthMeHttpInputBodyToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _UpdateAuthMeHttpInputBody&&(identical(other.preferredLocale, preferredLocale) || other.preferredLocale == preferredLocale)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,preferredLocale,schema);

@override
String toString() {
  return 'UpdateAuthMeHttpInputBody(preferredLocale: $preferredLocale, schema: $schema)';
}


}

/// @nodoc
abstract mixin class _$UpdateAuthMeHttpInputBodyCopyWith<$Res> implements $UpdateAuthMeHttpInputBodyCopyWith<$Res> {
  factory _$UpdateAuthMeHttpInputBodyCopyWith(_UpdateAuthMeHttpInputBody value, $Res Function(_UpdateAuthMeHttpInputBody) _then) = __$UpdateAuthMeHttpInputBodyCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'preferred_locale') String? preferredLocale,@JsonKey(name: '\$schema') String? schema
});




}
/// @nodoc
class __$UpdateAuthMeHttpInputBodyCopyWithImpl<$Res>
    implements _$UpdateAuthMeHttpInputBodyCopyWith<$Res> {
  __$UpdateAuthMeHttpInputBodyCopyWithImpl(this._self, this._then);

  final _UpdateAuthMeHttpInputBody _self;
  final $Res Function(_UpdateAuthMeHttpInputBody) _then;

/// Create a copy of UpdateAuthMeHttpInputBody
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? preferredLocale = freezed,Object? schema = freezed,}) {
  return _then(_UpdateAuthMeHttpInputBody(
preferredLocale: freezed == preferredLocale ? _self.preferredLocale : preferredLocale // ignore: cast_nullable_to_non_nullable
as String?,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
