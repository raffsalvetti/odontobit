// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'accept_legal_document_input.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_AcceptLegalDocumentInput _$AcceptLegalDocumentInputFromJson(
  Map<String, dynamic> json,
) => _AcceptLegalDocumentInput(
  documentSha256: json['document_sha256'] as String,
  documentType: AcceptLegalDocumentInputDocumentType.fromJson(
    json['document_type'] as String,
  ),
  documentVersion: json['document_version'] as String,
);

Map<String, dynamic> _$AcceptLegalDocumentInputToJson(
  _AcceptLegalDocumentInput instance,
) => <String, dynamic>{
  'document_sha256': instance.documentSha256,
  'document_type':
      _$AcceptLegalDocumentInputDocumentTypeEnumMap[instance.documentType]!,
  'document_version': instance.documentVersion,
};

const _$AcceptLegalDocumentInputDocumentTypeEnumMap = {
  AcceptLegalDocumentInputDocumentType.termsOfUse: 'TERMS_OF_USE',
  AcceptLegalDocumentInputDocumentType.dpa: 'DPA',
  AcceptLegalDocumentInputDocumentType.$unknown: r'$unknown',
};
