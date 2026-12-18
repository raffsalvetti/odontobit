// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'tenant_usage_dto.freezed.dart';
part 'tenant_usage_dto.g.dart';

@Freezed()
abstract class TenantUsageDto with _$TenantUsageDto {
  const factory TenantUsageDto({
    /// Total atual de profissionais ativos/convidados no tenant.
    @JsonKey(name: 'active_dentists') required int activeDentists,

    /// Total atual de unidades ativas no tenant.
    @JsonKey(name: 'active_units') required int activeUnits,

    /// Total atual de usuários ativos e convidados (ACTIVE + INVITED) no tenant.
    @JsonKey(name: 'active_users') required int activeUsers,

    /// Armazenamento consumido em bytes (tenants.storage_used_bytes).
    @JsonKey(name: 'storage_used_bytes') required int storageUsedBytes,
  }) = _TenantUsageDto;

  factory TenantUsageDto.fromJson(Map<String, Object?> json) =>
      _$TenantUsageDtoFromJson(json);
}
