// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

import 'legal_acceptance_record.dart';
import 'legal_document_spec.dart';

part 'legal_acceptances_view.freezed.dart';
part 'legal_acceptances_view.g.dart';

@Freezed()
abstract class LegalAcceptancesView with _$LegalAcceptancesView {
  const factory LegalAcceptancesView({
    /// Documentos legais vigentes exigidos pela plataforma.
    @JsonKey(name: 'current_documents')
    required List<LegalDocumentSpec> currentDocuments,

    /// Histórico append-only de aceites legais registrados pelo tenant.
    required List<LegalAcceptanceRecord> history,

    /// Documentos vigentes ainda pendentes de aceite pelo tenant.
    @JsonKey(name: 'pending_documents')
    required List<LegalDocumentSpec> pendingDocuments,

    /// A URL to the JSON Schema for this object.
    /// Incorrect name has been replaced. Original name: `$schema`.
    @JsonKey(name: '\$schema') String? schema,
  }) = _LegalAcceptancesView;

  factory LegalAcceptancesView.fromJson(Map<String, Object?> json) =>
      _$LegalAcceptancesViewFromJson(json);
}
