// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'create_clinic_logo_upload_urlhttp_input_body.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CreateClinicLogoUploadUrlhttpInputBody {

/// Tipo MIME declarado da imagem (image/png ou image/jpeg).
@JsonKey(name: 'content_type') String get contentType;/// Tamanho declarado do arquivo em bytes (máximo 2 MiB).
@JsonKey(name: 'size_bytes') int get sizeBytes;/// Variante da logomarca (PRIMARY ou MONOCHROME).
 CreateClinicLogoUploadUrlhttpInputBodyVariant get variant;/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@JsonKey(name: '\$schema') String? get schema;
/// Create a copy of CreateClinicLogoUploadUrlhttpInputBody
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CreateClinicLogoUploadUrlhttpInputBodyCopyWith<CreateClinicLogoUploadUrlhttpInputBody> get copyWith => _$CreateClinicLogoUploadUrlhttpInputBodyCopyWithImpl<CreateClinicLogoUploadUrlhttpInputBody>(this as CreateClinicLogoUploadUrlhttpInputBody, _$identity);

  /// Serializes this CreateClinicLogoUploadUrlhttpInputBody to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CreateClinicLogoUploadUrlhttpInputBody&&(identical(other.contentType, contentType) || other.contentType == contentType)&&(identical(other.sizeBytes, sizeBytes) || other.sizeBytes == sizeBytes)&&(identical(other.variant, variant) || other.variant == variant)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,contentType,sizeBytes,variant,schema);

@override
String toString() {
  return 'CreateClinicLogoUploadUrlhttpInputBody(contentType: $contentType, sizeBytes: $sizeBytes, variant: $variant, schema: $schema)';
}


}

