// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

import 'confirm_clinic_logo_upload_http_input_body_variant.dart';

part 'confirm_clinic_logo_upload_http_input_body.freezed.dart';
part 'confirm_clinic_logo_upload_http_input_body.g.dart';

@Freezed()
abstract class ConfirmClinicLogoUploadHttpInputBody
    with _$ConfirmClinicLogoUploadHttpInputBody {
  const factory ConfirmClinicLogoUploadHttpInputBody({
    /// UUID do upload enviado em staging/{tenant_id}/{upload_id}.
    @JsonKey(name: 'upload_id') required String uploadId,

    /// Variante da logomarca sendo confirmada (PRIMARY ou MONOCHROME).
    required ConfirmClinicLogoUploadHttpInputBodyVariant variant,

    /// A URL to the JSON Schema for this object.
    /// Incorrect name has been replaced. Original name: `$schema`.
    @JsonKey(name: '\$schema') String? schema,
  }) = _ConfirmClinicLogoUploadHttpInputBody;

  factory ConfirmClinicLogoUploadHttpInputBody.fromJson(
    Map<String, Object?> json,
  ) => _$ConfirmClinicLogoUploadHttpInputBodyFromJson(json);
}
