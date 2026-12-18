// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bootstrap_plan_limits.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_BootstrapPlanLimits _$BootstrapPlanLimitsFromJson(Map<String, dynamic> json) =>
    _BootstrapPlanLimits(
      maxActiveDentists: (json['max_active_dentists'] as num?)?.toInt(),
      maxActiveUsers: (json['max_active_users'] as num?)?.toInt(),
      maxStorageBytes: (json['max_storage_bytes'] as num?)?.toInt(),
      maxUnits: (json['max_units'] as num?)?.toInt(),
      allowQuotaExpansion: json['allow_quota_expansion'] as bool?,
      maxFiles: (json['max_files'] as num?)?.toInt(),
      maxPatients: (json['max_patients'] as num?)?.toInt(),
    );

Map<String, dynamic> _$BootstrapPlanLimitsToJson(
  _BootstrapPlanLimits instance,
) => <String, dynamic>{
  'max_active_dentists': instance.maxActiveDentists,
  'max_active_users': instance.maxActiveUsers,
  'max_storage_bytes': instance.maxStorageBytes,
  'max_units': instance.maxUnits,
  'allow_quota_expansion': instance.allowQuotaExpansion,
  'max_files': instance.maxFiles,
  'max_patients': instance.maxPatients,
};
