// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_auth_me_http_input_body.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_UpdateAuthMeHttpInputBody _$UpdateAuthMeHttpInputBodyFromJson(
  Map<String, dynamic> json,
) => _UpdateAuthMeHttpInputBody(
  preferredLocale: json['preferred_locale'] as String?,
  schema: json[r'$schema'] as String?,
);

Map<String, dynamic> _$UpdateAuthMeHttpInputBodyToJson(
  _UpdateAuthMeHttpInputBody instance,
) => <String, dynamic>{
  'preferred_locale': instance.preferredLocale,
  r'$schema': instance.schema,
};
