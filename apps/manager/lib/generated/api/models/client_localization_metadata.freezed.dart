// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'client_localization_metadata.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ClientLocalizationMetadata {

/// Esquema de endereço postal e suporte a lookup.
@JsonKey(name: 'address_schema') AddressSchemaMetadata get addressSchema;/// Capacidades dinâmicas derivadas por type assertion ISP.
 CapabilitiesMetadata get capabilities;/// Tipos de documentos fiscais de clínica por entity_type.
@JsonKey(name: 'clinic_tax_id_types') List<ClinicTaxIdTypeSpec> get clinicTaxIdTypes;/// Políticas legais e de retenção da jurisdição.
 CompliancePolicy get compliance;/// Código ISO 3166-1 alpha-2 ou GENERIC.
@JsonKey(name: 'country_code') String get countryCode;/// Código de moeda padrão ISO 4217.
@JsonKey(name: 'currency_code') String get currencyCode;/// Casas decimais ISO 4217 da moeda padrão.
@JsonKey(name: 'currency_minor_units') int get currencyMinorUnits;/// Fuso horário IANA padrão do país.
@JsonKey(name: 'default_timezone') String get defaultTimezone;/// Campos adicionais declarativos de clínica por entity_type.
@JsonKey(name: 'extra_clinic_fields') List<ExtraClinicFieldSpec> get extraClinicFields;/// Indica se o pacote ativo é o fallback GENERIC.
@JsonKey(name: 'is_generic_fallback') bool get isGenericFallback;/// Esquema de validação/exibição de licença de conselho.
@JsonKey(name: 'license_schema') LicenseSchemaMetadata get licenseSchema;/// Locale efetivo BCP 47 dos metadados.
 String get locale;/// Código do módulo MOD-LOC-<ISO> ou vazio para GENERIC.
@JsonKey(name: 'module_code') String get moduleCode;/// Tamanhos de papel suportados.
@JsonKey(name: 'paper_sizes') List<String> get paperSizes;/// Meios de pagamento locais suportados.
@JsonKey(name: 'payment_methods') List<PaymentMethodSpec> get paymentMethods;/// Tipos de documentos pessoais suportados.
@JsonKey(name: 'person_document_types') List<PersonDocumentTypeSpec> get personDocumentTypes;/// Locales BCP 47 suportados pelo pacote.
@JsonKey(name: 'supported_locales') List<String> get supportedLocales;/// Notação de exibição/impressão do odontograma.
@JsonKey(name: 'tooth_notation') String get toothNotation;
/// Create a copy of ClientLocalizationMetadata
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ClientLocalizationMetadataCopyWith<ClientLocalizationMetadata> get copyWith => _$ClientLocalizationMetadataCopyWithImpl<ClientLocalizationMetadata>(this as ClientLocalizationMetadata, _$identity);

  /// Serializes this ClientLocalizationMetadata to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ClientLocalizationMetadata&&(identical(other.addressSchema, addressSchema) || other.addressSchema == addressSchema)&&(identical(other.capabilities, capabilities) || other.capabilities == capabilities)&&const DeepCollectionEquality().equals(other.clinicTaxIdTypes, clinicTaxIdTypes)&&(identical(other.compliance, compliance) || other.compliance == compliance)&&(identical(other.countryCode, countryCode) || other.countryCode == countryCode)&&(identical(other.currencyCode, currencyCode) || other.currencyCode == currencyCode)&&(identical(other.currencyMinorUnits, currencyMinorUnits) || other.currencyMinorUnits == currencyMinorUnits)&&(identical(other.defaultTimezone, defaultTimezone) || other.defaultTimezone == defaultTimezone)&&const DeepCollectionEquality().equals(other.extraClinicFields, extraClinicFields)&&(identical(other.isGenericFallback, isGenericFallback) || other.isGenericFallback == isGenericFallback)&&(identical(other.licenseSchema, licenseSchema) || other.licenseSchema == licenseSchema)&&(identical(other.locale, locale) || other.locale == locale)&&(identical(other.moduleCode, moduleCode) || other.moduleCode == moduleCode)&&const DeepCollectionEquality().equals(other.paperSizes, paperSizes)&&const DeepCollectionEquality().equals(other.paymentMethods, paymentMethods)&&const DeepCollectionEquality().equals(other.personDocumentTypes, personDocumentTypes)&&const DeepCollectionEquality().equals(other.supportedLocales, supportedLocales)&&(identical(other.toothNotation, toothNotation) || other.toothNotation == toothNotation));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,addressSchema,capabilities,const DeepCollectionEquality().hash(clinicTaxIdTypes),compliance,countryCode,currencyCode,currencyMinorUnits,defaultTimezone,const DeepCollectionEquality().hash(extraClinicFields),isGenericFallback,licenseSchema,locale,moduleCode,const DeepCollectionEquality().hash(paperSizes),const DeepCollectionEquality().hash(paymentMethods),const DeepCollectionEquality().hash(personDocumentTypes),const DeepCollectionEquality().hash(supportedLocales),toothNotation);

