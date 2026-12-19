// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'update_clinic_profile_http_input_body.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$UpdateClinicProfileHttpInputBody {

/// Endereço postal global da clínica/unidade.
 Address get address;/// Canais institucionais de contato da clínica.
 ClinicContacts get contacts;/// Tipo jurídico da clínica (INDIVIDUAL ou ORGANIZATION).
@JsonKey(name: 'entity_type') UpdateClinicProfileHttpInputBodyEntityType get entityType;/// Razão social ou nome legal completo.
@JsonKey(name: 'legal_name') String get legalName;/// Nome fantasia exibido na clínica e em novos documentos.
@JsonKey(name: 'trade_name') String get tradeName;/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@JsonKey(name: '\$schema') String? get schema;/// Metadados regionais declarados pelo CountryPack ativo.
@JsonKey(name: 'country_metadata') Map<String, dynamic>? get countryMetadata;/// Texto de rodapé institucional para novos documentos.
@JsonKey(name: 'footer_text') String? get footerText;/// Registro de estabelecimento de saúde.
@JsonKey(name: 'health_facility_reg') String? get healthFacilityReg;/// Cor primária institucional no formato #RRGGBB.
@JsonKey(name: 'primary_color') String? get primaryColor;/// Data de vencimento do alvará sanitário em formato YYYY-MM-DD.
@JsonKey(name: 'sanitary_license_expires_at') String? get sanitaryLicenseExpiresAt;/// Número do alvará sanitário.
@JsonKey(name: 'sanitary_license_num') String? get sanitaryLicenseNum;/// Valor do identificador fiscal (aceita com ou sem pontuação).
@JsonKey(name: 'tax_id') String? get taxId;/// Tipo do identificador fiscal conforme o CountryPack.
@JsonKey(name: 'tax_id_type') String? get taxIdType;/// UUID do Responsável Técnico (ou null para desassociar).
@JsonKey(name: 'technical_director_user_id') String? get technicalDirectorUserId;
/// Create a copy of UpdateClinicProfileHttpInputBody
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UpdateClinicProfileHttpInputBodyCopyWith<UpdateClinicProfileHttpInputBody> get copyWith => _$UpdateClinicProfileHttpInputBodyCopyWithImpl<UpdateClinicProfileHttpInputBody>(this as UpdateClinicProfileHttpInputBody, _$identity);

  /// Serializes this UpdateClinicProfileHttpInputBody to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UpdateClinicProfileHttpInputBody&&(identical(other.address, address) || other.address == address)&&(identical(other.contacts, contacts) || other.contacts == contacts)&&(identical(other.entityType, entityType) || other.entityType == entityType)&&(identical(other.legalName, legalName) || other.legalName == legalName)&&(identical(other.tradeName, tradeName) || other.tradeName == tradeName)&&(identical(other.schema, schema) || other.schema == schema)&&const DeepCollectionEquality().equals(other.countryMetadata, countryMetadata)&&(identical(other.footerText, footerText) || other.footerText == footerText)&&(identical(other.healthFacilityReg, healthFacilityReg) || other.healthFacilityReg == healthFacilityReg)&&(identical(other.primaryColor, primaryColor) || other.primaryColor == primaryColor)&&(identical(other.sanitaryLicenseExpiresAt, sanitaryLicenseExpiresAt) || other.sanitaryLicenseExpiresAt == sanitaryLicenseExpiresAt)&&(identical(other.sanitaryLicenseNum, sanitaryLicenseNum) || other.sanitaryLicenseNum == sanitaryLicenseNum)&&(identical(other.taxId, taxId) || other.taxId == taxId)&&(identical(other.taxIdType, taxIdType) || other.taxIdType == taxIdType)&&(identical(other.technicalDirectorUserId, technicalDirectorUserId) || other.technicalDirectorUserId == technicalDirectorUserId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,address,contacts,entityType,legalName,tradeName,schema,const DeepCollectionEquality().hash(countryMetadata),footerText,healthFacilityReg,primaryColor,sanitaryLicenseExpiresAt,sanitaryLicenseNum,taxId,taxIdType,technicalDirectorUserId);

