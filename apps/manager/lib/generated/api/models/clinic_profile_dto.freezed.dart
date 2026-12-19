// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'clinic_profile_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ClinicProfileDto {

/// Endereço postal global da clínica/unidade.
 Address get address;/// Indica se a clínica atende aos requisitos mínimos para emissão de documentos clínicos (RN-CLI-003).
@JsonKey(name: 'clinical_docs_ready') bool get clinicalDocsReady;/// Contatos institucionais da clínica (telefone e WhatsApp em formato livre, e-mail, website e redes sociais).
 ClinicContacts get contacts;/// Metadados regionais específicos validados pelo CountryPack ativo.
@JsonKey(name: 'country_metadata') Map<String, dynamic> get countryMetadata;/// Lista enxuta de usuários habilitados e ativos elegíveis como Responsável Técnico no tenant.
@JsonKey(name: 'eligible_technical_directors') List<EligibleTechnicalDirector> get eligibleTechnicalDirectors;/// Tipo jurídico da clínica (INDIVIDUAL ou ORGANIZATION).
@JsonKey(name: 'entity_type') ClinicProfileDtoEntityType get entityType;/// Texto institucional de rodapé aplicado a novos documentos.
@JsonKey(name: 'footer_text') String? get footerText;/// Registro de estabelecimento de saúde quando aplicável.
@JsonKey(name: 'health_facility_reg') String? get healthFacilityReg;/// Razão social ou nome legal completo da clínica ou titular.
@JsonKey(name: 'legal_name') String get legalName;/// Signed URL temporária de leitura da logomarca monocromática (P&B).
@JsonKey(name: 'logo_mono_url') String? get logoMonoUrl;/// Signed URL temporária de leitura da logomarca principal.
@JsonKey(name: 'logo_url') String? get logoUrl;/// Cor primária institucional no formato hexadecimal #RRGGBB.
@JsonKey(name: 'primary_color') String? get primaryColor;/// Data de vencimento do alvará sanitário no formato YYYY-MM-DD.
@JsonKey(name: 'sanitary_license_expires_at') String? get sanitaryLicenseExpiresAt;/// Número do alvará/licença sanitária.
@JsonKey(name: 'sanitary_license_num') String? get sanitaryLicenseNum;/// Identificador fiscal formatado segundo o CountryPack ativo.
@JsonKey(name: 'tax_id_formatted') String? get taxIdFormatted;/// Identificador fiscal normalizado sem pontuação.
@JsonKey(name: 'tax_id_normalized') String? get taxIdNormalized;/// Tipo canônico do identificador fiscal (ex.: CNPJ, CPF, TAX_ID).
@JsonKey(name: 'tax_id_type') String? get taxIdType;/// UUID do usuário cirurgião-dentista designado como Responsável Técnico.
@JsonKey(name: 'technical_director_user_id') String? get technicalDirectorUserId;/// Nome fantasia exibido em documentos e interface.
@JsonKey(name: 'trade_name') String get tradeName;/// UUID da unidade ativa resolvida via X-Unit-Id ou unidade padrão.
@JsonKey(name: 'unit_id') String get unitId;/// Versão otimista de clinic_profiles para ETag e If-Match.
 int get version;/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@JsonKey(name: '\$schema') String? get schema;
