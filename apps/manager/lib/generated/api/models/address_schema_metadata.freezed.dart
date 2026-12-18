// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'address_schema_metadata.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$AddressSchemaMetadata {

/// Indica se o campo bairro/distrito é exibido na UI.
@JsonKey(name: 'district_visible') bool get districtVisible;/// Rótulo padrão do código postal.
@JsonKey(name: 'fallback_postal_code_label') String get fallbackPostalCodeLabel;/// Rótulo padrão do estado/província.
@JsonKey(name: 'fallback_state_label') String get fallbackStateLabel;/// Chave i18n (.arb) do código postal.
@JsonKey(name: 'postal_code_label_key') String get postalCodeLabelKey;/// Chave i18n (.arb) do estado/província.
@JsonKey(name: 'state_label_key') String get stateLabelKey;/// Derivado dinamicamente se o pacote implementa PostalLookupProvider.
@JsonKey(name: 'supports_postal_lookup') bool get supportsPostalLookup;/// Máscara opcional do código postal.
@JsonKey(name: 'postal_code_mask') String? get postalCodeMask;
/// Create a copy of AddressSchemaMetadata
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AddressSchemaMetadataCopyWith<AddressSchemaMetadata> get copyWith => _$AddressSchemaMetadataCopyWithImpl<AddressSchemaMetadata>(this as AddressSchemaMetadata, _$identity);

  /// Serializes this AddressSchemaMetadata to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AddressSchemaMetadata&&(identical(other.districtVisible, districtVisible) || other.districtVisible == districtVisible)&&(identical(other.fallbackPostalCodeLabel, fallbackPostalCodeLabel) || other.fallbackPostalCodeLabel == fallbackPostalCodeLabel)&&(identical(other.fallbackStateLabel, fallbackStateLabel) || other.fallbackStateLabel == fallbackStateLabel)&&(identical(other.postalCodeLabelKey, postalCodeLabelKey) || other.postalCodeLabelKey == postalCodeLabelKey)&&(identical(other.stateLabelKey, stateLabelKey) || other.stateLabelKey == stateLabelKey)&&(identical(other.supportsPostalLookup, supportsPostalLookup) || other.supportsPostalLookup == supportsPostalLookup)&&(identical(other.postalCodeMask, postalCodeMask) || other.postalCodeMask == postalCodeMask));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,districtVisible,fallbackPostalCodeLabel,fallbackStateLabel,postalCodeLabelKey,stateLabelKey,supportsPostalLookup,postalCodeMask);

@override
String toString() {
  return 'AddressSchemaMetadata(districtVisible: $districtVisible, fallbackPostalCodeLabel: $fallbackPostalCodeLabel, fallbackStateLabel: $fallbackStateLabel, postalCodeLabelKey: $postalCodeLabelKey, stateLabelKey: $stateLabelKey, supportsPostalLookup: $supportsPostalLookup, postalCodeMask: $postalCodeMask)';
}


}

