// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'problem_detail.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ProblemDetail _$ProblemDetailFromJson(Map<String, dynamic> json) =>
    _ProblemDetail(
      code: json['code'] as String,
      detail: json['detail'] as String,
      requestId: json['request_id'] as String,
      status: (json['status'] as num).toInt(),
      title: json['title'] as String,
      type: json['type'] as String,
      schema: json[r'$schema'] as String?,
      activeDependents: (json['active_dependents'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      currentUsage: (json['current_usage'] as num?)?.toInt(),
      errors: (json['errors'] as List<dynamic>?)
          ?.map((e) => ErrorDetail.fromJson(e as Map<String, dynamic>))
          .toList(),
      field: json['field'] as String?,
      limitKey: json['limit_key'] as String?,
      maxAllowed: (json['max_allowed'] as num?)?.toInt(),
      missingDependencies: (json['missing_dependencies'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      module: json['module'] as String?,
      params: (json['params'] as Map<String, dynamic>?)?.map(
        (k, e) => MapEntry(k, e as String),
      ),
      reasonCode: json['reason_code'] as String?,
    );

Map<String, dynamic> _$ProblemDetailToJson(_ProblemDetail instance) =>
    <String, dynamic>{
      'code': instance.code,
      'detail': instance.detail,
      'request_id': instance.requestId,
      'status': instance.status,
      'title': instance.title,
      'type': instance.type,
      r'$schema': instance.schema,
      'active_dependents': instance.activeDependents,
      'current_usage': instance.currentUsage,
      'errors': instance.errors,
      'field': instance.field,
      'limit_key': instance.limitKey,
      'max_allowed': instance.maxAllowed,
      'missing_dependencies': instance.missingDependencies,
      'module': instance.module,
      'params': instance.params,
      'reason_code': instance.reasonCode,
    };
