// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'person_document_type_spec.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$PersonDocumentTypeSpec {

/// Código canônico do documento (ex.: CPF, PASSPORT).
 String get code;/// Rótulo padrão de fallback.
@JsonKey(name: 'fallback_label') String get fallbackLabel;/// Indica se é o tipo de documento padrão.
@JsonKey(name: 'is_default') bool get isDefault;/// Chave i18n (.arb) do rótulo.
@JsonKey(name: 'label_key') String get labelKey;/// Máscara declarativa opcional para preenchimento na UI.
 String? get mask;/// Expressão regular opcional de pré-validação.
 String? get pattern;/// Indica se exige país emissor ISO 3166-1 alpha-2.
@JsonKey(name: 'requires_issuing_country') bool? get requiresIssuingCountry;
/// Create a copy of PersonDocumentTypeSpec
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PersonDocumentTypeSpecCopyWith<PersonDocumentTypeSpec> get copyWith => _$PersonDocumentTypeSpecCopyWithImpl<PersonDocumentTypeSpec>(this as PersonDocumentTypeSpec, _$identity);

  /// Serializes this PersonDocumentTypeSpec to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PersonDocumentTypeSpec&&(identical(other.code, code) || other.code == code)&&(identical(other.fallbackLabel, fallbackLabel) || other.fallbackLabel == fallbackLabel)&&(identical(other.isDefault, isDefault) || other.isDefault == isDefault)&&(identical(other.labelKey, labelKey) || other.labelKey == labelKey)&&(identical(other.mask, mask) || other.mask == mask)&&(identical(other.pattern, pattern) || other.pattern == pattern)&&(identical(other.requiresIssuingCountry, requiresIssuingCountry) || other.requiresIssuingCountry == requiresIssuingCountry));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,code,fallbackLabel,isDefault,labelKey,mask,pattern,requiresIssuingCountry);

@override
String toString() {
  return 'PersonDocumentTypeSpec(code: $code, fallbackLabel: $fallbackLabel, isDefault: $isDefault, labelKey: $labelKey, mask: $mask, pattern: $pattern, requiresIssuingCountry: $requiresIssuingCountry)';
}


}

/// @nodoc
abstract mixin class $PersonDocumentTypeSpecCopyWith<$Res>  {
  factory $PersonDocumentTypeSpecCopyWith(PersonDocumentTypeSpec value, $Res Function(PersonDocumentTypeSpec) _then) = _$PersonDocumentTypeSpecCopyWithImpl;
@useResult
$Res call({
 String code,@JsonKey(name: 'fallback_label') String fallbackLabel,@JsonKey(name: 'is_default') bool isDefault,@JsonKey(name: 'label_key') String labelKey, String? mask, String? pattern,@JsonKey(name: 'requires_issuing_country') bool? requiresIssuingCountry
});




}
/// @nodoc
class _$PersonDocumentTypeSpecCopyWithImpl<$Res>
    implements $PersonDocumentTypeSpecCopyWith<$Res> {
  _$PersonDocumentTypeSpecCopyWithImpl(this._self, this._then);

  final PersonDocumentTypeSpec _self;
  final $Res Function(PersonDocumentTypeSpec) _then;

/// Create a copy of PersonDocumentTypeSpec
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? code = null,Object? fallbackLabel = null,Object? isDefault = null,Object? labelKey = null,Object? mask = freezed,Object? pattern = freezed,Object? requiresIssuingCountry = freezed,}) {
  return _then(_self.copyWith(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,fallbackLabel: null == fallbackLabel ? _self.fallbackLabel : fallbackLabel // ignore: cast_nullable_to_non_nullable
as String,isDefault: null == isDefault ? _self.isDefault : isDefault // ignore: cast_nullable_to_non_nullable
as bool,labelKey: null == labelKey ? _self.labelKey : labelKey // ignore: cast_nullable_to_non_nullable
as String,mask: freezed == mask ? _self.mask : mask // ignore: cast_nullable_to_non_nullable
as String?,pattern: freezed == pattern ? _self.pattern : pattern // ignore: cast_nullable_to_non_nullable
as String?,requiresIssuingCountry: freezed == requiresIssuingCountry ? _self.requiresIssuingCountry : requiresIssuingCountry // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}

}


/// Adds pattern-matching-related methods to [PersonDocumentTypeSpec].
extension PersonDocumentTypeSpecPatterns on PersonDocumentTypeSpec {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PersonDocumentTypeSpec value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PersonDocumentTypeSpec() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PersonDocumentTypeSpec value)  $default,){
final _that = this;
switch (_that) {
case _PersonDocumentTypeSpec():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PersonDocumentTypeSpec value)?  $default,){
final _that = this;
switch (_that) {
case _PersonDocumentTypeSpec() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String code, @JsonKey(name: 'fallback_label')  String fallbackLabel, @JsonKey(name: 'is_default')  bool isDefault, @JsonKey(name: 'label_key')  String labelKey,  String? mask,  String? pattern, @JsonKey(name: 'requires_issuing_country')  bool? requiresIssuingCountry)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PersonDocumentTypeSpec() when $default != null:
return $default(_that.code,_that.fallbackLabel,_that.isDefault,_that.labelKey,_that.mask,_that.pattern,_that.requiresIssuingCountry);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String code, @JsonKey(name: 'fallback_label')  String fallbackLabel, @JsonKey(name: 'is_default')  bool isDefault, @JsonKey(name: 'label_key')  String labelKey,  String? mask,  String? pattern, @JsonKey(name: 'requires_issuing_country')  bool? requiresIssuingCountry)  $default,) {final _that = this;
switch (_that) {
case _PersonDocumentTypeSpec():
return $default(_that.code,_that.fallbackLabel,_that.isDefault,_that.labelKey,_that.mask,_that.pattern,_that.requiresIssuingCountry);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String code, @JsonKey(name: 'fallback_label')  String fallbackLabel, @JsonKey(name: 'is_default')  bool isDefault, @JsonKey(name: 'label_key')  String labelKey,  String? mask,  String? pattern, @JsonKey(name: 'requires_issuing_country')  bool? requiresIssuingCountry)?  $default,) {final _that = this;
switch (_that) {
case _PersonDocumentTypeSpec() when $default != null:
return $default(_that.code,_that.fallbackLabel,_that.isDefault,_that.labelKey,_that.mask,_that.pattern,_that.requiresIssuingCountry);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PersonDocumentTypeSpec implements PersonDocumentTypeSpec {
  const _PersonDocumentTypeSpec({required this.code, @JsonKey(name: 'fallback_label') required this.fallbackLabel, @JsonKey(name: 'is_default') required this.isDefault, @JsonKey(name: 'label_key') required this.labelKey, this.mask, this.pattern, @JsonKey(name: 'requires_issuing_country') this.requiresIssuingCountry});
  factory _PersonDocumentTypeSpec.fromJson(Map<String, dynamic> json) => _$PersonDocumentTypeSpecFromJson(json);

/// Código canônico do documento (ex.: CPF, PASSPORT).
@override final  String code;
/// Rótulo padrão de fallback.
@override@JsonKey(name: 'fallback_label') final  String fallbackLabel;
/// Indica se é o tipo de documento padrão.
@override@JsonKey(name: 'is_default') final  bool isDefault;
/// Chave i18n (.arb) do rótulo.
@override@JsonKey(name: 'label_key') final  String labelKey;
/// Máscara declarativa opcional para preenchimento na UI.
@override final  String? mask;
/// Expressão regular opcional de pré-validação.
@override final  String? pattern;
/// Indica se exige país emissor ISO 3166-1 alpha-2.
@override@JsonKey(name: 'requires_issuing_country') final  bool? requiresIssuingCountry;

/// Create a copy of PersonDocumentTypeSpec
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PersonDocumentTypeSpecCopyWith<_PersonDocumentTypeSpec> get copyWith => __$PersonDocumentTypeSpecCopyWithImpl<_PersonDocumentTypeSpec>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PersonDocumentTypeSpecToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PersonDocumentTypeSpec&&(identical(other.code, code) || other.code == code)&&(identical(other.fallbackLabel, fallbackLabel) || other.fallbackLabel == fallbackLabel)&&(identical(other.isDefault, isDefault) || other.isDefault == isDefault)&&(identical(other.labelKey, labelKey) || other.labelKey == labelKey)&&(identical(other.mask, mask) || other.mask == mask)&&(identical(other.pattern, pattern) || other.pattern == pattern)&&(identical(other.requiresIssuingCountry, requiresIssuingCountry) || other.requiresIssuingCountry == requiresIssuingCountry));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,code,fallbackLabel,isDefault,labelKey,mask,pattern,requiresIssuingCountry);

@override
String toString() {
  return 'PersonDocumentTypeSpec(code: $code, fallbackLabel: $fallbackLabel, isDefault: $isDefault, labelKey: $labelKey, mask: $mask, pattern: $pattern, requiresIssuingCountry: $requiresIssuingCountry)';
}


}

