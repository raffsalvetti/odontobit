// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'public_legal_document_http_output_body.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_PublicLegalDocumentHttpOutputBody _$PublicLegalDocumentHttpOutputBodyFromJson(
  Map<String, dynamic> json,
) => _PublicLegalDocumentHttpOutputBody(
  contentMarkdown: json['content_markdown'] as String,
  documentSha256: json['document_sha256'] as String,
  documentType: json['document_type'] as String,
  documentVersion: json['document_version'] as String,
  title: json['title'] as String,
  schema: json[r'$schema'] as String?,
);

Map<String, dynamic> _$PublicLegalDocumentHttpOutputBodyToJson(
  _PublicLegalDocumentHttpOutputBody instance,
) => <String, dynamic>{
  'content_markdown': instance.contentMarkdown,
  'document_sha256': instance.documentSha256,
  'document_type': instance.documentType,
  'document_version': instance.documentVersion,
  'title': instance.title,
  r'$schema': instance.schema,
};
