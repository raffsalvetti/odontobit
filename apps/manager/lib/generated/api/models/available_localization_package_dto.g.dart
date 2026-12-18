// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'available_localization_package_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_AvailableLocalizationPackageDto _$AvailableLocalizationPackageDtoFromJson(
  Map<String, dynamic> json,
) => _AvailableLocalizationPackageDto(
  countryCode: json['country_code'] as String,
  defaultCurrency: json['default_currency'] as String,
  defaultLocale: json['default_locale'] as String,
  defaultTimezone: json['default_timezone'] as String,
  includedInPlan: json['included_in_plan'] as bool,
  isGenericFallback: json['is_generic_fallback'] as bool,
  moduleCode: json['module_code'] as String,
  supportedLocales: (json['supported_locales'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
);

Map<String, dynamic> _$AvailableLocalizationPackageDtoToJson(
  _AvailableLocalizationPackageDto instance,
) => <String, dynamic>{
  'country_code': instance.countryCode,
  'default_currency': instance.defaultCurrency,
  'default_locale': instance.defaultLocale,
  'default_timezone': instance.defaultTimezone,
  'included_in_plan': instance.includedInPlan,
  'is_generic_fallback': instance.isGenericFallback,
  'module_code': instance.moduleCode,
  'supported_locales': instance.supportedLocales,
};
