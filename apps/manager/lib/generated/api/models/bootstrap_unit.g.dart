// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bootstrap_unit.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_BootstrapUnit _$BootstrapUnitFromJson(Map<String, dynamic> json) =>
    _BootstrapUnit(
      clinicName: json['clinic_name'] as String,
      id: json['id'] as String,
      inactivityTimeoutMin: (json['inactivity_timeout_min'] as num).toInt(),
      name: json['name'] as String,
    );

Map<String, dynamic> _$BootstrapUnitToJson(_BootstrapUnit instance) =>
    <String, dynamic>{
      'clinic_name': instance.clinicName,
      'id': instance.id,
      'inactivity_timeout_min': instance.inactivityTimeoutMin,
      'name': instance.name,
    };
