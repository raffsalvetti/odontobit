// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

import 'select_option_spec.dart';

part 'extra_clinic_field_spec.freezed.dart';
part 'extra_clinic_field_spec.g.dart';

@Freezed()
abstract class ExtraClinicFieldSpec with _$ExtraClinicFieldSpec {
  const factory ExtraClinicFieldSpec({
    /// Tipos de entidade aplicáveis (INDIVIDUAL, ORGANIZATION).
    @JsonKey(name: 'entity_types') required List<String> entityTypes,

    /// Rótulo padrão de fallback.
    @JsonKey(name: 'fallback_label') required String fallbackLabel,

    /// Chave oficial aceita em country_metadata_json.
    required String key,

    /// Chave i18n (.arb) do rótulo.
    @JsonKey(name: 'label_key') required String labelKey,

    /// Indica se o campo é obrigatório.
    /// The name has been replaced because it contains a keyword. Original name: `required`.
    @JsonKey(name: 'required') required bool requiredValue,

    /// Tipo de dado do campo (ex.: string, enum).
    required String type,

    /// Máscara declarativa opcional para preenchimento na UI.
    String? mask,

    /// Tamanho máximo aceito para o campo.
    @JsonKey(name: 'max_length') int? maxLength,

    /// Opções tipadas com label_key e fallback_label quando type=enum.
    @JsonKey(name: 'option_specs') List<SelectOptionSpec>? optionSpecs,

    /// Valores válidos quando type=enum (compatibilidade).
    List<String>? options,

    /// Expressão regular opcional de pré-validação.
    String? pattern,
  }) = _ExtraClinicFieldSpec;

  factory ExtraClinicFieldSpec.fromJson(Map<String, Object?> json) =>
      _$ExtraClinicFieldSpecFromJson(json);
}
