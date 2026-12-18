// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'bootstrap_plan_limits.freezed.dart';
part 'bootstrap_plan_limits.g.dart';

@Freezed()
abstract class BootstrapPlanLimits with _$BootstrapPlanLimits {
  const factory BootstrapPlanLimits({
    /// Limite máximo de profissionais ativos (null = ilimitado).
    @JsonKey(name: 'max_active_dentists') required int? maxActiveDentists,

    /// Limite máximo de usuários ativos/convidados (null = ilimitado).
    @JsonKey(name: 'max_active_users') required int? maxActiveUsers,

    /// Limite máximo de armazenamento em bytes (null = ilimitado).
    @JsonKey(name: 'max_storage_bytes') required int? maxStorageBytes,

    /// Limite máximo de unidades/filiais (null = ilimitado).
    @JsonKey(name: 'max_units') required int? maxUnits,

    /// Indica se o plano aceita expansão de cota.
    @JsonKey(name: 'allow_quota_expansion') bool? allowQuotaExpansion,

    /// Limite opcional de arquivos armazenados (null = ilimitado).
    @JsonKey(name: 'max_files') int? maxFiles,

    /// Limite opcional de pacientes ativos (null = ilimitado).
    @JsonKey(name: 'max_patients') int? maxPatients,
  }) = _BootstrapPlanLimits;

  factory BootstrapPlanLimits.fromJson(Map<String, Object?> json) =>
      _$BootstrapPlanLimitsFromJson(json);
}
