// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'confirm_clinic_logo_upload_http_input_body.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ConfirmClinicLogoUploadHttpInputBody {

/// UUID do upload enviado em staging/{tenant_id}/{upload_id}.
@JsonKey(name: 'upload_id') String get uploadId;/// Variante da logomarca sendo confirmada (PRIMARY ou MONOCHROME).
 ConfirmClinicLogoUploadHttpInputBodyVariant get variant;/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@JsonKey(name: '\$schema') String? get schema;
/// Create a copy of ConfirmClinicLogoUploadHttpInputBody
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ConfirmClinicLogoUploadHttpInputBodyCopyWith<ConfirmClinicLogoUploadHttpInputBody> get copyWith => _$ConfirmClinicLogoUploadHttpInputBodyCopyWithImpl<ConfirmClinicLogoUploadHttpInputBody>(this as ConfirmClinicLogoUploadHttpInputBody, _$identity);

  /// Serializes this ConfirmClinicLogoUploadHttpInputBody to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ConfirmClinicLogoUploadHttpInputBody&&(identical(other.uploadId, uploadId) || other.uploadId == uploadId)&&(identical(other.variant, variant) || other.variant == variant)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,uploadId,variant,schema);

@override
String toString() {
  return 'ConfirmClinicLogoUploadHttpInputBody(uploadId: $uploadId, variant: $variant, schema: $schema)';
}


}

