// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'clinic_tax_id_type_spec.freezed.dart';
part 'clinic_tax_id_type_spec.g.dart';

@Freezed()
abstract class ClinicTaxIdTypeSpec with _$ClinicTaxIdTypeSpec {
  const factory ClinicTaxIdTypeSpec({
    /// Código canônico do documento fiscal (ex.: CPF, CNPJ).
    required String code,

    /// Tipo de entidade aplicável (INDIVIDUAL ou ORGANIZATION).
    @JsonKey(name: 'entity_type') required String entityType,

    /// Rótulo padrão de fallback.
    @JsonKey(name: 'fallback_label') required String fallbackLabel,

    /// Chave i18n (.arb) do rótulo.
    @JsonKey(name: 'label_key') required String labelKey,

    /// Máscara declarativa opcional para preenchimento na UI.
    String? mask,

    /// Expressão regular opcional de pré-validação.
    String? pattern,
  }) = _ClinicTaxIdTypeSpec;

  factory ClinicTaxIdTypeSpec.fromJson(Map<String, Object?> json) =>
      _$ClinicTaxIdTypeSpecFromJson(json);
}
