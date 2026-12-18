// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'license_schema_metadata.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_LicenseSchemaMetadata _$LicenseSchemaMetadataFromJson(
  Map<String, dynamic> json,
) => _LicenseSchemaMetadata(
  allowedRegions: (json['allowed_regions'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
  authorityDefault: json['authority_default'] as String,
  authorityLabelKey: json['authority_label_key'] as String,
  fallbackAuthorityLabel: json['fallback_authority_label'] as String,
  fallbackRegionLabel: json['fallback_region_label'] as String,
  regionLabelKey: json['region_label_key'] as String,
  regionRequired: json['region_required'] as bool,
);

Map<String, dynamic> _$LicenseSchemaMetadataToJson(
  _LicenseSchemaMetadata instance,
) => <String, dynamic>{
  'allowed_regions': instance.allowedRegions,
  'authority_default': instance.authorityDefault,
  'authority_label_key': instance.authorityLabelKey,
  'fallback_authority_label': instance.fallbackAuthorityLabel,
  'fallback_region_label': instance.fallbackRegionLabel,
  'region_label_key': instance.regionLabelKey,
  'region_required': instance.regionRequired,
};
