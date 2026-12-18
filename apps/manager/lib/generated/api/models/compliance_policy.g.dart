// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'compliance_policy.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CompliancePolicy _$CompliancePolicyFromJson(Map<String, dynamic> json) =>
    _CompliancePolicy(
      ageOfMajority: (json['age_of_majority'] as num).toInt(),
      privacyFramework: json['privacy_framework'] as String,
      requiresLicenseOnClinicalDocs:
          json['requires_license_on_clinical_docs'] as bool,
      retentionYears: (json['retention_years'] as num).toInt(),
    );

Map<String, dynamic> _$CompliancePolicyToJson(
  _CompliancePolicy instance,
) => <String, dynamic>{
  'age_of_majority': instance.ageOfMajority,
  'privacy_framework': instance.privacyFramework,
  'requires_license_on_clinical_docs': instance.requiresLicenseOnClinicalDocs,
  'retention_years': instance.retentionYears,
};
