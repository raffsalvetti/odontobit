// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'module_entitlement_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ModuleEntitlementDto _$ModuleEntitlementDtoFromJson(
  Map<String, dynamic> json,
) => _ModuleEntitlementDto(
  code: json['code'] as String,
  contractedEnabled: json['contracted_enabled'] as bool,
  dependencies: (json['dependencies'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
  effectiveEnabled: json['effective_enabled'] as bool,
  isBase: json['is_base'] as bool,
  operationalEnabled: json['operational_enabled'] as bool,
  limitsJson: json['limits_json'] as Map<String, dynamic>?,
  validUntil: json['valid_until'] == null
      ? null
      : DateTime.parse(json['valid_until'] as String),
);

Map<String, dynamic> _$ModuleEntitlementDtoToJson(
  _ModuleEntitlementDto instance,
) => <String, dynamic>{
  'code': instance.code,
  'contracted_enabled': instance.contractedEnabled,
  'dependencies': instance.dependencies,
  'effective_enabled': instance.effectiveEnabled,
  'is_base': instance.isBase,
  'operational_enabled': instance.operationalEnabled,
  'limits_json': instance.limitsJson,
  'valid_until': instance.validUntil?.toIso8601String(),
};
