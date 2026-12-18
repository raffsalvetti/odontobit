// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'legal_acceptance_record.freezed.dart';
part 'legal_acceptance_record.g.dart';

@Freezed()
abstract class LegalAcceptanceRecord with _$LegalAcceptanceRecord {
  const factory LegalAcceptanceRecord({
    /// Instante UTC em que o aceite foi registrado.
    @JsonKey(name: 'accepted_at') required DateTime acceptedAt,

    /// UUID do Administrador que registrou o aceite.
    @JsonKey(name: 'accepted_by_user_id') required String acceptedByUserId,

    /// Hash SHA-256 do documento legal aceito.
    @JsonKey(name: 'document_sha256') required String documentSha256,

    /// Tipo do documento legal aceito.
    @JsonKey(name: 'document_type') required String documentType,

    /// Versão do documento legal aceito.
    @JsonKey(name: 'document_version') required String documentVersion,

    /// UUID do registro de aceite legal.
    required String id,

    /// Endereço IP de origem registrado no aceite.
    @JsonKey(name: 'ip_address') String? ipAddress,

    /// User-Agent do cliente registrado no aceite.
    @JsonKey(name: 'user_agent') String? userAgent,
  }) = _LegalAcceptanceRecord;

  factory LegalAcceptanceRecord.fromJson(Map<String, Object?> json) =>
      _$LegalAcceptanceRecordFromJson(json);
}
