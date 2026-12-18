// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'legal_acceptances_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_LegalAcceptancesView _$LegalAcceptancesViewFromJson(
  Map<String, dynamic> json,
) => _LegalAcceptancesView(
  currentDocuments: (json['current_documents'] as List<dynamic>)
      .map((e) => LegalDocumentSpec.fromJson(e as Map<String, dynamic>))
      .toList(),
  history: (json['history'] as List<dynamic>)
      .map((e) => LegalAcceptanceRecord.fromJson(e as Map<String, dynamic>))
      .toList(),
  pendingDocuments: (json['pending_documents'] as List<dynamic>)
      .map((e) => LegalDocumentSpec.fromJson(e as Map<String, dynamic>))
      .toList(),
  schema: json[r'$schema'] as String?,
);

Map<String, dynamic> _$LegalAcceptancesViewToJson(
  _LegalAcceptancesView instance,
) => <String, dynamic>{
  'current_documents': instance.currentDocuments,
  'history': instance.history,
  'pending_documents': instance.pendingDocuments,
  r'$schema': instance.schema,
};
