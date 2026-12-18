// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'module_entitlement_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ModuleEntitlementDto {

/// Código canônico do módulo (ex.: MOD-CORE, MOD-FIN, MOD-LOC-<ISO>).
 String get code;/// Indica se o módulo está habilitado comercialmente na assinatura.
@JsonKey(name: 'contracted_enabled') bool get contractedEnabled;/// Dependências obrigatórias diretas do módulo (RF-MOD-002).
 List<String> get dependencies;/// Estado efetivo (contracted_enabled AND operational_enabled e vigente).
@JsonKey(name: 'effective_enabled') bool get effectiveEnabled;/// Indica se o módulo faz parte da base obrigatória imutável.
@JsonKey(name: 'is_base') bool get isBase;/// Indica se o módulo está operacionalmente visível para a clínica.
@JsonKey(name: 'operational_enabled') bool get operationalEnabled;/// Limites específicos adicionais configurados para o módulo.
@JsonKey(name: 'limits_json') Map<String, dynamic>? get limitsJson;/// Data limite opcional de vigência ou trial do módulo.
@JsonKey(name: 'valid_until') DateTime? get validUntil;
/// Create a copy of ModuleEntitlementDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ModuleEntitlementDtoCopyWith<ModuleEntitlementDto> get copyWith => _$ModuleEntitlementDtoCopyWithImpl<ModuleEntitlementDto>(this as ModuleEntitlementDto, _$identity);

  /// Serializes this ModuleEntitlementDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ModuleEntitlementDto&&(identical(other.code, code) || other.code == code)&&(identical(other.contractedEnabled, contractedEnabled) || other.contractedEnabled == contractedEnabled)&&const DeepCollectionEquality().equals(other.dependencies, dependencies)&&(identical(other.effectiveEnabled, effectiveEnabled) || other.effectiveEnabled == effectiveEnabled)&&(identical(other.isBase, isBase) || other.isBase == isBase)&&(identical(other.operationalEnabled, operationalEnabled) || other.operationalEnabled == operationalEnabled)&&const DeepCollectionEquality().equals(other.limitsJson, limitsJson)&&(identical(other.validUntil, validUntil) || other.validUntil == validUntil));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,code,contractedEnabled,const DeepCollectionEquality().hash(dependencies),effectiveEnabled,isBase,operationalEnabled,const DeepCollectionEquality().hash(limitsJson),validUntil);

@override
String toString() {
  return 'ModuleEntitlementDto(code: $code, contractedEnabled: $contractedEnabled, dependencies: $dependencies, effectiveEnabled: $effectiveEnabled, isBase: $isBase, operationalEnabled: $operationalEnabled, limitsJson: $limitsJson, validUntil: $validUntil)';
}


}

