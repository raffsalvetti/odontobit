// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'available_localization_package_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$AvailableLocalizationPackageDto {

/// Código do país do pacote (ISO 3166-1 alpha-2 ou GENERIC).
@JsonKey(name: 'country_code') String get countryCode;/// Código de moeda ISO 4217 padrão do pacote.
@JsonKey(name: 'default_currency') String get defaultCurrency;/// Locale BCP 47 padrão do pacote.
@JsonKey(name: 'default_locale') String get defaultLocale;/// Fuso horário IANA padrão do pacote.
@JsonKey(name: 'default_timezone') String get defaultTimezone;/// Indica que o pacote é incluso automaticamente em todos os planos (RN-LOC-004).
@JsonKey(name: 'included_in_plan') bool get includedInPlan;/// Indica se corresponde ao fallback global GENERIC.
@JsonKey(name: 'is_generic_fallback') bool get isGenericFallback;/// Código do módulo MOD-LOC-<ISO> ou vazio para GENERIC.
@JsonKey(name: 'module_code') String get moduleCode;/// Tags BCP 47 suportadas pelo pacote.
@JsonKey(name: 'supported_locales') List<String> get supportedLocales;
/// Create a copy of AvailableLocalizationPackageDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AvailableLocalizationPackageDtoCopyWith<AvailableLocalizationPackageDto> get copyWith => _$AvailableLocalizationPackageDtoCopyWithImpl<AvailableLocalizationPackageDto>(this as AvailableLocalizationPackageDto, _$identity);

  /// Serializes this AvailableLocalizationPackageDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AvailableLocalizationPackageDto&&(identical(other.countryCode, countryCode) || other.countryCode == countryCode)&&(identical(other.defaultCurrency, defaultCurrency) || other.defaultCurrency == defaultCurrency)&&(identical(other.defaultLocale, defaultLocale) || other.defaultLocale == defaultLocale)&&(identical(other.defaultTimezone, defaultTimezone) || other.defaultTimezone == defaultTimezone)&&(identical(other.includedInPlan, includedInPlan) || other.includedInPlan == includedInPlan)&&(identical(other.isGenericFallback, isGenericFallback) || other.isGenericFallback == isGenericFallback)&&(identical(other.moduleCode, moduleCode) || other.moduleCode == moduleCode)&&const DeepCollectionEquality().equals(other.supportedLocales, supportedLocales));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,countryCode,defaultCurrency,defaultLocale,defaultTimezone,includedInPlan,isGenericFallback,moduleCode,const DeepCollectionEquality().hash(supportedLocales));

@override
String toString() {
  return 'AvailableLocalizationPackageDto(countryCode: $countryCode, defaultCurrency: $defaultCurrency, defaultLocale: $defaultLocale, defaultTimezone: $defaultTimezone, includedInPlan: $includedInPlan, isGenericFallback: $isGenericFallback, moduleCode: $moduleCode, supportedLocales: $supportedLocales)';
}


}

