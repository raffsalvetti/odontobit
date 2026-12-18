// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'clinic_logo_upload_urldto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ClinicLogoUploadUrldto _$ClinicLogoUploadUrldtoFromJson(
  Map<String, dynamic> json,
) => _ClinicLogoUploadUrldto(
  expiresAt: DateTime.parse(json['expires_at'] as String),
  method: json['method'] as String,
  requiredHeaders: Map<String, String>.from(json['required_headers'] as Map),
  uploadId: json['upload_id'] as String,
  uploadUrl: json['upload_url'] as String,
  schema: json[r'$schema'] as String?,
);

Map<String, dynamic> _$ClinicLogoUploadUrldtoToJson(
  _ClinicLogoUploadUrldto instance,
) => <String, dynamic>{
  'expires_at': instance.expiresAt.toIso8601String(),
  'method': instance.method,
  'required_headers': instance.requiredHeaders,
  'upload_id': instance.uploadId,
  'upload_url': instance.uploadUrl,
  r'$schema': instance.schema,
};
