// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'clinic_logo_upload_urldto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ClinicLogoUploadUrldto {

/// Instante UTC de expiração da Signed URL.
@JsonKey(name: 'expires_at') DateTime get expiresAt;/// Método HTTP exigido no upload direto (PUT).
 String get method;/// Cabeçalhos HTTP obrigatórios a enviar no PUT (ex.: Content-Type e x-goog-content-length-range).
@JsonKey(name: 'required_headers') Map<String, String> get requiredHeaders;/// UUID do upload reservado em staging/{tenant_id}/{upload_id}.
@JsonKey(name: 'upload_id') String get uploadId;/// Signed URL temporária para envio direto via PUT sem credenciais da API.
@JsonKey(name: 'upload_url') String get uploadUrl;/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@JsonKey(name: '\$schema') String? get schema;
/// Create a copy of ClinicLogoUploadUrldto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ClinicLogoUploadUrldtoCopyWith<ClinicLogoUploadUrldto> get copyWith => _$ClinicLogoUploadUrldtoCopyWithImpl<ClinicLogoUploadUrldto>(this as ClinicLogoUploadUrldto, _$identity);

  /// Serializes this ClinicLogoUploadUrldto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ClinicLogoUploadUrldto&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.method, method) || other.method == method)&&const DeepCollectionEquality().equals(other.requiredHeaders, requiredHeaders)&&(identical(other.uploadId, uploadId) || other.uploadId == uploadId)&&(identical(other.uploadUrl, uploadUrl) || other.uploadUrl == uploadUrl)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,expiresAt,method,const DeepCollectionEquality().hash(requiredHeaders),uploadId,uploadUrl,schema);

@override
String toString() {
  return 'ClinicLogoUploadUrldto(expiresAt: $expiresAt, method: $method, requiredHeaders: $requiredHeaders, uploadId: $uploadId, uploadUrl: $uploadUrl, schema: $schema)';
}


}