@override
String toString() {
  return 'UpdateClinicProfileHttpInputBody(address: $address, contacts: $contacts, entityType: $entityType, legalName: $legalName, tradeName: $tradeName, schema: $schema, countryMetadata: $countryMetadata, footerText: $footerText, healthFacilityReg: $healthFacilityReg, primaryColor: $primaryColor, sanitaryLicenseExpiresAt: $sanitaryLicenseExpiresAt, sanitaryLicenseNum: $sanitaryLicenseNum, taxId: $taxId, taxIdType: $taxIdType, technicalDirectorUserId: $technicalDirectorUserId)';
}


}

/// @nodoc
abstract mixin class $UpdateClinicProfileHttpInputBodyCopyWith<$Res>  {
  factory $UpdateClinicProfileHttpInputBodyCopyWith(UpdateClinicProfileHttpInputBody value, $Res Function(UpdateClinicProfileHttpInputBody) _then) = _$UpdateClinicProfileHttpInputBodyCopyWithImpl;
@useResult
$Res call({
 Address address, ClinicContacts contacts,@JsonKey(name: 'entity_type') UpdateClinicProfileHttpInputBodyEntityType entityType,@JsonKey(name: 'legal_name') String legalName,@JsonKey(name: 'trade_name') String tradeName,@JsonKey(name: '\$schema') String? schema,@JsonKey(name: 'country_metadata') Map<String, dynamic>? countryMetadata,@JsonKey(name: 'footer_text') String? footerText,@JsonKey(name: 'health_facility_reg') String? healthFacilityReg,@JsonKey(name: 'primary_color') String? primaryColor,@JsonKey(name: 'sanitary_license_expires_at') String? sanitaryLicenseExpiresAt,@JsonKey(name: 'sanitary_license_num') String? sanitaryLicenseNum,@JsonKey(name: 'tax_id') String? taxId,@JsonKey(name: 'tax_id_type') String? taxIdType,@JsonKey(name: 'technical_director_user_id') String? technicalDirectorUserId
});


$AddressCopyWith<$Res> get address;$ClinicContactsCopyWith<$Res> get contacts;

}
/// @nodoc
class _$UpdateClinicProfileHttpInputBodyCopyWithImpl<$Res>
    implements $UpdateClinicProfileHttpInputBodyCopyWith<$Res> {
  _$UpdateClinicProfileHttpInputBodyCopyWithImpl(this._self, this._then);

  final UpdateClinicProfileHttpInputBody _self;
  final $Res Function(UpdateClinicProfileHttpInputBody) _then;

/// Create a copy of UpdateClinicProfileHttpInputBody
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? address = null,Object? contacts = null,Object? entityType = null,Object? legalName = null,Object? tradeName = null,Object? schema = freezed,Object? countryMetadata = freezed,Object? footerText = freezed,Object? healthFacilityReg = freezed,Object? primaryColor = freezed,Object? sanitaryLicenseExpiresAt = freezed,Object? sanitaryLicenseNum = freezed,Object? taxId = freezed,Object? taxIdType = freezed,Object? technicalDirectorUserId = freezed,}) {
  return _then(_self.copyWith(
address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as Address,contacts: null == contacts ? _self.contacts : contacts // ignore: cast_nullable_to_non_nullable
as ClinicContacts,entityType: null == entityType ? _self.entityType : entityType // ignore: cast_nullable_to_non_nullable
as UpdateClinicProfileHttpInputBodyEntityType,legalName: null == legalName ? _self.legalName : legalName // ignore: cast_nullable_to_non_nullable
as String,tradeName: null == tradeName ? _self.tradeName : tradeName // ignore: cast_nullable_to_non_nullable
as String,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,countryMetadata: freezed == countryMetadata ? _self.countryMetadata : countryMetadata // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,footerText: freezed == footerText ? _self.footerText : footerText // ignore: cast_nullable_to_non_nullable
as String?,healthFacilityReg: freezed == healthFacilityReg ? _self.healthFacilityReg : healthFacilityReg // ignore: cast_nullable_to_non_nullable
as String?,primaryColor: freezed == primaryColor ? _self.primaryColor : primaryColor // ignore: cast_nullable_to_non_nullable
as String?,sanitaryLicenseExpiresAt: freezed == sanitaryLicenseExpiresAt ? _self.sanitaryLicenseExpiresAt : sanitaryLicenseExpiresAt // ignore: cast_nullable_to_non_nullable
as String?,sanitaryLicenseNum: freezed == sanitaryLicenseNum ? _self.sanitaryLicenseNum : sanitaryLicenseNum // ignore: cast_nullable_to_non_nullable
as String?,taxId: freezed == taxId ? _self.taxId : taxId // ignore: cast_nullable_to_non_nullable
as String?,taxIdType: freezed == taxIdType ? _self.taxIdType : taxIdType // ignore: cast_nullable_to_non_nullable
as String?,technicalDirectorUserId: freezed == technicalDirectorUserId ? _self.technicalDirectorUserId : technicalDirectorUserId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of UpdateClinicProfileHttpInputBody
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AddressCopyWith<$Res> get address {
  
  return $AddressCopyWith<$Res>(_self.address, (value) {
    return _then(_self.copyWith(address: value));
  });
}/// Create a copy of UpdateClinicProfileHttpInputBody
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClinicContactsCopyWith<$Res> get contacts {
  
  return $ClinicContactsCopyWith<$Res>(_self.contacts, (value) {
    return _then(_self.copyWith(contacts: value));
  });
}
}


/// Adds pattern-matching-related methods to [UpdateClinicProfileHttpInputBody].
extension UpdateClinicProfileHttpInputBodyPatterns on UpdateClinicProfileHttpInputBody {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UpdateClinicProfileHttpInputBody value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UpdateClinicProfileHttpInputBody() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UpdateClinicProfileHttpInputBody value)  $default,){
final _that = this;
switch (_that) {
case _UpdateClinicProfileHttpInputBody():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UpdateClinicProfileHttpInputBody value)?  $default,){
final _that = this;
switch (_that) {
case _UpdateClinicProfileHttpInputBody() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Address address,  ClinicContacts contacts, @JsonKey(name: 'entity_type')  UpdateClinicProfileHttpInputBodyEntityType entityType, @JsonKey(name: 'legal_name')  String legalName, @JsonKey(name: 'trade_name')  String tradeName, @JsonKey(name: '\$schema')  String? schema, @JsonKey(name: 'country_metadata')  Map<String, dynamic>? countryMetadata, @JsonKey(name: 'footer_text')  String? footerText, @JsonKey(name: 'health_facility_reg')  String? healthFacilityReg, @JsonKey(name: 'primary_color')  String? primaryColor, @JsonKey(name: 'sanitary_license_expires_at')  String? sanitaryLicenseExpiresAt, @JsonKey(name: 'sanitary_license_num')  String? sanitaryLicenseNum, @JsonKey(name: 'tax_id')  String? taxId, @JsonKey(name: 'tax_id_type')  String? taxIdType, @JsonKey(name: 'technical_director_user_id')  String? technicalDirectorUserId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UpdateClinicProfileHttpInputBody() when $default != null:
return $default(_that.address,_that.contacts,_that.entityType,_that.legalName,_that.tradeName,_that.schema,_that.countryMetadata,_that.footerText,_that.healthFacilityReg,_that.primaryColor,_that.sanitaryLicenseExpiresAt,_that.sanitaryLicenseNum,_that.taxId,_that.taxIdType,_that.technicalDirectorUserId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Address address,  ClinicContacts contacts, @JsonKey(name: 'entity_type')  UpdateClinicProfileHttpInputBodyEntityType entityType, @JsonKey(name: 'legal_name')  String legalName, @JsonKey(name: 'trade_name')  String tradeName, @JsonKey(name: '\$schema')  String? schema, @JsonKey(name: 'country_metadata')  Map<String, dynamic>? countryMetadata, @JsonKey(name: 'footer_text')  String? footerText, @JsonKey(name: 'health_facility_reg')  String? healthFacilityReg, @JsonKey(name: 'primary_color')  String? primaryColor, @JsonKey(name: 'sanitary_license_expires_at')  String? sanitaryLicenseExpiresAt, @JsonKey(name: 'sanitary_license_num')  String? sanitaryLicenseNum, @JsonKey(name: 'tax_id')  String? taxId, @JsonKey(name: 'tax_id_type')  String? taxIdType, @JsonKey(name: 'technical_director_user_id')  String? technicalDirectorUserId)  $default,) {final _that = this;
switch (_that) {
case _UpdateClinicProfileHttpInputBody():
return $default(_that.address,_that.contacts,_that.entityType,_that.legalName,_that.tradeName,_that.schema,_that.countryMetadata,_that.footerText,_that.healthFacilityReg,_that.primaryColor,_that.sanitaryLicenseExpiresAt,_that.sanitaryLicenseNum,_that.taxId,_that.taxIdType,_that.technicalDirectorUserId);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Address address,  ClinicContacts contacts, @JsonKey(name: 'entity_type')  UpdateClinicProfileHttpInputBodyEntityType entityType, @JsonKey(name: 'legal_name')  String legalName, @JsonKey(name: 'trade_name')  String tradeName, @JsonKey(name: '\$schema')  String? schema, @JsonKey(name: 'country_metadata')  Map<String, dynamic>? countryMetadata, @JsonKey(name: 'footer_text')  String? footerText, @JsonKey(name: 'health_facility_reg')  String? healthFacilityReg, @JsonKey(name: 'primary_color')  String? primaryColor, @JsonKey(name: 'sanitary_license_expires_at')  String? sanitaryLicenseExpiresAt, @JsonKey(name: 'sanitary_license_num')  String? sanitaryLicenseNum, @JsonKey(name: 'tax_id')  String? taxId, @JsonKey(name: 'tax_id_type')  String? taxIdType, @JsonKey(name: 'technical_director_user_id')  String? technicalDirectorUserId)?  $default,) {final _that = this;
switch (_that) {
case _UpdateClinicProfileHttpInputBody() when $default != null:
return $default(_that.address,_that.contacts,_that.entityType,_that.legalName,_that.tradeName,_that.schema,_that.countryMetadata,_that.footerText,_that.healthFacilityReg,_that.primaryColor,_that.sanitaryLicenseExpiresAt,_that.sanitaryLicenseNum,_that.taxId,_that.taxIdType,_that.technicalDirectorUserId);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _UpdateClinicProfileHttpInputBody implements UpdateClinicProfileHttpInputBody {
  const _UpdateClinicProfileHttpInputBody({required this.address, required this.contacts, @JsonKey(name: 'entity_type') required this.entityType, @JsonKey(name: 'legal_name') required this.legalName, @JsonKey(name: 'trade_name') required this.tradeName, @JsonKey(name: '\$schema') this.schema, @JsonKey(name: 'country_metadata') final  Map<String, dynamic>? countryMetadata, @JsonKey(name: 'footer_text') this.footerText, @JsonKey(name: 'health_facility_reg') this.healthFacilityReg, @JsonKey(name: 'primary_color') this.primaryColor, @JsonKey(name: 'sanitary_license_expires_at') this.sanitaryLicenseExpiresAt, @JsonKey(name: 'sanitary_license_num') this.sanitaryLicenseNum, @JsonKey(name: 'tax_id') this.taxId, @JsonKey(name: 'tax_id_type') this.taxIdType, @JsonKey(name: 'technical_director_user_id') this.technicalDirectorUserId}): _countryMetadata = countryMetadata;
  factory _UpdateClinicProfileHttpInputBody.fromJson(Map<String, dynamic> json) => _$UpdateClinicProfileHttpInputBodyFromJson(json);

/// Endereço postal global da clínica/unidade.
@override final  Address address;
/// Canais institucionais de contato da clínica.
@override final  ClinicContacts contacts;
/// Tipo jurídico da clínica (INDIVIDUAL ou ORGANIZATION).
@override@JsonKey(name: 'entity_type') final  UpdateClinicProfileHttpInputBodyEntityType entityType;
/// Razão social ou nome legal completo.
@override@JsonKey(name: 'legal_name') final  String legalName;
/// Nome fantasia exibido na clínica e em novos documentos.
@override@JsonKey(name: 'trade_name') final  String tradeName;
/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@override@JsonKey(name: '\$schema') final  String? schema;
/// Metadados regionais declarados pelo CountryPack ativo.
 final  Map<String, dynamic>? _countryMetadata;
/// Metadados regionais declarados pelo CountryPack ativo.
@override@JsonKey(name: 'country_metadata') Map<String, dynamic>? get countryMetadata {
  final value = _countryMetadata;
  if (value == null) return null;
  if (_countryMetadata is EqualUnmodifiableMapView) return _countryMetadata;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}

/// Texto de rodapé institucional para novos documentos.
@override@JsonKey(name: 'footer_text') final  String? footerText;
/// Registro de estabelecimento de saúde.
@override@JsonKey(name: 'health_facility_reg') final  String? healthFacilityReg;
/// Cor primária institucional no formato #RRGGBB.
@override@JsonKey(name: 'primary_color') final  String? primaryColor;
/// Data de vencimento do alvará sanitário em formato YYYY-MM-DD.
@override@JsonKey(name: 'sanitary_license_expires_at') final  String? sanitaryLicenseExpiresAt;
/// Número do alvará sanitário.
@override@JsonKey(name: 'sanitary_license_num') final  String? sanitaryLicenseNum;
/// Valor do identificador fiscal (aceita com ou sem pontuação).
@override@JsonKey(name: 'tax_id') final  String? taxId;
/// Tipo do identificador fiscal conforme o CountryPack.
@override@JsonKey(name: 'tax_id_type') final  String? taxIdType;
/// UUID do Responsável Técnico (ou null para desassociar).
@override@JsonKey(name: 'technical_director_user_id') final  String? technicalDirectorUserId;

/// Create a copy of UpdateClinicProfileHttpInputBody
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UpdateClinicProfileHttpInputBodyCopyWith<_UpdateClinicProfileHttpInputBody> get copyWith => __$UpdateClinicProfileHttpInputBodyCopyWithImpl<_UpdateClinicProfileHttpInputBody>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$UpdateClinicProfileHttpInputBodyToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _UpdateClinicProfileHttpInputBody&&(identical(other.address, address) || other.address == address)&&(identical(other.contacts, contacts) || other.contacts == contacts)&&(identical(other.entityType, entityType) || other.entityType == entityType)&&(identical(other.legalName, legalName) || other.legalName == legalName)&&(identical(other.tradeName, tradeName) || other.tradeName == tradeName)&&(identical(other.schema, schema) || other.schema == schema)&&const DeepCollectionEquality().equals(other._countryMetadata, _countryMetadata)&&(identical(other.footerText, footerText) || other.footerText == footerText)&&(identical(other.healthFacilityReg, healthFacilityReg) || other.healthFacilityReg == healthFacilityReg)&&(identical(other.primaryColor, primaryColor) || other.primaryColor == primaryColor)&&(identical(other.sanitaryLicenseExpiresAt, sanitaryLicenseExpiresAt) || other.sanitaryLicenseExpiresAt == sanitaryLicenseExpiresAt)&&(identical(other.sanitaryLicenseNum, sanitaryLicenseNum) || other.sanitaryLicenseNum == sanitaryLicenseNum)&&(identical(other.taxId, taxId) || other.taxId == taxId)&&(identical(other.taxIdType, taxIdType) || other.taxIdType == taxIdType)&&(identical(other.technicalDirectorUserId, technicalDirectorUserId) || other.technicalDirectorUserId == technicalDirectorUserId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,address,contacts,entityType,legalName,tradeName,schema,const DeepCollectionEquality().hash(_countryMetadata),footerText,healthFacilityReg,primaryColor,sanitaryLicenseExpiresAt,sanitaryLicenseNum,taxId,taxIdType,technicalDirectorUserId);

@override
String toString() {
  return 'UpdateClinicProfileHttpInputBody(address: $address, contacts: $contacts, entityType: $entityType, legalName: $legalName, tradeName: $tradeName, schema: $schema, countryMetadata: $countryMetadata, footerText: $footerText, healthFacilityReg: $healthFacilityReg, primaryColor: $primaryColor, sanitaryLicenseExpiresAt: $sanitaryLicenseExpiresAt, sanitaryLicenseNum: $sanitaryLicenseNum, taxId: $taxId, taxIdType: $taxIdType, technicalDirectorUserId: $technicalDirectorUserId)';
}


}

/// @nodoc
abstract mixin class _$UpdateClinicProfileHttpInputBodyCopyWith<$Res> implements $UpdateClinicProfileHttpInputBodyCopyWith<$Res> {
  factory _$UpdateClinicProfileHttpInputBodyCopyWith(_UpdateClinicProfileHttpInputBody value, $Res Function(_UpdateClinicProfileHttpInputBody) _then) = __$UpdateClinicProfileHttpInputBodyCopyWithImpl;
@override @useResult
$Res call({
 Address address, ClinicContacts contacts,@JsonKey(name: 'entity_type') UpdateClinicProfileHttpInputBodyEntityType entityType,@JsonKey(name: 'legal_name') String legalName,@JsonKey(name: 'trade_name') String tradeName,@JsonKey(name: '\$schema') String? schema,@JsonKey(name: 'country_metadata') Map<String, dynamic>? countryMetadata,@JsonKey(name: 'footer_text') String? footerText,@JsonKey(name: 'health_facility_reg') String? healthFacilityReg,@JsonKey(name: 'primary_color') String? primaryColor,@JsonKey(name: 'sanitary_license_expires_at') String? sanitaryLicenseExpiresAt,@JsonKey(name: 'sanitary_license_num') String? sanitaryLicenseNum,@JsonKey(name: 'tax_id') String? taxId,@JsonKey(name: 'tax_id_type') String? taxIdType,@JsonKey(name: 'technical_director_user_id') String? technicalDirectorUserId
});


@override $AddressCopyWith<$Res> get address;@override $ClinicContactsCopyWith<$Res> get contacts;

}
/// @nodoc
class __$UpdateClinicProfileHttpInputBodyCopyWithImpl<$Res>
    implements _$UpdateClinicProfileHttpInputBodyCopyWith<$Res> {
  __$UpdateClinicProfileHttpInputBodyCopyWithImpl(this._self, this._then);

  final _UpdateClinicProfileHttpInputBody _self;
  final $Res Function(_UpdateClinicProfileHttpInputBody) _then;

/// Create a copy of UpdateClinicProfileHttpInputBody
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? address = null,Object? contacts = null,Object? entityType = null,Object? legalName = null,Object? tradeName = null,Object? schema = freezed,Object? countryMetadata = freezed,Object? footerText = freezed,Object? healthFacilityReg = freezed,Object? primaryColor = freezed,Object? sanitaryLicenseExpiresAt = freezed,Object? sanitaryLicenseNum = freezed,Object? taxId = freezed,Object? taxIdType = freezed,Object? technicalDirectorUserId = freezed,}) {
  return _then(_UpdateClinicProfileHttpInputBody(
address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as Address,contacts: null == contacts ? _self.contacts : contacts // ignore: cast_nullable_to_non_nullable
as ClinicContacts,entityType: null == entityType ? _self.entityType : entityType // ignore: cast_nullable_to_non_nullable
as UpdateClinicProfileHttpInputBodyEntityType,legalName: null == legalName ? _self.legalName : legalName // ignore: cast_nullable_to_non_nullable
as String,tradeName: null == tradeName ? _self.tradeName : tradeName // ignore: cast_nullable_to_non_nullable
as String,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,countryMetadata: freezed == countryMetadata ? _self._countryMetadata : countryMetadata // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,footerText: freezed == footerText ? _self.footerText : footerText // ignore: cast_nullable_to_non_nullable
as String?,healthFacilityReg: freezed == healthFacilityReg ? _self.healthFacilityReg : healthFacilityReg // ignore: cast_nullable_to_non_nullable
as String?,primaryColor: freezed == primaryColor ? _self.primaryColor : primaryColor // ignore: cast_nullable_to_non_nullable
as String?,sanitaryLicenseExpiresAt: freezed == sanitaryLicenseExpiresAt ? _self.sanitaryLicenseExpiresAt : sanitaryLicenseExpiresAt // ignore: cast_nullable_to_non_nullable
as String?,sanitaryLicenseNum: freezed == sanitaryLicenseNum ? _self.sanitaryLicenseNum : sanitaryLicenseNum // ignore: cast_nullable_to_non_nullable
as String?,taxId: freezed == taxId ? _self.taxId : taxId // ignore: cast_nullable_to_non_nullable
as String?,taxIdType: freezed == taxIdType ? _self.taxIdType : taxIdType // ignore: cast_nullable_to_non_nullable
as String?,technicalDirectorUserId: freezed == technicalDirectorUserId ? _self.technicalDirectorUserId : technicalDirectorUserId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of UpdateClinicProfileHttpInputBody
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AddressCopyWith<$Res> get address {
  
  return $AddressCopyWith<$Res>(_self.address, (value) {
    return _then(_self.copyWith(address: value));
  });
}/// Create a copy of UpdateClinicProfileHttpInputBody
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