/// Create a copy of ClinicProfileDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ClinicProfileDtoCopyWith<ClinicProfileDto> get copyWith => _$ClinicProfileDtoCopyWithImpl<ClinicProfileDto>(this as ClinicProfileDto, _$identity);

  /// Serializes this ClinicProfileDto to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ClinicProfileDto&&(identical(other.address, address) || other.address == address)&&(identical(other.clinicalDocsReady, clinicalDocsReady) || other.clinicalDocsReady == clinicalDocsReady)&&(identical(other.contacts, contacts) || other.contacts == contacts)&&const DeepCollectionEquality().equals(other.countryMetadata, countryMetadata)&&const DeepCollectionEquality().equals(other.eligibleTechnicalDirectors, eligibleTechnicalDirectors)&&(identical(other.entityType, entityType) || other.entityType == entityType)&&(identical(other.footerText, footerText) || other.footerText == footerText)&&(identical(other.healthFacilityReg, healthFacilityReg) || other.healthFacilityReg == healthFacilityReg)&&(identical(other.legalName, legalName) || other.legalName == legalName)&&(identical(other.logoMonoUrl, logoMonoUrl) || other.logoMonoUrl == logoMonoUrl)&&(identical(other.logoUrl, logoUrl) || other.logoUrl == logoUrl)&&(identical(other.primaryColor, primaryColor) || other.primaryColor == primaryColor)&&(identical(other.sanitaryLicenseExpiresAt, sanitaryLicenseExpiresAt) || other.sanitaryLicenseExpiresAt == sanitaryLicenseExpiresAt)&&(identical(other.sanitaryLicenseNum, sanitaryLicenseNum) || other.sanitaryLicenseNum == sanitaryLicenseNum)&&(identical(other.taxIdFormatted, taxIdFormatted) || other.taxIdFormatted == taxIdFormatted)&&(identical(other.taxIdNormalized, taxIdNormalized) || other.taxIdNormalized == taxIdNormalized)&&(identical(other.taxIdType, taxIdType) || other.taxIdType == taxIdType)&&(identical(other.technicalDirectorUserId, technicalDirectorUserId) || other.technicalDirectorUserId == technicalDirectorUserId)&&(identical(other.tradeName, tradeName) || other.tradeName == tradeName)&&(identical(other.unitId, unitId) || other.unitId == unitId)&&(identical(other.version, version) || other.version == version)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,address,clinicalDocsReady,contacts,const DeepCollectionEquality().hash(countryMetadata),const DeepCollectionEquality().hash(eligibleTechnicalDirectors),entityType,footerText,healthFacilityReg,legalName,logoMonoUrl,logoUrl,primaryColor,sanitaryLicenseExpiresAt,sanitaryLicenseNum,taxIdFormatted,taxIdNormalized,taxIdType,technicalDirectorUserId,tradeName,unitId,version,schema]);

@override
String toString() {
  return 'ClinicProfileDto(address: $address, clinicalDocsReady: $clinicalDocsReady, contacts: $contacts, countryMetadata: $countryMetadata, eligibleTechnicalDirectors: $eligibleTechnicalDirectors, entityType: $entityType, footerText: $footerText, healthFacilityReg: $healthFacilityReg, legalName: $legalName, logoMonoUrl: $logoMonoUrl, logoUrl: $logoUrl, primaryColor: $primaryColor, sanitaryLicenseExpiresAt: $sanitaryLicenseExpiresAt, sanitaryLicenseNum: $sanitaryLicenseNum, taxIdFormatted: $taxIdFormatted, taxIdNormalized: $taxIdNormalized, taxIdType: $taxIdType, technicalDirectorUserId: $technicalDirectorUserId, tradeName: $tradeName, unitId: $unitId, version: $version, schema: $schema)';
}


}

