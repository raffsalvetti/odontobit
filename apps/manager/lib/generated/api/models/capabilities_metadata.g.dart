// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'capabilities_metadata.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CapabilitiesMetadata _$CapabilitiesMetadataFromJson(
  Map<String, dynamic> json,
) => _CapabilitiesMetadata(
  controlledPrescription: json['controlled_prescription'] as bool,
  postalLookup: json['postal_lookup'] as bool,
  referenceCatalogSystems: (json['reference_catalog_systems'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
  taxExports: (json['tax_exports'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
);

Map<String, dynamic> _$CapabilitiesMetadataToJson(
  _CapabilitiesMetadata instance,
) => <String, dynamic>{
  'controlled_prescription': instance.controlledPrescription,
  'postal_lookup': instance.postalLookup,
  'reference_catalog_systems': instance.referenceCatalogSystems,
  'tax_exports': instance.taxExports,
};
