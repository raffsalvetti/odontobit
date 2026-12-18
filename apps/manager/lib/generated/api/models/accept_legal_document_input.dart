// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

import 'accept_legal_document_input_document_type.dart';

part 'accept_legal_document_input.freezed.dart';
part 'accept_legal_document_input.g.dart';

@Freezed()
abstract class AcceptLegalDocumentInput with _$AcceptLegalDocumentInput {
  const factory AcceptLegalDocumentInput({
    /// Hash SHA-256 hexadecimal do documento aceito.
    @JsonKey(name: 'document_sha256') required String documentSha256,

    /// Tipo do documento legal aceito.
    @JsonKey(name: 'document_type')
    required AcceptLegalDocumentInputDocumentType documentType,

    /// Versão oficial vigente do documento aceito.
    @JsonKey(name: 'document_version') required String documentVersion,
  }) = _AcceptLegalDocumentInput;

  factory AcceptLegalDocumentInput.fromJson(Map<String, Object?> json) =>
      _$AcceptLegalDocumentInputFromJson(json);
}
