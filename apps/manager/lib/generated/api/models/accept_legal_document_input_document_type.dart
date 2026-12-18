// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

/// Tipo do documento legal aceito.
@JsonEnum()
enum AcceptLegalDocumentInputDocumentType {
  @JsonValue('TERMS_OF_USE')
  termsOfUse('TERMS_OF_USE'),
  @JsonValue('DPA')
  dpa('DPA'),

  /// Default value for all unparsed values, allows backward compatibility when adding new values on the backend.
  $unknown(null);

  const AcceptLegalDocumentInputDocumentType(this.json);

  factory AcceptLegalDocumentInputDocumentType.fromJson(String json) =>
      values.firstWhere((e) => e.json == json, orElse: () => $unknown);

  final String? json;

  @override
  String toString() => json?.toString() ?? super.toString();

  /// Returns all defined enum values excluding the $unknown value.
  static List<AcceptLegalDocumentInputDocumentType> get $valuesDefined =>
      values.where((value) => value != $unknown).toList();
}
