// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

import 'accept_legal_document_input.dart';

part 'record_legal_acceptances_http_input_body.freezed.dart';
part 'record_legal_acceptances_http_input_body.g.dart';

@Freezed()
abstract class RecordLegalAcceptancesHttpInputBody
    with _$RecordLegalAcceptancesHttpInputBody {
  const factory RecordLegalAcceptancesHttpInputBody({
    /// Lista de documentos legais vigentes aceitos pelo Administrador da Clínica.
    required List<AcceptLegalDocumentInput>? documents,

    /// A URL to the JSON Schema for this object.
    /// Incorrect name has been replaced. Original name: `$schema`.
    @JsonKey(name: '\$schema') String? schema,
  }) = _RecordLegalAcceptancesHttpInputBody;

  factory RecordLegalAcceptancesHttpInputBody.fromJson(
    Map<String, Object?> json,
  ) => _$RecordLegalAcceptancesHttpInputBodyFromJson(json);
}
