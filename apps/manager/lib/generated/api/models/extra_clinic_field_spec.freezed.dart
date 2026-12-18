// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'extra_clinic_field_spec.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ExtraClinicFieldSpec {

/// Tipos de entidade aplicáveis (INDIVIDUAL, ORGANIZATION).
@JsonKey(name: 'entity_types') List<String> get entityTypes;/// Rótulo padrão de fallback.
@JsonKey(name: 'fallback_label') String get fallbackLabel;/// Chave oficial aceita em country_metadata_json.
 String get key;/// Chave i18n (.arb) do rótulo.
@JsonKey(name: 'label_key') String get labelKey;/// Indica se o campo é obrigatório.
/// The name has been replaced because it contains a keyword. Original name: `required`.
@JsonKey(name: 'required') bool get requiredValue;/// Tipo de dado do campo (ex.: string, enum).
 String get type;/// Máscara declarativa opcional para preenchimento na UI.
 String? get mask;/// Tamanho máximo aceito para o campo.
@JsonKey(name: 'max_length') int? get maxLength;/// Opções tipadas com label_key e fallback_label quando type=enum.
@JsonKey(name: 'option_specs') List<SelectOptionSpec>? get optionSpecs;/// Valores válidos quando type=enum (compatibilidade).
 List<String>? get options;/// Expressão regular opcional de pré-validação.
 String? get pattern;
/// Create a copy of ExtraClinicFieldSpec
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ExtraClinicFieldSpecCopyWith<ExtraClinicFieldSpec> get copyWith => _$ExtraClinicFieldSpecCopyWithImpl<ExtraClinicFieldSpec>(this as ExtraClinicFieldSpec, _$identity);

  /// Serializes this ExtraClinicFieldSpec to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ExtraClinicFieldSpec&&const DeepCollectionEquality().equals(other.entityTypes, entityTypes)&&(identical(other.fallbackLabel, fallbackLabel) || other.fallbackLabel == fallbackLabel)&&(identical(other.key, key) || other.key == key)&&(identical(other.labelKey, labelKey) || other.labelKey == labelKey)&&(identical(other.requiredValue, requiredValue) || other.requiredValue == requiredValue)&&(identical(other.type, type) || other.type == type)&&(identical(other.mask, mask) || other.mask == mask)&&(identical(other.maxLength, maxLength) || other.maxLength == maxLength)&&const DeepCollectionEquality().equals(other.optionSpecs, optionSpecs)&&const DeepCollectionEquality().equals(other.options, options)&&(identical(other.pattern, pattern) || other.pattern == pattern));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(entityTypes),fallbackLabel,key,labelKey,requiredValue,type,mask,maxLength,const DeepCollectionEquality().hash(optionSpecs),const DeepCollectionEquality().hash(options),pattern);

@override
String toString() {
  return 'ExtraClinicFieldSpec(entityTypes: $entityTypes, fallbackLabel: $fallbackLabel, key: $key, labelKey: $labelKey, requiredValue: $requiredValue, type: $type, mask: $mask, maxLength: $maxLength, optionSpecs: $optionSpecs, options: $options, pattern: $pattern)';
}


}

