// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'bootstrap_unit.freezed.dart';
part 'bootstrap_unit.g.dart';

@Freezed()
abstract class BootstrapUnit with _$BootstrapUnit {
  const factory BootstrapUnit({
    /// Nome fantasia ou razão social da clínica nesta unidade.
    @JsonKey(name: 'clinic_name') required String clinicName,

    /// UUID da unidade de atendimento ativa.
    required String id,

    /// Timeout de inatividade da unidade em minutos (RF-CLI-007).
    @JsonKey(name: 'inactivity_timeout_min') required int inactivityTimeoutMin,

    /// Nome da unidade de atendimento.
    required String name,
  }) = _BootstrapUnit;

  factory BootstrapUnit.fromJson(Map<String, Object?> json) =>
      _$BootstrapUnitFromJson(json);
}
