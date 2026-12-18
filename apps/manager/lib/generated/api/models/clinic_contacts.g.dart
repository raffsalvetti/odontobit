// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'clinic_contacts.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ClinicContacts _$ClinicContactsFromJson(Map<String, dynamic> json) =>
    _ClinicContacts(
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      socialLinks: (json['social_links'] as Map<String, dynamic>?)?.map(
        (k, e) => MapEntry(k, e as String),
      ),
      website: json['website'] as String?,
      whatsapp: json['whatsapp'] as String?,
    );

Map<String, dynamic> _$ClinicContactsToJson(_ClinicContacts instance) =>
    <String, dynamic>{
      'email': instance.email,
      'phone': instance.phone,
      'social_links': instance.socialLinks,
      'website': instance.website,
      'whatsapp': instance.whatsapp,
    };
