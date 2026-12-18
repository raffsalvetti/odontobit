// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tenant_usage_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_TenantUsageDto _$TenantUsageDtoFromJson(Map<String, dynamic> json) =>
    _TenantUsageDto(
      activeDentists: (json['active_dentists'] as num).toInt(),
      activeUnits: (json['active_units'] as num).toInt(),
      activeUsers: (json['active_users'] as num).toInt(),
      storageUsedBytes: (json['storage_used_bytes'] as num).toInt(),
    );

Map<String, dynamic> _$TenantUsageDtoToJson(_TenantUsageDto instance) =>
    <String, dynamic>{
      'active_dentists': instance.activeDentists,
      'active_units': instance.activeUnits,
      'active_users': instance.activeUsers,
      'storage_used_bytes': instance.storageUsedBytes,
    };
