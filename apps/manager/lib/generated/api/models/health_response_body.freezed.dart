// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'health_response_body.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$HealthResponseBody {

/// Estado atual do serviço.
 String get status;/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@JsonKey(name: '\$schema') String? get schema;
/// Create a copy of HealthResponseBody
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HealthResponseBodyCopyWith<HealthResponseBody> get copyWith => _$HealthResponseBodyCopyWithImpl<HealthResponseBody>(this as HealthResponseBody, _$identity);

  /// Serializes this HealthResponseBody to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HealthResponseBody&&(identical(other.status, status) || other.status == status)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,status,schema);

@override
String toString() {
  return 'HealthResponseBody(status: $status, schema: $schema)';
}


}

/// @nodoc
abstract mixin class $HealthResponseBodyCopyWith<$Res>  {
  factory $HealthResponseBodyCopyWith(HealthResponseBody value, $Res Function(HealthResponseBody) _then) = _$HealthResponseBodyCopyWithImpl;
@useResult
$Res call({
 String status,@JsonKey(name: '\$schema') String? schema
});




}
/// @nodoc
class _$HealthResponseBodyCopyWithImpl<$Res>
    implements $HealthResponseBodyCopyWith<$Res> {
  _$HealthResponseBodyCopyWithImpl(this._self, this._then);

  final HealthResponseBody _self;
  final $Res Function(HealthResponseBody) _then;

/// Create a copy of HealthResponseBody
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? schema = freezed,}) {
  return _then(_self.copyWith(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [HealthResponseBody].
extension HealthResponseBodyPatterns on HealthResponseBody {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _HealthResponseBody value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _HealthResponseBody() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _HealthResponseBody value)  $default,){
final _that = this;
switch (_that) {
case _HealthResponseBody():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _HealthResponseBody value)?  $default,){
final _that = this;
switch (_that) {
case _HealthResponseBody() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String status, @JsonKey(name: '\$schema')  String? schema)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _HealthResponseBody() when $default != null:
return $default(_that.status,_that.schema);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String status, @JsonKey(name: '\$schema')  String? schema)  $default,) {final _that = this;
switch (_that) {
case _HealthResponseBody():
return $default(_that.status,_that.schema);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String status, @JsonKey(name: '\$schema')  String? schema)?  $default,) {final _that = this;
switch (_that) {
case _HealthResponseBody() when $default != null:
return $default(_that.status,_that.schema);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _HealthResponseBody implements HealthResponseBody {
  const _HealthResponseBody({required this.status, @JsonKey(name: '\$schema') this.schema});
  factory _HealthResponseBody.fromJson(Map<String, dynamic> json) => _$HealthResponseBodyFromJson(json);

/// Estado atual do serviço.
@override final  String status;
/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@override@JsonKey(name: '\$schema') final  String? schema;

/// Create a copy of HealthResponseBody
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HealthResponseBodyCopyWith<_HealthResponseBody> get copyWith => __$HealthResponseBodyCopyWithImpl<_HealthResponseBody>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HealthResponseBodyToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _HealthResponseBody&&(identical(other.status, status) || other.status == status)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,status,schema);

@override
String toString() {
  return 'HealthResponseBody(status: $status, schema: $schema)';
}


}

/// @nodoc
abstract mixin class _$HealthResponseBodyCopyWith<$Res> implements $HealthResponseBodyCopyWith<$Res> {
  factory _$HealthResponseBodyCopyWith(_HealthResponseBody value, $Res Function(_HealthResponseBody) _then) = __$HealthResponseBodyCopyWithImpl;
@override @useResult
$Res call({
 String status,@JsonKey(name: '\$schema') String? schema
});




}
/// @nodoc
class __$HealthResponseBodyCopyWithImpl<$Res>
    implements _$HealthResponseBodyCopyWith<$Res> {
  __$HealthResponseBodyCopyWithImpl(this._self, this._then);

  final _HealthResponseBody _self;
  final $Res Function(_HealthResponseBody) _then;

/// Create a copy of HealthResponseBody
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? schema = freezed,}) {
  return _then(_HealthResponseBody(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
