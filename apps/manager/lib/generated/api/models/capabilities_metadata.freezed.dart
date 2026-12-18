// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'capabilities_metadata.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CapabilitiesMetadata {

/// Indica se o pacote implementa ControlledPrescriptionProvider.
@JsonKey(name: 'controlled_prescription') bool get controlledPrescription;/// Indica se o pacote implementa PostalLookupProvider.
@JsonKey(name: 'postal_lookup') bool get postalLookup;/// Catálogos oficiais de procedimentos suportados (ex.: TUSS).
@JsonKey(name: 'reference_catalog_systems') List<String> get referenceCatalogSystems;/// Códigos de exportações fiscais derivados de TaxExportProvider.
@JsonKey(name: 'tax_exports') List<String> get taxExports;
/// Create a copy of CapabilitiesMetadata
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CapabilitiesMetadataCopyWith<CapabilitiesMetadata> get copyWith => _$CapabilitiesMetadataCopyWithImpl<CapabilitiesMetadata>(this as CapabilitiesMetadata, _$identity);

  /// Serializes this CapabilitiesMetadata to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CapabilitiesMetadata&&(identical(other.controlledPrescription, controlledPrescription) || other.controlledPrescription == controlledPrescription)&&(identical(other.postalLookup, postalLookup) || other.postalLookup == postalLookup)&&const DeepCollectionEquality().equals(other.referenceCatalogSystems, referenceCatalogSystems)&&const DeepCollectionEquality().equals(other.taxExports, taxExports));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,controlledPrescription,postalLookup,const DeepCollectionEquality().hash(referenceCatalogSystems),const DeepCollectionEquality().hash(taxExports));

@override
String toString() {
  return 'CapabilitiesMetadata(controlledPrescription: $controlledPrescription, postalLookup: $postalLookup, referenceCatalogSystems: $referenceCatalogSystems, taxExports: $taxExports)';
}


}

/// @nodoc
abstract mixin class $CapabilitiesMetadataCopyWith<$Res>  {
  factory $CapabilitiesMetadataCopyWith(CapabilitiesMetadata value, $Res Function(CapabilitiesMetadata) _then) = _$CapabilitiesMetadataCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'controlled_prescription') bool controlledPrescription,@JsonKey(name: 'postal_lookup') bool postalLookup,@JsonKey(name: 'reference_catalog_systems') List<String> referenceCatalogSystems,@JsonKey(name: 'tax_exports') List<String> taxExports
});




}
/// @nodoc
class _$CapabilitiesMetadataCopyWithImpl<$Res>
    implements $CapabilitiesMetadataCopyWith<$Res> {
  _$CapabilitiesMetadataCopyWithImpl(this._self, this._then);

  final CapabilitiesMetadata _self;
  final $Res Function(CapabilitiesMetadata) _then;

/// Create a copy of CapabilitiesMetadata
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? controlledPrescription = null,Object? postalLookup = null,Object? referenceCatalogSystems = null,Object? taxExports = null,}) {
  return _then(_self.copyWith(
controlledPrescription: null == controlledPrescription ? _self.controlledPrescription : controlledPrescription // ignore: cast_nullable_to_non_nullable
as bool,postalLookup: null == postalLookup ? _self.postalLookup : postalLookup // ignore: cast_nullable_to_non_nullable
as bool,referenceCatalogSystems: null == referenceCatalogSystems ? _self.referenceCatalogSystems : referenceCatalogSystems // ignore: cast_nullable_to_non_nullable
as List<String>,taxExports: null == taxExports ? _self.taxExports : taxExports // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

}


/// Adds pattern-matching-related methods to [CapabilitiesMetadata].
extension CapabilitiesMetadataPatterns on CapabilitiesMetadata {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CapabilitiesMetadata value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CapabilitiesMetadata() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CapabilitiesMetadata value)  $default,){
final _that = this;
switch (_that) {
case _CapabilitiesMetadata():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CapabilitiesMetadata value)?  $default,){
final _that = this;
switch (_that) {
case _CapabilitiesMetadata() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'controlled_prescription')  bool controlledPrescription, @JsonKey(name: 'postal_lookup')  bool postalLookup, @JsonKey(name: 'reference_catalog_systems')  List<String> referenceCatalogSystems, @JsonKey(name: 'tax_exports')  List<String> taxExports)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CapabilitiesMetadata() when $default != null:
return $default(_that.controlledPrescription,_that.postalLookup,_that.referenceCatalogSystems,_that.taxExports);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'controlled_prescription')  bool controlledPrescription, @JsonKey(name: 'postal_lookup')  bool postalLookup, @JsonKey(name: 'reference_catalog_systems')  List<String> referenceCatalogSystems, @JsonKey(name: 'tax_exports')  List<String> taxExports)  $default,) {final _that = this;
switch (_that) {
case _CapabilitiesMetadata():
return $default(_that.controlledPrescription,_that.postalLookup,_that.referenceCatalogSystems,_that.taxExports);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'controlled_prescription')  bool controlledPrescription, @JsonKey(name: 'postal_lookup')  bool postalLookup, @JsonKey(name: 'reference_catalog_systems')  List<String> referenceCatalogSystems, @JsonKey(name: 'tax_exports')  List<String> taxExports)?  $default,) {final _that = this;
switch (_that) {
case _CapabilitiesMetadata() when $default != null:
return $default(_that.controlledPrescription,_that.postalLookup,_that.referenceCatalogSystems,_that.taxExports);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CapabilitiesMetadata implements CapabilitiesMetadata {
  const _CapabilitiesMetadata({@JsonKey(name: 'controlled_prescription') required this.controlledPrescription, @JsonKey(name: 'postal_lookup') required this.postalLookup, @JsonKey(name: 'reference_catalog_systems') required final  List<String> referenceCatalogSystems, @JsonKey(name: 'tax_exports') required final  List<String> taxExports}): _referenceCatalogSystems = referenceCatalogSystems,_taxExports = taxExports;
  factory _CapabilitiesMetadata.fromJson(Map<String, dynamic> json) => _$CapabilitiesMetadataFromJson(json);

/// Indica se o pacote implementa ControlledPrescriptionProvider.
@override@JsonKey(name: 'controlled_prescription') final  bool controlledPrescription;
/// Indica se o pacote implementa PostalLookupProvider.
@override@JsonKey(name: 'postal_lookup') final  bool postalLookup;
/// Catálogos oficiais de procedimentos suportados (ex.: TUSS).
 final  List<String> _referenceCatalogSystems;
/// Catálogos oficiais de procedimentos suportados (ex.: TUSS).
@override@JsonKey(name: 'reference_catalog_systems') List<String> get referenceCatalogSystems {
  if (_referenceCatalogSystems is EqualUnmodifiableListView) return _referenceCatalogSystems;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_referenceCatalogSystems);
}

/// Códigos de exportações fiscais derivados de TaxExportProvider.
 final  List<String> _taxExports;
/// Códigos de exportações fiscais derivados de TaxExportProvider.
@override@JsonKey(name: 'tax_exports') List<String> get taxExports {
  if (_taxExports is EqualUnmodifiableListView) return _taxExports;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_taxExports);
}


/// Create a copy of CapabilitiesMetadata
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CapabilitiesMetadataCopyWith<_CapabilitiesMetadata> get copyWith => __$CapabilitiesMetadataCopyWithImpl<_CapabilitiesMetadata>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CapabilitiesMetadataToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CapabilitiesMetadata&&(identical(other.controlledPrescription, controlledPrescription) || other.controlledPrescription == controlledPrescription)&&(identical(other.postalLookup, postalLookup) || other.postalLookup == postalLookup)&&const DeepCollectionEquality().equals(other._referenceCatalogSystems, _referenceCatalogSystems)&&const DeepCollectionEquality().equals(other._taxExports, _taxExports));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,controlledPrescription,postalLookup,const DeepCollectionEquality().hash(_referenceCatalogSystems),const DeepCollectionEquality().hash(_taxExports));

