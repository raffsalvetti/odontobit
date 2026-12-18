// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'clinic_tax_id_type_spec.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ClinicTaxIdTypeSpec {

/// Código canônico do documento fiscal (ex.: CPF, CNPJ).
 String get code;/// Tipo de entidade aplicável (INDIVIDUAL ou ORGANIZATION).
@JsonKey(name: 'entity_type') String get entityType;/// Rótulo padrão de fallback.
@JsonKey(name: 'fallback_label') String get fallbackLabel;/// Chave i18n (.arb) do rótulo.
@JsonKey(name: 'label_key') String get labelKey;/// Máscara declarativa opcional para preenchimento na UI.
 String? get mask;/// Expressão regular opcional de pré-validação.
 String? get pattern;
/// Create a copy of ClinicTaxIdTypeSpec
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ClinicTaxIdTypeSpecCopyWith<ClinicTaxIdTypeSpec> get copyWith => _$ClinicTaxIdTypeSpecCopyWithImpl<ClinicTaxIdTypeSpec>(this as ClinicTaxIdTypeSpec, _$identity);

  /// Serializes this ClinicTaxIdTypeSpec to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ClinicTaxIdTypeSpec&&(identical(other.code, code) || other.code == code)&&(identical(other.entityType, entityType) || other.entityType == entityType)&&(identical(other.fallbackLabel, fallbackLabel) || other.fallbackLabel == fallbackLabel)&&(identical(other.labelKey, labelKey) || other.labelKey == labelKey)&&(identical(other.mask, mask) || other.mask == mask)&&(identical(other.pattern, pattern) || other.pattern == pattern));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,code,entityType,fallbackLabel,labelKey,mask,pattern);

@override
String toString() {
  return 'ClinicTaxIdTypeSpec(code: $code, entityType: $entityType, fallbackLabel: $fallbackLabel, labelKey: $labelKey, mask: $mask, pattern: $pattern)';
}


}

