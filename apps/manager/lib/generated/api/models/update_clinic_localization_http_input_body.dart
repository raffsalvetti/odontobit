// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'update_clinic_localization_http_input_body.freezed.dart';
part 'update_clinic_localization_http_input_body.g.dart';

@Freezed()
abstract class UpdateClinicLocalizationHttpInputBody
    with _$UpdateClinicLocalizationHttpInputBody {
  const factory UpdateClinicLocalizationHttpInputBody({
    /// Confirmação explícita de ciência do impacto da alternância regional (deve ser true).
    @JsonKey(name: 'confirm_impact') required bool confirmImpact,

    /// Código de país ISO 3166-1 alpha-2 (ex.: BR, BO, US).
    @JsonKey(name: 'country_code') required String countryCode,

    /// Código de moeda ISO 4217 (ex.: BRL, BOB, USD).
    @JsonKey(name: 'currency_code') required String currencyCode,

    /// Tag de idioma/região BCP 47 (ex.: pt-BR, es-BO).
    required String locale,

    /// Fuso horário IANA (ex.: America/Sao_Paulo, America/La_Paz).
    required String timezone,

    /// A URL to the JSON Schema for this object.
    /// Incorrect name has been replaced. Original name: `$schema`.
    @JsonKey(name: '\$schema') String? schema,
  }) = _UpdateClinicLocalizationHttpInputBody;

  factory UpdateClinicLocalizationHttpInputBody.fromJson(
    Map<String, Object?> json,
  ) => _$UpdateClinicLocalizationHttpInputBodyFromJson(json);
}
