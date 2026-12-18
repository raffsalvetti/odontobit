// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'legal_document_spec.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_LegalDocumentSpec _$LegalDocumentSpecFromJson(Map<String, dynamic> json) =>
    _LegalDocumentSpec(
      documentSha256: json['document_sha256'] as String,
      documentType: json['document_type'] as String,
      documentVersion: json['document_version'] as String,
      contentUrl: json['content_url'] as String?,
    );

Map<String, dynamic> _$LegalDocumentSpecToJson(_LegalDocumentSpec instance) =>
    <String, dynamic>{
      'document_sha256': instance.documentSha256,
      'document_type': instance.documentType,
      'document_version': instance.documentVersion,
      'content_url': instance.contentUrl,
    };
