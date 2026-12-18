// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_password_http_input_body.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_UpdatePasswordHttpInputBody _$UpdatePasswordHttpInputBodyFromJson(
  Map<String, dynamic> json,
) => _UpdatePasswordHttpInputBody(
  newPassword: json['new_password'] as String,
  schema: json[r'$schema'] as String?,
);

Map<String, dynamic> _$UpdatePasswordHttpInputBodyToJson(
  _UpdatePasswordHttpInputBody instance,
) => <String, dynamic>{
  'new_password': instance.newPassword,
  r'$schema': instance.schema,
};
