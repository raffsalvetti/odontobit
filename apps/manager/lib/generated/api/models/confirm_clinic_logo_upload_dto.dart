// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

import 'confirm_clinic_logo_upload_dto_variant.dart';

part 'confirm_clinic_logo_upload_dto.freezed.dart';
part 'confirm_clinic_logo_upload_dto.g.dart';

@Freezed()
abstract class ConfirmClinicLogoUploadDto with _$ConfirmClinicLogoUploadDto {
  const factory ConfirmClinicLogoUploadDto({
    /// Signed URL temporária de leitura da logomarca monocromática.
    @JsonKey(name: 'logo_mono_url') required String? logoMonoUrl,

    /// Signed URL temporária de leitura da logomarca principal.
    @JsonKey(name: 'logo_url') required String? logoUrl,

    /// Tamanho real em bytes do ativo promovido.
    @JsonKey(name: 'size_bytes') required int sizeBytes,

    /// Variante da logomarca confirmada.
    required ConfirmClinicLogoUploadDtoVariant variant,

    /// Nova versão otimista de clinic_profiles.
    required int version,

    /// A URL to the JSON Schema for this object.
    /// Incorrect name has been replaced. Original name: `$schema`.
    @JsonKey(name: '\$schema') String? schema,
  }) = _ConfirmClinicLogoUploadDto;

  factory ConfirmClinicLogoUploadDto.fromJson(Map<String, Object?> json) =>
      _$ConfirmClinicLogoUploadDtoFromJson(json);
}
