// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'person_document_type_spec.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_PersonDocumentTypeSpec _$PersonDocumentTypeSpecFromJson(
  Map<String, dynamic> json,
) => _PersonDocumentTypeSpec(
  code: json['code'] as String,
  fallbackLabel: json['fallback_label'] as String,
  isDefault: json['is_default'] as bool,
  labelKey: json['label_key'] as String,
  mask: json['mask'] as String?,
  pattern: json['pattern'] as String?,
  requiresIssuingCountry: json['requires_issuing_country'] as bool?,
);

Map<String, dynamic> _$PersonDocumentTypeSpecToJson(
  _PersonDocumentTypeSpec instance,
) => <String, dynamic>{
  'code': instance.code,
  'fallback_label': instance.fallbackLabel,
  'is_default': instance.isDefault,
  'label_key': instance.labelKey,
  'mask': instance.mask,
  'pattern': instance.pattern,
  'requires_issuing_country': instance.requiresIssuingCountry,
};
