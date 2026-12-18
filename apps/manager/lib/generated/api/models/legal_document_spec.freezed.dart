// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'legal_document_spec.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$LegalDocumentSpec {

/// Hash SHA-256 hexadecimal oficial do documento vigente.
@JsonKey(name: 'document_sha256') String get documentSha256;/// Tipo do documento legal (TERMS_OF_USE ou DPA).
@JsonKey(name: 'document_type') String get documentType;/// Versão oficial vigente configurada na plataforma.
@JsonKey(name: 'document_version') String get documentVersion;/// Endpoint público para consulta do texto oficial versionado do documento legal.
@JsonKey(name: 'content_url') String? get contentUrl;
/// Create a copy of LegalDocumentSpec
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LegalDocumentSpecCopyWith<LegalDocumentSpec> get copyWith => _$LegalDocumentSpecCopyWithImpl<LegalDocumentSpec>(this as LegalDocumentSpec, _$identity);

  /// Serializes this LegalDocumentSpec to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LegalDocumentSpec&&(identical(other.documentSha256, documentSha256) || other.documentSha256 == documentSha256)&&(identical(other.documentType, documentType) || other.documentType == documentType)&&(identical(other.documentVersion, documentVersion) || other.documentVersion == documentVersion)&&(identical(other.contentUrl, contentUrl) || other.contentUrl == contentUrl));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,documentSha256,documentType,documentVersion,contentUrl);

@override
String toString() {
  return 'LegalDocumentSpec(documentSha256: $documentSha256, documentType: $documentType, documentVersion: $documentVersion, contentUrl: $contentUrl)';
}


}