/// @nodoc
abstract mixin class $ExtraClinicFieldSpecCopyWith<$Res>  {
  factory $ExtraClinicFieldSpecCopyWith(ExtraClinicFieldSpec value, $Res Function(ExtraClinicFieldSpec) _then) = _$ExtraClinicFieldSpecCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'entity_types') List<String> entityTypes,@JsonKey(name: 'fallback_label') String fallbackLabel, String key,@JsonKey(name: 'label_key') String labelKey,@JsonKey(name: 'required') bool requiredValue, String type, String? mask,@JsonKey(name: 'max_length') int? maxLength,@JsonKey(name: 'option_specs') List<SelectOptionSpec>? optionSpecs, List<String>? options, String? pattern
});




}
/// @nodoc
class _$ExtraClinicFieldSpecCopyWithImpl<$Res>
    implements $ExtraClinicFieldSpecCopyWith<$Res> {
  _$ExtraClinicFieldSpecCopyWithImpl(this._self, this._then);

  final ExtraClinicFieldSpec _self;
  final $Res Function(ExtraClinicFieldSpec) _then;

/// Create a copy of ExtraClinicFieldSpec
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? entityTypes = null,Object? fallbackLabel = null,Object? key = null,Object? labelKey = null,Object? requiredValue = null,Object? type = null,Object? mask = freezed,Object? maxLength = freezed,Object? optionSpecs = freezed,Object? options = freezed,Object? pattern = freezed,}) {
  return _then(_self.copyWith(
entityTypes: null == entityTypes ? _self.entityTypes : entityTypes // ignore: cast_nullable_to_non_nullable
as List<String>,fallbackLabel: null == fallbackLabel ? _self.fallbackLabel : fallbackLabel // ignore: cast_nullable_to_non_nullable
as String,key: null == key ? _self.key : key // ignore: cast_nullable_to_non_nullable
as String,labelKey: null == labelKey ? _self.labelKey : labelKey // ignore: cast_nullable_to_non_nullable
as String,requiredValue: null == requiredValue ? _self.requiredValue : requiredValue // ignore: cast_nullable_to_non_nullable
as bool,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String,mask: freezed == mask ? _self.mask : mask // ignore: cast_nullable_to_non_nullable
as String?,maxLength: freezed == maxLength ? _self.maxLength : maxLength // ignore: cast_nullable_to_non_nullable
as int?,optionSpecs: freezed == optionSpecs ? _self.optionSpecs : optionSpecs // ignore: cast_nullable_to_non_nullable
as List<SelectOptionSpec>?,options: freezed == options ? _self.options : options // ignore: cast_nullable_to_non_nullable
as List<String>?,pattern: freezed == pattern ? _self.pattern : pattern // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ExtraClinicFieldSpec].
extension ExtraClinicFieldSpecPatterns on ExtraClinicFieldSpec {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ExtraClinicFieldSpec value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ExtraClinicFieldSpec() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ExtraClinicFieldSpec value)  $default,){
final _that = this;
switch (_that) {
case _ExtraClinicFieldSpec():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ExtraClinicFieldSpec value)?  $default,){
final _that = this;
switch (_that) {
case _ExtraClinicFieldSpec() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'entity_types')  List<String> entityTypes, @JsonKey(name: 'fallback_label')  String fallbackLabel,  String key, @JsonKey(name: 'label_key')  String labelKey, @JsonKey(name: 'required')  bool requiredValue,  String type,  String? mask, @JsonKey(name: 'max_length')  int? maxLength, @JsonKey(name: 'option_specs')  List<SelectOptionSpec>? optionSpecs,  List<String>? options,  String? pattern)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ExtraClinicFieldSpec() when $default != null:
return $default(_that.entityTypes,_that.fallbackLabel,_that.key,_that.labelKey,_that.requiredValue,_that.type,_that.mask,_that.maxLength,_that.optionSpecs,_that.options,_that.pattern);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'entity_types')  List<String> entityTypes, @JsonKey(name: 'fallback_label')  String fallbackLabel,  String key, @JsonKey(name: 'label_key')  String labelKey, @JsonKey(name: 'required')  bool requiredValue,  String type,  String? mask, @JsonKey(name: 'max_length')  int? maxLength, @JsonKey(name: 'option_specs')  List<SelectOptionSpec>? optionSpecs,  List<String>? options,  String? pattern)  $default,) {final _that = this;
switch (_that) {
case _ExtraClinicFieldSpec():
return $default(_that.entityTypes,_that.fallbackLabel,_that.key,_that.labelKey,_that.requiredValue,_that.type,_that.mask,_that.maxLength,_that.optionSpecs,_that.options,_that.pattern);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'entity_types')  List<String> entityTypes, @JsonKey(name: 'fallback_label')  String fallbackLabel,  String key, @JsonKey(name: 'label_key')  String labelKey, @JsonKey(name: 'required')  bool requiredValue,  String type,  String? mask, @JsonKey(name: 'max_length')  int? maxLength, @JsonKey(name: 'option_specs')  List<SelectOptionSpec>? optionSpecs,  List<String>? options,  String? pattern)?  $default,) {final _that = this;
switch (_that) {
case _ExtraClinicFieldSpec() when $default != null:
return $default(_that.entityTypes,_that.fallbackLabel,_that.key,_that.labelKey,_that.requiredValue,_that.type,_that.mask,_that.maxLength,_that.optionSpecs,_that.options,_that.pattern);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ExtraClinicFieldSpec implements ExtraClinicFieldSpec {
  const _ExtraClinicFieldSpec({@JsonKey(name: 'entity_types') required final  List<String> entityTypes, @JsonKey(name: 'fallback_label') required this.fallbackLabel, required this.key, @JsonKey(name: 'label_key') required this.labelKey, @JsonKey(name: 'required') required this.requiredValue, required this.type, this.mask, @JsonKey(name: 'max_length') this.maxLength, @JsonKey(name: 'option_specs') final  List<SelectOptionSpec>? optionSpecs, final  List<String>? options, this.pattern}): _entityTypes = entityTypes,_optionSpecs = optionSpecs,_options = options;
  factory _ExtraClinicFieldSpec.fromJson(Map<String, dynamic> json) => _$ExtraClinicFieldSpecFromJson(json);

/// Tipos de entidade aplicáveis (INDIVIDUAL, ORGANIZATION).
 final  List<String> _entityTypes;
/// Tipos de entidade aplicáveis (INDIVIDUAL, ORGANIZATION).
@override@JsonKey(name: 'entity_types') List<String> get entityTypes {
  if (_entityTypes is EqualUnmodifiableListView) return _entityTypes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_entityTypes);
}

/// Rótulo padrão de fallback.
@override@JsonKey(name: 'fallback_label') final  String fallbackLabel;
/// Chave oficial aceita em country_metadata_json.
@override final  String key;
/// Chave i18n (.arb) do rótulo.
@override@JsonKey(name: 'label_key') final  String labelKey;
/// Indica se o campo é obrigatório.
/// The name has been replaced because it contains a keyword. Original name: `required`.
@override@JsonKey(name: 'required') final  bool requiredValue;
/// Tipo de dado do campo (ex.: string, enum).
@override final  String type;
/// Máscara declarativa opcional para preenchimento na UI.
@override final  String? mask;
/// Tamanho máximo aceito para o campo.
@override@JsonKey(name: 'max_length') final  int? maxLength;
/// Opções tipadas com label_key e fallback_label quando type=enum.
 final  List<SelectOptionSpec>? _optionSpecs;
/// Opções tipadas com label_key e fallback_label quando type=enum.
@override@JsonKey(name: 'option_specs') List<SelectOptionSpec>? get optionSpecs {
  final value = _optionSpecs;
  if (value == null) return null;
  if (_optionSpecs is EqualUnmodifiableListView) return _optionSpecs;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

/// Valores válidos quando type=enum (compatibilidade).
 final  List<String>? _options;
/// Valores válidos quando type=enum (compatibilidade).
@override List<String>? get options {
  final value = _options;
  if (value == null) return null;
  if (_options is EqualUnmodifiableListView) return _options;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

/// Expressão regular opcional de pré-validação.
@override final  String? pattern;

/// Create a copy of ExtraClinicFieldSpec
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ExtraClinicFieldSpecCopyWith<_ExtraClinicFieldSpec> get copyWith => __$ExtraClinicFieldSpecCopyWithImpl<_ExtraClinicFieldSpec>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ExtraClinicFieldSpecToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ExtraClinicFieldSpec&&const DeepCollectionEquality().equals(other._entityTypes, _entityTypes)&&(identical(other.fallbackLabel, fallbackLabel) || other.fallbackLabel == fallbackLabel)&&(identical(other.key, key) || other.key == key)&&(identical(other.labelKey, labelKey) || other.labelKey == labelKey)&&(identical(other.requiredValue, requiredValue) || other.requiredValue == requiredValue)&&(identical(other.type, type) || other.type == type)&&(identical(other.mask, mask) || other.mask == mask)&&(identical(other.maxLength, maxLength) || other.maxLength == maxLength)&&const DeepCollectionEquality().equals(other._optionSpecs, _optionSpecs)&&const DeepCollectionEquality().equals(other._options, _options)&&(identical(other.pattern, pattern) || other.pattern == pattern));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_entityTypes),fallbackLabel,key,labelKey,requiredValue,type,mask,maxLength,const DeepCollectionEquality().hash(_optionSpecs),const DeepCollectionEquality().hash(_options),pattern);

@override
String toString() {
  return 'ExtraClinicFieldSpec(entityTypes: $entityTypes, fallbackLabel: $fallbackLabel, key: $key, labelKey: $labelKey, requiredValue: $requiredValue, type: $type, mask: $mask, maxLength: $maxLength, optionSpecs: $optionSpecs, options: $options, pattern: $pattern)';
}


}

