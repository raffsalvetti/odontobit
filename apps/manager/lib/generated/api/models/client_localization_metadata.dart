// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

import 'address_schema_metadata.dart';
import 'capabilities_metadata.dart';
import 'clinic_tax_id_type_spec.dart';
import 'compliance_policy.dart';
import 'extra_clinic_field_spec.dart';
import 'license_schema_metadata.dart';
import 'payment_method_spec.dart';
import 'person_document_type_spec.dart';

part 'client_localization_metadata.freezed.dart';
part 'client_localization_metadata.g.dart';

@Freezed()
abstract class ClientLocalizationMetadata with _$ClientLocalizationMetadata {
  const factory ClientLocalizationMetadata({
    /// Esquema de endereço postal e suporte a lookup.
    @JsonKey(name: 'address_schema')
    required AddressSchemaMetadata addressSchema,

    /// Capacidades dinâmicas derivadas por type assertion ISP.
    required CapabilitiesMetadata capabilities,

    /// Tipos de documentos fiscais de clínica por entity_type.
    @JsonKey(name: 'clinic_tax_id_types')
    required List<ClinicTaxIdTypeSpec> clinicTaxIdTypes,

    /// Políticas legais e de retenção da jurisdição.
    required CompliancePolicy compliance,

    /// Código ISO 3166-1 alpha-2 ou GENERIC.
    @JsonKey(name: 'country_code') required String countryCode,

    /// Código de moeda padrão ISO 4217.
    @JsonKey(name: 'currency_code') required String currencyCode,

    /// Casas decimais ISO 4217 da moeda padrão.
    @JsonKey(name: 'currency_minor_units') required int currencyMinorUnits,

    /// Fuso horário IANA padrão do país.
    @JsonKey(name: 'default_timezone') required String defaultTimezone,

    /// Campos adicionais declarativos de clínica por entity_type.
    @JsonKey(name: 'extra_clinic_fields')
    required List<ExtraClinicFieldSpec> extraClinicFields,

    /// Indica se o pacote ativo é o fallback GENERIC.
    @JsonKey(name: 'is_generic_fallback') required bool isGenericFallback,

    /// Esquema de validação/exibição de licença de conselho.
    @JsonKey(name: 'license_schema')
    required LicenseSchemaMetadata licenseSchema,

    /// Locale efetivo BCP 47 dos metadados.
    required String locale,

    /// Código do módulo MOD-LOC-<ISO> ou vazio para GENERIC.
    @JsonKey(name: 'module_code') required String moduleCode,

    /// Tamanhos de papel suportados.
    @JsonKey(name: 'paper_sizes') required List<String> paperSizes,

    /// Meios de pagamento locais suportados.
    @JsonKey(name: 'payment_methods')
    required List<PaymentMethodSpec> paymentMethods,

    /// Tipos de documentos pessoais suportados.
    @JsonKey(name: 'person_document_types')
    required List<PersonDocumentTypeSpec> personDocumentTypes,

    /// Locales BCP 47 suportados pelo pacote.
    @JsonKey(name: 'supported_locales') required List<String> supportedLocales,

    /// Notação de exibição/impressão do odontograma.
    @JsonKey(name: 'tooth_notation') required String toothNotation,
  }) = _ClientLocalizationMetadata;

  factory ClientLocalizationMetadata.fromJson(Map<String, Object?> json) =>
      _$ClientLocalizationMetadataFromJson(json);
}
