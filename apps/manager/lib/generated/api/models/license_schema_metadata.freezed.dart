// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'license_schema_metadata.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$LicenseSchemaMetadata {

/// Lista fechada de regiões/UFs válidas, ou vazia quando livre.
@JsonKey(name: 'allowed_regions') List<String> get allowedRegions;/// Autoridade ou conselho de classe padrão (ex.: CRO).
@JsonKey(name: 'authority_default') String get authorityDefault;/// Chave i18n (.arb) da autoridade.
@JsonKey(name: 'authority_label_key') String get authorityLabelKey;/// Rótulo padrão da autoridade.
@JsonKey(name: 'fallback_authority_label') String get fallbackAuthorityLabel;/// Rótulo padrão da região/UF.
@JsonKey(name: 'fallback_region_label') String get fallbackRegionLabel;/// Chave i18n (.arb) da região/UF.
@JsonKey(name: 'region_label_key') String get regionLabelKey;/// Indica se a região/UF é obrigatória.
@JsonKey(name: 'region_required') bool get regionRequired;
/// Create a copy of LicenseSchemaMetadata
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LicenseSchemaMetadataCopyWith<LicenseSchemaMetadata> get copyWith => _$LicenseSchemaMetadataCopyWithImpl<LicenseSchemaMetadata>(this as LicenseSchemaMetadata, _$identity);

  /// Serializes this LicenseSchemaMetadata to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LicenseSchemaMetadata&&const DeepCollectionEquality().equals(other.allowedRegions, allowedRegions)&&(identical(other.authorityDefault, authorityDefault) || other.authorityDefault == authorityDefault)&&(identical(other.authorityLabelKey, authorityLabelKey) || other.authorityLabelKey == authorityLabelKey)&&(identical(other.fallbackAuthorityLabel, fallbackAuthorityLabel) || other.fallbackAuthorityLabel == fallbackAuthorityLabel)&&(identical(other.fallbackRegionLabel, fallbackRegionLabel) || other.fallbackRegionLabel == fallbackRegionLabel)&&(identical(other.regionLabelKey, regionLabelKey) || other.regionLabelKey == regionLabelKey)&&(identical(other.regionRequired, regionRequired) || other.regionRequired == regionRequired));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(allowedRegions),authorityDefault,authorityLabelKey,fallbackAuthorityLabel,fallbackRegionLabel,regionLabelKey,regionRequired);

@override
String toString() {
  return 'LicenseSchemaMetadata(allowedRegions: $allowedRegions, authorityDefault: $authorityDefault, authorityLabelKey: $authorityLabelKey, fallbackAuthorityLabel: $fallbackAuthorityLabel, fallbackRegionLabel: $fallbackRegionLabel, regionLabelKey: $regionLabelKey, regionRequired: $regionRequired)';
}


}

