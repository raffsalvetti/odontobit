// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'capabilities_metadata.freezed.dart';
part 'capabilities_metadata.g.dart';

@Freezed()
abstract class CapabilitiesMetadata with _$CapabilitiesMetadata {
  const factory CapabilitiesMetadata({
    /// Indica se o pacote implementa ControlledPrescriptionProvider.
    @JsonKey(name: 'controlled_prescription')
    required bool controlledPrescription,

    /// Indica se o pacote implementa PostalLookupProvider.
    @JsonKey(name: 'postal_lookup') required bool postalLookup,

    /// Catálogos oficiais de procedimentos suportados (ex.: TUSS).
    @JsonKey(name: 'reference_catalog_systems')
    required List<String> referenceCatalogSystems,

    /// Códigos de exportações fiscais derivados de TaxExportProvider.
    @JsonKey(name: 'tax_exports') required List<String> taxExports,
  }) = _CapabilitiesMetadata;

  factory CapabilitiesMetadata.fromJson(Map<String, Object?> json) =>
      _$CapabilitiesMetadataFromJson(json);
}
