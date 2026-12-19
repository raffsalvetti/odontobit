// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'address.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Address _$AddressFromJson(Map<String, dynamic> json) => _Address(
  city: json['city'] as String?,
  complement: json['complement'] as String?,
  country: json['country'] as String?,
  district: json['district'] as String?,
  number: json['number'] as String?,
  postalCode: json['postal_code'] as String?,
  state: json['state'] as String?,
  street: json['street'] as String?,
);

Map<String, dynamic> _$AddressToJson(_Address instance) => <String, dynamic>{
  'city': instance.city,
  'complement': instance.complement,
  'country': instance.country,
  'district': instance.district,
  'number': instance.number,
  'postal_code': instance.postalCode,
  'state': instance.state,
  'street': instance.street,
};
