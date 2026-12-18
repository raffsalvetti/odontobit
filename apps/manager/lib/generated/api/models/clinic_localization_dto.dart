// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

import 'active_localization_pack_dto.dart';
import 'available_localization_package_dto.dart';
import 'client_localization_metadata.dart';

part 'clinic_localization_dto.freezed.dart';
part 'clinic_localization_dto.g.dart';

@Freezed()
abstract class ClinicLocalizationDto with _$ClinicLocalizationDto {
  const factory ClinicLocalizationDto({
    /// Identificação do CountryPack efetivamente ativo.
    @JsonKey(name: 'active_pack') required ActiveLocalizationPackDto activePack,

    /// Pacotes de localização instalados inclusos em todos os planos.
    @JsonKey(name: 'available_packages')
    required List<AvailableLocalizationPackageDto> availablePackages,

    /// Código ISO 3166-1 alpha-2 efetivo (coalesce unit/tenant).
    @JsonKey(name: 'country_code') required String countryCode,

    /// Código de moeda ISO 4217 efetivo (coalesce unit/tenant).
    @JsonKey(name: 'currency_code') required String currencyCode,

    /// Região imutável de residência de dados do tenant (somente leitura).
    @JsonKey(name: 'data_region') required String dataRegion,

    /// Tag BCP 47 efetiva da interface (coalesce user/unit/tenant).
    @JsonKey(name: 'effective_ui_locale') required String effectiveUiLocale,

    /// Tag BCP 47 efetiva da unidade/clínica (coalesce unit/tenant).
    required String locale,

    /// Metadados declarativos tipados do CountryPack ativo no idioma efetivo.
    required ClientLocalizationMetadata localization,

    /// Fuso horário IANA efetivo da unidade.
    required String timezone,

    /// UUID da unidade ativa resolvida via X-Unit-Id ou unidade padrão.
    @JsonKey(name: 'unit_id') required String unitId,

    /// Tag BCP 47 preferida do usuário autenticado (null quando herda da unidade/clínica).
    @JsonKey(name: 'user_preferred_locale')
    required String? userPreferredLocale,

    /// Versão otimista da unidade (units.version) para ETag e If-Match.
    required int version,

    /// A URL to the JSON Schema for this object.
    /// Incorrect name has been replaced. Original name: `$schema`.
    @JsonKey(name: '\$schema') String? schema,
  }) = _ClinicLocalizationDto;

  factory ClinicLocalizationDto.fromJson(Map<String, Object?> json) =>
      _$ClinicLocalizationDtoFromJson(json);
}
