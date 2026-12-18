// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'public_legal_document_http_output_body.freezed.dart';
part 'public_legal_document_http_output_body.g.dart';

@Freezed()
abstract class PublicLegalDocumentHttpOutputBody
    with _$PublicLegalDocumentHttpOutputBody {
  const factory PublicLegalDocumentHttpOutputBody({
    /// Conteúdo oficial em Markdown para exibição no gate de aceite.
    @JsonKey(name: 'content_markdown') required String contentMarkdown,

    /// Hash SHA-256 hexadecimal oficial do documento.
    @JsonKey(name: 'document_sha256') required String documentSha256,

    /// Tipo do documento legal.
    @JsonKey(name: 'document_type') required String documentType,

    /// Versão oficial do documento legal.
    @JsonKey(name: 'document_version') required String documentVersion,

    /// Título legível do documento legal.
    required String title,

    /// A URL to the JSON Schema for this object.
    /// Incorrect name has been replaced. Original name: `$schema`.
    @JsonKey(name: '\$schema') String? schema,
  }) = _PublicLegalDocumentHttpOutputBody;

  factory PublicLegalDocumentHttpOutputBody.fromJson(
    Map<String, Object?> json,
  ) => _$PublicLegalDocumentHttpOutputBodyFromJson(json);
}