/// @nodoc
abstract mixin class $ClinicLogoUploadUrldtoCopyWith<$Res>  {
  factory $ClinicLogoUploadUrldtoCopyWith(ClinicLogoUploadUrldto value, $Res Function(ClinicLogoUploadUrldto) _then) = _$ClinicLogoUploadUrldtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'expires_at') DateTime expiresAt, String method,@JsonKey(name: 'required_headers') Map<String, String> requiredHeaders,@JsonKey(name: 'upload_id') String uploadId,@JsonKey(name: 'upload_url') String uploadUrl,@JsonKey(name: '\$schema') String? schema
});




}
/// @nodoc
class _$ClinicLogoUploadUrldtoCopyWithImpl<$Res>
    implements $ClinicLogoUploadUrldtoCopyWith<$Res> {
  _$ClinicLogoUploadUrldtoCopyWithImpl(this._self, this._then);

  final ClinicLogoUploadUrldto _self;
  final $Res Function(ClinicLogoUploadUrldto) _then;

/// Create a copy of ClinicLogoUploadUrldto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? expiresAt = null,Object? method = null,Object? requiredHeaders = null,Object? uploadId = null,Object? uploadUrl = null,Object? schema = freezed,}) {
  return _then(_self.copyWith(
expiresAt: null == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime,method: null == method ? _self.method : method // ignore: cast_nullable_to_non_nullable
as String,requiredHeaders: null == requiredHeaders ? _self.requiredHeaders : requiredHeaders // ignore: cast_nullable_to_non_nullable
as Map<String, String>,uploadId: null == uploadId ? _self.uploadId : uploadId // ignore: cast_nullable_to_non_nullable
as String,uploadUrl: null == uploadUrl ? _self.uploadUrl : uploadUrl // ignore: cast_nullable_to_non_nullable
as String,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ClinicLogoUploadUrldto].
extension ClinicLogoUploadUrldtoPatterns on ClinicLogoUploadUrldto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ClinicLogoUploadUrldto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ClinicLogoUploadUrldto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ClinicLogoUploadUrldto value)  $default,){
final _that = this;
switch (_that) {
case _ClinicLogoUploadUrldto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ClinicLogoUploadUrldto value)?  $default,){
final _that = this;
switch (_that) {
case _ClinicLogoUploadUrldto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'expires_at')  DateTime expiresAt,  String method, @JsonKey(name: 'required_headers')  Map<String, String> requiredHeaders, @JsonKey(name: 'upload_id')  String uploadId, @JsonKey(name: 'upload_url')  String uploadUrl, @JsonKey(name: '\$schema')  String? schema)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ClinicLogoUploadUrldto() when $default != null:
return $default(_that.expiresAt,_that.method,_that.requiredHeaders,_that.uploadId,_that.uploadUrl,_that.schema);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'expires_at')  DateTime expiresAt,  String method, @JsonKey(name: 'required_headers')  Map<String, String> requiredHeaders, @JsonKey(name: 'upload_id')  String uploadId, @JsonKey(name: 'upload_url')  String uploadUrl, @JsonKey(name: '\$schema')  String? schema)  $default,) {final _that = this;
switch (_that) {
case _ClinicLogoUploadUrldto():
return $default(_that.expiresAt,_that.method,_that.requiredHeaders,_that.uploadId,_that.uploadUrl,_that.schema);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'expires_at')  DateTime expiresAt,  String method, @JsonKey(name: 'required_headers')  Map<String, String> requiredHeaders, @JsonKey(name: 'upload_id')  String uploadId, @JsonKey(name: 'upload_url')  String uploadUrl, @JsonKey(name: '\$schema')  String? schema)?  $default,) {final _that = this;
switch (_that) {
case _ClinicLogoUploadUrldto() when $default != null:
return $default(_that.expiresAt,_that.method,_that.requiredHeaders,_that.uploadId,_that.uploadUrl,_that.schema);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ClinicLogoUploadUrldto implements ClinicLogoUploadUrldto {
  const _ClinicLogoUploadUrldto({@JsonKey(name: 'expires_at') required this.expiresAt, required this.method, @JsonKey(name: 'required_headers') required final  Map<String, String> requiredHeaders, @JsonKey(name: 'upload_id') required this.uploadId, @JsonKey(name: 'upload_url') required this.uploadUrl, @JsonKey(name: '\$schema') this.schema}): _requiredHeaders = requiredHeaders;
  factory _ClinicLogoUploadUrldto.fromJson(Map<String, dynamic> json) => _$ClinicLogoUploadUrldtoFromJson(json);

/// Instante UTC de expiração da Signed URL.
@override@JsonKey(name: 'expires_at') final  DateTime expiresAt;
/// Método HTTP exigido no upload direto (PUT).
@override final  String method;
/// Cabeçalhos HTTP obrigatórios a enviar no PUT (ex.: Content-Type e x-goog-content-length-range).
 final  Map<String, String> _requiredHeaders;
/// Cabeçalhos HTTP obrigatórios a enviar no PUT (ex.: Content-Type e x-goog-content-length-range).
@override@JsonKey(name: 'required_headers') Map<String, String> get requiredHeaders {
  if (_requiredHeaders is EqualUnmodifiableMapView) return _requiredHeaders;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_requiredHeaders);
}

/// UUID do upload reservado em staging/{tenant_id}/{upload_id}.
@override@JsonKey(name: 'upload_id') final  String uploadId;
/// Signed URL temporária para envio direto via PUT sem credenciais da API.
@override@JsonKey(name: 'upload_url') final  String uploadUrl;
/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@override@JsonKey(name: '\$schema') final  String? schema;

/// Create a copy of ClinicLogoUploadUrldto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ClinicLogoUploadUrldtoCopyWith<_ClinicLogoUploadUrldto> get copyWith => __$ClinicLogoUploadUrldtoCopyWithImpl<_ClinicLogoUploadUrldto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ClinicLogoUploadUrldtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ClinicLogoUploadUrldto&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.method, method) || other.method == method)&&const DeepCollectionEquality().equals(other._requiredHeaders, _requiredHeaders)&&(identical(other.uploadId, uploadId) || other.uploadId == uploadId)&&(identical(other.uploadUrl, uploadUrl) || other.uploadUrl == uploadUrl)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,expiresAt,method,const DeepCollectionEquality().hash(_requiredHeaders),uploadId,uploadUrl,schema);

@override
String toString() {
  return 'ClinicLogoUploadUrldto(expiresAt: $expiresAt, method: $method, requiredHeaders: $requiredHeaders, uploadId: $uploadId, uploadUrl: $uploadUrl, schema: $schema)';
}


}

/// @nodoc
abstract mixin class _$ClinicLogoUploadUrldtoCopyWith<$Res> implements $ClinicLogoUploadUrldtoCopyWith<$Res> {
  factory _$ClinicLogoUploadUrldtoCopyWith(_ClinicLogoUploadUrldto value, $Res Function(_ClinicLogoUploadUrldto) _then) = __$ClinicLogoUploadUrldtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'expires_at') DateTime expiresAt, String method,@JsonKey(name: 'required_headers') Map<String, String> requiredHeaders,@JsonKey(name: 'upload_id') String uploadId,@JsonKey(name: 'upload_url') String uploadUrl,@JsonKey(name: '\$schema') String? schema
});




}
/// @nodoc
class __$ClinicLogoUploadUrldtoCopyWithImpl<$Res>
    implements _$ClinicLogoUploadUrldtoCopyWith<$Res> {
  __$ClinicLogoUploadUrldtoCopyWithImpl(this._self, this._then);

  final _ClinicLogoUploadUrldto _self;
  final $Res Function(_ClinicLogoUploadUrldto) _then;

/// Create a copy of ClinicLogoUploadUrldto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? expiresAt = null,Object? method = null,Object? requiredHeaders = null,Object? uploadId = null,Object? uploadUrl = null,Object? schema = freezed,}) {
  return _then(_ClinicLogoUploadUrldto(
expiresAt: null == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime,method: null == method ? _self.method : method // ignore: cast_nullable_to_non_nullable
as String,requiredHeaders: null == requiredHeaders ? _self._requiredHeaders : requiredHeaders // ignore: cast_nullable_to_non_nullable
as Map<String, String>,uploadId: null == uploadId ? _self.uploadId : uploadId // ignore: cast_nullable_to_non_nullable
as String,uploadUrl: null == uploadUrl ? _self.uploadUrl : uploadUrl // ignore: cast_nullable_to_non_nullable
as String,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