@override
String toString() {
  return 'ClientLocalizationMetadata(addressSchema: $addressSchema, capabilities: $capabilities, clinicTaxIdTypes: $clinicTaxIdTypes, compliance: $compliance, countryCode: $countryCode, currencyCode: $currencyCode, currencyMinorUnits: $currencyMinorUnits, defaultTimezone: $defaultTimezone, extraClinicFields: $extraClinicFields, isGenericFallback: $isGenericFallback, licenseSchema: $licenseSchema, locale: $locale, moduleCode: $moduleCode, paperSizes: $paperSizes, paymentMethods: $paymentMethods, personDocumentTypes: $personDocumentTypes, supportedLocales: $supportedLocales, toothNotation: $toothNotation)';
}


}

/// @nodoc
abstract mixin class $ClientLocalizationMetadataCopyWith<$Res>  {
  factory $ClientLocalizationMetadataCopyWith(ClientLocalizationMetadata value, $Res Function(ClientLocalizationMetadata) _then) = _$ClientLocalizationMetadataCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'address_schema') AddressSchemaMetadata addressSchema, CapabilitiesMetadata capabilities,@JsonKey(name: 'clinic_tax_id_types') List<ClinicTaxIdTypeSpec> clinicTaxIdTypes, CompliancePolicy compliance,@JsonKey(name: 'country_code') String countryCode,@JsonKey(name: 'currency_code') String currencyCode,@JsonKey(name: 'currency_minor_units') int currencyMinorUnits,@JsonKey(name: 'default_timezone') String defaultTimezone,@JsonKey(name: 'extra_clinic_fields') List<ExtraClinicFieldSpec> extraClinicFields,@JsonKey(name: 'is_generic_fallback') bool isGenericFallback,@JsonKey(name: 'license_schema') LicenseSchemaMetadata licenseSchema, String locale,@JsonKey(name: 'module_code') String moduleCode,@JsonKey(name: 'paper_sizes') List<String> paperSizes,@JsonKey(name: 'payment_methods') List<PaymentMethodSpec> paymentMethods,@JsonKey(name: 'person_document_types') List<PersonDocumentTypeSpec> personDocumentTypes,@JsonKey(name: 'supported_locales') List<String> supportedLocales,@JsonKey(name: 'tooth_notation') String toothNotation
});


