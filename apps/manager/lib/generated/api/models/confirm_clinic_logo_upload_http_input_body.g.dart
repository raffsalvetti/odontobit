// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'confirm_clinic_logo_upload_http_input_body.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ConfirmClinicLogoUploadHttpInputBody
_$ConfirmClinicLogoUploadHttpInputBodyFromJson(Map<String, dynamic> json) =>
    _ConfirmClinicLogoUploadHttpInputBody(
      uploadId: json['upload_id'] as String,
      variant: ConfirmClinicLogoUploadHttpInputBodyVariant.fromJson(
        json['variant'] as String,
      ),
      schema: json[r'$schema'] as String?,
    );

Map<String, dynamic> _$ConfirmClinicLogoUploadHttpInputBodyToJson(
  _ConfirmClinicLogoUploadHttpInputBody instance,
) => <String, dynamic>{
  'upload_id': instance.uploadId,
  'variant':
      _$ConfirmClinicLogoUploadHttpInputBodyVariantEnumMap[instance.variant]!,
  r'$schema': instance.schema,
};

const _$ConfirmClinicLogoUploadHttpInputBodyVariantEnumMap = {
  ConfirmClinicLogoUploadHttpInputBodyVariant.primary: 'PRIMARY',
  ConfirmClinicLogoUploadHttpInputBodyVariant.monochrome: 'MONOCHROME',
  ConfirmClinicLogoUploadHttpInputBodyVariant.$unknown: r'$unknown',
};
