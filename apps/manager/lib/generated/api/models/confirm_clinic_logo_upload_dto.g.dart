// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'confirm_clinic_logo_upload_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ConfirmClinicLogoUploadDto _$ConfirmClinicLogoUploadDtoFromJson(
  Map<String, dynamic> json,
) => _ConfirmClinicLogoUploadDto(
  logoMonoUrl: json['logo_mono_url'] as String?,
  logoUrl: json['logo_url'] as String?,
  sizeBytes: (json['size_bytes'] as num).toInt(),
  variant: ConfirmClinicLogoUploadDtoVariant.fromJson(
    json['variant'] as String,
  ),
  version: (json['version'] as num).toInt(),
  schema: json[r'$schema'] as String?,
);

Map<String, dynamic> _$ConfirmClinicLogoUploadDtoToJson(
  _ConfirmClinicLogoUploadDto instance,
) => <String, dynamic>{
  'logo_mono_url': instance.logoMonoUrl,
  'logo_url': instance.logoUrl,
  'size_bytes': instance.sizeBytes,
  'variant': _$ConfirmClinicLogoUploadDtoVariantEnumMap[instance.variant]!,
  'version': instance.version,
  r'$schema': instance.schema,
};

const _$ConfirmClinicLogoUploadDtoVariantEnumMap = {
  ConfirmClinicLogoUploadDtoVariant.primary: 'PRIMARY',
  ConfirmClinicLogoUploadDtoVariant.monochrome: 'MONOCHROME',
  ConfirmClinicLogoUploadDtoVariant.$unknown: r'$unknown',
};