/// @nodoc
abstract mixin class $AddressSchemaMetadataCopyWith<$Res>  {
  factory $AddressSchemaMetadataCopyWith(AddressSchemaMetadata value, $Res Function(AddressSchemaMetadata) _then) = _$AddressSchemaMetadataCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'district_visible') bool districtVisible,@JsonKey(name: 'fallback_postal_code_label') String fallbackPostalCodeLabel,@JsonKey(name: 'fallback_state_label') String fallbackStateLabel,@JsonKey(name: 'postal_code_label_key') String postalCodeLabelKey,@JsonKey(name: 'state_label_key') String stateLabelKey,@JsonKey(name: 'supports_postal_lookup') bool supportsPostalLookup,@JsonKey(name: 'postal_code_mask') String? postalCodeMask
});




}
/// @nodoc
class _$AddressSchemaMetadataCopyWithImpl<$Res>
    implements $AddressSchemaMetadataCopyWith<$Res> {
  _$AddressSchemaMetadataCopyWithImpl(this._self, this._then);

  final AddressSchemaMetadata _self;
  final $Res Function(AddressSchemaMetadata) _then;

/// Create a copy of AddressSchemaMetadata
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? districtVisible = null,Object? fallbackPostalCodeLabel = null,Object? fallbackStateLabel = null,Object? postalCodeLabelKey = null,Object? stateLabelKey = null,Object? supportsPostalLookup = null,Object? postalCodeMask = freezed,}) {
  return _then(_self.copyWith(
districtVisible: null == districtVisible ? _self.districtVisible : districtVisible // ignore: cast_nullable_to_non_nullable
as bool,fallbackPostalCodeLabel: null == fallbackPostalCodeLabel ? _self.fallbackPostalCodeLabel : fallbackPostalCodeLabel // ignore: cast_nullable_to_non_nullable
as String,fallbackStateLabel: null == fallbackStateLabel ? _self.fallbackStateLabel : fallbackStateLabel // ignore: cast_nullable_to_non_nullable
as String,postalCodeLabelKey: null == postalCodeLabelKey ? _self.postalCodeLabelKey : postalCodeLabelKey // ignore: cast_nullable_to_non_nullable
as String,stateLabelKey: null == stateLabelKey ? _self.stateLabelKey : stateLabelKey // ignore: cast_nullable_to_non_nullable
as String,supportsPostalLookup: null == supportsPostalLookup ? _self.supportsPostalLookup : supportsPostalLookup // ignore: cast_nullable_to_non_nullable
as bool,postalCodeMask: freezed == postalCodeMask ? _self.postalCodeMask : postalCodeMask // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [AddressSchemaMetadata].
extension AddressSchemaMetadataPatterns on AddressSchemaMetadata {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AddressSchemaMetadata value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AddressSchemaMetadata() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AddressSchemaMetadata value)  $default,){
final _that = this;
switch (_that) {
case _AddressSchemaMetadata():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AddressSchemaMetadata value)?  $default,){
final _that = this;
switch (_that) {
case _AddressSchemaMetadata() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'district_visible')  bool districtVisible, @JsonKey(name: 'fallback_postal_code_label')  String fallbackPostalCodeLabel, @JsonKey(name: 'fallback_state_label')  String fallbackStateLabel, @JsonKey(name: 'postal_code_label_key')  String postalCodeLabelKey, @JsonKey(name: 'state_label_key')  String stateLabelKey, @JsonKey(name: 'supports_postal_lookup')  bool supportsPostalLookup, @JsonKey(name: 'postal_code_mask')  String? postalCodeMask)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AddressSchemaMetadata() when $default != null:
return $default(_that.districtVisible,_that.fallbackPostalCodeLabel,_that.fallbackStateLabel,_that.postalCodeLabelKey,_that.stateLabelKey,_that.supportsPostalLookup,_that.postalCodeMask);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'district_visible')  bool districtVisible, @JsonKey(name: 'fallback_postal_code_label')  String fallbackPostalCodeLabel, @JsonKey(name: 'fallback_state_label')  String fallbackStateLabel, @JsonKey(name: 'postal_code_label_key')  String postalCodeLabelKey, @JsonKey(name: 'state_label_key')  String stateLabelKey, @JsonKey(name: 'supports_postal_lookup')  bool supportsPostalLookup, @JsonKey(name: 'postal_code_mask')  String? postalCodeMask)  $default,) {final _that = this;
switch (_that) {
case _AddressSchemaMetadata():
return $default(_that.districtVisible,_that.fallbackPostalCodeLabel,_that.fallbackStateLabel,_that.postalCodeLabelKey,_that.stateLabelKey,_that.supportsPostalLookup,_that.postalCodeMask);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'district_visible')  bool districtVisible, @JsonKey(name: 'fallback_postal_code_label')  String fallbackPostalCodeLabel, @JsonKey(name: 'fallback_state_label')  String fallbackStateLabel, @JsonKey(name: 'postal_code_label_key')  String postalCodeLabelKey, @JsonKey(name: 'state_label_key')  String stateLabelKey, @JsonKey(name: 'supports_postal_lookup')  bool supportsPostalLookup, @JsonKey(name: 'postal_code_mask')  String? postalCodeMask)?  $default,) {final _that = this;
switch (_that) {
case _AddressSchemaMetadata() when $default != null:
return $default(_that.districtVisible,_that.fallbackPostalCodeLabel,_that.fallbackStateLabel,_that.postalCodeLabelKey,_that.stateLabelKey,_that.supportsPostalLookup,_that.postalCodeMask);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AddressSchemaMetadata implements AddressSchemaMetadata {
  const _AddressSchemaMetadata({@JsonKey(name: 'district_visible') required this.districtVisible, @JsonKey(name: 'fallback_postal_code_label') required this.fallbackPostalCodeLabel, @JsonKey(name: 'fallback_state_label') required this.fallbackStateLabel, @JsonKey(name: 'postal_code_label_key') required this.postalCodeLabelKey, @JsonKey(name: 'state_label_key') required this.stateLabelKey, @JsonKey(name: 'supports_postal_lookup') required this.supportsPostalLookup, @JsonKey(name: 'postal_code_mask') this.postalCodeMask});
  factory _AddressSchemaMetadata.fromJson(Map<String, dynamic> json) => _$AddressSchemaMetadataFromJson(json);

/// Indica se o campo bairro/distrito é exibido na UI.
@override@JsonKey(name: 'district_visible') final  bool districtVisible;
/// Rótulo padrão do código postal.
@override@JsonKey(name: 'fallback_postal_code_label') final  String fallbackPostalCodeLabel;
/// Rótulo padrão do estado/província.
@override@JsonKey(name: 'fallback_state_label') final  String fallbackStateLabel;
/// Chave i18n (.arb) do código postal.
@override@JsonKey(name: 'postal_code_label_key') final  String postalCodeLabelKey;
/// Chave i18n (.arb) do estado/província.
@override@JsonKey(name: 'state_label_key') final  String stateLabelKey;
/// Derivado dinamicamente se o pacote implementa PostalLookupProvider.
@override@JsonKey(name: 'supports_postal_lookup') final  bool supportsPostalLookup;
/// Máscara opcional do código postal.
@override@JsonKey(name: 'postal_code_mask') final  String? postalCodeMask;

/// Create a copy of AddressSchemaMetadata
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AddressSchemaMetadataCopyWith<_AddressSchemaMetadata> get copyWith => __$AddressSchemaMetadataCopyWithImpl<_AddressSchemaMetadata>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AddressSchemaMetadataToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AddressSchemaMetadata&&(identical(other.districtVisible, districtVisible) || other.districtVisible == districtVisible)&&(identical(other.fallbackPostalCodeLabel, fallbackPostalCodeLabel) || other.fallbackPostalCodeLabel == fallbackPostalCodeLabel)&&(identical(other.fallbackStateLabel, fallbackStateLabel) || other.fallbackStateLabel == fallbackStateLabel)&&(identical(other.postalCodeLabelKey, postalCodeLabelKey) || other.postalCodeLabelKey == postalCodeLabelKey)&&(identical(other.stateLabelKey, stateLabelKey) || other.stateLabelKey == stateLabelKey)&&(identical(other.supportsPostalLookup, supportsPostalLookup) || other.supportsPostalLookup == supportsPostalLookup)&&(identical(other.postalCodeMask, postalCodeMask) || other.postalCodeMask == postalCodeMask));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,districtVisible,fallbackPostalCodeLabel,fallbackStateLabel,postalCodeLabelKey,stateLabelKey,supportsPostalLookup,postalCodeMask);

@override
String toString() {
  return 'AddressSchemaMetadata(districtVisible: $districtVisible, fallbackPostalCodeLabel: $fallbackPostalCodeLabel, fallbackStateLabel: $fallbackStateLabel, postalCodeLabelKey: $postalCodeLabelKey, stateLabelKey: $stateLabelKey, supportsPostalLookup: $supportsPostalLookup, postalCodeMask: $postalCodeMask)';
}


}