/// @nodoc
abstract mixin class $LicenseSchemaMetadataCopyWith<$Res>  {
  factory $LicenseSchemaMetadataCopyWith(LicenseSchemaMetadata value, $Res Function(LicenseSchemaMetadata) _then) = _$LicenseSchemaMetadataCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'allowed_regions') List<String> allowedRegions,@JsonKey(name: 'authority_default') String authorityDefault,@JsonKey(name: 'authority_label_key') String authorityLabelKey,@JsonKey(name: 'fallback_authority_label') String fallbackAuthorityLabel,@JsonKey(name: 'fallback_region_label') String fallbackRegionLabel,@JsonKey(name: 'region_label_key') String regionLabelKey,@JsonKey(name: 'region_required') bool regionRequired
});




}
/// @nodoc
class _$LicenseSchemaMetadataCopyWithImpl<$Res>
    implements $LicenseSchemaMetadataCopyWith<$Res> {
  _$LicenseSchemaMetadataCopyWithImpl(this._self, this._then);

  final LicenseSchemaMetadata _self;
  final $Res Function(LicenseSchemaMetadata) _then;

/// Create a copy of LicenseSchemaMetadata
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? allowedRegions = null,Object? authorityDefault = null,Object? authorityLabelKey = null,Object? fallbackAuthorityLabel = null,Object? fallbackRegionLabel = null,Object? regionLabelKey = null,Object? regionRequired = null,}) {
  return _then(_self.copyWith(
allowedRegions: null == allowedRegions ? _self.allowedRegions : allowedRegions // ignore: cast_nullable_to_non_nullable
as List<String>,authorityDefault: null == authorityDefault ? _self.authorityDefault : authorityDefault // ignore: cast_nullable_to_non_nullable
as String,authorityLabelKey: null == authorityLabelKey ? _self.authorityLabelKey : authorityLabelKey // ignore: cast_nullable_to_non_nullable
as String,fallbackAuthorityLabel: null == fallbackAuthorityLabel ? _self.fallbackAuthorityLabel : fallbackAuthorityLabel // ignore: cast_nullable_to_non_nullable
as String,fallbackRegionLabel: null == fallbackRegionLabel ? _self.fallbackRegionLabel : fallbackRegionLabel // ignore: cast_nullable_to_non_nullable
as String,regionLabelKey: null == regionLabelKey ? _self.regionLabelKey : regionLabelKey // ignore: cast_nullable_to_non_nullable
as String,regionRequired: null == regionRequired ? _self.regionRequired : regionRequired // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [LicenseSchemaMetadata].
extension LicenseSchemaMetadataPatterns on LicenseSchemaMetadata {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LicenseSchemaMetadata value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LicenseSchemaMetadata() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LicenseSchemaMetadata value)  $default,){
final _that = this;
switch (_that) {
case _LicenseSchemaMetadata():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LicenseSchemaMetadata value)?  $default,){
final _that = this;
switch (_that) {
case _LicenseSchemaMetadata() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'allowed_regions')  List<String> allowedRegions, @JsonKey(name: 'authority_default')  String authorityDefault, @JsonKey(name: 'authority_label_key')  String authorityLabelKey, @JsonKey(name: 'fallback_authority_label')  String fallbackAuthorityLabel, @JsonKey(name: 'fallback_region_label')  String fallbackRegionLabel, @JsonKey(name: 'region_label_key')  String regionLabelKey, @JsonKey(name: 'region_required')  bool regionRequired)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LicenseSchemaMetadata() when $default != null:
return $default(_that.allowedRegions,_that.authorityDefault,_that.authorityLabelKey,_that.fallbackAuthorityLabel,_that.fallbackRegionLabel,_that.regionLabelKey,_that.regionRequired);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'allowed_regions')  List<String> allowedRegions, @JsonKey(name: 'authority_default')  String authorityDefault, @JsonKey(name: 'authority_label_key')  String authorityLabelKey, @JsonKey(name: 'fallback_authority_label')  String fallbackAuthorityLabel, @JsonKey(name: 'fallback_region_label')  String fallbackRegionLabel, @JsonKey(name: 'region_label_key')  String regionLabelKey, @JsonKey(name: 'region_required')  bool regionRequired)  $default,) {final _that = this;
switch (_that) {
case _LicenseSchemaMetadata():
return $default(_that.allowedRegions,_that.authorityDefault,_that.authorityLabelKey,_that.fallbackAuthorityLabel,_that.fallbackRegionLabel,_that.regionLabelKey,_that.regionRequired);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'allowed_regions')  List<String> allowedRegions, @JsonKey(name: 'authority_default')  String authorityDefault, @JsonKey(name: 'authority_label_key')  String authorityLabelKey, @JsonKey(name: 'fallback_authority_label')  String fallbackAuthorityLabel, @JsonKey(name: 'fallback_region_label')  String fallbackRegionLabel, @JsonKey(name: 'region_label_key')  String regionLabelKey, @JsonKey(name: 'region_required')  bool regionRequired)?  $default,) {final _that = this;
switch (_that) {
case _LicenseSchemaMetadata() when $default != null:
return $default(_that.allowedRegions,_that.authorityDefault,_that.authorityLabelKey,_that.fallbackAuthorityLabel,_that.fallbackRegionLabel,_that.regionLabelKey,_that.regionRequired);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _LicenseSchemaMetadata implements LicenseSchemaMetadata {
  const _LicenseSchemaMetadata({@JsonKey(name: 'allowed_regions') required final  List<String> allowedRegions, @JsonKey(name: 'authority_default') required this.authorityDefault, @JsonKey(name: 'authority_label_key') required this.authorityLabelKey, @JsonKey(name: 'fallback_authority_label') required this.fallbackAuthorityLabel, @JsonKey(name: 'fallback_region_label') required this.fallbackRegionLabel, @JsonKey(name: 'region_label_key') required this.regionLabelKey, @JsonKey(name: 'region_required') required this.regionRequired}): _allowedRegions = allowedRegions;
  factory _LicenseSchemaMetadata.fromJson(Map<String, dynamic> json) => _$LicenseSchemaMetadataFromJson(json);

/// Lista fechada de regiões/UFs válidas, ou vazia quando livre.
 final  List<String> _allowedRegions;
/// Lista fechada de regiões/UFs válidas, ou vazia quando livre.
@override@JsonKey(name: 'allowed_regions') List<String> get allowedRegions {
  if (_allowedRegions is EqualUnmodifiableListView) return _allowedRegions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_allowedRegions);
}

/// Autoridade ou conselho de classe padrão (ex.: CRO).
@override@JsonKey(name: 'authority_default') final  String authorityDefault;
/// Chave i18n (.arb) da autoridade.
@override@JsonKey(name: 'authority_label_key') final  String authorityLabelKey;
/// Rótulo padrão da autoridade.
@override@JsonKey(name: 'fallback_authority_label') final  String fallbackAuthorityLabel;
/// Rótulo padrão da região/UF.
@override@JsonKey(name: 'fallback_region_label') final  String fallbackRegionLabel;
/// Chave i18n (.arb) da região/UF.
@override@JsonKey(name: 'region_label_key') final  String regionLabelKey;
/// Indica se a região/UF é obrigatória.
@override@JsonKey(name: 'region_required') final  bool regionRequired;

/// Create a copy of LicenseSchemaMetadata
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LicenseSchemaMetadataCopyWith<_LicenseSchemaMetadata> get copyWith => __$LicenseSchemaMetadataCopyWithImpl<_LicenseSchemaMetadata>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$LicenseSchemaMetadataToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _LicenseSchemaMetadata&&const DeepCollectionEquality().equals(other._allowedRegions, _allowedRegions)&&(identical(other.authorityDefault, authorityDefault) || other.authorityDefault == authorityDefault)&&(identical(other.authorityLabelKey, authorityLabelKey) || other.authorityLabelKey == authorityLabelKey)&&(identical(other.fallbackAuthorityLabel, fallbackAuthorityLabel) || other.fallbackAuthorityLabel == fallbackAuthorityLabel)&&(identical(other.fallbackRegionLabel, fallbackRegionLabel) || other.fallbackRegionLabel == fallbackRegionLabel)&&(identical(other.regionLabelKey, regionLabelKey) || other.regionLabelKey == regionLabelKey)&&(identical(other.regionRequired, regionRequired) || other.regionRequired == regionRequired));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_allowedRegions),authorityDefault,authorityLabelKey,fallbackAuthorityLabel,fallbackRegionLabel,regionLabelKey,regionRequired);

