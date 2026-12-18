// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'address_schema_metadata.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_AddressSchemaMetadata _$AddressSchemaMetadataFromJson(
  Map<String, dynamic> json,
) => _AddressSchemaMetadata(
  districtVisible: json['district_visible'] as bool,
  fallbackPostalCodeLabel: json['fallback_postal_code_label'] as String,
  fallbackStateLabel: json['fallback_state_label'] as String,
  postalCodeLabelKey: json['postal_code_label_key'] as String,
  stateLabelKey: json['state_label_key'] as String,
  supportsPostalLookup: json['supports_postal_lookup'] as bool,
  postalCodeMask: json['postal_code_mask'] as String?,
);

Map<String, dynamic> _$AddressSchemaMetadataToJson(
  _AddressSchemaMetadata instance,
) => <String, dynamic>{
  'district_visible': instance.districtVisible,
  'fallback_postal_code_label': instance.fallbackPostalCodeLabel,
  'fallback_state_label': instance.fallbackStateLabel,
  'postal_code_label_key': instance.postalCodeLabelKey,
  'state_label_key': instance.stateLabelKey,
  'supports_postal_lookup': instance.supportsPostalLookup,
  'postal_code_mask': instance.postalCodeMask,
};