@override
String toString() {
  return 'CapabilitiesMetadata(controlledPrescription: $controlledPrescription, postalLookup: $postalLookup, referenceCatalogSystems: $referenceCatalogSystems, taxExports: $taxExports)';
}


}

/// @nodoc
abstract mixin class _$CapabilitiesMetadataCopyWith<$Res> implements $CapabilitiesMetadataCopyWith<$Res> {
  factory _$CapabilitiesMetadataCopyWith(_CapabilitiesMetadata value, $Res Function(_CapabilitiesMetadata) _then) = __$CapabilitiesMetadataCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'controlled_prescription') bool controlledPrescription,@JsonKey(name: 'postal_lookup') bool postalLookup,@JsonKey(name: 'reference_catalog_systems') List<String> referenceCatalogSystems,@JsonKey(name: 'tax_exports') List<String> taxExports
});




}
/// @nodoc
class __$CapabilitiesMetadataCopyWithImpl<$Res>
    implements _$CapabilitiesMetadataCopyWith<$Res> {
  __$CapabilitiesMetadataCopyWithImpl(this._self, this._then);

  final _CapabilitiesMetadata _self;
  final $Res Function(_CapabilitiesMetadata) _then;

/// Create a copy of CapabilitiesMetadata
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? controlledPrescription = null,Object? postalLookup = null,Object? referenceCatalogSystems = null,Object? taxExports = null,}) {
  return _then(_CapabilitiesMetadata(
controlledPrescription: null == controlledPrescription ? _self.controlledPrescription : controlledPrescription // ignore: cast_nullable_to_non_nullable
as bool,postalLookup: null == postalLookup ? _self.postalLookup : postalLookup // ignore: cast_nullable_to_non_nullable
as bool,referenceCatalogSystems: null == referenceCatalogSystems ? _self._referenceCatalogSystems : referenceCatalogSystems // ignore: cast_nullable_to_non_nullable
as List<String>,taxExports: null == taxExports ? _self._taxExports : taxExports // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}


}

// dart format on