@override
String toString() {
  return 'LicenseSchemaMetadata(allowedRegions: $allowedRegions, authorityDefault: $authorityDefault, authorityLabelKey: $authorityLabelKey, fallbackAuthorityLabel: $fallbackAuthorityLabel, fallbackRegionLabel: $fallbackRegionLabel, regionLabelKey: $regionLabelKey, regionRequired: $regionRequired)';
}


}

/// @nodoc
abstract mixin class _$LicenseSchemaMetadataCopyWith<$Res> implements $LicenseSchemaMetadataCopyWith<$Res> {
  factory _$LicenseSchemaMetadataCopyWith(_LicenseSchemaMetadata value, $Res Function(_LicenseSchemaMetadata) _then) = __$LicenseSchemaMetadataCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'allowed_regions') List<String> allowedRegions,@JsonKey(name: 'authority_default') String authorityDefault,@JsonKey(name: 'authority_label_key') String authorityLabelKey,@JsonKey(name: 'fallback_authority_label') String fallbackAuthorityLabel,@JsonKey(name: 'fallback_region_label') String fallbackRegionLabel,@JsonKey(name: 'region_label_key') String regionLabelKey,@JsonKey(name: 'region_required') bool regionRequired
});




}
/// @nodoc
class __$LicenseSchemaMetadataCopyWithImpl<$Res>
    implements _$LicenseSchemaMetadataCopyWith<$Res> {
  __$LicenseSchemaMetadataCopyWithImpl(this._self, this._then);

  final _LicenseSchemaMetadata _self;
  final $Res Function(_LicenseSchemaMetadata) _then;

/// Create a copy of LicenseSchemaMetadata
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? allowedRegions = null,Object? authorityDefault = null,Object? authorityLabelKey = null,Object? fallbackAuthorityLabel = null,Object? fallbackRegionLabel = null,Object? regionLabelKey = null,Object? regionRequired = null,}) {
  return _then(_LicenseSchemaMetadata(
allowedRegions: null == allowedRegions ? _self._allowedRegions : allowedRegions // ignore: cast_nullable_to_non_nullable
as List<String>,authorityDefault: null == authorityDefault ? _self.authorityDefault : authorityDefault // ignore: cast_nullable_to_non_nullable
as String,authorityLabelKey: null == authorityLabelKey ? _self.authorityLabelKey : authorityLabelKey // ignore: cast_nullable_to_non_nullable
as String,fallbackAuthorityLabel: null == fallbackAuthorityLabel ? _self.fallbackAuthorityLabel : fallbackAuthorityLabel // ignore: cast_nullable_to_non_nullable
as String,fallbackRegionLabel: null == fallbackRegionLabel ? _self.fallbackRegionLabel : fallbackRegionLabel // ignore: cast_nullable_to_non_nullable
as String,regionLabelKey: null == regionLabelKey ? _self.regionLabelKey : regionLabelKey // ignore: cast_nullable_to_non_nullable
as String,regionRequired: null == regionRequired ? _self.regionRequired : regionRequired // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
