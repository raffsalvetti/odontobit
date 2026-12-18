// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'record_legal_acceptances_result.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_RecordLegalAcceptancesResult _$RecordLegalAcceptancesResultFromJson(
  Map<String, dynamic> json,
) => _RecordLegalAcceptancesResult(
  accepted: (json['accepted'] as List<dynamic>)
      .map((e) => LegalAcceptanceRecord.fromJson(e as Map<String, dynamic>))
      .toList(),
  pendingDocuments: (json['pending_documents'] as List<dynamic>)
      .map((e) => LegalDocumentSpec.fromJson(e as Map<String, dynamic>))
      .toList(),
  schema: json[r'$schema'] as String?,
);

Map<String, dynamic> _$RecordLegalAcceptancesResultToJson(
  _RecordLegalAcceptancesResult instance,
) => <String, dynamic>{
  'accepted': instance.accepted,
  'pending_documents': instance.pendingDocuments,
  r'$schema': instance.schema,
};