/// @nodoc
abstract mixin class _$PersonDocumentTypeSpecCopyWith<$Res> implements $PersonDocumentTypeSpecCopyWith<$Res> {
  factory _$PersonDocumentTypeSpecCopyWith(_PersonDocumentTypeSpec value, $Res Function(_PersonDocumentTypeSpec) _then) = __$PersonDocumentTypeSpecCopyWithImpl;
@override @useResult
$Res call({
 String code,@JsonKey(name: 'fallback_label') String fallbackLabel,@JsonKey(name: 'is_default') bool isDefault,@JsonKey(name: 'label_key') String labelKey, String? mask, String? pattern,@JsonKey(name: 'requires_issuing_country') bool? requiresIssuingCountry
});




}
/// @nodoc
class __$PersonDocumentTypeSpecCopyWithImpl<$Res>
    implements _$PersonDocumentTypeSpecCopyWith<$Res> {
  __$PersonDocumentTypeSpecCopyWithImpl(this._self, this._then);

  final _PersonDocumentTypeSpec _self;
  final $Res Function(_PersonDocumentTypeSpec) _then;

/// Create a copy of PersonDocumentTypeSpec
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? code = null,Object? fallbackLabel = null,Object? isDefault = null,Object? labelKey = null,Object? mask = freezed,Object? pattern = freezed,Object? requiresIssuingCountry = freezed,}) {
  return _then(_PersonDocumentTypeSpec(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,fallbackLabel: null == fallbackLabel ? _self.fallbackLabel : fallbackLabel // ignore: cast_nullable_to_non_nullable
as String,isDefault: null == isDefault ? _self.isDefault : isDefault // ignore: cast_nullable_to_non_nullable
as bool,labelKey: null == labelKey ? _self.labelKey : labelKey // ignore: cast_nullable_to_non_nullable
as String,mask: freezed == mask ? _self.mask : mask // ignore: cast_nullable_to_non_nullable
as String?,pattern: freezed == pattern ? _self.pattern : pattern // ignore: cast_nullable_to_non_nullable
as String?,requiresIssuingCountry: freezed == requiresIssuingCountry ? _self.requiresIssuingCountry : requiresIssuingCountry // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}


}

// dart format on
