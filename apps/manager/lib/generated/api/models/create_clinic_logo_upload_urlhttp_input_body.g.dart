// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_clinic_logo_upload_urlhttp_input_body.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CreateClinicLogoUploadUrlhttpInputBody
_$CreateClinicLogoUploadUrlhttpInputBodyFromJson(Map<String, dynamic> json) =>
    _CreateClinicLogoUploadUrlhttpInputBody(
      contentType: json['content_type'] as String,
      sizeBytes: (json['size_bytes'] as num).toInt(),
      variant: CreateClinicLogoUploadUrlhttpInputBodyVariant.fromJson(
        json['variant'] as String,
      ),
      schema: json[r'$schema'] as String?,
    );

Map<String, dynamic> _$CreateClinicLogoUploadUrlhttpInputBodyToJson(
  _CreateClinicLogoUploadUrlhttpInputBody instance,
) => <String, dynamic>{
  'content_type': instance.contentType,
  'size_bytes': instance.sizeBytes,
  'variant':
      _$CreateClinicLogoUploadUrlhttpInputBodyVariantEnumMap[instance.variant]!,
  r'$schema': instance.schema,
};

const _$CreateClinicLogoUploadUrlhttpInputBodyVariantEnumMap = {
  CreateClinicLogoUploadUrlhttpInputBodyVariant.primary: 'PRIMARY',
  CreateClinicLogoUploadUrlhttpInputBodyVariant.monochrome: 'MONOCHROME',
  CreateClinicLogoUploadUrlhttpInputBodyVariant.$unknown: r'$unknown',
};