/// @nodoc
abstract mixin class _$AddressSchemaMetadataCopyWith<$Res> implements $AddressSchemaMetadataCopyWith<$Res> {
  factory _$AddressSchemaMetadataCopyWith(_AddressSchemaMetadata value, $Res Function(_AddressSchemaMetadata) _then) = __$AddressSchemaMetadataCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'district_visible') bool districtVisible,@JsonKey(name: 'fallback_postal_code_label') String fallbackPostalCodeLabel,@JsonKey(name: 'fallback_state_label') String fallbackStateLabel,@JsonKey(name: 'postal_code_label_key') String postalCodeLabelKey,@JsonKey(name: 'state_label_key') String stateLabelKey,@JsonKey(name: 'supports_postal_lookup') bool supportsPostalLookup,@JsonKey(name: 'postal_code_mask') String? postalCodeMask
});




}
/// @nodoc
class __$AddressSchemaMetadataCopyWithImpl<$Res>
    implements _$AddressSchemaMetadataCopyWith<$Res> {
  __$AddressSchemaMetadataCopyWithImpl(this._self, this._then);

  final _AddressSchemaMetadata _self;
  final $Res Function(_AddressSchemaMetadata) _then;

/// Create a copy of AddressSchemaMetadata
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? districtVisible = null,Object? fallbackPostalCodeLabel = null,Object? fallbackStateLabel = null,Object? postalCodeLabelKey = null,Object? stateLabelKey = null,Object? supportsPostalLookup = null,Object? postalCodeMask = freezed,}) {
  return _then(_AddressSchemaMetadata(
districtVisible: null == districtVisible ? _self.districtVisible : districtVisible // ignore: cast_nullable_to_non_nullable
as bool,fallbackPostalCodeLabel: null == fallbackPostalCodeLabel ? _self.fallbackPostalCodeLabel : fallbackPostalCodeLabel // ignore: cast_nullable_to_non_nullable
as String,fallbackStateLabel: null == fallbackStateLabel ? _self.fallbackStateLabel : fallbackStateLabel // ignore: cast_nullable_to_non_nullable
as String,postalCodeLabelKey: null == postalCodeLabelKey ? _self.postalCodeLabelKey : postalCodeLabelKey // ignore: cast_nullable_to_non_nullable
as String,stateLabelKey: null == stateLabelKey ? _self.stateLabelKey : stateLabelKey // ignore: cast_nullable_to_non_nullable
as String,supportsPostalLookup: null == supportsPostalLookup ? _self.supportsPostalLookup : supportsPostalLookup // ignore: cast_nullable_to_non_nullable
as bool,postalCodeMask: freezed == postalCodeMask ? _self.postalCodeMask : postalCodeMask // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
