// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'confirm_clinic_logo_upload_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ConfirmClinicLogoUploadDto {

/// Signed URL temporária de leitura da logomarca monocromática.
@JsonKey(name: 'logo_mono_url') String? get logoMonoUrl;/// Signed URL temporária de leitura da logomarca principal.
@JsonKey(name: 'logo_url') String? get logoUrl;/// Tamanho real em bytes do ativo promovido.
@JsonKey(name: 'size_bytes') int get sizeBytes;/// Variante da logomarca confirmada.
 ConfirmClinicLogoUploadDtoVariant get variant;/// Nova versão otimista de clinic_profiles.
 int get version;/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@JsonKey(name: '\$schema') String? get schema;
/// Create a copy of ConfirmClinicLogoUploadDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ConfirmClinicLogoUploadDtoCopyWith<ConfirmClinicLogoUploadDto> get copyWith => _$ConfirmClinicLogoUploadDtoCopyWithImpl<ConfirmClinicLogoUploadDto>(this as ConfirmClinicLogoUploadDto, _$identity);

  /// Serializes this ConfirmClinicLogoUploadDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ConfirmClinicLogoUploadDto&&(identical(other.logoMonoUrl, logoMonoUrl) || other.logoMonoUrl == logoMonoUrl)&&(identical(other.logoUrl, logoUrl) || other.logoUrl == logoUrl)&&(identical(other.sizeBytes, sizeBytes) || other.sizeBytes == sizeBytes)&&(identical(other.variant, variant) || other.variant == variant)&&(identical(other.version, version) || other.version == version)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,logoMonoUrl,logoUrl,sizeBytes,variant,version,schema);

@override
String toString() {
  return 'ConfirmClinicLogoUploadDto(logoMonoUrl: $logoMonoUrl, logoUrl: $logoUrl, sizeBytes: $sizeBytes, variant: $variant, version: $version, schema: $schema)';
}


}