/// @nodoc
abstract mixin class $ModuleEntitlementDtoCopyWith<$Res>  {
  factory $ModuleEntitlementDtoCopyWith(ModuleEntitlementDto value, $Res Function(ModuleEntitlementDto) _then) = _$ModuleEntitlementDtoCopyWithImpl;
@useResult
$Res call({
 String code,@JsonKey(name: 'contracted_enabled') bool contractedEnabled, List<String> dependencies,@JsonKey(name: 'effective_enabled') bool effectiveEnabled,@JsonKey(name: 'is_base') bool isBase,@JsonKey(name: 'operational_enabled') bool operationalEnabled,@JsonKey(name: 'limits_json') Map<String, dynamic>? limitsJson,@JsonKey(name: 'valid_until') DateTime? validUntil
});




}
/// @nodoc
class _$ModuleEntitlementDtoCopyWithImpl<$Res>
    implements $ModuleEntitlementDtoCopyWith<$Res> {
  _$ModuleEntitlementDtoCopyWithImpl(this._self, this._then);

  final ModuleEntitlementDto _self;
  final $Res Function(ModuleEntitlementDto) _then;

/// Create a copy of ModuleEntitlementDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? code = null,Object? contractedEnabled = null,Object? dependencies = null,Object? effectiveEnabled = null,Object? isBase = null,Object? operationalEnabled = null,Object? limitsJson = freezed,Object? validUntil = freezed,}) {
  return _then(_self.copyWith(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,contractedEnabled: null == contractedEnabled ? _self.contractedEnabled : contractedEnabled // ignore: cast_nullable_to_non_nullable
as bool,dependencies: null == dependencies ? _self.dependencies : dependencies // ignore: cast_nullable_to_non_nullable
as List<String>,effectiveEnabled: null == effectiveEnabled ? _self.effectiveEnabled : effectiveEnabled // ignore: cast_nullable_to_non_nullable
as bool,isBase: null == isBase ? _self.isBase : isBase // ignore: cast_nullable_to_non_nullable
as bool,operationalEnabled: null == operationalEnabled ? _self.operationalEnabled : operationalEnabled // ignore: cast_nullable_to_non_nullable
as bool,limitsJson: freezed == limitsJson ? _self.limitsJson : limitsJson // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,validUntil: freezed == validUntil ? _self.validUntil : validUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [ModuleEntitlementDto].
extension ModuleEntitlementDtoPatterns on ModuleEntitlementDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ModuleEntitlementDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ModuleEntitlementDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ModuleEntitlementDto value)  $default,){
final _that = this;
switch (_that) {
case _ModuleEntitlementDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ModuleEntitlementDto value)?  $default,){
final _that = this;
switch (_that) {
case _ModuleEntitlementDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String code, @JsonKey(name: 'contracted_enabled')  bool contractedEnabled,  List<String> dependencies, @JsonKey(name: 'effective_enabled')  bool effectiveEnabled, @JsonKey(name: 'is_base')  bool isBase, @JsonKey(name: 'operational_enabled')  bool operationalEnabled, @JsonKey(name: 'limits_json')  Map<String, dynamic>? limitsJson, @JsonKey(name: 'valid_until')  DateTime? validUntil)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ModuleEntitlementDto() when $default != null:
return $default(_that.code,_that.contractedEnabled,_that.dependencies,_that.effectiveEnabled,_that.isBase,_that.operationalEnabled,_that.limitsJson,_that.validUntil);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String code, @JsonKey(name: 'contracted_enabled')  bool contractedEnabled,  List<String> dependencies, @JsonKey(name: 'effective_enabled')  bool effectiveEnabled, @JsonKey(name: 'is_base')  bool isBase, @JsonKey(name: 'operational_enabled')  bool operationalEnabled, @JsonKey(name: 'limits_json')  Map<String, dynamic>? limitsJson, @JsonKey(name: 'valid_until')  DateTime? validUntil)  $default,) {final _that = this;
switch (_that) {
case _ModuleEntitlementDto():
return $default(_that.code,_that.contractedEnabled,_that.dependencies,_that.effectiveEnabled,_that.isBase,_that.operationalEnabled,_that.limitsJson,_that.validUntil);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String code, @JsonKey(name: 'contracted_enabled')  bool contractedEnabled,  List<String> dependencies, @JsonKey(name: 'effective_enabled')  bool effectiveEnabled, @JsonKey(name: 'is_base')  bool isBase, @JsonKey(name: 'operational_enabled')  bool operationalEnabled, @JsonKey(name: 'limits_json')  Map<String, dynamic>? limitsJson, @JsonKey(name: 'valid_until')  DateTime? validUntil)?  $default,) {final _that = this;
switch (_that) {
case _ModuleEntitlementDto() when $default != null:
return $default(_that.code,_that.contractedEnabled,_that.dependencies,_that.effectiveEnabled,_that.isBase,_that.operationalEnabled,_that.limitsJson,_that.validUntil);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ModuleEntitlementDto implements ModuleEntitlementDto {
  const _ModuleEntitlementDto({required this.code, @JsonKey(name: 'contracted_enabled') required this.contractedEnabled, required final  List<String> dependencies, @JsonKey(name: 'effective_enabled') required this.effectiveEnabled, @JsonKey(name: 'is_base') required this.isBase, @JsonKey(name: 'operational_enabled') required this.operationalEnabled, @JsonKey(name: 'limits_json') final  Map<String, dynamic>? limitsJson, @JsonKey(name: 'valid_until') this.validUntil}): _dependencies = dependencies,_limitsJson = limitsJson;
  factory _ModuleEntitlementDto.fromJson(Map<String, dynamic> json) => _$ModuleEntitlementDtoFromJson(json);

/// Código canônico do módulo (ex.: MOD-CORE, MOD-FIN, MOD-LOC-<ISO>).
@override final  String code;
/// Indica se o módulo está habilitado comercialmente na assinatura.
@override@JsonKey(name: 'contracted_enabled') final  bool contractedEnabled;
/// Dependências obrigatórias diretas do módulo (RF-MOD-002).
 final  List<String> _dependencies;
/// Dependências obrigatórias diretas do módulo (RF-MOD-002).
@override List<String> get dependencies {
  if (_dependencies is EqualUnmodifiableListView) return _dependencies;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_dependencies);
}

/// Estado efetivo (contracted_enabled AND operational_enabled e vigente).
@override@JsonKey(name: 'effective_enabled') final  bool effectiveEnabled;
/// Indica se o módulo faz parte da base obrigatória imutável.
@override@JsonKey(name: 'is_base') final  bool isBase;
/// Indica se o módulo está operacionalmente visível para a clínica.
@override@JsonKey(name: 'operational_enabled') final  bool operationalEnabled;
/// Limites específicos adicionais configurados para o módulo.
 final  Map<String, dynamic>? _limitsJson;
/// Limites específicos adicionais configurados para o módulo.
@override@JsonKey(name: 'limits_json') Map<String, dynamic>? get limitsJson {
  final value = _limitsJson;
  if (value == null) return null;
  if (_limitsJson is EqualUnmodifiableMapView) return _limitsJson;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}

/// Data limite opcional de vigência ou trial do módulo.
@override@JsonKey(name: 'valid_until') final  DateTime? validUntil;

/// Create a copy of ModuleEntitlementDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ModuleEntitlementDtoCopyWith<_ModuleEntitlementDto> get copyWith => __$ModuleEntitlementDtoCopyWithImpl<_ModuleEntitlementDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ModuleEntitlementDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ModuleEntitlementDto&&(identical(other.code, code) || other.code == code)&&(identical(other.contractedEnabled, contractedEnabled) || other.contractedEnabled == contractedEnabled)&&const DeepCollectionEquality().equals(other._dependencies, _dependencies)&&(identical(other.effectiveEnabled, effectiveEnabled) || other.effectiveEnabled == effectiveEnabled)&&(identical(other.isBase, isBase) || other.isBase == isBase)&&(identical(other.operationalEnabled, operationalEnabled) || other.operationalEnabled == operationalEnabled)&&const DeepCollectionEquality().equals(other._limitsJson, _limitsJson)&&(identical(other.validUntil, validUntil) || other.validUntil == validUntil));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,code,contractedEnabled,const DeepCollectionEquality().hash(_dependencies),effectiveEnabled,isBase,operationalEnabled,const DeepCollectionEquality().hash(_limitsJson),validUntil);

@override
String toString() {
  return 'ModuleEntitlementDto(code: $code, contractedEnabled: $contractedEnabled, dependencies: $dependencies, effectiveEnabled: $effectiveEnabled, isBase: $isBase, operationalEnabled: $operationalEnabled, limitsJson: $limitsJson, validUntil: $validUntil)';
}


}

/// @nodoc
abstract mixin class _$ModuleEntitlementDtoCopyWith<$Res> implements $ModuleEntitlementDtoCopyWith<$Res> {
  factory _$ModuleEntitlementDtoCopyWith(_ModuleEntitlementDto value, $Res Function(_ModuleEntitlementDto) _then) = __$ModuleEntitlementDtoCopyWithImpl;
@override @useResult
$Res call({
 String code,@JsonKey(name: 'contracted_enabled') bool contractedEnabled, List<String> dependencies,@JsonKey(name: 'effective_enabled') bool effectiveEnabled,@JsonKey(name: 'is_base') bool isBase,@JsonKey(name: 'operational_enabled') bool operationalEnabled,@JsonKey(name: 'limits_json') Map<String, dynamic>? limitsJson,@JsonKey(name: 'valid_until') DateTime? validUntil
});




}
/// @nodoc
class __$ModuleEntitlementDtoCopyWithImpl<$Res>
    implements _$ModuleEntitlementDtoCopyWith<$Res> {
  __$ModuleEntitlementDtoCopyWithImpl(this._self, this._then);

  final _ModuleEntitlementDto _self;
  final $Res Function(_ModuleEntitlementDto) _then;

/// Create a copy of ModuleEntitlementDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? code = null,Object? contractedEnabled = null,Object? dependencies = null,Object? effectiveEnabled = null,Object? isBase = null,Object? operationalEnabled = null,Object? limitsJson = freezed,Object? validUntil = freezed,}) {
  return _then(_ModuleEntitlementDto(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,contractedEnabled: null == contractedEnabled ? _self.contractedEnabled : contractedEnabled // ignore: cast_nullable_to_non_nullable
as bool,dependencies: null == dependencies ? _self._dependencies : dependencies // ignore: cast_nullable_to_non_nullable
as List<String>,effectiveEnabled: null == effectiveEnabled ? _self.effectiveEnabled : effectiveEnabled // ignore: cast_nullable_to_non_nullable
as bool,isBase: null == isBase ? _self.isBase : isBase // ignore: cast_nullable_to_non_nullable
as bool,operationalEnabled: null == operationalEnabled ? _self.operationalEnabled : operationalEnabled // ignore: cast_nullable_to_non_nullable
as bool,limitsJson: freezed == limitsJson ? _self._limitsJson : limitsJson // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,validUntil: freezed == validUntil ? _self.validUntil : validUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
