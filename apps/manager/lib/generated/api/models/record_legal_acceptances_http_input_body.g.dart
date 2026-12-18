// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'record_legal_acceptances_http_input_body.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_RecordLegalAcceptancesHttpInputBody
_$RecordLegalAcceptancesHttpInputBodyFromJson(Map<String, dynamic> json) =>
    _RecordLegalAcceptancesHttpInputBody(
      documents: (json['documents'] as List<dynamic>?)
          ?.map(
            (e) => AcceptLegalDocumentInput.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      schema: json[r'$schema'] as String?,
    );

Map<String, dynamic> _$RecordLegalAcceptancesHttpInputBodyToJson(
  _RecordLegalAcceptancesHttpInputBody instance,
) => <String, dynamic>{
  'documents': instance.documents,
  r'$schema': instance.schema,
};