/// @nodoc
abstract mixin class $ClinicProfileDtoCopyWith<$Res>  {
  factory $ClinicProfileDtoCopyWith(ClinicProfileDto value, $Res Function(ClinicProfileDto) _then) = _$ClinicProfileDtoCopyWithImpl;
@useResult
$Res call({
 Address address,@JsonKey(name: 'clinical_docs_ready') bool clinicalDocsReady, ClinicContacts contacts,@JsonKey(name: 'country_metadata') Map<String, dynamic> countryMetadata,@JsonKey(name: 'eligible_technical_directors') List<EligibleTechnicalDirector> eligibleTechnicalDirectors,@JsonKey(name: 'entity_type') ClinicProfileDtoEntityType entityType,@JsonKey(name: 'footer_text') String? footerText,@JsonKey(name: 'health_facility_reg') String? healthFacilityReg,@JsonKey(name: 'legal_name') String legalName,@JsonKey(name: 'logo_mono_url') String? logoMonoUrl,@JsonKey(name: 'logo_url') String? logoUrl,@JsonKey(name: 'primary_color') String? primaryColor,@JsonKey(name: 'sanitary_license_expires_at') String? sanitaryLicenseExpiresAt,@JsonKey(name: 'sanitary_license_num') String? sanitaryLicenseNum,@JsonKey(name: 'tax_id_formatted') String? taxIdFormatted,@JsonKey(name: 'tax_id_normalized') String? taxIdNormalized,@JsonKey(name: 'tax_id_type') String? taxIdType,@JsonKey(name: 'technical_director_user_id') String? technicalDirectorUserId,@JsonKey(name: 'trade_name') String tradeName,@JsonKey(name: 'unit_id') String unitId, int version,@JsonKey(name: '\$schema') String? schema
});


$AddressCopyWith<$Res> get address;$ClinicContactsCopyWith<$Res> get contacts;

}
/// @nodoc
class _$ClinicProfileDtoCopyWithImpl<$Res>
    implements $ClinicProfileDtoCopyWith<$Res> {
  _$ClinicProfileDtoCopyWithImpl(this._self, this._then);

  final ClinicProfileDto _self;
  final $Res Function(ClinicProfileDto) _then;

/// Create a copy of ClinicProfileDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? address = null,Object? clinicalDocsReady = null,Object? contacts = null,Object? countryMetadata = null,Object? eligibleTechnicalDirectors = null,Object? entityType = null,Object? footerText = freezed,Object? healthFacilityReg = freezed,Object? legalName = null,Object? logoMonoUrl = freezed,Object? logoUrl = freezed,Object? primaryColor = freezed,Object? sanitaryLicenseExpiresAt = freezed,Object? sanitaryLicenseNum = freezed,Object? taxIdFormatted = freezed,Object? taxIdNormalized = freezed,Object? taxIdType = freezed,Object? technicalDirectorUserId = freezed,Object? tradeName = null,Object? unitId = null,Object? version = null,Object? schema = freezed,}) {
  return _then(_self.copyWith(
address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as Address,clinicalDocsReady: null == clinicalDocsReady ? _self.clinicalDocsReady : clinicalDocsReady // ignore: cast_nullable_to_non_nullable
as bool,contacts: null == contacts ? _self.contacts : contacts // ignore: cast_nullable_to_non_nullable
as ClinicContacts,countryMetadata: null == countryMetadata ? _self.countryMetadata : countryMetadata // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,eligibleTechnicalDirectors: null == eligibleTechnicalDirectors ? _self.eligibleTechnicalDirectors : eligibleTechnicalDirectors // ignore: cast_nullable_to_non_nullable
as List<EligibleTechnicalDirector>,entityType: null == entityType ? _self.entityType : entityType // ignore: cast_nullable_to_non_nullable
as ClinicProfileDtoEntityType,footerText: freezed == footerText ? _self.footerText : footerText // ignore: cast_nullable_to_non_nullable
as String?,healthFacilityReg: freezed == healthFacilityReg ? _self.healthFacilityReg : healthFacilityReg // ignore: cast_nullable_to_non_nullable
as String?,legalName: null == legalName ? _self.legalName : legalName // ignore: cast_nullable_to_non_nullable
as String,logoMonoUrl: freezed == logoMonoUrl ? _self.logoMonoUrl : logoMonoUrl // ignore: cast_nullable_to_non_nullable
as String?,logoUrl: freezed == logoUrl ? _self.logoUrl : logoUrl // ignore: cast_nullable_to_non_nullable
as String?,primaryColor: freezed == primaryColor ? _self.primaryColor : primaryColor // ignore: cast_nullable_to_non_nullable
as String?,sanitaryLicenseExpiresAt: freezed == sanitaryLicenseExpiresAt ? _self.sanitaryLicenseExpiresAt : sanitaryLicenseExpiresAt // ignore: cast_nullable_to_non_nullable
as String?,sanitaryLicenseNum: freezed == sanitaryLicenseNum ? _self.sanitaryLicenseNum : sanitaryLicenseNum // ignore: cast_nullable_to_non_nullable
as String?,taxIdFormatted: freezed == taxIdFormatted ? _self.taxIdFormatted : taxIdFormatted // ignore: cast_nullable_to_non_nullable
as String?,taxIdNormalized: freezed == taxIdNormalized ? _self.taxIdNormalized : taxIdNormalized // ignore: cast_nullable_to_non_nullable
as String?,taxIdType: freezed == taxIdType ? _self.taxIdType : taxIdType // ignore: cast_nullable_to_non_nullable
as String?,technicalDirectorUserId: freezed == technicalDirectorUserId ? _self.technicalDirectorUserId : technicalDirectorUserId // ignore: cast_nullable_to_non_nullable
as String?,tradeName: null == tradeName ? _self.tradeName : tradeName // ignore: cast_nullable_to_non_nullable
as String,unitId: null == unitId ? _self.unitId : unitId // ignore: cast_nullable_to_non_nullable
as String,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of ClinicProfileDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AddressCopyWith<$Res> get address {
  
  return $AddressCopyWith<$Res>(_self.address, (value) {
    return _then(_self.copyWith(address: value));
  });
}/// Create a copy of ClinicProfileDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClinicContactsCopyWith<$Res> get contacts {
  
  return $ClinicContactsCopyWith<$Res>(_self.contacts, (value) {
    return _then(_self.copyWith(contacts: value));
  });
}
}


/// Adds pattern-matching-related methods to [ClinicProfileDto].
extension ClinicProfileDtoPatterns on ClinicProfileDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ClinicProfileDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ClinicProfileDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ClinicProfileDto value)  $default,){
final _that = this;
switch (_that) {
case _ClinicProfileDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ClinicProfileDto value)?  $default,){
final _that = this;
switch (_that) {
case _ClinicProfileDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Address address, @JsonKey(name: 'clinical_docs_ready')  bool clinicalDocsReady,  ClinicContacts contacts, @JsonKey(name: 'country_metadata')  Map<String, dynamic> countryMetadata, @JsonKey(name: 'eligible_technical_directors')  List<EligibleTechnicalDirector> eligibleTechnicalDirectors, @JsonKey(name: 'entity_type')  ClinicProfileDtoEntityType entityType, @JsonKey(name: 'footer_text')  String? footerText, @JsonKey(name: 'health_facility_reg')  String? healthFacilityReg, @JsonKey(name: 'legal_name')  String legalName, @JsonKey(name: 'logo_mono_url')  String? logoMonoUrl, @JsonKey(name: 'logo_url')  String? logoUrl, @JsonKey(name: 'primary_color')  String? primaryColor, @JsonKey(name: 'sanitary_license_expires_at')  String? sanitaryLicenseExpiresAt, @JsonKey(name: 'sanitary_license_num')  String? sanitaryLicenseNum, @JsonKey(name: 'tax_id_formatted')  String? taxIdFormatted, @JsonKey(name: 'tax_id_normalized')  String? taxIdNormalized, @JsonKey(name: 'tax_id_type')  String? taxIdType, @JsonKey(name: 'technical_director_user_id')  String? technicalDirectorUserId, @JsonKey(name: 'trade_name')  String tradeName, @JsonKey(name: 'unit_id')  String unitId,  int version, @JsonKey(name: '\$schema')  String? schema)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ClinicProfileDto() when $default != null:
return $default(_that.address,_that.clinicalDocsReady,_that.contacts,_that.countryMetadata,_that.eligibleTechnicalDirectors,_that.entityType,_that.footerText,_that.healthFacilityReg,_that.legalName,_that.logoMonoUrl,_that.logoUrl,_that.primaryColor,_that.sanitaryLicenseExpiresAt,_that.sanitaryLicenseNum,_that.taxIdFormatted,_that.taxIdNormalized,_that.taxIdType,_that.technicalDirectorUserId,_that.tradeName,_that.unitId,_that.version,_that.schema);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Address address, @JsonKey(name: 'clinical_docs_ready')  bool clinicalDocsReady,  ClinicContacts contacts, @JsonKey(name: 'country_metadata')  Map<String, dynamic> countryMetadata, @JsonKey(name: 'eligible_technical_directors')  List<EligibleTechnicalDirector> eligibleTechnicalDirectors, @JsonKey(name: 'entity_type')  ClinicProfileDtoEntityType entityType, @JsonKey(name: 'footer_text')  String? footerText, @JsonKey(name: 'health_facility_reg')  String? healthFacilityReg, @JsonKey(name: 'legal_name')  String legalName, @JsonKey(name: 'logo_mono_url')  String? logoMonoUrl, @JsonKey(name: 'logo_url')  String? logoUrl, @JsonKey(name: 'primary_color')  String? primaryColor, @JsonKey(name: 'sanitary_license_expires_at')  String? sanitaryLicenseExpiresAt, @JsonKey(name: 'sanitary_license_num')  String? sanitaryLicenseNum, @JsonKey(name: 'tax_id_formatted')  String? taxIdFormatted, @JsonKey(name: 'tax_id_normalized')  String? taxIdNormalized, @JsonKey(name: 'tax_id_type')  String? taxIdType, @JsonKey(name: 'technical_director_user_id')  String? technicalDirectorUserId, @JsonKey(name: 'trade_name')  String tradeName, @JsonKey(name: 'unit_id')  String unitId,  int version, @JsonKey(name: '\$schema')  String? schema)  $default,) {final _that = this;
switch (_that) {
case _ClinicProfileDto():
return $default(_that.address,_that.clinicalDocsReady,_that.contacts,_that.countryMetadata,_that.eligibleTechnicalDirectors,_that.entityType,_that.footerText,_that.healthFacilityReg,_that.legalName,_that.logoMonoUrl,_that.logoUrl,_that.primaryColor,_that.sanitaryLicenseExpiresAt,_that.sanitaryLicenseNum,_that.taxIdFormatted,_that.taxIdNormalized,_that.taxIdType,_that.technicalDirectorUserId,_that.tradeName,_that.unitId,_that.version,_that.schema);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Address address, @JsonKey(name: 'clinical_docs_ready')  bool clinicalDocsReady,  ClinicContacts contacts, @JsonKey(name: 'country_metadata')  Map<String, dynamic> countryMetadata, @JsonKey(name: 'eligible_technical_directors')  List<EligibleTechnicalDirector> eligibleTechnicalDirectors, @JsonKey(name: 'entity_type')  ClinicProfileDtoEntityType entityType, @JsonKey(name: 'footer_text')  String? footerText, @JsonKey(name: 'health_facility_reg')  String? healthFacilityReg, @JsonKey(name: 'legal_name')  String legalName, @JsonKey(name: 'logo_mono_url')  String? logoMonoUrl, @JsonKey(name: 'logo_url')  String? logoUrl, @JsonKey(name: 'primary_color')  String? primaryColor, @JsonKey(name: 'sanitary_license_expires_at')  String? sanitaryLicenseExpiresAt, @JsonKey(name: 'sanitary_license_num')  String? sanitaryLicenseNum, @JsonKey(name: 'tax_id_formatted')  String? taxIdFormatted, @JsonKey(name: 'tax_id_normalized')  String? taxIdNormalized, @JsonKey(name: 'tax_id_type')  String? taxIdType, @JsonKey(name: 'technical_director_user_id')  String? technicalDirectorUserId, @JsonKey(name: 'trade_name')  String tradeName, @JsonKey(name: 'unit_id')  String unitId,  int version, @JsonKey(name: '\$schema')  String? schema)?  $default,) {final _that = this;
switch (_that) {
case _ClinicProfileDto() when $default != null:
return $default(_that.address,_that.clinicalDocsReady,_that.contacts,_that.countryMetadata,_that.eligibleTechnicalDirectors,_that.entityType,_that.footerText,_that.healthFacilityReg,_that.legalName,_that.logoMonoUrl,_that.logoUrl,_that.primaryColor,_that.sanitaryLicenseExpiresAt,_that.sanitaryLicenseNum,_that.taxIdFormatted,_that.taxIdNormalized,_that.taxIdType,_that.technicalDirectorUserId,_that.tradeName,_that.unitId,_that.version,_that.schema);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ClinicProfileDto implements ClinicProfileDto {
  const _ClinicProfileDto({required this.address, @JsonKey(name: 'clinical_docs_ready') required this.clinicalDocsReady, required this.contacts, @JsonKey(name: 'country_metadata') required final  Map<String, dynamic> countryMetadata, @JsonKey(name: 'eligible_technical_directors') required final  List<EligibleTechnicalDirector> eligibleTechnicalDirectors, @JsonKey(name: 'entity_type') required this.entityType, @JsonKey(name: 'footer_text') required this.footerText, @JsonKey(name: 'health_facility_reg') required this.healthFacilityReg, @JsonKey(name: 'legal_name') required this.legalName, @JsonKey(name: 'logo_mono_url') required this.logoMonoUrl, @JsonKey(name: 'logo_url') required this.logoUrl, @JsonKey(name: 'primary_color') required this.primaryColor, @JsonKey(name: 'sanitary_license_expires_at') required this.sanitaryLicenseExpiresAt, @JsonKey(name: 'sanitary_license_num') required this.sanitaryLicenseNum, @JsonKey(name: 'tax_id_formatted') required this.taxIdFormatted, @JsonKey(name: 'tax_id_normalized') required this.taxIdNormalized, @JsonKey(name: 'tax_id_type') required this.taxIdType, @JsonKey(name: 'technical_director_user_id') required this.technicalDirectorUserId, @JsonKey(name: 'trade_name') required this.tradeName, @JsonKey(name: 'unit_id') required this.unitId, required this.version, @JsonKey(name: '\$schema') this.schema}): _countryMetadata = countryMetadata,_eligibleTechnicalDirectors = eligibleTechnicalDirectors;
  factory _ClinicProfileDto.fromJson(Map<String, dynamic> json) => _$ClinicProfileDtoFromJson(json);

/// Endereço postal global da clínica/unidade.
@override final  Address address;
/// Indica se a clínica atende aos requisitos mínimos para emissão de documentos clínicos (RN-CLI-003).
@override@JsonKey(name: 'clinical_docs_ready') final  bool clinicalDocsReady;
/// Contatos institucionais da clínica (telefone e WhatsApp em formato livre, e-mail, website e redes sociais).
@override final  ClinicContacts contacts;
/// Metadados regionais específicos validados pelo CountryPack ativo.
 final  Map<String, dynamic> _countryMetadata;
/// Metadados regionais específicos validados pelo CountryPack ativo.
@override@JsonKey(name: 'country_metadata') Map<String, dynamic> get countryMetadata {
  if (_countryMetadata is EqualUnmodifiableMapView) return _countryMetadata;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_countryMetadata);
}

/// Lista enxuta de usuários habilitados e ativos elegíveis como Responsável Técnico no tenant.
 final  List<EligibleTechnicalDirector> _eligibleTechnicalDirectors;
/// Lista enxuta de usuários habilitados e ativos elegíveis como Responsável Técnico no tenant.
@override@JsonKey(name: 'eligible_technical_directors') List<EligibleTechnicalDirector> get eligibleTechnicalDirectors {
  if (_eligibleTechnicalDirectors is EqualUnmodifiableListView) return _eligibleTechnicalDirectors;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_eligibleTechnicalDirectors);
}

/// Tipo jurídico da clínica (INDIVIDUAL ou ORGANIZATION).
@override@JsonKey(name: 'entity_type') final  ClinicProfileDtoEntityType entityType;
/// Texto institucional de rodapé aplicado a novos documentos.
@override@JsonKey(name: 'footer_text') final  String? footerText;
/// Registro de estabelecimento de saúde quando aplicável.
@override@JsonKey(name: 'health_facility_reg') final  String? healthFacilityReg;
/// Razão social ou nome legal completo da clínica ou titular.
@override@JsonKey(name: 'legal_name') final  String legalName;
/// Signed URL temporária de leitura da logomarca monocromática (P&B).
@override@JsonKey(name: 'logo_mono_url') final  String? logoMonoUrl;
/// Signed URL temporária de leitura da logomarca principal.
@override@JsonKey(name: 'logo_url') final  String? logoUrl;
/// Cor primária institucional no formato hexadecimal #RRGGBB.
@override@JsonKey(name: 'primary_color') final  String? primaryColor;
/// Data de vencimento do alvará sanitário no formato YYYY-MM-DD.
@override@JsonKey(name: 'sanitary_license_expires_at') final  String? sanitaryLicenseExpiresAt;
/// Número do alvará/licença sanitária.
@override@JsonKey(name: 'sanitary_license_num') final  String? sanitaryLicenseNum;
/// Identificador fiscal formatado segundo o CountryPack ativo.
@override@JsonKey(name: 'tax_id_formatted') final  String? taxIdFormatted;
/// Identificador fiscal normalizado sem pontuação.
@override@JsonKey(name: 'tax_id_normalized') final  String? taxIdNormalized;
/// Tipo canônico do identificador fiscal (ex.: CNPJ, CPF, TAX_ID).
@override@JsonKey(name: 'tax_id_type') final  String? taxIdType;
/// UUID do usuário cirurgião-dentista designado como Responsável Técnico.
@override@JsonKey(name: 'technical_director_user_id') final  String? technicalDirectorUserId;
/// Nome fantasia exibido em documentos e interface.
@override@JsonKey(name: 'trade_name') final  String tradeName;
/// UUID da unidade ativa resolvida via X-Unit-Id ou unidade padrão.
@override@JsonKey(name: 'unit_id') final  String unitId;
/// Versão otimista de clinic_profiles para ETag e If-Match.
@override final  int version;
/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@override@JsonKey(name: '\$schema') final  String? schema;

/// Create a copy of ClinicProfileDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ClinicProfileDtoCopyWith<_ClinicProfileDto> get copyWith => __$ClinicProfileDtoCopyWithImpl<_ClinicProfileDto>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ClinicProfileDtoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ClinicProfileDto&&(identical(other.address, address) || other.address == address)&&(identical(other.clinicalDocsReady, clinicalDocsReady) || other.clinicalDocsReady == clinicalDocsReady)&&(identical(other.contacts, contacts) || other.contacts == contacts)&&const DeepCollectionEquality().equals(other._countryMetadata, _countryMetadata)&&const DeepCollectionEquality().equals(other._eligibleTechnicalDirectors, _eligibleTechnicalDirectors)&&(identical(other.entityType, entityType) || other.entityType == entityType)&&(identical(other.footerText, footerText) || other.footerText == footerText)&&(identical(other.healthFacilityReg, healthFacilityReg) || other.healthFacilityReg == healthFacilityReg)&&(identical(other.legalName, legalName) || other.legalName == legalName)&&(identical(other.logoMonoUrl, logoMonoUrl) || other.logoMonoUrl == logoMonoUrl)&&(identical(other.logoUrl, logoUrl) || other.logoUrl == logoUrl)&&(identical(other.primaryColor, primaryColor) || other.primaryColor == primaryColor)&&(identical(other.sanitaryLicenseExpiresAt, sanitaryLicenseExpiresAt) || other.sanitaryLicenseExpiresAt == sanitaryLicenseExpiresAt)&&(identical(other.sanitaryLicenseNum, sanitaryLicenseNum) || other.sanitaryLicenseNum == sanitaryLicenseNum)&&(identical(other.taxIdFormatted, taxIdFormatted) || other.taxIdFormatted == taxIdFormatted)&&(identical(other.taxIdNormalized, taxIdNormalized) || other.taxIdNormalized == taxIdNormalized)&&(identical(other.taxIdType, taxIdType) || other.taxIdType == taxIdType)&&(identical(other.technicalDirectorUserId, technicalDirectorUserId) || other.technicalDirectorUserId == technicalDirectorUserId)&&(identical(other.tradeName, tradeName) || other.tradeName == tradeName)&&(identical(other.unitId, unitId) || other.unitId == unitId)&&(identical(other.version, version) || other.version == version)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,address,clinicalDocsReady,contacts,const DeepCollectionEquality().hash(_countryMetadata),const DeepCollectionEquality().hash(_eligibleTechnicalDirectors),entityType,footerText,healthFacilityReg,legalName,logoMonoUrl,logoUrl,primaryColor,sanitaryLicenseExpiresAt,sanitaryLicenseNum,taxIdFormatted,taxIdNormalized,taxIdType,technicalDirectorUserId,tradeName,unitId,version,schema]);

@override
String toString() {
  return 'ClinicProfileDto(address: $address, clinicalDocsReady: $clinicalDocsReady, contacts: $contacts, countryMetadata: $countryMetadata, eligibleTechnicalDirectors: $eligibleTechnicalDirectors, entityType: $entityType, footerText: $footerText, healthFacilityReg: $healthFacilityReg, legalName: $legalName, logoMonoUrl: $logoMonoUrl, logoUrl: $logoUrl, primaryColor: $primaryColor, sanitaryLicenseExpiresAt: $sanitaryLicenseExpiresAt, sanitaryLicenseNum: $sanitaryLicenseNum, taxIdFormatted: $taxIdFormatted, taxIdNormalized: $taxIdNormalized, taxIdType: $taxIdType, technicalDirectorUserId: $technicalDirectorUserId, tradeName: $tradeName, unitId: $unitId, version: $version, schema: $schema)';
}


}

