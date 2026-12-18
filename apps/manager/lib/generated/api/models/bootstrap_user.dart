// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'bootstrap_user.freezed.dart';
part 'bootstrap_user.g.dart';

@Freezed()
abstract class BootstrapUser with _$BootstrapUser {
  const factory BootstrapUser({
    /// Indica se o perfil possui permissão de sigilo clínico (RF-PER-005).
    @JsonKey(name: 'can_view_clinical_data') required bool canViewClinicalData,

    /// Escopo de visibilidade RBAC (OWN, UNIT ou TENANT).
    @JsonKey(name: 'data_scope') required String dataScope,

    /// Nome de exibição do usuário.
    @JsonKey(name: 'display_name') required String displayName,

    /// E-mail do usuário.
    required String email,

    /// Nome completo do usuário.
    @JsonKey(name: 'full_name') required String fullName,

    /// UUID interno do usuário.
    required String id,

    /// Indica se o usuário é cirurgião-dentista.
    @JsonKey(name: 'is_dentist') required bool isDentist,

    /// Código do perfil RBAC efetivo lido do PostgreSQL.
    @JsonKey(name: 'role_code') required String roleCode,

    /// Nome legível do perfil RBAC efetivo.
    @JsonKey(name: 'role_name') required String roleName,

    /// Status atual da conta do usuário.
    required String status,
  }) = _BootstrapUser;

  factory BootstrapUser.fromJson(Map<String, Object?> json) =>
      _$BootstrapUserFromJson(json);
}
