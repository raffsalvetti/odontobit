// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'active_localization_pack_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ActiveLocalizationPackDto _$ActiveLocalizationPackDtoFromJson(
  Map<String, dynamic> json,
) => _ActiveLocalizationPackDto(
  countryCode: json['country_code'] as String,
  isGenericFallback: json['is_generic_fallback'] as bool,
  moduleCode: json['module_code'] as String,
);

Map<String, dynamic> _$ActiveLocalizationPackDtoToJson(
  _ActiveLocalizationPackDto instance,
) => <String, dynamic>{
  'country_code': instance.countryCode,
  'is_generic_fallback': instance.isGenericFallback,
  'module_code': instance.moduleCode,
};
