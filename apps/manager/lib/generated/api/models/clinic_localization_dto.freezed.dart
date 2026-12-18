// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'clinic_localization_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ClinicLocalizationDto {

/// Identificação do CountryPack efetivamente ativo.
@JsonKey(name: 'active_pack') ActiveLocalizationPackDto get activePack;/// Pacotes de localização instalados inclusos em todos os planos.
@JsonKey(name: 'available_packages') List<AvailableLocalizationPackageDto> get availablePackages;/// Código ISO 3166-1 alpha-2 efetivo (coalesce unit/tenant).
@JsonKey(name: 'country_code') String get countryCode;/// Código de moeda ISO 4217 efetivo (coalesce unit/tenant).
@JsonKey(name: 'currency_code') String get currencyCode;/// Região imutável de residência de dados do tenant (somente leitura).
@JsonKey(name: 'data_region') String get dataRegion;/// Tag BCP 47 efetiva da interface (coalesce user/unit/tenant).
@JsonKey(name: 'effective_ui_locale') String get effectiveUiLocale;/// Tag BCP 47 efetiva da unidade/clínica (coalesce unit/tenant).
 String get locale;/// Metadados declarativos tipados do CountryPack ativo no idioma efetivo.
 ClientLocalizationMetadata get localization;/// Fuso horário IANA efetivo da unidade.
 String get timezone;/// UUID da unidade ativa resolvida via X-Unit-Id ou unidade padrão.
@JsonKey(name: 'unit_id') String get unitId;/// Tag BCP 47 preferida do usuário autenticado (null quando herda da unidade/clínica).
@JsonKey(name: 'user_preferred_locale') String? get userPreferredLocale;/// Versão otimista da unidade (units.version) para ETag e If-Match.
 int get version;/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@JsonKey(name: '\$schema') String? get schema;
/// Create a copy of ClinicLocalizationDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ClinicLocalizationDtoCopyWith<ClinicLocalizationDto> get copyWith => _$ClinicLocalizationDtoCopyWithImpl<ClinicLocalizationDto>(this as ClinicLocalizationDto, _$identity);

  /// Serializes this ClinicLocalizationDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ClinicLocalizationDto&&(identical(other.activePack, activePack) || other.activePack == activePack)&&const DeepCollectionEquality().equals(other.availablePackages, availablePackages)&&(identical(other.countryCode, countryCode) || other.countryCode == countryCode)&&(identical(other.currencyCode, currencyCode) || other.currencyCode == currencyCode)&&(identical(other.dataRegion, dataRegion) || other.dataRegion == dataRegion)&&(identical(other.effectiveUiLocale, effectiveUiLocale) || other.effectiveUiLocale == effectiveUiLocale)&&(identical(other.locale, locale) || other.locale == locale)&&(identical(other.localization, localization) || other.localization == localization)&&(identical(other.timezone, timezone) || other.timezone == timezone)&&(identical(other.unitId, unitId) || other.unitId == unitId)&&(identical(other.userPreferredLocale, userPreferredLocale) || other.userPreferredLocale == userPreferredLocale)&&(identical(other.version, version) || other.version == version)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,activePack,const DeepCollectionEquality().hash(availablePackages),countryCode,currencyCode,dataRegion,effectiveUiLocale,locale,localization,timezone,unitId,userPreferredLocale,version,schema);

@override
String toString() {
  return 'ClinicLocalizationDto(activePack: $activePack, availablePackages: $availablePackages, countryCode: $countryCode, currencyCode: $currencyCode, dataRegion: $dataRegion, effectiveUiLocale: $effectiveUiLocale, locale: $locale, localization: $localization, timezone: $timezone, unitId: $unitId, userPreferredLocale: $userPreferredLocale, version: $version, schema: $schema)';
}


}

