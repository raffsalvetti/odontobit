// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

import 'bootstrap_plan_limits.dart';
import 'module_entitlement_dto.dart';
import 'tenant_usage_dto.dart';

part 'tenant_modules_http_output_body.freezed.dart';
part 'tenant_modules_http_output_body.g.dart';

@Freezed()
abstract class TenantModulesHttpOutputBody with _$TenantModulesHttpOutputBody {
  const factory TenantModulesHttpOutputBody({
    /// Lista tipada dos módulos do tenant com estado efetivo e dependências.
    required List<ModuleEntitlementDto> modules,

    /// Código do plano comercial vigente do tenant.
    @JsonKey(name: 'plan_code') required String planCode,

    /// Tetos comerciais efetivos do plano do tenant.
    @JsonKey(name: 'plan_limits') required BootstrapPlanLimits planLimits,

    /// Status operacional da assinatura (PENDING_PAYMENT, ACTIVE, GRACE_PERIOD, READ_ONLY, SUSPENDED).
    @JsonKey(name: 'tenant_status') required String tenantStatus,

    /// Contadores agregados reais de consumo comercial do tenant.
    required TenantUsageDto usage,

    /// A URL to the JSON Schema for this object.
    /// Incorrect name has been replaced. Original name: `$schema`.
    @JsonKey(name: '\$schema') String? schema,
  }) = _TenantModulesHttpOutputBody;

  factory TenantModulesHttpOutputBody.fromJson(Map<String, Object?> json) =>
      _$TenantModulesHttpOutputBodyFromJson(json);
}
