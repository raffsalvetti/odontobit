// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

import 'create_clinic_logo_upload_urlhttp_input_body_variant.dart';

part 'create_clinic_logo_upload_urlhttp_input_body.freezed.dart';
part 'create_clinic_logo_upload_urlhttp_input_body.g.dart';

@Freezed()
abstract class CreateClinicLogoUploadUrlhttpInputBody
    with _$CreateClinicLogoUploadUrlhttpInputBody {
  const factory CreateClinicLogoUploadUrlhttpInputBody({
    /// Tipo MIME declarado da imagem (image/png ou image/jpeg).
    @JsonKey(name: 'content_type') required String contentType,

    /// Tamanho declarado do arquivo em bytes (máximo 2 MiB).
    @JsonKey(name: 'size_bytes') required int sizeBytes,

    /// Variante da logomarca (PRIMARY ou MONOCHROME).
    required CreateClinicLogoUploadUrlhttpInputBodyVariant variant,

    /// A URL to the JSON Schema for this object.
    /// Incorrect name has been replaced. Original name: `$schema`.
    @JsonKey(name: '\$schema') String? schema,
  }) = _CreateClinicLogoUploadUrlhttpInputBody;

  factory CreateClinicLogoUploadUrlhttpInputBody.fromJson(
    Map<String, Object?> json,
  ) => _$CreateClinicLogoUploadUrlhttpInputBodyFromJson(json);
}
