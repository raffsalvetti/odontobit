// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'public_legal_document_http_output_body.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$PublicLegalDocumentHttpOutputBody {

/// Conteúdo oficial em Markdown para exibição no gate de aceite.
@JsonKey(name: 'content_markdown') String get contentMarkdown;/// Hash SHA-256 hexadecimal oficial do documento.
@JsonKey(name: 'document_sha256') String get documentSha256;/// Tipo do documento legal.
@JsonKey(name: 'document_type') String get documentType;/// Versão oficial do documento legal.
@JsonKey(name: 'document_version') String get documentVersion;/// Título legível do documento legal.
 String get title;/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@JsonKey(name: '\$schema') String? get schema;
/// Create a copy of PublicLegalDocumentHttpOutputBody
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PublicLegalDocumentHttpOutputBodyCopyWith<PublicLegalDocumentHttpOutputBody> get copyWith => _$PublicLegalDocumentHttpOutputBodyCopyWithImpl<PublicLegalDocumentHttpOutputBody>(this as PublicLegalDocumentHttpOutputBody, _$identity);

  /// Serializes this PublicLegalDocumentHttpOutputBody to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PublicLegalDocumentHttpOutputBody&&(identical(other.contentMarkdown, contentMarkdown) || other.contentMarkdown == contentMarkdown)&&(identical(other.documentSha256, documentSha256) || other.documentSha256 == documentSha256)&&(identical(other.documentType, documentType) || other.documentType == documentType)&&(identical(other.documentVersion, documentVersion) || other.documentVersion == documentVersion)&&(identical(other.title, title) || other.title == title)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,contentMarkdown,documentSha256,documentType,documentVersion,title,schema);

@override
String toString() {
  return 'PublicLegalDocumentHttpOutputBody(contentMarkdown: $contentMarkdown, documentSha256: $documentSha256, documentType: $documentType, documentVersion: $documentVersion, title: $title, schema: $schema)';
}


}

