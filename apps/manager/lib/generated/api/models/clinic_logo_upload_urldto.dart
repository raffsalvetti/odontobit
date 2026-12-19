// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'clinic_logo_upload_urldto.freezed.dart';
part 'clinic_logo_upload_urldto.g.dart';

@Freezed()
abstract class ClinicLogoUploadUrldto with _$ClinicLogoUploadUrldto {
  const factory ClinicLogoUploadUrldto({
    /// Instante UTC de expiração da Signed URL.
    @JsonKey(name: 'expires_at') required DateTime expiresAt,

    /// Método HTTP exigido no upload direto (PUT).
    required String method,

    /// Cabeçalhos HTTP obrigatórios a enviar no PUT (ex.: Content-Type e x-goog-content-length-range).
    @JsonKey(name: 'required_headers')
    required Map<String, String> requiredHeaders,

    /// UUID do upload reservado em staging/{tenant_id}/{upload_id}.
    @JsonKey(name: 'upload_id') required String uploadId,

    /// Signed URL temporária para envio direto via PUT sem credenciais da API.
    @JsonKey(name: 'upload_url') required String uploadUrl,

    /// A URL to the JSON Schema for this object.
    /// Incorrect name has been replaced. Original name: `$schema`.
    @JsonKey(name: '\$schema') String? schema,
  }) = _ClinicLogoUploadUrldto;

  factory ClinicLogoUploadUrldto.fromJson(Map<String, Object?> json) =>
      _$ClinicLogoUploadUrldtoFromJson(json);
}
