// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'license_schema_metadata.freezed.dart';
part 'license_schema_metadata.g.dart';

@Freezed()
abstract class LicenseSchemaMetadata with _$LicenseSchemaMetadata {
  const factory LicenseSchemaMetadata({
    /// Lista fechada de regiões/UFs válidas, ou vazia quando livre.
    @JsonKey(name: 'allowed_regions') required List<String> allowedRegions,

    /// Autoridade ou conselho de classe padrão (ex.: CRO).
    @JsonKey(name: 'authority_default') required String authorityDefault,

    /// Chave i18n (.arb) da autoridade.
    @JsonKey(name: 'authority_label_key') required String authorityLabelKey,

    /// Rótulo padrão da autoridade.
    @JsonKey(name: 'fallback_authority_label')
    required String fallbackAuthorityLabel,

    /// Rótulo padrão da região/UF.
    @JsonKey(name: 'fallback_region_label') required String fallbackRegionLabel,

    /// Chave i18n (.arb) da região/UF.
    @JsonKey(name: 'region_label_key') required String regionLabelKey,

    /// Indica se a região/UF é obrigatória.
    @JsonKey(name: 'region_required') required bool regionRequired,
  }) = _LicenseSchemaMetadata;

  factory LicenseSchemaMetadata.fromJson(Map<String, Object?> json) =>
      _$LicenseSchemaMetadataFromJson(json);
}
