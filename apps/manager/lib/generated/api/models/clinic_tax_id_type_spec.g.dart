// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'clinic_tax_id_type_spec.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ClinicTaxIdTypeSpec _$ClinicTaxIdTypeSpecFromJson(Map<String, dynamic> json) =>
    _ClinicTaxIdTypeSpec(
      code: json['code'] as String,
      entityType: json['entity_type'] as String,
      fallbackLabel: json['fallback_label'] as String,
      labelKey: json['label_key'] as String,
      mask: json['mask'] as String?,
      pattern: json['pattern'] as String?,
    );

Map<String, dynamic> _$ClinicTaxIdTypeSpecToJson(
  _ClinicTaxIdTypeSpec instance,
) => <String, dynamic>{
  'code': instance.code,
  'entity_type': instance.entityType,
  'fallback_label': instance.fallbackLabel,
  'label_key': instance.labelKey,
  'mask': instance.mask,
  'pattern': instance.pattern,
};