/// @nodoc
abstract mixin class $AvailableLocalizationPackageDtoCopyWith<$Res>  {
  factory $AvailableLocalizationPackageDtoCopyWith(AvailableLocalizationPackageDto value, $Res Function(AvailableLocalizationPackageDto) _then) = _$AvailableLocalizationPackageDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'country_code') String countryCode,@JsonKey(name: 'default_currency') String defaultCurrency,@JsonKey(name: 'default_locale') String defaultLocale,@JsonKey(name: 'default_timezone') String defaultTimezone,@JsonKey(name: 'included_in_plan') bool includedInPlan,@JsonKey(name: 'is_generic_fallback') bool isGenericFallback,@JsonKey(name: 'module_code') String moduleCode,@JsonKey(name: 'supported_locales') List<String> supportedLocales
});




}
/// @nodoc
class _$AvailableLocalizationPackageDtoCopyWithImpl<$Res>
    implements $AvailableLocalizationPackageDtoCopyWith<$Res> {
  _$AvailableLocalizationPackageDtoCopyWithImpl(this._self, this._then);

  final AvailableLocalizationPackageDto _self;
  final $Res Function(AvailableLocalizationPackageDto) _then;

/// Create a copy of AvailableLocalizationPackageDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? countryCode = null,Object? defaultCurrency = null,Object? defaultLocale = null,Object? defaultTimezone = null,Object? includedInPlan = null,Object? isGenericFallback = null,Object? moduleCode = null,Object? supportedLocales = null,}) {
  return _then(_self.copyWith(
countryCode: null == countryCode ? _self.countryCode : countryCode // ignore: cast_nullable_to_non_nullable
as String,defaultCurrency: null == defaultCurrency ? _self.defaultCurrency : defaultCurrency // ignore: cast_nullable_to_non_nullable
as String,defaultLocale: null == defaultLocale ? _self.defaultLocale : defaultLocale // ignore: cast_nullable_to_non_nullable
as String,defaultTimezone: null == defaultTimezone ? _self.defaultTimezone : defaultTimezone // ignore: cast_nullable_to_non_nullable
as String,includedInPlan: null == includedInPlan ? _self.includedInPlan : includedInPlan // ignore: cast_nullable_to_non_nullable
as bool,isGenericFallback: null == isGenericFallback ? _self.isGenericFallback : isGenericFallback // ignore: cast_nullable_to_non_nullable
as bool,moduleCode: null == moduleCode ? _self.moduleCode : moduleCode // ignore: cast_nullable_to_non_nullable
as String,supportedLocales: null == supportedLocales ? _self.supportedLocales : supportedLocales // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

}


/// Adds pattern-matching-related methods to [AvailableLocalizationPackageDto].
extension AvailableLocalizationPackageDtoPatterns on AvailableLocalizationPackageDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AvailableLocalizationPackageDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AvailableLocalizationPackageDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AvailableLocalizationPackageDto value)  $default,){
final _that = this;
switch (_that) {
case _AvailableLocalizationPackageDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AvailableLocalizationPackageDto value)?  $default,){
final _that = this;
switch (_that) {
case _AvailableLocalizationPackageDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'country_code')  String countryCode, @JsonKey(name: 'default_currency')  String defaultCurrency, @JsonKey(name: 'default_locale')  String defaultLocale, @JsonKey(name: 'default_timezone')  String defaultTimezone, @JsonKey(name: 'included_in_plan')  bool includedInPlan, @JsonKey(name: 'is_generic_fallback')  bool isGenericFallback, @JsonKey(name: 'module_code')  String moduleCode, @JsonKey(name: 'supported_locales')  List<String> supportedLocales)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AvailableLocalizationPackageDto() when $default != null:
return $default(_that.countryCode,_that.defaultCurrency,_that.defaultLocale,_that.defaultTimezone,_that.includedInPlan,_that.isGenericFallback,_that.moduleCode,_that.supportedLocales);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'country_code')  String countryCode, @JsonKey(name: 'default_currency')  String defaultCurrency, @JsonKey(name: 'default_locale')  String defaultLocale, @JsonKey(name: 'default_timezone')  String defaultTimezone, @JsonKey(name: 'included_in_plan')  bool includedInPlan, @JsonKey(name: 'is_generic_fallback')  bool isGenericFallback, @JsonKey(name: 'module_code')  String moduleCode, @JsonKey(name: 'supported_locales')  List<String> supportedLocales)  $default,) {final _that = this;
switch (_that) {
case _AvailableLocalizationPackageDto():
return $default(_that.countryCode,_that.defaultCurrency,_that.defaultLocale,_that.defaultTimezone,_that.includedInPlan,_that.isGenericFallback,_that.moduleCode,_that.supportedLocales);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'country_code')  String countryCode, @JsonKey(name: 'default_currency')  String defaultCurrency, @JsonKey(name: 'default_locale')  String defaultLocale, @JsonKey(name: 'default_timezone')  String defaultTimezone, @JsonKey(name: 'included_in_plan')  bool includedInPlan, @JsonKey(name: 'is_generic_fallback')  bool isGenericFallback, @JsonKey(name: 'module_code')  String moduleCode, @JsonKey(name: 'supported_locales')  List<String> supportedLocales)?  $default,) {final _that = this;
switch (_that) {
case _AvailableLocalizationPackageDto() when $default != null:
return $default(_that.countryCode,_that.defaultCurrency,_that.defaultLocale,_that.defaultTimezone,_that.includedInPlan,_that.isGenericFallback,_that.moduleCode,_that.supportedLocales);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AvailableLocalizationPackageDto implements AvailableLocalizationPackageDto {
  const _AvailableLocalizationPackageDto({@JsonKey(name: 'country_code') required this.countryCode, @JsonKey(name: 'default_currency') required this.defaultCurrency, @JsonKey(name: 'default_locale') required this.defaultLocale, @JsonKey(name: 'default_timezone') required this.defaultTimezone, @JsonKey(name: 'included_in_plan') required this.includedInPlan, @JsonKey(name: 'is_generic_fallback') required this.isGenericFallback, @JsonKey(name: 'module_code') required this.moduleCode, @JsonKey(name: 'supported_locales') required final  List<String> supportedLocales}): _supportedLocales = supportedLocales;
  factory _AvailableLocalizationPackageDto.fromJson(Map<String, dynamic> json) => _$AvailableLocalizationPackageDtoFromJson(json);

/// Código do país do pacote (ISO 3166-1 alpha-2 ou GENERIC).
@override@JsonKey(name: 'country_code') final  String countryCode;
/// Código de moeda ISO 4217 padrão do pacote.
@override@JsonKey(name: 'default_currency') final  String defaultCurrency;
/// Locale BCP 47 padrão do pacote.
@override@JsonKey(name: 'default_locale') final  String defaultLocale;
/// Fuso horário IANA padrão do pacote.
@override@JsonKey(name: 'default_timezone') final  String defaultTimezone;
/// Indica que o pacote é incluso automaticamente em todos os planos (RN-LOC-004).
@override@JsonKey(name: 'included_in_plan') final  bool includedInPlan;
/// Indica se corresponde ao fallback global GENERIC.
@override@JsonKey(name: 'is_generic_fallback') final  bool isGenericFallback;
/// Código do módulo MOD-LOC-<ISO> ou vazio para GENERIC.
@override@JsonKey(name: 'module_code') final  String moduleCode;
/// Tags BCP 47 suportadas pelo pacote.
 final  List<String> _supportedLocales;
/// Tags BCP 47 suportadas pelo pacote.
@override@JsonKey(name: 'supported_locales') List<String> get supportedLocales {
  if (_supportedLocales is EqualUnmodifiableListView) return _supportedLocales;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_supportedLocales);
}


/// Create a copy of AvailableLocalizationPackageDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AvailableLocalizationPackageDtoCopyWith<_AvailableLocalizationPackageDto> get copyWith => __$AvailableLocalizationPackageDtoCopyWithImpl<_AvailableLocalizationPackageDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AvailableLocalizationPackageDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AvailableLocalizationPackageDto&&(identical(other.countryCode, countryCode) || other.countryCode == countryCode)&&(identical(other.defaultCurrency, defaultCurrency) || other.defaultCurrency == defaultCurrency)&&(identical(other.defaultLocale, defaultLocale) || other.defaultLocale == defaultLocale)&&(identical(other.defaultTimezone, defaultTimezone) || other.defaultTimezone == defaultTimezone)&&(identical(other.includedInPlan, includedInPlan) || other.includedInPlan == includedInPlan)&&(identical(other.isGenericFallback, isGenericFallback) || other.isGenericFallback == isGenericFallback)&&(identical(other.moduleCode, moduleCode) || other.moduleCode == moduleCode)&&const DeepCollectionEquality().equals(other._supportedLocales, _supportedLocales));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,countryCode,defaultCurrency,defaultLocale,defaultTimezone,includedInPlan,isGenericFallback,moduleCode,const DeepCollectionEquality().hash(_supportedLocales));

@override
String toString() {
  return 'AvailableLocalizationPackageDto(countryCode: $countryCode, defaultCurrency: $defaultCurrency, defaultLocale: $defaultLocale, defaultTimezone: $defaultTimezone, includedInPlan: $includedInPlan, isGenericFallback: $isGenericFallback, moduleCode: $moduleCode, supportedLocales: $supportedLocales)';
}


}

/// @nodoc
abstract mixin class _$AvailableLocalizationPackageDtoCopyWith<$Res> implements $AvailableLocalizationPackageDtoCopyWith<$Res> {
  factory _$AvailableLocalizationPackageDtoCopyWith(_AvailableLocalizationPackageDto value, $Res Function(_AvailableLocalizationPackageDto) _then) = __$AvailableLocalizationPackageDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'country_code') String countryCode,@JsonKey(name: 'default_currency') String defaultCurrency,@JsonKey(name: 'default_locale') String defaultLocale,@JsonKey(name: 'default_timezone') String defaultTimezone,@JsonKey(name: 'included_in_plan') bool includedInPlan,@JsonKey(name: 'is_generic_fallback') bool isGenericFallback,@JsonKey(name: 'module_code') String moduleCode,@JsonKey(name: 'supported_locales') List<String> supportedLocales
});




}
/// @nodoc
class __$AvailableLocalizationPackageDtoCopyWithImpl<$Res>
    implements _$AvailableLocalizationPackageDtoCopyWith<$Res> {
  __$AvailableLocalizationPackageDtoCopyWithImpl(this._self, this._then);

  final _AvailableLocalizationPackageDto _self;
  final $Res Function(_AvailableLocalizationPackageDto) _then;

/// Create a copy of AvailableLocalizationPackageDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? countryCode = null,Object? defaultCurrency = null,Object? defaultLocale = null,Object? defaultTimezone = null,Object? includedInPlan = null,Object? isGenericFallback = null,Object? moduleCode = null,Object? supportedLocales = null,}) {
  return _then(_AvailableLocalizationPackageDto(
countryCode: null == countryCode ? _self.countryCode : countryCode // ignore: cast_nullable_to_non_nullable
as String,defaultCurrency: null == defaultCurrency ? _self.defaultCurrency : defaultCurrency // ignore: cast_nullable_to_non_nullable
as String,defaultLocale: null == defaultLocale ? _self.defaultLocale : defaultLocale // ignore: cast_nullable_to_non_nullable
as String,defaultTimezone: null == defaultTimezone ? _self.defaultTimezone : defaultTimezone // ignore: cast_nullable_to_non_nullable
as String,includedInPlan: null == includedInPlan ? _self.includedInPlan : includedInPlan // ignore: cast_nullable_to_non_nullable
as bool,isGenericFallback: null == isGenericFallback ? _self.isGenericFallback : isGenericFallback // ignore: cast_nullable_to_non_nullable
as bool,moduleCode: null == moduleCode ? _self.moduleCode : moduleCode // ignore: cast_nullable_to_non_nullable
as String,supportedLocales: null == supportedLocales ? _self._supportedLocales : supportedLocales // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}


}

// dart format on
