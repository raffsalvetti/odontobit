// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'client_localization_metadata.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ClientLocalizationMetadata _$ClientLocalizationMetadataFromJson(
  Map<String, dynamic> json,
) => _ClientLocalizationMetadata(
  addressSchema: AddressSchemaMetadata.fromJson(
    json['address_schema'] as Map<String, dynamic>,
  ),
  capabilities: CapabilitiesMetadata.fromJson(
    json['capabilities'] as Map<String, dynamic>,
  ),
  clinicTaxIdTypes: (json['clinic_tax_id_types'] as List<dynamic>)
      .map((e) => ClinicTaxIdTypeSpec.fromJson(e as Map<String, dynamic>))
      .toList(),
  compliance: CompliancePolicy.fromJson(
    json['compliance'] as Map<String, dynamic>,
  ),
  countryCode: json['country_code'] as String,
  currencyCode: json['currency_code'] as String,
  currencyMinorUnits: (json['currency_minor_units'] as num).toInt(),
  defaultTimezone: json['default_timezone'] as String,
  extraClinicFields: (json['extra_clinic_fields'] as List<dynamic>)
      .map((e) => ExtraClinicFieldSpec.fromJson(e as Map<String, dynamic>))
      .toList(),
  isGenericFallback: json['is_generic_fallback'] as bool,
  licenseSchema: LicenseSchemaMetadata.fromJson(
    json['license_schema'] as Map<String, dynamic>,
  ),
  locale: json['locale'] as String,
  moduleCode: json['module_code'] as String,
  paperSizes: (json['paper_sizes'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
  paymentMethods: (json['payment_methods'] as List<dynamic>)
      .map((e) => PaymentMethodSpec.fromJson(e as Map<String, dynamic>))
      .toList(),
  personDocumentTypes: (json['person_document_types'] as List<dynamic>)
      .map((e) => PersonDocumentTypeSpec.fromJson(e as Map<String, dynamic>))
      .toList(),
  supportedLocales: (json['supported_locales'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
  toothNotation: json['tooth_notation'] as String,
);

Map<String, dynamic> _$ClientLocalizationMetadataToJson(
  _ClientLocalizationMetadata instance,
) => <String, dynamic>{
  'address_schema': instance.addressSchema,
  'capabilities': instance.capabilities,
  'clinic_tax_id_types': instance.clinicTaxIdTypes,
  'compliance': instance.compliance,
  'country_code': instance.countryCode,
  'currency_code': instance.currencyCode,
  'currency_minor_units': instance.currencyMinorUnits,
  'default_timezone': instance.defaultTimezone,
  'extra_clinic_fields': instance.extraClinicFields,
  'is_generic_fallback': instance.isGenericFallback,
  'license_schema': instance.licenseSchema,
  'locale': instance.locale,
  'module_code': instance.moduleCode,
  'paper_sizes': instance.paperSizes,
  'payment_methods': instance.paymentMethods,
  'person_document_types': instance.personDocumentTypes,
  'supported_locales': instance.supportedLocales,
  'tooth_notation': instance.toothNotation,
};