$AddressSchemaMetadataCopyWith<$Res> get addressSchema;$CapabilitiesMetadataCopyWith<$Res> get capabilities;$CompliancePolicyCopyWith<$Res> get compliance;$LicenseSchemaMetadataCopyWith<$Res> get licenseSchema;

}
/// @nodoc
class _$ClientLocalizationMetadataCopyWithImpl<$Res>
    implements $ClientLocalizationMetadataCopyWith<$Res> {
  _$ClientLocalizationMetadataCopyWithImpl(this._self, this._then);

  final ClientLocalizationMetadata _self;
  final $Res Function(ClientLocalizationMetadata) _then;

/// Create a copy of ClientLocalizationMetadata
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? addressSchema = null,Object? capabilities = null,Object? clinicTaxIdTypes = null,Object? compliance = null,Object? countryCode = null,Object? currencyCode = null,Object? currencyMinorUnits = null,Object? defaultTimezone = null,Object? extraClinicFields = null,Object? isGenericFallback = null,Object? licenseSchema = null,Object? locale = null,Object? moduleCode = null,Object? paperSizes = null,Object? paymentMethods = null,Object? personDocumentTypes = null,Object? supportedLocales = null,Object? toothNotation = null,}) {
  return _then(_self.copyWith(
addressSchema: null == addressSchema ? _self.addressSchema : addressSchema // ignore: cast_nullable_to_non_nullable
as AddressSchemaMetadata,capabilities: null == capabilities ? _self.capabilities : capabilities // ignore: cast_nullable_to_non_nullable
as CapabilitiesMetadata,clinicTaxIdTypes: null == clinicTaxIdTypes ? _self.clinicTaxIdTypes : clinicTaxIdTypes // ignore: cast_nullable_to_non_nullable
as List<ClinicTaxIdTypeSpec>,compliance: null == compliance ? _self.compliance : compliance // ignore: cast_nullable_to_non_nullable
as CompliancePolicy,countryCode: null == countryCode ? _self.countryCode : countryCode // ignore: cast_nullable_to_non_nullable
as String,currencyCode: null == currencyCode ? _self.currencyCode : currencyCode // ignore: cast_nullable_to_non_nullable
as String,currencyMinorUnits: null == currencyMinorUnits ? _self.currencyMinorUnits : currencyMinorUnits // ignore: cast_nullable_to_non_nullable
as int,defaultTimezone: null == defaultTimezone ? _self.defaultTimezone : defaultTimezone // ignore: cast_nullable_to_non_nullable
as String,extraClinicFields: null == extraClinicFields ? _self.extraClinicFields : extraClinicFields // ignore: cast_nullable_to_non_nullable
as List<ExtraClinicFieldSpec>,isGenericFallback: null == isGenericFallback ? _self.isGenericFallback : isGenericFallback // ignore: cast_nullable_to_non_nullable
as bool,licenseSchema: null == licenseSchema ? _self.licenseSchema : licenseSchema // ignore: cast_nullable_to_non_nullable
as LicenseSchemaMetadata,locale: null == locale ? _self.locale : locale // ignore: cast_nullable_to_non_nullable
as String,moduleCode: null == moduleCode ? _self.moduleCode : moduleCode // ignore: cast_nullable_to_non_nullable
as String,paperSizes: null == paperSizes ? _self.paperSizes : paperSizes // ignore: cast_nullable_to_non_nullable
as List<String>,paymentMethods: null == paymentMethods ? _self.paymentMethods : paymentMethods // ignore: cast_nullable_to_non_nullable
as List<PaymentMethodSpec>,personDocumentTypes: null == personDocumentTypes ? _self.personDocumentTypes : personDocumentTypes // ignore: cast_nullable_to_non_nullable
as List<PersonDocumentTypeSpec>,supportedLocales: null == supportedLocales ? _self.supportedLocales : supportedLocales // ignore: cast_nullable_to_non_nullable
as List<String>,toothNotation: null == toothNotation ? _self.toothNotation : toothNotation // ignore: cast_nullable_to_non_nullable
as String,
  ));
}
/// Create a copy of ClientLocalizationMetadata
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AddressSchemaMetadataCopyWith<$Res> get addressSchema {
  
  return $AddressSchemaMetadataCopyWith<$Res>(_self.addressSchema, (value) {
    return _then(_self.copyWith(addressSchema: value));
  });
}/// Create a copy of ClientLocalizationMetadata
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CapabilitiesMetadataCopyWith<$Res> get capabilities {
  
  return $CapabilitiesMetadataCopyWith<$Res>(_self.capabilities, (value) {
    return _then(_self.copyWith(capabilities: value));
  });
}/// Create a copy of ClientLocalizationMetadata
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CompliancePolicyCopyWith<$Res> get compliance {
  
  return $CompliancePolicyCopyWith<$Res>(_self.compliance, (value) {
    return _then(_self.copyWith(compliance: value));
  });
}/// Create a copy of ClientLocalizationMetadata
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$LicenseSchemaMetadataCopyWith<$Res> get licenseSchema {
  
  return $LicenseSchemaMetadataCopyWith<$Res>(_self.licenseSchema, (value) {
    return _then(_self.copyWith(licenseSchema: value));
  });
}
}


