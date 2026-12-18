// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'address_schema_metadata.freezed.dart';
part 'address_schema_metadata.g.dart';

@Freezed()
abstract class AddressSchemaMetadata with _$AddressSchemaMetadata {
  const factory AddressSchemaMetadata({
    /// Indica se o campo bairro/distrito é exibido na UI.
    @JsonKey(name: 'district_visible') required bool districtVisible,

    /// Rótulo padrão do código postal.
    @JsonKey(name: 'fallback_postal_code_label')
    required String fallbackPostalCodeLabel,

    /// Rótulo padrão do estado/província.
    @JsonKey(name: 'fallback_state_label') required String fallbackStateLabel,

    /// Chave i18n (.arb) do código postal.
    @JsonKey(name: 'postal_code_label_key') required String postalCodeLabelKey,

    /// Chave i18n (.arb) do estado/província.
    @JsonKey(name: 'state_label_key') required String stateLabelKey,

    /// Derivado dinamicamente se o pacote implementa PostalLookupProvider.
    @JsonKey(name: 'supports_postal_lookup') required bool supportsPostalLookup,

    /// Máscara opcional do código postal.
    @JsonKey(name: 'postal_code_mask') String? postalCodeMask,
  }) = _AddressSchemaMetadata;

  factory AddressSchemaMetadata.fromJson(Map<String, Object?> json) =>
      _$AddressSchemaMetadataFromJson(json);
}
