// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_clinic_profile_http_input_body.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_UpdateClinicProfileHttpInputBody _$UpdateClinicProfileHttpInputBodyFromJson(
  Map<String, dynamic> json,
) => _UpdateClinicProfileHttpInputBody(
  address: Address.fromJson(json['address'] as Map<String, dynamic>),
  contacts: ClinicContacts.fromJson(json['contacts'] as Map<String, dynamic>),
  entityType: UpdateClinicProfileHttpInputBodyEntityType.fromJson(
    json['entity_type'] as String,
  ),
  legalName: json['legal_name'] as String,
  tradeName: json['trade_name'] as String,
  schema: json[r'$schema'] as String?,
  countryMetadata: json['country_metadata'] as Map<String, dynamic>?,
  footerText: json['footer_text'] as String?,
  healthFacilityReg: json['health_facility_reg'] as String?,
  primaryColor: json['primary_color'] as String?,
  sanitaryLicenseExpiresAt: json['sanitary_license_expires_at'] as String?,
  sanitaryLicenseNum: json['sanitary_license_num'] as String?,
  taxId: json['tax_id'] as String?,
  taxIdType: json['tax_id_type'] as String?,
  technicalDirectorUserId: json['technical_director_user_id'] as String?,
);

Map<String, dynamic> _$UpdateClinicProfileHttpInputBodyToJson(
  _UpdateClinicProfileHttpInputBody instance,
) => <String, dynamic>{
  'address': instance.address,
  'contacts': instance.contacts,
  'entity_type':
      _$UpdateClinicProfileHttpInputBodyEntityTypeEnumMap[instance.entityType]!,
  'legal_name': instance.legalName,
  'trade_name': instance.tradeName,
  r'$schema': instance.schema,
  'country_metadata': instance.countryMetadata,
  'footer_text': instance.footerText,
  'health_facility_reg': instance.healthFacilityReg,
  'primary_color': instance.primaryColor,
  'sanitary_license_expires_at': instance.sanitaryLicenseExpiresAt,
  'sanitary_license_num': instance.sanitaryLicenseNum,
  'tax_id': instance.taxId,
  'tax_id_type': instance.taxIdType,
  'technical_director_user_id': instance.technicalDirectorUserId,
};

const _$UpdateClinicProfileHttpInputBodyEntityTypeEnumMap = {
  UpdateClinicProfileHttpInputBodyEntityType.individual: 'INDIVIDUAL',
  UpdateClinicProfileHttpInputBodyEntityType.organization: 'ORGANIZATION',
  UpdateClinicProfileHttpInputBodyEntityType.$unknown: r'$unknown',
};
