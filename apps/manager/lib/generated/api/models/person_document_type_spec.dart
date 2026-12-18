// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'person_document_type_spec.freezed.dart';
part 'person_document_type_spec.g.dart';

@Freezed()
abstract class PersonDocumentTypeSpec with _$PersonDocumentTypeSpec {
  const factory PersonDocumentTypeSpec({
    /// Código canônico do documento (ex.: CPF, PASSPORT).
    required String code,

    /// Rótulo padrão de fallback.
    @JsonKey(name: 'fallback_label') required String fallbackLabel,

    /// Indica se é o tipo de documento padrão.
    @JsonKey(name: 'is_default') required bool isDefault,

    /// Chave i18n (.arb) do rótulo.
    @JsonKey(name: 'label_key') required String labelKey,

    /// Máscara declarativa opcional para preenchimento na UI.
    String? mask,

    /// Expressão regular opcional de pré-validação.
    String? pattern,

    /// Indica se exige país emissor ISO 3166-1 alpha-2.
    @JsonKey(name: 'requires_issuing_country') bool? requiresIssuingCountry,
  }) = _PersonDocumentTypeSpec;

  factory PersonDocumentTypeSpec.fromJson(Map<String, Object?> json) =>
      _$PersonDocumentTypeSpecFromJson(json);
}
