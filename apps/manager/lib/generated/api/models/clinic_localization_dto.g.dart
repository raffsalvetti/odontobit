// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'clinic_localization_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ClinicLocalizationDto _$ClinicLocalizationDtoFromJson(
  Map<String, dynamic> json,
) => _ClinicLocalizationDto(
  activePack: ActiveLocalizationPackDto.fromJson(
    json['active_pack'] as Map<String, dynamic>,
  ),
  availablePackages: (json['available_packages'] as List<dynamic>)
      .map(
        (e) =>
            AvailableLocalizationPackageDto.fromJson(e as Map<String, dynamic>),
      )
      .toList(),
  countryCode: json['country_code'] as String,
  currencyCode: json['currency_code'] as String,
  dataRegion: json['data_region'] as String,
  effectiveUiLocale: json['effective_ui_locale'] as String,
  locale: json['locale'] as String,
  localization: ClientLocalizationMetadata.fromJson(
    json['localization'] as Map<String, dynamic>,
  ),
  timezone: json['timezone'] as String,
  unitId: json['unit_id'] as String,
  userPreferredLocale: json['user_preferred_locale'] as String?,
  version: (json['version'] as num).toInt(),
  schema: json[r'$schema'] as String?,
);

Map<String, dynamic> _$ClinicLocalizationDtoToJson(
  _ClinicLocalizationDto instance,
) => <String, dynamic>{
  'active_pack': instance.activePack,
  'available_packages': instance.availablePackages,
  'country_code': instance.countryCode,
  'currency_code': instance.currencyCode,
  'data_region': instance.dataRegion,
  'effective_ui_locale': instance.effectiveUiLocale,
  'locale': instance.locale,
  'localization': instance.localization,
  'timezone': instance.timezone,
  'unit_id': instance.unitId,
  'user_preferred_locale': instance.userPreferredLocale,
  'version': instance.version,
  r'$schema': instance.schema,
};