/// @nodoc
abstract mixin class $ConfirmClinicLogoUploadHttpInputBodyCopyWith<$Res>  {
  factory $ConfirmClinicLogoUploadHttpInputBodyCopyWith(ConfirmClinicLogoUploadHttpInputBody value, $Res Function(ConfirmClinicLogoUploadHttpInputBody) _then) = _$ConfirmClinicLogoUploadHttpInputBodyCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'upload_id') String uploadId, ConfirmClinicLogoUploadHttpInputBodyVariant variant,@JsonKey(name: '\$schema') String? schema
});




}
/// @nodoc
class _$ConfirmClinicLogoUploadHttpInputBodyCopyWithImpl<$Res>
    implements $ConfirmClinicLogoUploadHttpInputBodyCopyWith<$Res> {
  _$ConfirmClinicLogoUploadHttpInputBodyCopyWithImpl(this._self, this._then);

  final ConfirmClinicLogoUploadHttpInputBody _self;
  final $Res Function(ConfirmClinicLogoUploadHttpInputBody) _then;

/// Create a copy of ConfirmClinicLogoUploadHttpInputBody
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? uploadId = null,Object? variant = null,Object? schema = freezed,}) {
  return _then(_self.copyWith(
uploadId: null == uploadId ? _self.uploadId : uploadId // ignore: cast_nullable_to_non_nullable
as String,variant: null == variant ? _self.variant : variant // ignore: cast_nullable_to_non_nullable
as ConfirmClinicLogoUploadHttpInputBodyVariant,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ConfirmClinicLogoUploadHttpInputBody].
extension ConfirmClinicLogoUploadHttpInputBodyPatterns on ConfirmClinicLogoUploadHttpInputBody {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ConfirmClinicLogoUploadHttpInputBody value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ConfirmClinicLogoUploadHttpInputBody() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ConfirmClinicLogoUploadHttpInputBody value)  $default,){
final _that = this;
switch (_that) {
case _ConfirmClinicLogoUploadHttpInputBody():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ConfirmClinicLogoUploadHttpInputBody value)?  $default,){
final _that = this;
switch (_that) {
case _ConfirmClinicLogoUploadHttpInputBody() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'upload_id')  String uploadId,  ConfirmClinicLogoUploadHttpInputBodyVariant variant, @JsonKey(name: '\$schema')  String? schema)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ConfirmClinicLogoUploadHttpInputBody() when $default != null:
return $default(_that.uploadId,_that.variant,_that.schema);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'upload_id')  String uploadId,  ConfirmClinicLogoUploadHttpInputBodyVariant variant, @JsonKey(name: '\$schema')  String? schema)  $default,) {final _that = this;
switch (_that) {
case _ConfirmClinicLogoUploadHttpInputBody():
return $default(_that.uploadId,_that.variant,_that.schema);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'upload_id')  String uploadId,  ConfirmClinicLogoUploadHttpInputBodyVariant variant, @JsonKey(name: '\$schema')  String? schema)?  $default,) {final _that = this;
switch (_that) {
case _ConfirmClinicLogoUploadHttpInputBody() when $default != null:
return $default(_that.uploadId,_that.variant,_that.schema);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ConfirmClinicLogoUploadHttpInputBody implements ConfirmClinicLogoUploadHttpInputBody {
  const _ConfirmClinicLogoUploadHttpInputBody({@JsonKey(name: 'upload_id') required this.uploadId, required this.variant, @JsonKey(name: '\$schema') this.schema});
  factory _ConfirmClinicLogoUploadHttpInputBody.fromJson(Map<String, dynamic> json) => _$ConfirmClinicLogoUploadHttpInputBodyFromJson(json);

/// UUID do upload enviado em staging/{tenant_id}/{upload_id}.
@override@JsonKey(name: 'upload_id') final  String uploadId;
/// Variante da logomarca sendo confirmada (PRIMARY ou MONOCHROME).
@override final  ConfirmClinicLogoUploadHttpInputBodyVariant variant;
/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@override@JsonKey(name: '\$schema') final  String? schema;

/// Create a copy of ConfirmClinicLogoUploadHttpInputBody
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ConfirmClinicLogoUploadHttpInputBodyCopyWith<_ConfirmClinicLogoUploadHttpInputBody> get copyWith => __$ConfirmClinicLogoUploadHttpInputBodyCopyWithImpl<_ConfirmClinicLogoUploadHttpInputBody>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ConfirmClinicLogoUploadHttpInputBodyToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ConfirmClinicLogoUploadHttpInputBody&&(identical(other.uploadId, uploadId) || other.uploadId == uploadId)&&(identical(other.variant, variant) || other.variant == variant)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,uploadId,variant,schema);

@override
String toString() {
  return 'ConfirmClinicLogoUploadHttpInputBody(uploadId: $uploadId, variant: $variant, schema: $schema)';
}


}

/// @nodoc
abstract mixin class _$ConfirmClinicLogoUploadHttpInputBodyCopyWith<$Res> implements $ConfirmClinicLogoUploadHttpInputBodyCopyWith<$Res> {
  factory _$ConfirmClinicLogoUploadHttpInputBodyCopyWith(_ConfirmClinicLogoUploadHttpInputBody value, $Res Function(_ConfirmClinicLogoUploadHttpInputBody) _then) = __$ConfirmClinicLogoUploadHttpInputBodyCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'upload_id') String uploadId, ConfirmClinicLogoUploadHttpInputBodyVariant variant,@JsonKey(name: '\$schema') String? schema
});




}
/// @nodoc
class __$ConfirmClinicLogoUploadHttpInputBodyCopyWithImpl<$Res>
    implements _$ConfirmClinicLogoUploadHttpInputBodyCopyWith<$Res> {
  __$ConfirmClinicLogoUploadHttpInputBodyCopyWithImpl(this._self, this._then);

  final _ConfirmClinicLogoUploadHttpInputBody _self;
  final $Res Function(_ConfirmClinicLogoUploadHttpInputBody) _then;

/// Create a copy of ConfirmClinicLogoUploadHttpInputBody
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? uploadId = null,Object? variant = null,Object? schema = freezed,}) {
  return _then(_ConfirmClinicLogoUploadHttpInputBody(
uploadId: null == uploadId ? _self.uploadId : uploadId // ignore: cast_nullable_to_non_nullable
as String,variant: null == variant ? _self.variant : variant // ignore: cast_nullable_to_non_nullable
as ConfirmClinicLogoUploadHttpInputBodyVariant,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
