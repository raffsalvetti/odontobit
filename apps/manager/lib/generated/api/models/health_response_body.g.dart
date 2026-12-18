// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'health_response_body.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_HealthResponseBody _$HealthResponseBodyFromJson(Map<String, dynamic> json) =>
    _HealthResponseBody(
      status: json['status'] as String,
      schema: json[r'$schema'] as String?,
    );

Map<String, dynamic> _$HealthResponseBodyToJson(_HealthResponseBody instance) =>
    <String, dynamic>{'status': instance.status, r'$schema': instance.schema};