/// @nodoc
abstract mixin class $ClinicTaxIdTypeSpecCopyWith<$Res>  {
  factory $ClinicTaxIdTypeSpecCopyWith(ClinicTaxIdTypeSpec value, $Res Function(ClinicTaxIdTypeSpec) _then) = _$ClinicTaxIdTypeSpecCopyWithImpl;
@useResult
$Res call({
 String code,@JsonKey(name: 'entity_type') String entityType,@JsonKey(name: 'fallback_label') String fallbackLabel,@JsonKey(name: 'label_key') String labelKey, String? mask, String? pattern
});




}
/// @nodoc
class _$ClinicTaxIdTypeSpecCopyWithImpl<$Res>
    implements $ClinicTaxIdTypeSpecCopyWith<$Res> {
  _$ClinicTaxIdTypeSpecCopyWithImpl(this._self, this._then);

  final ClinicTaxIdTypeSpec _self;
  final $Res Function(ClinicTaxIdTypeSpec) _then;

/// Create a copy of ClinicTaxIdTypeSpec
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? code = null,Object? entityType = null,Object? fallbackLabel = null,Object? labelKey = null,Object? mask = freezed,Object? pattern = freezed,}) {
  return _then(_self.copyWith(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,entityType: null == entityType ? _self.entityType : entityType // ignore: cast_nullable_to_non_nullable
as String,fallbackLabel: null == fallbackLabel ? _self.fallbackLabel : fallbackLabel // ignore: cast_nullable_to_non_nullable
as String,labelKey: null == labelKey ? _self.labelKey : labelKey // ignore: cast_nullable_to_non_nullable
as String,mask: freezed == mask ? _self.mask : mask // ignore: cast_nullable_to_non_nullable
as String?,pattern: freezed == pattern ? _self.pattern : pattern // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ClinicTaxIdTypeSpec].
extension ClinicTaxIdTypeSpecPatterns on ClinicTaxIdTypeSpec {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ClinicTaxIdTypeSpec value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ClinicTaxIdTypeSpec() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ClinicTaxIdTypeSpec value)  $default,){
final _that = this;
switch (_that) {
case _ClinicTaxIdTypeSpec():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ClinicTaxIdTypeSpec value)?  $default,){
final _that = this;
switch (_that) {
case _ClinicTaxIdTypeSpec() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String code, @JsonKey(name: 'entity_type')  String entityType, @JsonKey(name: 'fallback_label')  String fallbackLabel, @JsonKey(name: 'label_key')  String labelKey,  String? mask,  String? pattern)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ClinicTaxIdTypeSpec() when $default != null:
return $default(_that.code,_that.entityType,_that.fallbackLabel,_that.labelKey,_that.mask,_that.pattern);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String code, @JsonKey(name: 'entity_type')  String entityType, @JsonKey(name: 'fallback_label')  String fallbackLabel, @JsonKey(name: 'label_key')  String labelKey,  String? mask,  String? pattern)  $default,) {final _that = this;
switch (_that) {
case _ClinicTaxIdTypeSpec():
return $default(_that.code,_that.entityType,_that.fallbackLabel,_that.labelKey,_that.mask,_that.pattern);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String code, @JsonKey(name: 'entity_type')  String entityType, @JsonKey(name: 'fallback_label')  String fallbackLabel, @JsonKey(name: 'label_key')  String labelKey,  String? mask,  String? pattern)?  $default,) {final _that = this;
switch (_that) {
case _ClinicTaxIdTypeSpec() when $default != null:
return $default(_that.code,_that.entityType,_that.fallbackLabel,_that.labelKey,_that.mask,_that.pattern);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ClinicTaxIdTypeSpec implements ClinicTaxIdTypeSpec {
  const _ClinicTaxIdTypeSpec({required this.code, @JsonKey(name: 'entity_type') required this.entityType, @JsonKey(name: 'fallback_label') required this.fallbackLabel, @JsonKey(name: 'label_key') required this.labelKey, this.mask, this.pattern});
  factory _ClinicTaxIdTypeSpec.fromJson(Map<String, dynamic> json) => _$ClinicTaxIdTypeSpecFromJson(json);

/// Código canônico do documento fiscal (ex.: CPF, CNPJ).
@override final  String code;
/// Tipo de entidade aplicável (INDIVIDUAL ou ORGANIZATION).
@override@JsonKey(name: 'entity_type') final  String entityType;
/// Rótulo padrão de fallback.
@override@JsonKey(name: 'fallback_label') final  String fallbackLabel;
/// Chave i18n (.arb) do rótulo.
@override@JsonKey(name: 'label_key') final  String labelKey;
/// Máscara declarativa opcional para preenchimento na UI.
@override final  String? mask;
/// Expressão regular opcional de pré-validação.
@override final  String? pattern;

/// Create a copy of ClinicTaxIdTypeSpec
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ClinicTaxIdTypeSpecCopyWith<_ClinicTaxIdTypeSpec> get copyWith => __$ClinicTaxIdTypeSpecCopyWithImpl<_ClinicTaxIdTypeSpec>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ClinicTaxIdTypeSpecToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ClinicTaxIdTypeSpec&&(identical(other.code, code) || other.code == code)&&(identical(other.entityType, entityType) || other.entityType == entityType)&&(identical(other.fallbackLabel, fallbackLabel) || other.fallbackLabel == fallbackLabel)&&(identical(other.labelKey, labelKey) || other.labelKey == labelKey)&&(identical(other.mask, mask) || other.mask == mask)&&(identical(other.pattern, pattern) || other.pattern == pattern));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,code,entityType,fallbackLabel,labelKey,mask,pattern);

@override
String toString() {
  return 'ClinicTaxIdTypeSpec(code: $code, entityType: $entityType, fallbackLabel: $fallbackLabel, labelKey: $labelKey, mask: $mask, pattern: $pattern)';
}


}

/// @nodoc
abstract mixin class _$ClinicTaxIdTypeSpecCopyWith<$Res> implements $ClinicTaxIdTypeSpecCopyWith<$Res> {
  factory _$ClinicTaxIdTypeSpecCopyWith(_ClinicTaxIdTypeSpec value, $Res Function(_ClinicTaxIdTypeSpec) _then) = __$ClinicTaxIdTypeSpecCopyWithImpl;
@override @useResult
$Res call({
 String code,@JsonKey(name: 'entity_type') String entityType,@JsonKey(name: 'fallback_label') String fallbackLabel,@JsonKey(name: 'label_key') String labelKey, String? mask, String? pattern
});




}
/// @nodoc
class __$ClinicTaxIdTypeSpecCopyWithImpl<$Res>
    implements _$ClinicTaxIdTypeSpecCopyWith<$Res> {
  __$ClinicTaxIdTypeSpecCopyWithImpl(this._self, this._then);

  final _ClinicTaxIdTypeSpec _self;
  final $Res Function(_ClinicTaxIdTypeSpec) _then;

/// Create a copy of ClinicTaxIdTypeSpec
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? code = null,Object? entityType = null,Object? fallbackLabel = null,Object? labelKey = null,Object? mask = freezed,Object? pattern = freezed,}) {
  return _then(_ClinicTaxIdTypeSpec(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,entityType: null == entityType ? _self.entityType : entityType // ignore: cast_nullable_to_non_nullable
as String,fallbackLabel: null == fallbackLabel ? _self.fallbackLabel : fallbackLabel // ignore: cast_nullable_to_non_nullable
as String,labelKey: null == labelKey ? _self.labelKey : labelKey // ignore: cast_nullable_to_non_nullable
as String,mask: freezed == mask ? _self.mask : mask // ignore: cast_nullable_to_non_nullable
as String?,pattern: freezed == pattern ? _self.pattern : pattern // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
