// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'public_localization_countries_response_body.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_PublicLocalizationCountriesResponseBody
_$PublicLocalizationCountriesResponseBodyFromJson(Map<String, dynamic> json) =>
    _PublicLocalizationCountriesResponseBody(
      items: (json['items'] as List<dynamic>)
          .map(
            (e) =>
                ClientLocalizationMetadata.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      schema: json[r'$schema'] as String?,
    );

Map<String, dynamic> _$PublicLocalizationCountriesResponseBodyToJson(
  _PublicLocalizationCountriesResponseBody instance,
) => <String, dynamic>{'items': instance.items, r'$schema': instance.schema};