/// Adds pattern-matching-related methods to [ClientLocalizationMetadata].
extension ClientLocalizationMetadataPatterns on ClientLocalizationMetadata {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ClientLocalizationMetadata value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ClientLocalizationMetadata() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ClientLocalizationMetadata value)  $default,){
final _that = this;
switch (_that) {
case _ClientLocalizationMetadata():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ClientLocalizationMetadata value)?  $default,){
final _that = this;
switch (_that) {
case _ClientLocalizationMetadata() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'address_schema')  AddressSchemaMetadata addressSchema,  CapabilitiesMetadata capabilities, @JsonKey(name: 'clinic_tax_id_types')  List<ClinicTaxIdTypeSpec> clinicTaxIdTypes,  CompliancePolicy compliance, @JsonKey(name: 'country_code')  String countryCode, @JsonKey(name: 'currency_code')  String currencyCode, @JsonKey(name: 'currency_minor_units')  int currencyMinorUnits, @JsonKey(name: 'default_timezone')  String defaultTimezone, @JsonKey(name: 'extra_clinic_fields')  List<ExtraClinicFieldSpec> extraClinicFields, @JsonKey(name: 'is_generic_fallback')  bool isGenericFallback, @JsonKey(name: 'license_schema')  LicenseSchemaMetadata licenseSchema,  String locale, @JsonKey(name: 'module_code')  String moduleCode, @JsonKey(name: 'paper_sizes')  List<String> paperSizes, @JsonKey(name: 'payment_methods')  List<PaymentMethodSpec> paymentMethods, @JsonKey(name: 'person_document_types')  List<PersonDocumentTypeSpec> personDocumentTypes, @JsonKey(name: 'supported_locales')  List<String> supportedLocales, @JsonKey(name: 'tooth_notation')  String toothNotation)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ClientLocalizationMetadata() when $default != null:
return $default(_that.addressSchema,_that.capabilities,_that.clinicTaxIdTypes,_that.compliance,_that.countryCode,_that.currencyCode,_that.currencyMinorUnits,_that.defaultTimezone,_that.extraClinicFields,_that.isGenericFallback,_that.licenseSchema,_that.locale,_that.moduleCode,_that.paperSizes,_that.paymentMethods,_that.personDocumentTypes,_that.supportedLocales,_that.toothNotation);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'address_schema')  AddressSchemaMetadata addressSchema,  CapabilitiesMetadata capabilities, @JsonKey(name: 'clinic_tax_id_types')  List<ClinicTaxIdTypeSpec> clinicTaxIdTypes,  CompliancePolicy compliance, @JsonKey(name: 'country_code')  String countryCode, @JsonKey(name: 'currency_code')  String currencyCode, @JsonKey(name: 'currency_minor_units')  int currencyMinorUnits, @JsonKey(name: 'default_timezone')  String defaultTimezone, @JsonKey(name: 'extra_clinic_fields')  List<ExtraClinicFieldSpec> extraClinicFields, @JsonKey(name: 'is_generic_fallback')  bool isGenericFallback, @JsonKey(name: 'license_schema')  LicenseSchemaMetadata licenseSchema,  String locale, @JsonKey(name: 'module_code')  String moduleCode, @JsonKey(name: 'paper_sizes')  List<String> paperSizes, @JsonKey(name: 'payment_methods')  List<PaymentMethodSpec> paymentMethods, @JsonKey(name: 'person_document_types')  List<PersonDocumentTypeSpec> personDocumentTypes, @JsonKey(name: 'supported_locales')  List<String> supportedLocales, @JsonKey(name: 'tooth_notation')  String toothNotation)  $default,) {final _that = this;
switch (_that) {
case _ClientLocalizationMetadata():
return $default(_that.addressSchema,_that.capabilities,_that.clinicTaxIdTypes,_that.compliance,_that.countryCode,_that.currencyCode,_that.currencyMinorUnits,_that.defaultTimezone,_that.extraClinicFields,_that.isGenericFallback,_that.licenseSchema,_that.locale,_that.moduleCode,_that.paperSizes,_that.paymentMethods,_that.personDocumentTypes,_that.supportedLocales,_that.toothNotation);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'address_schema')  AddressSchemaMetadata addressSchema,  CapabilitiesMetadata capabilities, @JsonKey(name: 'clinic_tax_id_types')  List<ClinicTaxIdTypeSpec> clinicTaxIdTypes,  CompliancePolicy compliance, @JsonKey(name: 'country_code')  String countryCode, @JsonKey(name: 'currency_code')  String currencyCode, @JsonKey(name: 'currency_minor_units')  int currencyMinorUnits, @JsonKey(name: 'default_timezone')  String defaultTimezone, @JsonKey(name: 'extra_clinic_fields')  List<ExtraClinicFieldSpec> extraClinicFields, @JsonKey(name: 'is_generic_fallback')  bool isGenericFallback, @JsonKey(name: 'license_schema')  LicenseSchemaMetadata licenseSchema,  String locale, @JsonKey(name: 'module_code')  String moduleCode, @JsonKey(name: 'paper_sizes')  List<String> paperSizes, @JsonKey(name: 'payment_methods')  List<PaymentMethodSpec> paymentMethods, @JsonKey(name: 'person_document_types')  List<PersonDocumentTypeSpec> personDocumentTypes, @JsonKey(name: 'supported_locales')  List<String> supportedLocales, @JsonKey(name: 'tooth_notation')  String toothNotation)?  $default,) {final _that = this;
switch (_that) {
case _ClientLocalizationMetadata() when $default != null:
return $default(_that.addressSchema,_that.capabilities,_that.clinicTaxIdTypes,_that.compliance,_that.countryCode,_that.currencyCode,_that.currencyMinorUnits,_that.defaultTimezone,_that.extraClinicFields,_that.isGenericFallback,_that.licenseSchema,_that.locale,_that.moduleCode,_that.paperSizes,_that.paymentMethods,_that.personDocumentTypes,_that.supportedLocales,_that.toothNotation);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ClientLocalizationMetadata implements ClientLocalizationMetadata {
  const _ClientLocalizationMetadata({@JsonKey(name: 'address_schema') required this.addressSchema, required this.capabilities, @JsonKey(name: 'clinic_tax_id_types') required final  List<ClinicTaxIdTypeSpec> clinicTaxIdTypes, required this.compliance, @JsonKey(name: 'country_code') required this.countryCode, @JsonKey(name: 'currency_code') required this.currencyCode, @JsonKey(name: 'currency_minor_units') required this.currencyMinorUnits, @JsonKey(name: 'default_timezone') required this.defaultTimezone, @JsonKey(name: 'extra_clinic_fields') required final  List<ExtraClinicFieldSpec> extraClinicFields, @JsonKey(name: 'is_generic_fallback') required this.isGenericFallback, @JsonKey(name: 'license_schema') required this.licenseSchema, required this.locale, @JsonKey(name: 'module_code') required this.moduleCode, @JsonKey(name: 'paper_sizes') required final  List<String> paperSizes, @JsonKey(name: 'payment_methods') required final  List<PaymentMethodSpec> paymentMethods, @JsonKey(name: 'person_document_types') required final  List<PersonDocumentTypeSpec> personDocumentTypes, @JsonKey(name: 'supported_locales') required final  List<String> supportedLocales, @JsonKey(name: 'tooth_notation') required this.toothNotation}): _clinicTaxIdTypes = clinicTaxIdTypes,_extraClinicFields = extraClinicFields,_paperSizes = paperSizes,_paymentMethods = paymentMethods,_personDocumentTypes = personDocumentTypes,_supportedLocales = supportedLocales;
  factory _ClientLocalizationMetadata.fromJson(Map<String, dynamic> json) => _$ClientLocalizationMetadataFromJson(json);

/// Esquema de endereço postal e suporte a lookup.
@override@JsonKey(name: 'address_schema') final  AddressSchemaMetadata addressSchema;
/// Capacidades dinâmicas derivadas por type assertion ISP.
@override final  CapabilitiesMetadata capabilities;
/// Tipos de documentos fiscais de clínica por entity_type.
 final  List<ClinicTaxIdTypeSpec> _clinicTaxIdTypes;
/// Tipos de documentos fiscais de clínica por entity_type.
@override@JsonKey(name: 'clinic_tax_id_types') List<ClinicTaxIdTypeSpec> get clinicTaxIdTypes {
  if (_clinicTaxIdTypes is EqualUnmodifiableListView) return _clinicTaxIdTypes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_clinicTaxIdTypes);
}

/// Políticas legais e de retenção da jurisdição.
@override final  CompliancePolicy compliance;
/// Código ISO 3166-1 alpha-2 ou GENERIC.
@override@JsonKey(name: 'country_code') final  String countryCode;
/// Código de moeda padrão ISO 4217.
@override@JsonKey(name: 'currency_code') final  String currencyCode;
/// Casas decimais ISO 4217 da moeda padrão.
@override@JsonKey(name: 'currency_minor_units') final  int currencyMinorUnits;
/// Fuso horário IANA padrão do país.
@override@JsonKey(name: 'default_timezone') final  String defaultTimezone;
/// Campos adicionais declarativos de clínica por entity_type.
 final  List<ExtraClinicFieldSpec> _extraClinicFields;
/// Campos adicionais declarativos de clínica por entity_type.
@override@JsonKey(name: 'extra_clinic_fields') List<ExtraClinicFieldSpec> get extraClinicFields {
  if (_extraClinicFields is EqualUnmodifiableListView) return _extraClinicFields;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_extraClinicFields);
}

/// Indica se o pacote ativo é o fallback GENERIC.
@override@JsonKey(name: 'is_generic_fallback') final  bool isGenericFallback;
/// Esquema de validação/exibição de licença de conselho.
@override@JsonKey(name: 'license_schema') final  LicenseSchemaMetadata licenseSchema;
/// Locale efetivo BCP 47 dos metadados.
@override final  String locale;
/// Código do módulo MOD-LOC-<ISO> ou vazio para GENERIC.
@override@JsonKey(name: 'module_code') final  String moduleCode;
/// Tamanhos de papel suportados.
 final  List<String> _paperSizes;
/// Tamanhos de papel suportados.
@override@JsonKey(name: 'paper_sizes') List<String> get paperSizes {
  if (_paperSizes is EqualUnmodifiableListView) return _paperSizes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_paperSizes);
}

