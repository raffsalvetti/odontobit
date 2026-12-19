// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'clinic_profile_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ClinicProfileDto _$ClinicProfileDtoFromJson(
  Map<String, dynamic> json,
) => _ClinicProfileDto(
  address: Address.fromJson(json['address'] as Map<String, dynamic>),
  clinicalDocsReady: json['clinical_docs_ready'] as bool,
  contacts: ClinicContacts.fromJson(json['contacts'] as Map<String, dynamic>),
  countryMetadata: json['country_metadata'] as Map<String, dynamic>,
  eligibleTechnicalDirectors:
      (json['eligible_technical_directors'] as List<dynamic>)
          .map(
            (e) =>
                EligibleTechnicalDirector.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
  entityType: ClinicProfileDtoEntityType.fromJson(
    json['entity_type'] as String,
  ),
  footerText: json['footer_text'] as String?,
  healthFacilityReg: json['health_facility_reg'] as String?,
  legalName: json['legal_name'] as String,
  logoMonoUrl: json['logo_mono_url'] as String?,
  logoUrl: json['logo_url'] as String?,
  primaryColor: json['primary_color'] as String?,
  sanitaryLicenseExpiresAt: json['sanitary_license_expires_at'] as String?,
  sanitaryLicenseNum: json['sanitary_license_num'] as String?,
  taxIdFormatted: json['tax_id_formatted'] as String?,
  taxIdNormalized: json['tax_id_normalized'] as String?,
  taxIdType: json['tax_id_type'] as String?,
  technicalDirectorUserId: json['technical_director_user_id'] as String?,
  tradeName: json['trade_name'] as String,
  unitId: json['unit_id'] as String,
  version: (json['version'] as num).toInt(),
  schema: json[r'$schema'] as String?,
);

Map<String, dynamic> _$ClinicProfileDtoToJson(_ClinicProfileDto instance) =>
    <String, dynamic>{
      'address': instance.address,
      'clinical_docs_ready': instance.clinicalDocsReady,
      'contacts': instance.contacts,
      'country_metadata': instance.countryMetadata,
      'eligible_technical_directors': instance.eligibleTechnicalDirectors,
      'entity_type': _$ClinicProfileDtoEntityTypeEnumMap[instance.entityType]!,
      'footer_text': instance.footerText,
      'health_facility_reg': instance.healthFacilityReg,
      'legal_name': instance.legalName,
      'logo_mono_url': instance.logoMonoUrl,
      'logo_url': instance.logoUrl,
      'primary_color': instance.primaryColor,
      'sanitary_license_expires_at': instance.sanitaryLicenseExpiresAt,
      'sanitary_license_num': instance.sanitaryLicenseNum,
      'tax_id_formatted': instance.taxIdFormatted,
      'tax_id_normalized': instance.taxIdNormalized,
      'tax_id_type': instance.taxIdType,
      'technical_director_user_id': instance.technicalDirectorUserId,
      'trade_name': instance.tradeName,
      'unit_id': instance.unitId,
      'version': instance.version,
      r'$schema': instance.schema,
    };

const _$ClinicProfileDtoEntityTypeEnumMap = {
  ClinicProfileDtoEntityType.individual: 'INDIVIDUAL',
  ClinicProfileDtoEntityType.organization: 'ORGANIZATION',
  ClinicProfileDtoEntityType.$unknown: r'$unknown',
};
