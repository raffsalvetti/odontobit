// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'clinic_contacts.freezed.dart';
part 'clinic_contacts.g.dart';

@Freezed()
abstract class ClinicContacts with _$ClinicContacts {
  const factory ClinicContacts({
    /// E-mail institucional de contato da clínica.
    String? email,

    /// Telefone institucional em formato E.164 (ex.: +5511999998888).
    String? phone,

    /// Links ou perfis em redes sociais da clínica.
    @JsonKey(name: 'social_links') Map<String, String>? socialLinks,

    /// Website institucional da clínica.
    String? website,

    /// WhatsApp institucional em formato E.164 (ex.: +5511999998888).
    String? whatsapp,
  }) = _ClinicContacts;

  factory ClinicContacts.fromJson(Map<String, Object?> json) =>
      _$ClinicContactsFromJson(json);
}
