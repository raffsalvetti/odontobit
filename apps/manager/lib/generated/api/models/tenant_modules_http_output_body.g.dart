// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tenant_modules_http_output_body.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_TenantModulesHttpOutputBody _$TenantModulesHttpOutputBodyFromJson(
  Map<String, dynamic> json,
) => _TenantModulesHttpOutputBody(
  modules: (json['modules'] as List<dynamic>)
      .map((e) => ModuleEntitlementDto.fromJson(e as Map<String, dynamic>))
      .toList(),
  planCode: json['plan_code'] as String,
  planLimits: BootstrapPlanLimits.fromJson(
    json['plan_limits'] as Map<String, dynamic>,
  ),
  tenantStatus: json['tenant_status'] as String,
  usage: TenantUsageDto.fromJson(json['usage'] as Map<String, dynamic>),
  schema: json[r'$schema'] as String?,
);

Map<String, dynamic> _$TenantModulesHttpOutputBodyToJson(
  _TenantModulesHttpOutputBody instance,
) => <String, dynamic>{
  'modules': instance.modules,
  'plan_code': instance.planCode,
  'plan_limits': instance.planLimits,
  'tenant_status': instance.tenantStatus,
  'usage': instance.usage,
  r'$schema': instance.schema,
};