/// @nodoc
abstract mixin class $PublicLegalDocumentHttpOutputBodyCopyWith<$Res>  {
  factory $PublicLegalDocumentHttpOutputBodyCopyWith(PublicLegalDocumentHttpOutputBody value, $Res Function(PublicLegalDocumentHttpOutputBody) _then) = _$PublicLegalDocumentHttpOutputBodyCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'content_markdown') String contentMarkdown,@JsonKey(name: 'document_sha256') String documentSha256,@JsonKey(name: 'document_type') String documentType,@JsonKey(name: 'document_version') String documentVersion, String title,@JsonKey(name: '\$schema') String? schema
});




}
/// @nodoc
class _$PublicLegalDocumentHttpOutputBodyCopyWithImpl<$Res>
    implements $PublicLegalDocumentHttpOutputBodyCopyWith<$Res> {
  _$PublicLegalDocumentHttpOutputBodyCopyWithImpl(this._self, this._then);

  final PublicLegalDocumentHttpOutputBody _self;
  final $Res Function(PublicLegalDocumentHttpOutputBody) _then;

/// Create a copy of PublicLegalDocumentHttpOutputBody
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? contentMarkdown = null,Object? documentSha256 = null,Object? documentType = null,Object? documentVersion = null,Object? title = null,Object? schema = freezed,}) {
  return _then(_self.copyWith(
contentMarkdown: null == contentMarkdown ? _self.contentMarkdown : contentMarkdown // ignore: cast_nullable_to_non_nullable
as String,documentSha256: null == documentSha256 ? _self.documentSha256 : documentSha256 // ignore: cast_nullable_to_non_nullable
as String,documentType: null == documentType ? _self.documentType : documentType // ignore: cast_nullable_to_non_nullable
as String,documentVersion: null == documentVersion ? _self.documentVersion : documentVersion // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [PublicLegalDocumentHttpOutputBody].
extension PublicLegalDocumentHttpOutputBodyPatterns on PublicLegalDocumentHttpOutputBody {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PublicLegalDocumentHttpOutputBody value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PublicLegalDocumentHttpOutputBody() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PublicLegalDocumentHttpOutputBody value)  $default,){
final _that = this;
switch (_that) {
case _PublicLegalDocumentHttpOutputBody():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PublicLegalDocumentHttpOutputBody value)?  $default,){
final _that = this;
switch (_that) {
case _PublicLegalDocumentHttpOutputBody() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'content_markdown')  String contentMarkdown, @JsonKey(name: 'document_sha256')  String documentSha256, @JsonKey(name: 'document_type')  String documentType, @JsonKey(name: 'document_version')  String documentVersion,  String title, @JsonKey(name: '\$schema')  String? schema)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PublicLegalDocumentHttpOutputBody() when $default != null:
return $default(_that.contentMarkdown,_that.documentSha256,_that.documentType,_that.documentVersion,_that.title,_that.schema);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'content_markdown')  String contentMarkdown, @JsonKey(name: 'document_sha256')  String documentSha256, @JsonKey(name: 'document_type')  String documentType, @JsonKey(name: 'document_version')  String documentVersion,  String title, @JsonKey(name: '\$schema')  String? schema)  $default,) {final _that = this;
switch (_that) {
case _PublicLegalDocumentHttpOutputBody():
return $default(_that.contentMarkdown,_that.documentSha256,_that.documentType,_that.documentVersion,_that.title,_that.schema);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'content_markdown')  String contentMarkdown, @JsonKey(name: 'document_sha256')  String documentSha256, @JsonKey(name: 'document_type')  String documentType, @JsonKey(name: 'document_version')  String documentVersion,  String title, @JsonKey(name: '\$schema')  String? schema)?  $default,) {final _that = this;
switch (_that) {
case _PublicLegalDocumentHttpOutputBody() when $default != null:
return $default(_that.contentMarkdown,_that.documentSha256,_that.documentType,_that.documentVersion,_that.title,_that.schema);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PublicLegalDocumentHttpOutputBody implements PublicLegalDocumentHttpOutputBody {
  const _PublicLegalDocumentHttpOutputBody({@JsonKey(name: 'content_markdown') required this.contentMarkdown, @JsonKey(name: 'document_sha256') required this.documentSha256, @JsonKey(name: 'document_type') required this.documentType, @JsonKey(name: 'document_version') required this.documentVersion, required this.title, @JsonKey(name: '\$schema') this.schema});
  factory _PublicLegalDocumentHttpOutputBody.fromJson(Map<String, dynamic> json) => _$PublicLegalDocumentHttpOutputBodyFromJson(json);

/// Conteúdo oficial em Markdown para exibição no gate de aceite.
@override@JsonKey(name: 'content_markdown') final  String contentMarkdown;
/// Hash SHA-256 hexadecimal oficial do documento.
@override@JsonKey(name: 'document_sha256') final  String documentSha256;
/// Tipo do documento legal.
@override@JsonKey(name: 'document_type') final  String documentType;
/// Versão oficial do documento legal.
@override@JsonKey(name: 'document_version') final  String documentVersion;
/// Título legível do documento legal.
@override final  String title;
/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@override@JsonKey(name: '\$schema') final  String? schema;

/// Create a copy of PublicLegalDocumentHttpOutputBody
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PublicLegalDocumentHttpOutputBodyCopyWith<_PublicLegalDocumentHttpOutputBody> get copyWith => __$PublicLegalDocumentHttpOutputBodyCopyWithImpl<_PublicLegalDocumentHttpOutputBody>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PublicLegalDocumentHttpOutputBodyToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PublicLegalDocumentHttpOutputBody&&(identical(other.contentMarkdown, contentMarkdown) || other.contentMarkdown == contentMarkdown)&&(identical(other.documentSha256, documentSha256) || other.documentSha256 == documentSha256)&&(identical(other.documentType, documentType) || other.documentType == documentType)&&(identical(other.documentVersion, documentVersion) || other.documentVersion == documentVersion)&&(identical(other.title, title) || other.title == title)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,contentMarkdown,documentSha256,documentType,documentVersion,title,schema);

@override
String toString() {
  return 'PublicLegalDocumentHttpOutputBody(contentMarkdown: $contentMarkdown, documentSha256: $documentSha256, documentType: $documentType, documentVersion: $documentVersion, title: $title, schema: $schema)';
}


}

/// @nodoc
abstract mixin class _$PublicLegalDocumentHttpOutputBodyCopyWith<$Res> implements $PublicLegalDocumentHttpOutputBodyCopyWith<$Res> {
  factory _$PublicLegalDocumentHttpOutputBodyCopyWith(_PublicLegalDocumentHttpOutputBody value, $Res Function(_PublicLegalDocumentHttpOutputBody) _then) = __$PublicLegalDocumentHttpOutputBodyCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'content_markdown') String contentMarkdown,@JsonKey(name: 'document_sha256') String documentSha256,@JsonKey(name: 'document_type') String documentType,@JsonKey(name: 'document_version') String documentVersion, String title,@JsonKey(name: '\$schema') String? schema
});




}
/// @nodoc
class __$PublicLegalDocumentHttpOutputBodyCopyWithImpl<$Res>
    implements _$PublicLegalDocumentHttpOutputBodyCopyWith<$Res> {
  __$PublicLegalDocumentHttpOutputBodyCopyWithImpl(this._self, this._then);

  final _PublicLegalDocumentHttpOutputBody _self;
  final $Res Function(_PublicLegalDocumentHttpOutputBody) _then;

/// Create a copy of PublicLegalDocumentHttpOutputBody
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? contentMarkdown = null,Object? documentSha256 = null,Object? documentType = null,Object? documentVersion = null,Object? title = null,Object? schema = freezed,}) {
  return _then(_PublicLegalDocumentHttpOutputBody(
contentMarkdown: null == contentMarkdown ? _self.contentMarkdown : contentMarkdown // ignore: cast_nullable_to_non_nullable
as String,documentSha256: null == documentSha256 ? _self.documentSha256 : documentSha256 // ignore: cast_nullable_to_non_nullable
as String,documentType: null == documentType ? _self.documentType : documentType // ignore: cast_nullable_to_non_nullable
as String,documentVersion: null == documentVersion ? _self.documentVersion : documentVersion // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
