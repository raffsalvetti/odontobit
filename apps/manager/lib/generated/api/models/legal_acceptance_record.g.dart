// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'legal_acceptance_record.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_LegalAcceptanceRecord _$LegalAcceptanceRecordFromJson(
  Map<String, dynamic> json,
) => _LegalAcceptanceRecord(
  acceptedAt: DateTime.parse(json['accepted_at'] as String),
  acceptedByUserId: json['accepted_by_user_id'] as String,
  documentSha256: json['document_sha256'] as String,
  documentType: json['document_type'] as String,
  documentVersion: json['document_version'] as String,
  id: json['id'] as String,
  ipAddress: json['ip_address'] as String?,
  userAgent: json['user_agent'] as String?,
);

Map<String, dynamic> _$LegalAcceptanceRecordToJson(
  _LegalAcceptanceRecord instance,
) => <String, dynamic>{
  'accepted_at': instance.acceptedAt.toIso8601String(),
  'accepted_by_user_id': instance.acceptedByUserId,
  'document_sha256': instance.documentSha256,
  'document_type': instance.documentType,
  'document_version': instance.documentVersion,
  'id': instance.id,
  'ip_address': instance.ipAddress,
  'user_agent': instance.userAgent,
};