/// Meios de pagamento locais suportados.
 final  List<PaymentMethodSpec> _paymentMethods;
/// Meios de pagamento locais suportados.
@override@JsonKey(name: 'payment_methods') List<PaymentMethodSpec> get paymentMethods {
  if (_paymentMethods is EqualUnmodifiableListView) return _paymentMethods;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_paymentMethods);
}

/// Tipos de documentos pessoais suportados.
 final  List<PersonDocumentTypeSpec> _personDocumentTypes;
/// Tipos de documentos pessoais suportados.
@override@JsonKey(name: 'person_document_types') List<PersonDocumentTypeSpec> get personDocumentTypes {
  if (_personDocumentTypes is EqualUnmodifiableListView) return _personDocumentTypes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_personDocumentTypes);
}

/// Locales BCP 47 suportados pelo pacote.
 final  List<String> _supportedLocales;
/// Locales BCP 47 suportados pelo pacote.
@override@JsonKey(name: 'supported_locales') List<String> get supportedLocales {
  if (_supportedLocales is EqualUnmodifiableListView) return _supportedLocales;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_supportedLocales);
}

/// Notação de exibição/impressão do odontograma.
@override@JsonKey(name: 'tooth_notation') final  String toothNotation;

/// Create a copy of ClientLocalizationMetadata
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ClientLocalizationMetadataCopyWith<_ClientLocalizationMetadata> get copyWith => __$ClientLocalizationMetadataCopyWithImpl<_ClientLocalizationMetadata>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ClientLocalizationMetadataToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ClientLocalizationMetadata&&(identical(other.addressSchema, addressSchema) || other.addressSchema == addressSchema)&&(identical(other.capabilities, capabilities) || other.capabilities == capabilities)&&const DeepCollectionEquality().equals(other._clinicTaxIdTypes, _clinicTaxIdTypes)&&(identical(other.compliance, compliance) || other.compliance == compliance)&&(identical(other.countryCode, countryCode) || other.countryCode == countryCode)&&(identical(other.currencyCode, currencyCode) || other.currencyCode == currencyCode)&&(identical(other.currencyMinorUnits, currencyMinorUnits) || other.currencyMinorUnits == currencyMinorUnits)&&(identical(other.defaultTimezone, defaultTimezone) || other.defaultTimezone == defaultTimezone)&&const DeepCollectionEquality().equals(other._extraClinicFields, _extraClinicFields)&&(identical(other.isGenericFallback, isGenericFallback) || other.isGenericFallback == isGenericFallback)&&(identical(other.licenseSchema, licenseSchema) || other.licenseSchema == licenseSchema)&&(identical(other.locale, locale) || other.locale == locale)&&(identical(other.moduleCode, moduleCode) || other.moduleCode == moduleCode)&&const DeepCollectionEquality().equals(other._paperSizes, _paperSizes)&&const DeepCollectionEquality().equals(other._paymentMethods, _paymentMethods)&&const DeepCollectionEquality().equals(other._personDocumentTypes, _personDocumentTypes)&&const DeepCollectionEquality().equals(other._supportedLocales, _supportedLocales)&&(identical(other.toothNotation, toothNotation) || other.toothNotation == toothNotation));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,addressSchema,capabilities,const DeepCollectionEquality().hash(_clinicTaxIdTypes),compliance,countryCode,currencyCode,currencyMinorUnits,defaultTimezone,const DeepCollectionEquality().hash(_extraClinicFields),isGenericFallback,licenseSchema,locale,moduleCode,const DeepCollectionEquality().hash(_paperSizes),const DeepCollectionEquality().hash(_paymentMethods),const DeepCollectionEquality().hash(_personDocumentTypes),const DeepCollectionEquality().hash(_supportedLocales),toothNotation);

