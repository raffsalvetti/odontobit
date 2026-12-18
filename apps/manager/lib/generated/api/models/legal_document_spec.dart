// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'legal_document_spec.freezed.dart';
part 'legal_document_spec.g.dart';

@Freezed()
abstract class LegalDocumentSpec with _$LegalDocumentSpec {
  const factory LegalDocumentSpec({
    /// Hash SHA-256 hexadecimal oficial do documento vigente.
    @JsonKey(name: 'document_sha256') required String documentSha256,

    /// Tipo do documento legal (TERMS_OF_USE ou DPA).
    @JsonKey(name: 'document_type') required String documentType,

    /// Versão oficial vigente configurada na plataforma.
    @JsonKey(name: 'document_version') required String documentVersion,

    /// Endpoint público para consulta do texto oficial versionado do documento legal.
    @JsonKey(name: 'content_url') String? contentUrl,
  }) = _LegalDocumentSpec;

  factory LegalDocumentSpec.fromJson(Map<String, Object?> json) =>
      _$LegalDocumentSpecFromJson(json);
}
