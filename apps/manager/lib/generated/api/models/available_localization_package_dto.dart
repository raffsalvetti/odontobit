// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'available_localization_package_dto.freezed.dart';
part 'available_localization_package_dto.g.dart';

@Freezed()
abstract class AvailableLocalizationPackageDto
    with _$AvailableLocalizationPackageDto {
  const factory AvailableLocalizationPackageDto({
    /// Código do país do pacote (ISO 3166-1 alpha-2 ou GENERIC).
    @JsonKey(name: 'country_code') required String countryCode,

    /// Código de moeda ISO 4217 padrão do pacote.
    @JsonKey(name: 'default_currency') required String defaultCurrency,

    /// Locale BCP 47 padrão do pacote.
    @JsonKey(name: 'default_locale') required String defaultLocale,

    /// Fuso horário IANA padrão do pacote.
    @JsonKey(name: 'default_timezone') required String defaultTimezone,

    /// Indica que o pacote é incluso automaticamente em todos os planos (RN-LOC-004).
    @JsonKey(name: 'included_in_plan') required bool includedInPlan,

    /// Indica se corresponde ao fallback global GENERIC.
    @JsonKey(name: 'is_generic_fallback') required bool isGenericFallback,

    /// Código do módulo MOD-LOC-<ISO> ou vazio para GENERIC.
    @JsonKey(name: 'module_code') required String moduleCode,

    /// Tags BCP 47 suportadas pelo pacote.
    @JsonKey(name: 'supported_locales') required List<String> supportedLocales,
  }) = _AvailableLocalizationPackageDto;

  factory AvailableLocalizationPackageDto.fromJson(Map<String, Object?> json) =>
      _$AvailableLocalizationPackageDtoFromJson(json);
}