@override
String toString() {
  return 'ClientLocalizationMetadata(addressSchema: $addressSchema, capabilities: $capabilities, clinicTaxIdTypes: $clinicTaxIdTypes, compliance: $compliance, countryCode: $countryCode, currencyCode: $currencyCode, currencyMinorUnits: $currencyMinorUnits, defaultTimezone: $defaultTimezone, extraClinicFields: $extraClinicFields, isGenericFallback: $isGenericFallback, licenseSchema: $licenseSchema, locale: $locale, moduleCode: $moduleCode, paperSizes: $paperSizes, paymentMethods: $paymentMethods, personDocumentTypes: $personDocumentTypes, supportedLocales: $supportedLocales, toothNotation: $toothNotation)';
}


}

/// @nodoc
abstract mixin class _$ClientLocalizationMetadataCopyWith<$Res> implements $ClientLocalizationMetadataCopyWith<$Res> {
  factory _$ClientLocalizationMetadataCopyWith(_ClientLocalizationMetadata value, $Res Function(_ClientLocalizationMetadata) _then) = __$ClientLocalizationMetadataCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'address_schema') AddressSchemaMetadata addressSchema, CapabilitiesMetadata capabilities,@JsonKey(name: 'clinic_tax_id_types') List<ClinicTaxIdTypeSpec> clinicTaxIdTypes, CompliancePolicy compliance,@JsonKey(name: 'country_code') String countryCode,@JsonKey(name: 'currency_code') String currencyCode,@JsonKey(name: 'currency_minor_units') int currencyMinorUnits,@JsonKey(name: 'default_timezone') String defaultTimezone,@JsonKey(name: 'extra_clinic_fields') List<ExtraClinicFieldSpec> extraClinicFields,@JsonKey(name: 'is_generic_fallback') bool isGenericFallback,@JsonKey(name: 'license_schema') LicenseSchemaMetadata licenseSchema, String locale,@JsonKey(name: 'module_code') String moduleCode,@JsonKey(name: 'paper_sizes') List<String> paperSizes,@JsonKey(name: 'payment_methods') List<PaymentMethodSpec> paymentMethods,@JsonKey(name: 'person_document_types') List<PersonDocumentTypeSpec> personDocumentTypes,@JsonKey(name: 'supported_locales') List<String> supportedLocales,@JsonKey(name: 'tooth_notation') String toothNotation
});


