// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'accept_legal_document_input.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$AcceptLegalDocumentInput {

/// Hash SHA-256 hexadecimal do documento aceito.
@JsonKey(name: 'document_sha256') String get documentSha256;/// Tipo do documento legal aceito.
@JsonKey(name: 'document_type') AcceptLegalDocumentInputDocumentType get documentType;/// Versão oficial vigente do documento aceito.
@JsonKey(name: 'document_version') String get documentVersion;
/// Create a copy of AcceptLegalDocumentInput
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AcceptLegalDocumentInputCopyWith<AcceptLegalDocumentInput> get copyWith => _$AcceptLegalDocumentInputCopyWithImpl<AcceptLegalDocumentInput>(this as AcceptLegalDocumentInput, _$identity);

  /// Serializes this AcceptLegalDocumentInput to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AcceptLegalDocumentInput&&(identical(other.documentSha256, documentSha256) || other.documentSha256 == documentSha256)&&(identical(other.documentType, documentType) || other.documentType == documentType)&&(identical(other.documentVersion, documentVersion) || other.documentVersion == documentVersion));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,documentSha256,documentType,documentVersion);

@override
String toString() {
  return 'AcceptLegalDocumentInput(documentSha256: $documentSha256, documentType: $documentType, documentVersion: $documentVersion)';
}


}

/// @nodoc
abstract mixin class $AcceptLegalDocumentInputCopyWith<$Res>  {
  factory $AcceptLegalDocumentInputCopyWith(AcceptLegalDocumentInput value, $Res Function(AcceptLegalDocumentInput) _then) = _$AcceptLegalDocumentInputCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'document_sha256') String documentSha256,@JsonKey(name: 'document_type') AcceptLegalDocumentInputDocumentType documentType,@JsonKey(name: 'document_version') String documentVersion
});




}
/// @nodoc
class _$AcceptLegalDocumentInputCopyWithImpl<$Res>
    implements $AcceptLegalDocumentInputCopyWith<$Res> {
  _$AcceptLegalDocumentInputCopyWithImpl(this._self, this._then);

  final AcceptLegalDocumentInput _self;
  final $Res Function(AcceptLegalDocumentInput) _then;

/// Create a copy of AcceptLegalDocumentInput
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? documentSha256 = null,Object? documentType = null,Object? documentVersion = null,}) {
  return _then(_self.copyWith(
documentSha256: null == documentSha256 ? _self.documentSha256 : documentSha256 // ignore: cast_nullable_to_non_nullable
as String,documentType: null == documentType ? _self.documentType : documentType // ignore: cast_nullable_to_non_nullable
as AcceptLegalDocumentInputDocumentType,documentVersion: null == documentVersion ? _self.documentVersion : documentVersion // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [AcceptLegalDocumentInput].
extension AcceptLegalDocumentInputPatterns on AcceptLegalDocumentInput {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AcceptLegalDocumentInput value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AcceptLegalDocumentInput() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AcceptLegalDocumentInput value)  $default,){
final _that = this;
switch (_that) {
case _AcceptLegalDocumentInput():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AcceptLegalDocumentInput value)?  $default,){
final _that = this;
switch (_that) {
case _AcceptLegalDocumentInput() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'document_sha256')  String documentSha256, @JsonKey(name: 'document_type')  AcceptLegalDocumentInputDocumentType documentType, @JsonKey(name: 'document_version')  String documentVersion)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AcceptLegalDocumentInput() when $default != null:
return $default(_that.documentSha256,_that.documentType,_that.documentVersion);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'document_sha256')  String documentSha256, @JsonKey(name: 'document_type')  AcceptLegalDocumentInputDocumentType documentType, @JsonKey(name: 'document_version')  String documentVersion)  $default,) {final _that = this;
switch (_that) {
case _AcceptLegalDocumentInput():
return $default(_that.documentSha256,_that.documentType,_that.documentVersion);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'document_sha256')  String documentSha256, @JsonKey(name: 'document_type')  AcceptLegalDocumentInputDocumentType documentType, @JsonKey(name: 'document_version')  String documentVersion)?  $default,) {final _that = this;
switch (_that) {
case _AcceptLegalDocumentInput() when $default != null:
return $default(_that.documentSha256,_that.documentType,_that.documentVersion);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AcceptLegalDocumentInput implements AcceptLegalDocumentInput {
  const _AcceptLegalDocumentInput({@JsonKey(name: 'document_sha256') required this.documentSha256, @JsonKey(name: 'document_type') required this.documentType, @JsonKey(name: 'document_version') required this.documentVersion});
  factory _AcceptLegalDocumentInput.fromJson(Map<String, dynamic> json) => _$AcceptLegalDocumentInputFromJson(json);

/// Hash SHA-256 hexadecimal do documento aceito.
@override@JsonKey(name: 'document_sha256') final  String documentSha256;
/// Tipo do documento legal aceito.
@override@JsonKey(name: 'document_type') final  AcceptLegalDocumentInputDocumentType documentType;
/// Versão oficial vigente do documento aceito.
@override@JsonKey(name: 'document_version') final  String documentVersion;

/// Create a copy of AcceptLegalDocumentInput
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AcceptLegalDocumentInputCopyWith<_AcceptLegalDocumentInput> get copyWith => __$AcceptLegalDocumentInputCopyWithImpl<_AcceptLegalDocumentInput>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AcceptLegalDocumentInputToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AcceptLegalDocumentInput&&(identical(other.documentSha256, documentSha256) || other.documentSha256 == documentSha256)&&(identical(other.documentType, documentType) || other.documentType == documentType)&&(identical(other.documentVersion, documentVersion) || other.documentVersion == documentVersion));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,documentSha256,documentType,documentVersion);

@override
String toString() {
  return 'AcceptLegalDocumentInput(documentSha256: $documentSha256, documentType: $documentType, documentVersion: $documentVersion)';
}


}

/// @nodoc
abstract mixin class _$AcceptLegalDocumentInputCopyWith<$Res> implements $AcceptLegalDocumentInputCopyWith<$Res> {
  factory _$AcceptLegalDocumentInputCopyWith(_AcceptLegalDocumentInput value, $Res Function(_AcceptLegalDocumentInput) _then) = __$AcceptLegalDocumentInputCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'document_sha256') String documentSha256,@JsonKey(name: 'document_type') AcceptLegalDocumentInputDocumentType documentType,@JsonKey(name: 'document_version') String documentVersion
});




}
/// @nodoc
class __$AcceptLegalDocumentInputCopyWithImpl<$Res>
    implements _$AcceptLegalDocumentInputCopyWith<$Res> {
  __$AcceptLegalDocumentInputCopyWithImpl(this._self, this._then);

  final _AcceptLegalDocumentInput _self;
  final $Res Function(_AcceptLegalDocumentInput) _then;

/// Create a copy of AcceptLegalDocumentInput
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? documentSha256 = null,Object? documentType = null,Object? documentVersion = null,}) {
  return _then(_AcceptLegalDocumentInput(
documentSha256: null == documentSha256 ? _self.documentSha256 : documentSha256 // ignore: cast_nullable_to_non_nullable
as String,documentType: null == documentType ? _self.documentType : documentType // ignore: cast_nullable_to_non_nullable
as AcceptLegalDocumentInputDocumentType,documentVersion: null == documentVersion ? _self.documentVersion : documentVersion // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
