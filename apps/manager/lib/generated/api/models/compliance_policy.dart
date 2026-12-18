// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'compliance_policy.freezed.dart';
part 'compliance_policy.g.dart';

@Freezed()
abstract class CompliancePolicy with _$CompliancePolicy {
  const factory CompliancePolicy({
    /// Idade de maioridade civil na jurisdição.
    @JsonKey(name: 'age_of_majority') required int ageOfMajority,

    /// Arcabouço regulatório de privacidade (ex.: LGPD, GENERIC).
    @JsonKey(name: 'privacy_framework') required String privacyFramework,

    /// Indica se documentos clínicos exigem licença de conselho ativa.
    @JsonKey(name: 'requires_license_on_clinical_docs')
    required bool requiresLicenseOnClinicalDocs,

    /// Prazo mínimo legal de guarda de prontuários em anos.
    @JsonKey(name: 'retention_years') required int retentionYears,
  }) = _CompliancePolicy;

  factory CompliancePolicy.fromJson(Map<String, Object?> json) =>
      _$CompliancePolicyFromJson(json);
}
