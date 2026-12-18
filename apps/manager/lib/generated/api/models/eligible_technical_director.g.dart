// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'eligible_technical_director.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_EligibleTechnicalDirector _$EligibleTechnicalDirectorFromJson(
  Map<String, dynamic> json,
) => _EligibleTechnicalDirector(
  fullName: json['full_name'] as String,
  licenseFormatted: json['license_formatted'] as String,
  userId: json['user_id'] as String,
);

Map<String, dynamic> _$EligibleTechnicalDirectorToJson(
  _EligibleTechnicalDirector instance,
) => <String, dynamic>{
  'full_name': instance.fullName,
  'license_formatted': instance.licenseFormatted,
  'user_id': instance.userId,
};
