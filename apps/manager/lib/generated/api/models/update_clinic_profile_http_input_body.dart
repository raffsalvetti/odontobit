// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

import 'address.dart';
import 'clinic_contacts.dart';
import 'update_clinic_profile_http_input_body_entity_type.dart';

part 'update_clinic_profile_http_input_body.freezed.dart';
part 'update_clinic_profile_http_input_body.g.dart';

@Freezed()
abstract class UpdateClinicProfileHttpInputBody
    with _$UpdateClinicProfileHttpInputBody {
  const factory UpdateClinicProfileHttpInputBody({
    /// Endereço postal global da clínica/unidade.
    required Address address,

    /// Canais institucionais de contato da clínica.
    required ClinicContacts contacts,

    /// Tipo jurídico da clínica (INDIVIDUAL ou ORGANIZATION).
    @JsonKey(name: 'entity_type')
    required UpdateClinicProfileHttpInputBodyEntityType entityType,

    /// Razão social ou nome legal completo.
    @JsonKey(name: 'legal_name') required String legalName,

    /// Nome fantasia exibido na clínica e em novos documentos.
    @JsonKey(name: 'trade_name') required String tradeName,

    /// A URL to the JSON Schema for this object.
    /// Incorrect name has been replaced. Original name: `$schema`.
    @JsonKey(name: '\$schema') String? schema,

    /// Metadados regionais declarados pelo CountryPack ativo.
    @JsonKey(name: 'country_metadata') Map<String, dynamic>? countryMetadata,

    /// Texto de rodapé institucional para novos documentos.
    @JsonKey(name: 'footer_text') String? footerText,

    /// Registro de estabelecimento de saúde.
    @JsonKey(name: 'health_facility_reg') String? healthFacilityReg,

    /// Cor primária institucional no formato #RRGGBB.
    @JsonKey(name: 'primary_color') String? primaryColor,

    /// Data de vencimento do alvará sanitário em formato YYYY-MM-DD.
    @JsonKey(name: 'sanitary_license_expires_at')
    String? sanitaryLicenseExpiresAt,

    /// Número do alvará sanitário.
    @JsonKey(name: 'sanitary_license_num') String? sanitaryLicenseNum,

    /// Valor do identificador fiscal (aceita com ou sem pontuação).
    @JsonKey(name: 'tax_id') String? taxId,

    /// Tipo do identificador fiscal conforme o CountryPack.
    @JsonKey(name: 'tax_id_type') String? taxIdType,

    /// UUID do Responsável Técnico (ou null para desassociar).
    @JsonKey(name: 'technical_director_user_id')
    String? technicalDirectorUserId,
  }) = _UpdateClinicProfileHttpInputBody;

  factory UpdateClinicProfileHttpInputBody.fromJson(
    Map<String, Object?> json,
  ) => _$UpdateClinicProfileHttpInputBodyFromJson(json);
}
