// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

import 'legal_acceptance_record.dart';
import 'legal_document_spec.dart';

part 'record_legal_acceptances_result.freezed.dart';
part 'record_legal_acceptances_result.g.dart';

@Freezed()
abstract class RecordLegalAcceptancesResult
    with _$RecordLegalAcceptancesResult {
  const factory RecordLegalAcceptancesResult({
    /// Registros append-only gravados nesta solicitação.
    required List<LegalAcceptanceRecord> accepted,

    /// Documentos legais ainda pendentes após esta operação.
    @JsonKey(name: 'pending_documents')
    required List<LegalDocumentSpec> pendingDocuments,

    /// A URL to the JSON Schema for this object.
    /// Incorrect name has been replaced. Original name: `$schema`.
    @JsonKey(name: '\$schema') String? schema,
  }) = _RecordLegalAcceptancesResult;

  factory RecordLegalAcceptancesResult.fromJson(Map<String, Object?> json) =>
      _$RecordLegalAcceptancesResultFromJson(json);
}
