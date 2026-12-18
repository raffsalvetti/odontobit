// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_clinic_localization_http_input_body.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_UpdateClinicLocalizationHttpInputBody
_$UpdateClinicLocalizationHttpInputBodyFromJson(Map<String, dynamic> json) =>
    _UpdateClinicLocalizationHttpInputBody(
      confirmImpact: json['confirm_impact'] as bool,
      countryCode: json['country_code'] as String,
      currencyCode: json['currency_code'] as String,
      locale: json['locale'] as String,
      timezone: json['timezone'] as String,
      schema: json[r'$schema'] as String?,
    );

Map<String, dynamic> _$UpdateClinicLocalizationHttpInputBodyToJson(
  _UpdateClinicLocalizationHttpInputBody instance,
) => <String, dynamic>{
  'confirm_impact': instance.confirmImpact,
  'country_code': instance.countryCode,
  'currency_code': instance.currencyCode,
  'locale': instance.locale,
  'timezone': instance.timezone,
  r'$schema': instance.schema,
};
