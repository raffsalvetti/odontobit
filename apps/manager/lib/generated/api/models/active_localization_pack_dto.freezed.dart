// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'active_localization_pack_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ActiveLocalizationPackDto {

/// Código do país do pacote ativo (ISO 3166-1 alpha-2 ou GENERIC).
@JsonKey(name: 'country_code') String get countryCode;/// Indica se a unidade está operando sob o fallback GENERIC.
@JsonKey(name: 'is_generic_fallback') bool get isGenericFallback;/// Código do módulo MOD-LOC-<ISO> ou vazio quando GENERIC.
@JsonKey(name: 'module_code') String get moduleCode;
/// Create a copy of ActiveLocalizationPackDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ActiveLocalizationPackDtoCopyWith<ActiveLocalizationPackDto> get copyWith => _$ActiveLocalizationPackDtoCopyWithImpl<ActiveLocalizationPackDto>(this as ActiveLocalizationPackDto, _$identity);

  /// Serializes this ActiveLocalizationPackDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ActiveLocalizationPackDto&&(identical(other.countryCode, countryCode) || other.countryCode == countryCode)&&(identical(other.isGenericFallback, isGenericFallback) || other.isGenericFallback == isGenericFallback)&&(identical(other.moduleCode, moduleCode) || other.moduleCode == moduleCode));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,countryCode,isGenericFallback,moduleCode);

@override
String toString() {
  return 'ActiveLocalizationPackDto(countryCode: $countryCode, isGenericFallback: $isGenericFallback, moduleCode: $moduleCode)';
}


}

/// @nodoc
abstract mixin class $ActiveLocalizationPackDtoCopyWith<$Res>  {
  factory $ActiveLocalizationPackDtoCopyWith(ActiveLocalizationPackDto value, $Res Function(ActiveLocalizationPackDto) _then) = _$ActiveLocalizationPackDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'country_code') String countryCode,@JsonKey(name: 'is_generic_fallback') bool isGenericFallback,@JsonKey(name: 'module_code') String moduleCode
});




}
/// @nodoc
class _$ActiveLocalizationPackDtoCopyWithImpl<$Res>
    implements $ActiveLocalizationPackDtoCopyWith<$Res> {
  _$ActiveLocalizationPackDtoCopyWithImpl(this._self, this._then);

  final ActiveLocalizationPackDto _self;
  final $Res Function(ActiveLocalizationPackDto) _then;

/// Create a copy of ActiveLocalizationPackDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? countryCode = null,Object? isGenericFallback = null,Object? moduleCode = null,}) {
  return _then(_self.copyWith(
countryCode: null == countryCode ? _self.countryCode : countryCode // ignore: cast_nullable_to_non_nullable
as String,isGenericFallback: null == isGenericFallback ? _self.isGenericFallback : isGenericFallback // ignore: cast_nullable_to_non_nullable
as bool,moduleCode: null == moduleCode ? _self.moduleCode : moduleCode // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [ActiveLocalizationPackDto].
extension ActiveLocalizationPackDtoPatterns on ActiveLocalizationPackDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ActiveLocalizationPackDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ActiveLocalizationPackDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ActiveLocalizationPackDto value)  $default,){
final _that = this;
switch (_that) {
case _ActiveLocalizationPackDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ActiveLocalizationPackDto value)?  $default,){
final _that = this;
switch (_that) {
case _ActiveLocalizationPackDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'country_code')  String countryCode, @JsonKey(name: 'is_generic_fallback')  bool isGenericFallback, @JsonKey(name: 'module_code')  String moduleCode)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ActiveLocalizationPackDto() when $default != null:
return $default(_that.countryCode,_that.isGenericFallback,_that.moduleCode);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'country_code')  String countryCode, @JsonKey(name: 'is_generic_fallback')  bool isGenericFallback, @JsonKey(name: 'module_code')  String moduleCode)  $default,) {final _that = this;
switch (_that) {
case _ActiveLocalizationPackDto():
return $default(_that.countryCode,_that.isGenericFallback,_that.moduleCode);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'country_code')  String countryCode, @JsonKey(name: 'is_generic_fallback')  bool isGenericFallback, @JsonKey(name: 'module_code')  String moduleCode)?  $default,) {final _that = this;
switch (_that) {
case _ActiveLocalizationPackDto() when $default != null:
return $default(_that.countryCode,_that.isGenericFallback,_that.moduleCode);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ActiveLocalizationPackDto implements ActiveLocalizationPackDto {
  const _ActiveLocalizationPackDto({@JsonKey(name: 'country_code') required this.countryCode, @JsonKey(name: 'is_generic_fallback') required this.isGenericFallback, @JsonKey(name: 'module_code') required this.moduleCode});
  factory _ActiveLocalizationPackDto.fromJson(Map<String, dynamic> json) => _$ActiveLocalizationPackDtoFromJson(json);

/// Código do país do pacote ativo (ISO 3166-1 alpha-2 ou GENERIC).
@override@JsonKey(name: 'country_code') final  String countryCode;
/// Indica se a unidade está operando sob o fallback GENERIC.
@override@JsonKey(name: 'is_generic_fallback') final  bool isGenericFallback;
/// Código do módulo MOD-LOC-<ISO> ou vazio quando GENERIC.
@override@JsonKey(name: 'module_code') final  String moduleCode;

/// Create a copy of ActiveLocalizationPackDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ActiveLocalizationPackDtoCopyWith<_ActiveLocalizationPackDto> get copyWith => __$ActiveLocalizationPackDtoCopyWithImpl<_ActiveLocalizationPackDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ActiveLocalizationPackDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ActiveLocalizationPackDto&&(identical(other.countryCode, countryCode) || other.countryCode == countryCode)&&(identical(other.isGenericFallback, isGenericFallback) || other.isGenericFallback == isGenericFallback)&&(identical(other.moduleCode, moduleCode) || other.moduleCode == moduleCode));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,countryCode,isGenericFallback,moduleCode);

@override
String toString() {
  return 'ActiveLocalizationPackDto(countryCode: $countryCode, isGenericFallback: $isGenericFallback, moduleCode: $moduleCode)';
}


}

/// @nodoc
abstract mixin class _$ActiveLocalizationPackDtoCopyWith<$Res> implements $ActiveLocalizationPackDtoCopyWith<$Res> {
  factory _$ActiveLocalizationPackDtoCopyWith(_ActiveLocalizationPackDto value, $Res Function(_ActiveLocalizationPackDto) _then) = __$ActiveLocalizationPackDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'country_code') String countryCode,@JsonKey(name: 'is_generic_fallback') bool isGenericFallback,@JsonKey(name: 'module_code') String moduleCode
});




}
/// @nodoc
class __$ActiveLocalizationPackDtoCopyWithImpl<$Res>
    implements _$ActiveLocalizationPackDtoCopyWith<$Res> {
  __$ActiveLocalizationPackDtoCopyWithImpl(this._self, this._then);

  final _ActiveLocalizationPackDto _self;
  final $Res Function(_ActiveLocalizationPackDto) _then;

/// Create a copy of ActiveLocalizationPackDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? countryCode = null,Object? isGenericFallback = null,Object? moduleCode = null,}) {
  return _then(_ActiveLocalizationPackDto(
countryCode: null == countryCode ? _self.countryCode : countryCode // ignore: cast_nullable_to_non_nullable
as String,isGenericFallback: null == isGenericFallback ? _self.isGenericFallback : isGenericFallback // ignore: cast_nullable_to_non_nullable
as bool,moduleCode: null == moduleCode ? _self.moduleCode : moduleCode // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
