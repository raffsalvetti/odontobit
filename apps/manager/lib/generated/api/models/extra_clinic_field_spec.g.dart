// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'extra_clinic_field_spec.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ExtraClinicFieldSpec _$ExtraClinicFieldSpecFromJson(
  Map<String, dynamic> json,
) => _ExtraClinicFieldSpec(
  entityTypes: (json['entity_types'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
  fallbackLabel: json['fallback_label'] as String,
  key: json['key'] as String,
  labelKey: json['label_key'] as String,
  requiredValue: json['required'] as bool,
  type: json['type'] as String,
  mask: json['mask'] as String?,
  maxLength: (json['max_length'] as num?)?.toInt(),
  optionSpecs: (json['option_specs'] as List<dynamic>?)
      ?.map((e) => SelectOptionSpec.fromJson(e as Map<String, dynamic>))
      .toList(),
  options: (json['options'] as List<dynamic>?)
      ?.map((e) => e as String)
      .toList(),
  pattern: json['pattern'] as String?,
);

Map<String, dynamic> _$ExtraClinicFieldSpecToJson(
  _ExtraClinicFieldSpec instance,
) => <String, dynamic>{
  'entity_types': instance.entityTypes,
  'fallback_label': instance.fallbackLabel,
  'key': instance.key,
  'label_key': instance.labelKey,
  'required': instance.requiredValue,
  'type': instance.type,
  'mask': instance.mask,
  'max_length': instance.maxLength,
  'option_specs': instance.optionSpecs,
  'options': instance.options,
  'pattern': instance.pattern,
};