/// @nodoc
abstract mixin class _$ExtraClinicFieldSpecCopyWith<$Res> implements $ExtraClinicFieldSpecCopyWith<$Res> {
  factory _$ExtraClinicFieldSpecCopyWith(_ExtraClinicFieldSpec value, $Res Function(_ExtraClinicFieldSpec) _then) = __$ExtraClinicFieldSpecCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'entity_types') List<String> entityTypes,@JsonKey(name: 'fallback_label') String fallbackLabel, String key,@JsonKey(name: 'label_key') String labelKey,@JsonKey(name: 'required') bool requiredValue, String type, String? mask,@JsonKey(name: 'max_length') int? maxLength,@JsonKey(name: 'option_specs') List<SelectOptionSpec>? optionSpecs, List<String>? options, String? pattern
});




}
/// @nodoc
class __$ExtraClinicFieldSpecCopyWithImpl<$Res>
    implements _$ExtraClinicFieldSpecCopyWith<$Res> {
  __$ExtraClinicFieldSpecCopyWithImpl(this._self, this._then);

  final _ExtraClinicFieldSpec _self;
  final $Res Function(_ExtraClinicFieldSpec) _then;

/// Create a copy of ExtraClinicFieldSpec
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? entityTypes = null,Object? fallbackLabel = null,Object? key = null,Object? labelKey = null,Object? requiredValue = null,Object? type = null,Object? mask = freezed,Object? maxLength = freezed,Object? optionSpecs = freezed,Object? options = freezed,Object? pattern = freezed,}) {
  return _then(_ExtraClinicFieldSpec(
entityTypes: null == entityTypes ? _self._entityTypes : entityTypes // ignore: cast_nullable_to_non_nullable
as List<String>,fallbackLabel: null == fallbackLabel ? _self.fallbackLabel : fallbackLabel // ignore: cast_nullable_to_non_nullable
as String,key: null == key ? _self.key : key // ignore: cast_nullable_to_non_nullable
as String,labelKey: null == labelKey ? _self.labelKey : labelKey // ignore: cast_nullable_to_non_nullable
as String,requiredValue: null == requiredValue ? _self.requiredValue : requiredValue // ignore: cast_nullable_to_non_nullable
as bool,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String,mask: freezed == mask ? _self.mask : mask // ignore: cast_nullable_to_non_nullable
as String?,maxLength: freezed == maxLength ? _self.maxLength : maxLength // ignore: cast_nullable_to_non_nullable
as int?,optionSpecs: freezed == optionSpecs ? _self._optionSpecs : optionSpecs // ignore: cast_nullable_to_non_nullable
as List<SelectOptionSpec>?,options: freezed == options ? _self._options : options // ignore: cast_nullable_to_non_nullable
as List<String>?,pattern: freezed == pattern ? _self.pattern : pattern // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