/// @nodoc
abstract mixin class $ConfirmClinicLogoUploadDtoCopyWith<$Res>  {
  factory $ConfirmClinicLogoUploadDtoCopyWith(ConfirmClinicLogoUploadDto value, $Res Function(ConfirmClinicLogoUploadDto) _then) = _$ConfirmClinicLogoUploadDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'logo_mono_url') String? logoMonoUrl,@JsonKey(name: 'logo_url') String? logoUrl,@JsonKey(name: 'size_bytes') int sizeBytes, ConfirmClinicLogoUploadDtoVariant variant, int version,@JsonKey(name: '\$schema') String? schema
});




}
/// @nodoc
class _$ConfirmClinicLogoUploadDtoCopyWithImpl<$Res>
    implements $ConfirmClinicLogoUploadDtoCopyWith<$Res> {
  _$ConfirmClinicLogoUploadDtoCopyWithImpl(this._self, this._then);

  final ConfirmClinicLogoUploadDto _self;
  final $Res Function(ConfirmClinicLogoUploadDto) _then;

/// Create a copy of ConfirmClinicLogoUploadDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? logoMonoUrl = freezed,Object? logoUrl = freezed,Object? sizeBytes = null,Object? variant = null,Object? version = null,Object? schema = freezed,}) {
  return _then(_self.copyWith(
logoMonoUrl: freezed == logoMonoUrl ? _self.logoMonoUrl : logoMonoUrl // ignore: cast_nullable_to_non_nullable
as String?,logoUrl: freezed == logoUrl ? _self.logoUrl : logoUrl // ignore: cast_nullable_to_non_nullable
as String?,sizeBytes: null == sizeBytes ? _self.sizeBytes : sizeBytes // ignore: cast_nullable_to_non_nullable
as int,variant: null == variant ? _self.variant : variant // ignore: cast_nullable_to_non_nullable
as ConfirmClinicLogoUploadDtoVariant,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ConfirmClinicLogoUploadDto].
extension ConfirmClinicLogoUploadDtoPatterns on ConfirmClinicLogoUploadDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ConfirmClinicLogoUploadDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ConfirmClinicLogoUploadDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ConfirmClinicLogoUploadDto value)  $default,){
final _that = this;
switch (_that) {
case _ConfirmClinicLogoUploadDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ConfirmClinicLogoUploadDto value)?  $default,){
final _that = this;
switch (_that) {
case _ConfirmClinicLogoUploadDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'logo_mono_url')  String? logoMonoUrl, @JsonKey(name: 'logo_url')  String? logoUrl, @JsonKey(name: 'size_bytes')  int sizeBytes,  ConfirmClinicLogoUploadDtoVariant variant,  int version, @JsonKey(name: '\$schema')  String? schema)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ConfirmClinicLogoUploadDto() when $default != null:
return $default(_that.logoMonoUrl,_that.logoUrl,_that.sizeBytes,_that.variant,_that.version,_that.schema);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'logo_mono_url')  String? logoMonoUrl, @JsonKey(name: 'logo_url')  String? logoUrl, @JsonKey(name: 'size_bytes')  int sizeBytes,  ConfirmClinicLogoUploadDtoVariant variant,  int version, @JsonKey(name: '\$schema')  String? schema)  $default,) {final _that = this;
switch (_that) {
case _ConfirmClinicLogoUploadDto():
return $default(_that.logoMonoUrl,_that.logoUrl,_that.sizeBytes,_that.variant,_that.version,_that.schema);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'logo_mono_url')  String? logoMonoUrl, @JsonKey(name: 'logo_url')  String? logoUrl, @JsonKey(name: 'size_bytes')  int sizeBytes,  ConfirmClinicLogoUploadDtoVariant variant,  int version, @JsonKey(name: '\$schema')  String? schema)?  $default,) {final _that = this;
switch (_that) {
case _ConfirmClinicLogoUploadDto() when $default != null:
return $default(_that.logoMonoUrl,_that.logoUrl,_that.sizeBytes,_that.variant,_that.version,_that.schema);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ConfirmClinicLogoUploadDto implements ConfirmClinicLogoUploadDto {
  const _ConfirmClinicLogoUploadDto({@JsonKey(name: 'logo_mono_url') required this.logoMonoUrl, @JsonKey(name: 'logo_url') required this.logoUrl, @JsonKey(name: 'size_bytes') required this.sizeBytes, required this.variant, required this.version, @JsonKey(name: '\$schema') this.schema});
  factory _ConfirmClinicLogoUploadDto.fromJson(Map<String, dynamic> json) => _$ConfirmClinicLogoUploadDtoFromJson(json);

/// Signed URL temporária de leitura da logomarca monocromática.
@override@JsonKey(name: 'logo_mono_url') final  String? logoMonoUrl;
/// Signed URL temporária de leitura da logomarca principal.
@override@JsonKey(name: 'logo_url') final  String? logoUrl;
/// Tamanho real em bytes do ativo promovido.
@override@JsonKey(name: 'size_bytes') final  int sizeBytes;
/// Variante da logomarca confirmada.
@override final  ConfirmClinicLogoUploadDtoVariant variant;
/// Nova versão otimista de clinic_profiles.
@override final  int version;
/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@override@JsonKey(name: '\$schema') final  String? schema;

/// Create a copy of ConfirmClinicLogoUploadDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ConfirmClinicLogoUploadDtoCopyWith<_ConfirmClinicLogoUploadDto> get copyWith => __$ConfirmClinicLogoUploadDtoCopyWithImpl<_ConfirmClinicLogoUploadDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ConfirmClinicLogoUploadDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ConfirmClinicLogoUploadDto&&(identical(other.logoMonoUrl, logoMonoUrl) || other.logoMonoUrl == logoMonoUrl)&&(identical(other.logoUrl, logoUrl) || other.logoUrl == logoUrl)&&(identical(other.sizeBytes, sizeBytes) || other.sizeBytes == sizeBytes)&&(identical(other.variant, variant) || other.variant == variant)&&(identical(other.version, version) || other.version == version)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,logoMonoUrl,logoUrl,sizeBytes,variant,version,schema);

@override
String toString() {
  return 'ConfirmClinicLogoUploadDto(logoMonoUrl: $logoMonoUrl, logoUrl: $logoUrl, sizeBytes: $sizeBytes, variant: $variant, version: $version, schema: $schema)';
}


}

/// @nodoc
abstract mixin class _$ConfirmClinicLogoUploadDtoCopyWith<$Res> implements $ConfirmClinicLogoUploadDtoCopyWith<$Res> {
  factory _$ConfirmClinicLogoUploadDtoCopyWith(_ConfirmClinicLogoUploadDto value, $Res Function(_ConfirmClinicLogoUploadDto) _then) = __$ConfirmClinicLogoUploadDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'logo_mono_url') String? logoMonoUrl,@JsonKey(name: 'logo_url') String? logoUrl,@JsonKey(name: 'size_bytes') int sizeBytes, ConfirmClinicLogoUploadDtoVariant variant, int version,@JsonKey(name: '\$schema') String? schema
});




}
/// @nodoc
class __$ConfirmClinicLogoUploadDtoCopyWithImpl<$Res>
    implements _$ConfirmClinicLogoUploadDtoCopyWith<$Res> {
  __$ConfirmClinicLogoUploadDtoCopyWithImpl(this._self, this._then);

  final _ConfirmClinicLogoUploadDto _self;
  final $Res Function(_ConfirmClinicLogoUploadDto) _then;

/// Create a copy of ConfirmClinicLogoUploadDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? logoMonoUrl = freezed,Object? logoUrl = freezed,Object? sizeBytes = null,Object? variant = null,Object? version = null,Object? schema = freezed,}) {
  return _then(_ConfirmClinicLogoUploadDto(
logoMonoUrl: freezed == logoMonoUrl ? _self.logoMonoUrl : logoMonoUrl // ignore: cast_nullable_to_non_nullable
as String?,logoUrl: freezed == logoUrl ? _self.logoUrl : logoUrl // ignore: cast_nullable_to_non_nullable
as String?,sizeBytes: null == sizeBytes ? _self.sizeBytes : sizeBytes // ignore: cast_nullable_to_non_nullable
as int,variant: null == variant ? _self.variant : variant // ignore: cast_nullable_to_non_nullable
as ConfirmClinicLogoUploadDtoVariant,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