/// @nodoc
abstract mixin class _$ClinicProfileDtoCopyWith<$Res> implements $ClinicProfileDtoCopyWith<$Res> {
  factory _$ClinicProfileDtoCopyWith(_ClinicProfileDto value, $Res Function(_ClinicProfileDto) _then) = __$ClinicProfileDtoCopyWithImpl;
@override @useResult
$Res call({
 Address address,@JsonKey(name: 'clinical_docs_ready') bool clinicalDocsReady, ClinicContacts contacts,@JsonKey(name: 'country_metadata') Map<String, dynamic> countryMetadata,@JsonKey(name: 'eligible_technical_directors') List<EligibleTechnicalDirector> eligibleTechnicalDirectors,@JsonKey(name: 'entity_type') ClinicProfileDtoEntityType entityType,@JsonKey(name: 'footer_text') String? footerText,@JsonKey(name: 'health_facility_reg') String? healthFacilityReg,@JsonKey(name: 'legal_name') String legalName,@JsonKey(name: 'logo_mono_url') String? logoMonoUrl,@JsonKey(name: 'logo_url') String? logoUrl,@JsonKey(name: 'primary_color') String? primaryColor,@JsonKey(name: 'sanitary_license_expires_at') String? sanitaryLicenseExpiresAt,@JsonKey(name: 'sanitary_license_num') String? sanitaryLicenseNum,@JsonKey(name: 'tax_id_formatted') String? taxIdFormatted,@JsonKey(name: 'tax_id_normalized') String? taxIdNormalized,@JsonKey(name: 'tax_id_type') String? taxIdType,@JsonKey(name: 'technical_director_user_id') String? technicalDirectorUserId,@JsonKey(name: 'trade_name') String tradeName,@JsonKey(name: 'unit_id') String unitId, int version,@JsonKey(name: '\$schema') String? schema
});


@override $AddressCopyWith<$Res> get address;@override $ClinicContactsCopyWith<$Res> get contacts;

}
/// @nodoc
class __$ClinicProfileDtoCopyWithImpl<$Res>
    implements _$ClinicProfileDtoCopyWith<$Res> {
  __$ClinicProfileDtoCopyWithImpl(this._self, this._then);

  final _ClinicProfileDto _self;
  final $Res Function(_ClinicProfileDto) _then;

/// Create a copy of ClinicProfileDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? address = null,Object? clinicalDocsReady = null,Object? contacts = null,Object? countryMetadata = null,Object? eligibleTechnicalDirectors = null,Object? entityType = null,Object? footerText = freezed,Object? healthFacilityReg = freezed,Object? legalName = null,Object? logoMonoUrl = freezed,Object? logoUrl = freezed,Object? primaryColor = freezed,Object? sanitaryLicenseExpiresAt = freezed,Object? sanitaryLicenseNum = freezed,Object? taxIdFormatted = freezed,Object? taxIdNormalized = freezed,Object? taxIdType = freezed,Object? technicalDirectorUserId = freezed,Object? tradeName = null,Object? unitId = null,Object? version = null,Object? schema = freezed,}) {
  return _then(_ClinicProfileDto(
address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as Address,clinicalDocsReady: null == clinicalDocsReady ? _self.clinicalDocsReady : clinicalDocsReady // ignore: cast_nullable_to_non_nullable
as bool,contacts: null == contacts ? _self.contacts : contacts // ignore: cast_nullable_to_non_nullable
as ClinicContacts,countryMetadata: null == countryMetadata ? _self._countryMetadata : countryMetadata // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,eligibleTechnicalDirectors: null == eligibleTechnicalDirectors ? _self._eligibleTechnicalDirectors : eligibleTechnicalDirectors // ignore: cast_nullable_to_non_nullable
as List<EligibleTechnicalDirector>,entityType: null == entityType ? _self.entityType : entityType // ignore: cast_nullable_to_non_nullable
as ClinicProfileDtoEntityType,footerText: freezed == footerText ? _self.footerText : footerText // ignore: cast_nullable_to_non_nullable
as String?,healthFacilityReg: freezed == healthFacilityReg ? _self.healthFacilityReg : healthFacilityReg // ignore: cast_nullable_to_non_nullable
as String?,legalName: null == legalName ? _self.legalName : legalName // ignore: cast_nullable_to_non_nullable
as String,logoMonoUrl: freezed == logoMonoUrl ? _self.logoMonoUrl : logoMonoUrl // ignore: cast_nullable_to_non_nullable
as String?,logoUrl: freezed == logoUrl ? _self.logoUrl : logoUrl // ignore: cast_nullable_to_non_nullable
as String?,primaryColor: freezed == primaryColor ? _self.primaryColor : primaryColor // ignore: cast_nullable_to_non_nullable
as String?,sanitaryLicenseExpiresAt: freezed == sanitaryLicenseExpiresAt ? _self.sanitaryLicenseExpiresAt : sanitaryLicenseExpiresAt // ignore: cast_nullable_to_non_nullable
as String?,sanitaryLicenseNum: freezed == sanitaryLicenseNum ? _self.sanitaryLicenseNum : sanitaryLicenseNum // ignore: cast_nullable_to_non_nullable
as String?,taxIdFormatted: freezed == taxIdFormatted ? _self.taxIdFormatted : taxIdFormatted // ignore: cast_nullable_to_non_nullable
as String?,taxIdNormalized: freezed == taxIdNormalized ? _self.taxIdNormalized : taxIdNormalized // ignore: cast_nullable_to_non_nullable
as String?,taxIdType: freezed == taxIdType ? _self.taxIdType : taxIdType // ignore: cast_nullable_to_non_nullable
as String?,technicalDirectorUserId: freezed == technicalDirectorUserId ? _self.technicalDirectorUserId : technicalDirectorUserId // ignore: cast_nullable_to_non_nullable
as String?,tradeName: null == tradeName ? _self.tradeName : tradeName // ignore: cast_nullable_to_non_nullable
as String,unitId: null == unitId ? _self.unitId : unitId // ignore: cast_nullable_to_non_nullable
as String,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of ClinicProfileDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AddressCopyWith<$Res> get address {
  
  return $AddressCopyWith<$Res>(_self.address, (value) {
    return _then(_self.copyWith(address: value));
  });
}/// Create a copy of ClinicProfileDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClinicContactsCopyWith<$Res> get contacts {
  
  return $ClinicContactsCopyWith<$Res>(_self.contacts, (value) {
    return _then(_self.copyWith(contacts: value));
  });
}
}

// dart format on
