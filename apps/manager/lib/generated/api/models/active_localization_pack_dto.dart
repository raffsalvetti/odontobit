// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'active_localization_pack_dto.freezed.dart';
part 'active_localization_pack_dto.g.dart';

@Freezed()
abstract class ActiveLocalizationPackDto with _$ActiveLocalizationPackDto {
  const factory ActiveLocalizationPackDto({
    /// Código do país do pacote ativo (ISO 3166-1 alpha-2 ou GENERIC).
    @JsonKey(name: 'country_code') required String countryCode,

    /// Indica se a unidade está operando sob o fallback GENERIC.
    @JsonKey(name: 'is_generic_fallback') required bool isGenericFallback,

    /// Código do módulo MOD-LOC-<ISO> ou vazio quando GENERIC.
    @JsonKey(name: 'module_code') required String moduleCode,
  }) = _ActiveLocalizationPackDto;

  factory ActiveLocalizationPackDto.fromJson(Map<String, Object?> json) =>
      _$ActiveLocalizationPackDtoFromJson(json);
}