/// @nodoc
abstract mixin class $LegalDocumentSpecCopyWith<$Res>  {
  factory $LegalDocumentSpecCopyWith(LegalDocumentSpec value, $Res Function(LegalDocumentSpec) _then) = _$LegalDocumentSpecCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'document_sha256') String documentSha256,@JsonKey(name: 'document_type') String documentType,@JsonKey(name: 'document_version') String documentVersion,@JsonKey(name: 'content_url') String? contentUrl
});




}
/// @nodoc
class _$LegalDocumentSpecCopyWithImpl<$Res>
    implements $LegalDocumentSpecCopyWith<$Res> {
  _$LegalDocumentSpecCopyWithImpl(this._self, this._then);

  final LegalDocumentSpec _self;
  final $Res Function(LegalDocumentSpec) _then;

/// Create a copy of LegalDocumentSpec
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? documentSha256 = null,Object? documentType = null,Object? documentVersion = null,Object? contentUrl = freezed,}) {
  return _then(_self.copyWith(
documentSha256: null == documentSha256 ? _self.documentSha256 : documentSha256 // ignore: cast_nullable_to_non_nullable
as String,documentType: null == documentType ? _self.documentType : documentType // ignore: cast_nullable_to_non_nullable
as String,documentVersion: null == documentVersion ? _self.documentVersion : documentVersion // ignore: cast_nullable_to_non_nullable
as String,contentUrl: freezed == contentUrl ? _self.contentUrl : contentUrl // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [LegalDocumentSpec].
extension LegalDocumentSpecPatterns on LegalDocumentSpec {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LegalDocumentSpec value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LegalDocumentSpec() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LegalDocumentSpec value)  $default,){
final _that = this;
switch (_that) {
case _LegalDocumentSpec():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LegalDocumentSpec value)?  $default,){
final _that = this;
switch (_that) {
case _LegalDocumentSpec() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'document_sha256')  String documentSha256, @JsonKey(name: 'document_type')  String documentType, @JsonKey(name: 'document_version')  String documentVersion, @JsonKey(name: 'content_url')  String? contentUrl)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LegalDocumentSpec() when $default != null:
return $default(_that.documentSha256,_that.documentType,_that.documentVersion,_that.contentUrl);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'document_sha256')  String documentSha256, @JsonKey(name: 'document_type')  String documentType, @JsonKey(name: 'document_version')  String documentVersion, @JsonKey(name: 'content_url')  String? contentUrl)  $default,) {final _that = this;
switch (_that) {
case _LegalDocumentSpec():
return $default(_that.documentSha256,_that.documentType,_that.documentVersion,_that.contentUrl);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'document_sha256')  String documentSha256, @JsonKey(name: 'document_type')  String documentType, @JsonKey(name: 'document_version')  String documentVersion, @JsonKey(name: 'content_url')  String? contentUrl)?  $default,) {final _that = this;
switch (_that) {
case _LegalDocumentSpec() when $default != null:
return $default(_that.documentSha256,_that.documentType,_that.documentVersion,_that.contentUrl);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _LegalDocumentSpec implements LegalDocumentSpec {
  const _LegalDocumentSpec({@JsonKey(name: 'document_sha256') required this.documentSha256, @JsonKey(name: 'document_type') required this.documentType, @JsonKey(name: 'document_version') required this.documentVersion, @JsonKey(name: 'content_url') this.contentUrl});
  factory _LegalDocumentSpec.fromJson(Map<String, dynamic> json) => _$LegalDocumentSpecFromJson(json);

/// Hash SHA-256 hexadecimal oficial do documento vigente.
@override@JsonKey(name: 'document_sha256') final  String documentSha256;
/// Tipo do documento legal (TERMS_OF_USE ou DPA).
@override@JsonKey(name: 'document_type') final  String documentType;
/// Versão oficial vigente configurada na plataforma.
@override@JsonKey(name: 'document_version') final  String documentVersion;
/// Endpoint público para consulta do texto oficial versionado do documento legal.
@override@JsonKey(name: 'content_url') final  String? contentUrl;

/// Create a copy of LegalDocumentSpec
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LegalDocumentSpecCopyWith<_LegalDocumentSpec> get copyWith => __$LegalDocumentSpecCopyWithImpl<_LegalDocumentSpec>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$LegalDocumentSpecToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _LegalDocumentSpec&&(identical(other.documentSha256, documentSha256) || other.documentSha256 == documentSha256)&&(identical(other.documentType, documentType) || other.documentType == documentType)&&(identical(other.documentVersion, documentVersion) || other.documentVersion == documentVersion)&&(identical(other.contentUrl, contentUrl) || other.contentUrl == contentUrl));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,documentSha256,documentType,documentVersion,contentUrl);

@override
String toString() {
  return 'LegalDocumentSpec(documentSha256: $documentSha256, documentType: $documentType, documentVersion: $documentVersion, contentUrl: $contentUrl)';
}


}

/// @nodoc
abstract mixin class _$LegalDocumentSpecCopyWith<$Res> implements $LegalDocumentSpecCopyWith<$Res> {
  factory _$LegalDocumentSpecCopyWith(_LegalDocumentSpec value, $Res Function(_LegalDocumentSpec) _then) = __$LegalDocumentSpecCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'document_sha256') String documentSha256,@JsonKey(name: 'document_type') String documentType,@JsonKey(name: 'document_version') String documentVersion,@JsonKey(name: 'content_url') String? contentUrl
});




}
/// @nodoc
class __$LegalDocumentSpecCopyWithImpl<$Res>
    implements _$LegalDocumentSpecCopyWith<$Res> {
  __$LegalDocumentSpecCopyWithImpl(this._self, this._then);

  final _LegalDocumentSpec _self;
  final $Res Function(_LegalDocumentSpec) _then;

/// Create a copy of LegalDocumentSpec
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? documentSha256 = null,Object? documentType = null,Object? documentVersion = null,Object? contentUrl = freezed,}) {
  return _then(_LegalDocumentSpec(
documentSha256: null == documentSha256 ? _self.documentSha256 : documentSha256 // ignore: cast_nullable_to_non_nullable
as String,documentType: null == documentType ? _self.documentType : documentType // ignore: cast_nullable_to_non_nullable
as String,documentVersion: null == documentVersion ? _self.documentVersion : documentVersion // ignore: cast_nullable_to_non_nullable
as String,contentUrl: freezed == contentUrl ? _self.contentUrl : contentUrl // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