/// @nodoc
abstract mixin class $CreateClinicLogoUploadUrlhttpInputBodyCopyWith<$Res>  {
  factory $CreateClinicLogoUploadUrlhttpInputBodyCopyWith(CreateClinicLogoUploadUrlhttpInputBody value, $Res Function(CreateClinicLogoUploadUrlhttpInputBody) _then) = _$CreateClinicLogoUploadUrlhttpInputBodyCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'content_type') String contentType,@JsonKey(name: 'size_bytes') int sizeBytes, CreateClinicLogoUploadUrlhttpInputBodyVariant variant,@JsonKey(name: '\$schema') String? schema
});




}
/// @nodoc
class _$CreateClinicLogoUploadUrlhttpInputBodyCopyWithImpl<$Res>
    implements $CreateClinicLogoUploadUrlhttpInputBodyCopyWith<$Res> {
  _$CreateClinicLogoUploadUrlhttpInputBodyCopyWithImpl(this._self, this._then);

  final CreateClinicLogoUploadUrlhttpInputBody _self;
  final $Res Function(CreateClinicLogoUploadUrlhttpInputBody) _then;

/// Create a copy of CreateClinicLogoUploadUrlhttpInputBody
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? contentType = null,Object? sizeBytes = null,Object? variant = null,Object? schema = freezed,}) {
  return _then(_self.copyWith(
contentType: null == contentType ? _self.contentType : contentType // ignore: cast_nullable_to_non_nullable
as String,sizeBytes: null == sizeBytes ? _self.sizeBytes : sizeBytes // ignore: cast_nullable_to_non_nullable
as int,variant: null == variant ? _self.variant : variant // ignore: cast_nullable_to_non_nullable
as CreateClinicLogoUploadUrlhttpInputBodyVariant,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [CreateClinicLogoUploadUrlhttpInputBody].
extension CreateClinicLogoUploadUrlhttpInputBodyPatterns on CreateClinicLogoUploadUrlhttpInputBody {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CreateClinicLogoUploadUrlhttpInputBody value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CreateClinicLogoUploadUrlhttpInputBody() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CreateClinicLogoUploadUrlhttpInputBody value)  $default,){
final _that = this;
switch (_that) {
case _CreateClinicLogoUploadUrlhttpInputBody():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CreateClinicLogoUploadUrlhttpInputBody value)?  $default,){
final _that = this;
switch (_that) {
case _CreateClinicLogoUploadUrlhttpInputBody() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'content_type')  String contentType, @JsonKey(name: 'size_bytes')  int sizeBytes,  CreateClinicLogoUploadUrlhttpInputBodyVariant variant, @JsonKey(name: '\$schema')  String? schema)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CreateClinicLogoUploadUrlhttpInputBody() when $default != null:
return $default(_that.contentType,_that.sizeBytes,_that.variant,_that.schema);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'content_type')  String contentType, @JsonKey(name: 'size_bytes')  int sizeBytes,  CreateClinicLogoUploadUrlhttpInputBodyVariant variant, @JsonKey(name: '\$schema')  String? schema)  $default,) {final _that = this;
switch (_that) {
case _CreateClinicLogoUploadUrlhttpInputBody():
return $default(_that.contentType,_that.sizeBytes,_that.variant,_that.schema);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'content_type')  String contentType, @JsonKey(name: 'size_bytes')  int sizeBytes,  CreateClinicLogoUploadUrlhttpInputBodyVariant variant, @JsonKey(name: '\$schema')  String? schema)?  $default,) {final _that = this;
switch (_that) {
case _CreateClinicLogoUploadUrlhttpInputBody() when $default != null:
return $default(_that.contentType,_that.sizeBytes,_that.variant,_that.schema);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CreateClinicLogoUploadUrlhttpInputBody implements CreateClinicLogoUploadUrlhttpInputBody {
  const _CreateClinicLogoUploadUrlhttpInputBody({@JsonKey(name: 'content_type') required this.contentType, @JsonKey(name: 'size_bytes') required this.sizeBytes, required this.variant, @JsonKey(name: '\$schema') this.schema});
  factory _CreateClinicLogoUploadUrlhttpInputBody.fromJson(Map<String, dynamic> json) => _$CreateClinicLogoUploadUrlhttpInputBodyFromJson(json);

/// Tipo MIME declarado da imagem (image/png ou image/jpeg).
@override@JsonKey(name: 'content_type') final  String contentType;
/// Tamanho declarado do arquivo em bytes (máximo 2 MiB).
@override@JsonKey(name: 'size_bytes') final  int sizeBytes;
/// Variante da logomarca (PRIMARY ou MONOCHROME).
@override final  CreateClinicLogoUploadUrlhttpInputBodyVariant variant;
/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@override@JsonKey(name: '\$schema') final  String? schema;

/// Create a copy of CreateClinicLogoUploadUrlhttpInputBody
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CreateClinicLogoUploadUrlhttpInputBodyCopyWith<_CreateClinicLogoUploadUrlhttpInputBody> get copyWith => __$CreateClinicLogoUploadUrlhttpInputBodyCopyWithImpl<_CreateClinicLogoUploadUrlhttpInputBody>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CreateClinicLogoUploadUrlhttpInputBodyToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CreateClinicLogoUploadUrlhttpInputBody&&(identical(other.contentType, contentType) || other.contentType == contentType)&&(identical(other.sizeBytes, sizeBytes) || other.sizeBytes == sizeBytes)&&(identical(other.variant, variant) || other.variant == variant)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,contentType,sizeBytes,variant,schema);

@override
String toString() {
  return 'CreateClinicLogoUploadUrlhttpInputBody(contentType: $contentType, sizeBytes: $sizeBytes, variant: $variant, schema: $schema)';
}


}

/// @nodoc
abstract mixin class _$CreateClinicLogoUploadUrlhttpInputBodyCopyWith<$Res> implements $CreateClinicLogoUploadUrlhttpInputBodyCopyWith<$Res> {
  factory _$CreateClinicLogoUploadUrlhttpInputBodyCopyWith(_CreateClinicLogoUploadUrlhttpInputBody value, $Res Function(_CreateClinicLogoUploadUrlhttpInputBody) _then) = __$CreateClinicLogoUploadUrlhttpInputBodyCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'content_type') String contentType,@JsonKey(name: 'size_bytes') int sizeBytes, CreateClinicLogoUploadUrlhttpInputBodyVariant variant,@JsonKey(name: '\$schema') String? schema
});




}
/// @nodoc
class __$CreateClinicLogoUploadUrlhttpInputBodyCopyWithImpl<$Res>
    implements _$CreateClinicLogoUploadUrlhttpInputBodyCopyWith<$Res> {
  __$CreateClinicLogoUploadUrlhttpInputBodyCopyWithImpl(this._self, this._then);

  final _CreateClinicLogoUploadUrlhttpInputBody _self;
  final $Res Function(_CreateClinicLogoUploadUrlhttpInputBody) _then;

/// Create a copy of CreateClinicLogoUploadUrlhttpInputBody
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? contentType = null,Object? sizeBytes = null,Object? variant = null,Object? schema = freezed,}) {
  return _then(_CreateClinicLogoUploadUrlhttpInputBody(
contentType: null == contentType ? _self.contentType : contentType // ignore: cast_nullable_to_non_nullable
as String,sizeBytes: null == sizeBytes ? _self.sizeBytes : sizeBytes // ignore: cast_nullable_to_non_nullable
as int,variant: null == variant ? _self.variant : variant // ignore: cast_nullable_to_non_nullable
as CreateClinicLogoUploadUrlhttpInputBodyVariant,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
