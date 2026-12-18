// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bootstrap_user.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_BootstrapUser _$BootstrapUserFromJson(Map<String, dynamic> json) =>
    _BootstrapUser(
      canViewClinicalData: json['can_view_clinical_data'] as bool,
      dataScope: json['data_scope'] as String,
      displayName: json['display_name'] as String,
      email: json['email'] as String,
      fullName: json['full_name'] as String,
      id: json['id'] as String,
      isDentist: json['is_dentist'] as bool,
      roleCode: json['role_code'] as String,
      roleName: json['role_name'] as String,
      status: json['status'] as String,
    );

Map<String, dynamic> _$BootstrapUserToJson(_BootstrapUser instance) =>
    <String, dynamic>{
      'can_view_clinical_data': instance.canViewClinicalData,
      'data_scope': instance.dataScope,
      'display_name': instance.displayName,
      'email': instance.email,
      'full_name': instance.fullName,
      'id': instance.id,
      'is_dentist': instance.isDentist,
      'role_code': instance.roleCode,
      'role_name': instance.roleName,
      'status': instance.status,
    };
