// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'module_entitlement_dto.freezed.dart';
part 'module_entitlement_dto.g.dart';

@Freezed()
abstract class ModuleEntitlementDto with _$ModuleEntitlementDto {
  const factory ModuleEntitlementDto({
    /// Código canônico do módulo (ex.: MOD-CORE, MOD-FIN, MOD-LOC-<ISO>).
    required String code,

    /// Indica se o módulo está habilitado comercialmente na assinatura.
    @JsonKey(name: 'contracted_enabled') required bool contractedEnabled,

    /// Dependências obrigatórias diretas do módulo (RF-MOD-002).
    required List<String> dependencies,

    /// Estado efetivo (contracted_enabled AND operational_enabled e vigente).
    @JsonKey(name: 'effective_enabled') required bool effectiveEnabled,

    /// Indica se o módulo faz parte da base obrigatória imutável.
    @JsonKey(name: 'is_base') required bool isBase,

    /// Indica se o módulo está operacionalmente visível para a clínica.
    @JsonKey(name: 'operational_enabled') required bool operationalEnabled,

    /// Limites específicos adicionais configurados para o módulo.
    @JsonKey(name: 'limits_json') Map<String, dynamic>? limitsJson,

    /// Data limite opcional de vigência ou trial do módulo.
    @JsonKey(name: 'valid_until') DateTime? validUntil,
  }) = _ModuleEntitlementDto;

  factory ModuleEntitlementDto.fromJson(Map<String, Object?> json) =>
      _$ModuleEntitlementDtoFromJson(json);
}