/// @nodoc
abstract mixin class $ClinicLocalizationDtoCopyWith<$Res>  {
  factory $ClinicLocalizationDtoCopyWith(ClinicLocalizationDto value, $Res Function(ClinicLocalizationDto) _then) = _$ClinicLocalizationDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'active_pack') ActiveLocalizationPackDto activePack,@JsonKey(name: 'available_packages') List<AvailableLocalizationPackageDto> availablePackages,@JsonKey(name: 'country_code') String countryCode,@JsonKey(name: 'currency_code') String currencyCode,@JsonKey(name: 'data_region') String dataRegion,@JsonKey(name: 'effective_ui_locale') String effectiveUiLocale, String locale, ClientLocalizationMetadata localization, String timezone,@JsonKey(name: 'unit_id') String unitId,@JsonKey(name: 'user_preferred_locale') String? userPreferredLocale, int version,@JsonKey(name: '\$schema') String? schema
});


$ActiveLocalizationPackDtoCopyWith<$Res> get activePack;$ClientLocalizationMetadataCopyWith<$Res> get localization;

}
/// @nodoc
class _$ClinicLocalizationDtoCopyWithImpl<$Res>
    implements $ClinicLocalizationDtoCopyWith<$Res> {
  _$ClinicLocalizationDtoCopyWithImpl(this._self, this._then);

  final ClinicLocalizationDto _self;
  final $Res Function(ClinicLocalizationDto) _then;

/// Create a copy of ClinicLocalizationDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? activePack = null,Object? availablePackages = null,Object? countryCode = null,Object? currencyCode = null,Object? dataRegion = null,Object? effectiveUiLocale = null,Object? locale = null,Object? localization = null,Object? timezone = null,Object? unitId = null,Object? userPreferredLocale = freezed,Object? version = null,Object? schema = freezed,}) {
  return _then(_self.copyWith(
activePack: null == activePack ? _self.activePack : activePack // ignore: cast_nullable_to_non_nullable
as ActiveLocalizationPackDto,availablePackages: null == availablePackages ? _self.availablePackages : availablePackages // ignore: cast_nullable_to_non_nullable
as List<AvailableLocalizationPackageDto>,countryCode: null == countryCode ? _self.countryCode : countryCode // ignore: cast_nullable_to_non_nullable
as String,currencyCode: null == currencyCode ? _self.currencyCode : currencyCode // ignore: cast_nullable_to_non_nullable
as String,dataRegion: null == dataRegion ? _self.dataRegion : dataRegion // ignore: cast_nullable_to_non_nullable
as String,effectiveUiLocale: null == effectiveUiLocale ? _self.effectiveUiLocale : effectiveUiLocale // ignore: cast_nullable_to_non_nullable
as String,locale: null == locale ? _self.locale : locale // ignore: cast_nullable_to_non_nullable
as String,localization: null == localization ? _self.localization : localization // ignore: cast_nullable_to_non_nullable
as ClientLocalizationMetadata,timezone: null == timezone ? _self.timezone : timezone // ignore: cast_nullable_to_non_nullable
as String,unitId: null == unitId ? _self.unitId : unitId // ignore: cast_nullable_to_non_nullable
as String,userPreferredLocale: freezed == userPreferredLocale ? _self.userPreferredLocale : userPreferredLocale // ignore: cast_nullable_to_non_nullable
as String?,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of ClinicLocalizationDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ActiveLocalizationPackDtoCopyWith<$Res> get activePack {
  
  return $ActiveLocalizationPackDtoCopyWith<$Res>(_self.activePack, (value) {
    return _then(_self.copyWith(activePack: value));
  });
}/// Create a copy of ClinicLocalizationDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClientLocalizationMetadataCopyWith<$Res> get localization {
  
  return $ClientLocalizationMetadataCopyWith<$Res>(_self.localization, (value) {
    return _then(_self.copyWith(localization: value));
  });
}
}


/// Adds pattern-matching-related methods to [ClinicLocalizationDto].
extension ClinicLocalizationDtoPatterns on ClinicLocalizationDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ClinicLocalizationDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ClinicLocalizationDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ClinicLocalizationDto value)  $default,){
final _that = this;
switch (_that) {
case _ClinicLocalizationDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ClinicLocalizationDto value)?  $default,){
final _that = this;
switch (_that) {
case _ClinicLocalizationDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'active_pack')  ActiveLocalizationPackDto activePack, @JsonKey(name: 'available_packages')  List<AvailableLocalizationPackageDto> availablePackages, @JsonKey(name: 'country_code')  String countryCode, @JsonKey(name: 'currency_code')  String currencyCode, @JsonKey(name: 'data_region')  String dataRegion, @JsonKey(name: 'effective_ui_locale')  String effectiveUiLocale,  String locale,  ClientLocalizationMetadata localization,  String timezone, @JsonKey(name: 'unit_id')  String unitId, @JsonKey(name: 'user_preferred_locale')  String? userPreferredLocale,  int version, @JsonKey(name: '\$schema')  String? schema)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ClinicLocalizationDto() when $default != null:
return $default(_that.activePack,_that.availablePackages,_that.countryCode,_that.currencyCode,_that.dataRegion,_that.effectiveUiLocale,_that.locale,_that.localization,_that.timezone,_that.unitId,_that.userPreferredLocale,_that.version,_that.schema);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'active_pack')  ActiveLocalizationPackDto activePack, @JsonKey(name: 'available_packages')  List<AvailableLocalizationPackageDto> availablePackages, @JsonKey(name: 'country_code')  String countryCode, @JsonKey(name: 'currency_code')  String currencyCode, @JsonKey(name: 'data_region')  String dataRegion, @JsonKey(name: 'effective_ui_locale')  String effectiveUiLocale,  String locale,  ClientLocalizationMetadata localization,  String timezone, @JsonKey(name: 'unit_id')  String unitId, @JsonKey(name: 'user_preferred_locale')  String? userPreferredLocale,  int version, @JsonKey(name: '\$schema')  String? schema)  $default,) {final _that = this;
switch (_that) {
case _ClinicLocalizationDto():
return $default(_that.activePack,_that.availablePackages,_that.countryCode,_that.currencyCode,_that.dataRegion,_that.effectiveUiLocale,_that.locale,_that.localization,_that.timezone,_that.unitId,_that.userPreferredLocale,_that.version,_that.schema);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'active_pack')  ActiveLocalizationPackDto activePack, @JsonKey(name: 'available_packages')  List<AvailableLocalizationPackageDto> availablePackages, @JsonKey(name: 'country_code')  String countryCode, @JsonKey(name: 'currency_code')  String currencyCode, @JsonKey(name: 'data_region')  String dataRegion, @JsonKey(name: 'effective_ui_locale')  String effectiveUiLocale,  String locale,  ClientLocalizationMetadata localization,  String timezone, @JsonKey(name: 'unit_id')  String unitId, @JsonKey(name: 'user_preferred_locale')  String? userPreferredLocale,  int version, @JsonKey(name: '\$schema')  String? schema)?  $default,) {final _that = this;
switch (_that) {
case _ClinicLocalizationDto() when $default != null:
return $default(_that.activePack,_that.availablePackages,_that.countryCode,_that.currencyCode,_that.dataRegion,_that.effectiveUiLocale,_that.locale,_that.localization,_that.timezone,_that.unitId,_that.userPreferredLocale,_that.version,_that.schema);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ClinicLocalizationDto implements ClinicLocalizationDto {
  const _ClinicLocalizationDto({@JsonKey(name: 'active_pack') required this.activePack, @JsonKey(name: 'available_packages') required final  List<AvailableLocalizationPackageDto> availablePackages, @JsonKey(name: 'country_code') required this.countryCode, @JsonKey(name: 'currency_code') required this.currencyCode, @JsonKey(name: 'data_region') required this.dataRegion, @JsonKey(name: 'effective_ui_locale') required this.effectiveUiLocale, required this.locale, required this.localization, required this.timezone, @JsonKey(name: 'unit_id') required this.unitId, @JsonKey(name: 'user_preferred_locale') required this.userPreferredLocale, required this.version, @JsonKey(name: '\$schema') this.schema}): _availablePackages = availablePackages;
  factory _ClinicLocalizationDto.fromJson(Map<String, dynamic> json) => _$ClinicLocalizationDtoFromJson(json);

/// Identificação do CountryPack efetivamente ativo.
@override@JsonKey(name: 'active_pack') final  ActiveLocalizationPackDto activePack;
/// Pacotes de localização instalados inclusos em todos os planos.
 final  List<AvailableLocalizationPackageDto> _availablePackages;
/// Pacotes de localização instalados inclusos em todos os planos.
@override@JsonKey(name: 'available_packages') List<AvailableLocalizationPackageDto> get availablePackages {
  if (_availablePackages is EqualUnmodifiableListView) return _availablePackages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_availablePackages);
}

/// Código ISO 3166-1 alpha-2 efetivo (coalesce unit/tenant).
@override@JsonKey(name: 'country_code') final  String countryCode;
/// Código de moeda ISO 4217 efetivo (coalesce unit/tenant).
@override@JsonKey(name: 'currency_code') final  String currencyCode;
/// Região imutável de residência de dados do tenant (somente leitura).
@override@JsonKey(name: 'data_region') final  String dataRegion;
/// Tag BCP 47 efetiva da interface (coalesce user/unit/tenant).
@override@JsonKey(name: 'effective_ui_locale') final  String effectiveUiLocale;
/// Tag BCP 47 efetiva da unidade/clínica (coalesce unit/tenant).
@override final  String locale;
/// Metadados declarativos tipados do CountryPack ativo no idioma efetivo.
@override final  ClientLocalizationMetadata localization;
/// Fuso horário IANA efetivo da unidade.
@override final  String timezone;
/// UUID da unidade ativa resolvida via X-Unit-Id ou unidade padrão.
@override@JsonKey(name: 'unit_id') final  String unitId;
/// Tag BCP 47 preferida do usuário autenticado (null quando herda da unidade/clínica).
@override@JsonKey(name: 'user_preferred_locale') final  String? userPreferredLocale;
/// Versão otimista da unidade (units.version) para ETag e If-Match.
@override final  int version;
/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@override@JsonKey(name: '\$schema') final  String? schema;

/// Create a copy of ClinicLocalizationDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ClinicLocalizationDtoCopyWith<_ClinicLocalizationDto> get copyWith => __$ClinicLocalizationDtoCopyWithImpl<_ClinicLocalizationDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ClinicLocalizationDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ClinicLocalizationDto&&(identical(other.activePack, activePack) || other.activePack == activePack)&&const DeepCollectionEquality().equals(other._availablePackages, _availablePackages)&&(identical(other.countryCode, countryCode) || other.countryCode == countryCode)&&(identical(other.currencyCode, currencyCode) || other.currencyCode == currencyCode)&&(identical(other.dataRegion, dataRegion) || other.dataRegion == dataRegion)&&(identical(other.effectiveUiLocale, effectiveUiLocale) || other.effectiveUiLocale == effectiveUiLocale)&&(identical(other.locale, locale) || other.locale == locale)&&(identical(other.localization, localization) || other.localization == localization)&&(identical(other.timezone, timezone) || other.timezone == timezone)&&(identical(other.unitId, unitId) || other.unitId == unitId)&&(identical(other.userPreferredLocale, userPreferredLocale) || other.userPreferredLocale == userPreferredLocale)&&(identical(other.version, version) || other.version == version)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,activePack,const DeepCollectionEquality().hash(_availablePackages),countryCode,currencyCode,dataRegion,effectiveUiLocale,locale,localization,timezone,unitId,userPreferredLocale,version,schema);

@override
String toString() {
  return 'ClinicLocalizationDto(activePack: $activePack, availablePackages: $availablePackages, countryCode: $countryCode, currencyCode: $currencyCode, dataRegion: $dataRegion, effectiveUiLocale: $effectiveUiLocale, locale: $locale, localization: $localization, timezone: $timezone, unitId: $unitId, userPreferredLocale: $userPreferredLocale, version: $version, schema: $schema)';
}


}

/// @nodoc
abstract mixin class _$ClinicLocalizationDtoCopyWith<$Res> implements $ClinicLocalizationDtoCopyWith<$Res> {
  factory _$ClinicLocalizationDtoCopyWith(_ClinicLocalizationDto value, $Res Function(_ClinicLocalizationDto) _then) = __$ClinicLocalizationDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'active_pack') ActiveLocalizationPackDto activePack,@JsonKey(name: 'available_packages') List<AvailableLocalizationPackageDto> availablePackages,@JsonKey(name: 'country_code') String countryCode,@JsonKey(name: 'currency_code') String currencyCode,@JsonKey(name: 'data_region') String dataRegion,@JsonKey(name: 'effective_ui_locale') String effectiveUiLocale, String locale, ClientLocalizationMetadata localization, String timezone,@JsonKey(name: 'unit_id') String unitId,@JsonKey(name: 'user_preferred_locale') String? userPreferredLocale, int version,@JsonKey(name: '\$schema') String? schema
});