@override $AddressSchemaMetadataCopyWith<$Res> get addressSchema;@override $CapabilitiesMetadataCopyWith<$Res> get capabilities;@override $CompliancePolicyCopyWith<$Res> get compliance;@override $LicenseSchemaMetadataCopyWith<$Res> get licenseSchema;

}
/// @nodoc
class __$ClientLocalizationMetadataCopyWithImpl<$Res>
    implements _$ClientLocalizationMetadataCopyWith<$Res> {
  __$ClientLocalizationMetadataCopyWithImpl(this._self, this._then);

  final _ClientLocalizationMetadata _self;
  final $Res Function(_ClientLocalizationMetadata) _then;

/// Create a copy of ClientLocalizationMetadata
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? addressSchema = null,Object? capabilities = null,Object? clinicTaxIdTypes = null,Object? compliance = null,Object? countryCode = null,Object? currencyCode = null,Object? currencyMinorUnits = null,Object? defaultTimezone = null,Object? extraClinicFields = null,Object? isGenericFallback = null,Object? licenseSchema = null,Object? locale = null,Object? moduleCode = null,Object? paperSizes = null,Object? paymentMethods = null,Object? personDocumentTypes = null,Object? supportedLocales = null,Object? toothNotation = null,}) {
  return _then(_ClientLocalizationMetadata(
addressSchema: null == addressSchema ? _self.addressSchema : addressSchema // ignore: cast_nullable_to_non_nullable
as AddressSchemaMetadata,capabilities: null == capabilities ? _self.capabilities : capabilities // ignore: cast_nullable_to_non_nullable
as CapabilitiesMetadata,clinicTaxIdTypes: null == clinicTaxIdTypes ? _self._clinicTaxIdTypes : clinicTaxIdTypes // ignore: cast_nullable_to_non_nullable
as List<ClinicTaxIdTypeSpec>,compliance: null == compliance ? _self.compliance : compliance // ignore: cast_nullable_to_non_nullable
as CompliancePolicy,countryCode: null == countryCode ? _self.countryCode : countryCode // ignore: cast_nullable_to_non_nullable
as String,currencyCode: null == currencyCode ? _self.currencyCode : currencyCode // ignore: cast_nullable_to_non_nullable
as String,currencyMinorUnits: null == currencyMinorUnits ? _self.currencyMinorUnits : currencyMinorUnits // ignore: cast_nullable_to_non_nullable
as int,defaultTimezone: null == defaultTimezone ? _self.defaultTimezone : defaultTimezone // ignore: cast_nullable_to_non_nullable
as String,extraClinicFields: null == extraClinicFields ? _self._extraClinicFields : extraClinicFields // ignore: cast_nullable_to_non_nullable
as List<ExtraClinicFieldSpec>,isGenericFallback: null == isGenericFallback ? _self.isGenericFallback : isGenericFallback // ignore: cast_nullable_to_non_nullable
as bool,licenseSchema: null == licenseSchema ? _self.licenseSchema : licenseSchema // ignore: cast_nullable_to_non_nullable
as LicenseSchemaMetadata,locale: null == locale ? _self.locale : locale // ignore: cast_nullable_to_non_nullable
as String,moduleCode: null == moduleCode ? _self.moduleCode : moduleCode // ignore: cast_nullable_to_non_nullable
as String,paperSizes: null == paperSizes ? _self._paperSizes : paperSizes // ignore: cast_nullable_to_non_nullable
as List<String>,paymentMethods: null == paymentMethods ? _self._paymentMethods : paymentMethods // ignore: cast_nullable_to_non_nullable
as List<PaymentMethodSpec>,personDocumentTypes: null == personDocumentTypes ? _self._personDocumentTypes : personDocumentTypes // ignore: cast_nullable_to_non_nullable
as List<PersonDocumentTypeSpec>,supportedLocales: null == supportedLocales ? _self._supportedLocales : supportedLocales // ignore: cast_nullable_to_non_nullable
as List<String>,toothNotation: null == toothNotation ? _self.toothNotation : toothNotation // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

/// Create a copy of ClientLocalizationMetadata
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AddressSchemaMetadataCopyWith<$Res> get addressSchema {
  
  return $AddressSchemaMetadataCopyWith<$Res>(_self.addressSchema, (value) {
    return _then(_self.copyWith(addressSchema: value));
  });
}/// Create a copy of ClientLocalizationMetadata
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CapabilitiesMetadataCopyWith<$Res> get capabilities {
  
  return $CapabilitiesMetadataCopyWith<$Res>(_self.capabilities, (value) {
    return _then(_self.copyWith(capabilities: value));
  });
}/// Create a copy of ClientLocalizationMetadata
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CompliancePolicyCopyWith<$Res> get compliance {
  
  return $CompliancePolicyCopyWith<$Res>(_self.compliance, (value) {
    return _then(_self.copyWith(compliance: value));
  });
}/// Create a copy of ClientLocalizationMetadata
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$LicenseSchemaMetadataCopyWith<$Res> get licenseSchema {
  
  return $LicenseSchemaMetadataCopyWith<$Res>(_self.licenseSchema, (value) {
    return _then(_self.copyWith(licenseSchema: value));
  });
}
}

// dart format on