@override $ActiveLocalizationPackDtoCopyWith<$Res> get activePack;@override $ClientLocalizationMetadataCopyWith<$Res> get localization;

}
/// @nodoc
class __$ClinicLocalizationDtoCopyWithImpl<$Res>
    implements _$ClinicLocalizationDtoCopyWith<$Res> {
  __$ClinicLocalizationDtoCopyWithImpl(this._self, this._then);

  final _ClinicLocalizationDto _self;
  final $Res Function(_ClinicLocalizationDto) _then;

/// Create a copy of ClinicLocalizationDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? activePack = null,Object? availablePackages = null,Object? countryCode = null,Object? currencyCode = null,Object? dataRegion = null,Object? effectiveUiLocale = null,Object? locale = null,Object? localization = null,Object? timezone = null,Object? unitId = null,Object? userPreferredLocale = freezed,Object? version = null,Object? schema = freezed,}) {
  return _then(_ClinicLocalizationDto(
activePack: null == activePack ? _self.activePack : activePack // ignore: cast_nullable_to_non_nullable
as ActiveLocalizationPackDto,availablePackages: null == availablePackages ? _self._availablePackages : availablePackages // ignore: cast_nullable_to_non_nullable
as List<AvailableLocalizationPackageDto>,countryCode: null == countryCode ? _self.countryCode : countryCode // ignore: cast_nullable_to_non_nullable
as String,currencyCode: null == currencyCode ? _self.currencyCode : currencyCode // ignore: cast_nullable_to_non_nullable
as String,dataRegion: null == dataRegion ? _self.dataRegion : dataRegion // ignore: cast_nullable_to_non_nullable
as String,effectiveUiLocale: null == effectiveUiLocale ? _self.effectiveUiLocale : effectiveUiLocale // ignore: cast_nullable_to_non_nullable
as String,locale: null == locale ? _self.locale : locale // ignore: cast_nullable_to_non_nullable
as String,localization: null == localization ? _self.localization : localization // ignore: cast_nullable_to_non_nullable
as ClientLocalizationMetadata,timezone: null == timezone ? _self.timezone : timezone // ignore: cast_nullable_to_non_nullable
as String,unitId: null == unitId ? _self.unitId : unitId // ignore: cast_nullable_to_non_nullable
as String,userPreferredLocale: freezed == userPreferredLocale ? _self.userPreferredLocale : userPreferredLocale // ignore: cast_nullable_to_non_nullable
as String?,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of ClinicLocalizationDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ActiveLocalizationPackDtoCopyWith<$Res> get activePack {
  
  return $ActiveLocalizationPackDtoCopyWith<$Res>(_self.activePack, (value) {
    return _then(_self.copyWith(activePack: value));
  });
}/// Create a copy of ClinicLocalizationDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClientLocalizationMetadataCopyWith<$Res> get localization {
  
  return $ClientLocalizationMetadataCopyWith<$Res>(_self.localization, (value) {
    return _then(_self.copyWith(localization: value));
  });
}
}

// dart format on
