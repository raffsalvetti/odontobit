// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

import 'address.dart';
import 'clinic_contacts.dart';
import 'clinic_profile_dto_entity_type.dart';
import 'eligible_technical_director.dart';

part 'clinic_profile_dto.freezed.dart';
part 'clinic_profile_dto.g.dart';

@Freezed()
abstract class ClinicProfileDto with _$ClinicProfileDto {
  const factory ClinicProfileDto({
    /// Endereço postal global da clínica/unidade.
    required Address address,

    /// Indica se a clínica atende aos requisitos mínimos para emissão de documentos clínicos (RN-CLI-003).
    @JsonKey(name: 'clinical_docs_ready') required bool clinicalDocsReady,

    /// Contatos institucionais da clínica (telefone e WhatsApp em formato livre, e-mail, website e redes sociais).
    required ClinicContacts contacts,

    /// Metadados regionais específicos validados pelo CountryPack ativo.
    @JsonKey(name: 'country_metadata')
    required Map<String, dynamic> countryMetadata,

    /// Lista enxuta de usuários habilitados e ativos elegíveis como Responsável Técnico no tenant.
    @JsonKey(name: 'eligible_technical_directors')
    required List<EligibleTechnicalDirector> eligibleTechnicalDirectors,

    /// Tipo jurídico da clínica (INDIVIDUAL ou ORGANIZATION).
    @JsonKey(name: 'entity_type')
    required ClinicProfileDtoEntityType entityType,

    /// Texto institucional de rodapé aplicado a novos documentos.
    @JsonKey(name: 'footer_text') required String? footerText,

    /// Registro de estabelecimento de saúde quando aplicável.
    @JsonKey(name: 'health_facility_reg') required String? healthFacilityReg,

    /// Razão social ou nome legal completo da clínica ou titular.
    @JsonKey(name: 'legal_name') required String legalName,

    /// Signed URL temporária de leitura da logomarca monocromática (P&B).
    @JsonKey(name: 'logo_mono_url') required String? logoMonoUrl,

    /// Signed URL temporária de leitura da logomarca principal.
    @JsonKey(name: 'logo_url') required String? logoUrl,

    /// Cor primária institucional no formato hexadecimal #RRGGBB.
    @JsonKey(name: 'primary_color') required String? primaryColor,

    /// Data de vencimento do alvará sanitário no formato YYYY-MM-DD.
    @JsonKey(name: 'sanitary_license_expires_at')
    required String? sanitaryLicenseExpiresAt,

    /// Número do alvará/licença sanitária.
    @JsonKey(name: 'sanitary_license_num') required String? sanitaryLicenseNum,

    /// Identificador fiscal formatado segundo o CountryPack ativo.
    @JsonKey(name: 'tax_id_formatted') required String? taxIdFormatted,

    /// Identificador fiscal normalizado sem pontuação.
    @JsonKey(name: 'tax_id_normalized') required String? taxIdNormalized,

    /// Tipo canônico do identificador fiscal (ex.: CNPJ, CPF, TAX_ID).
    @JsonKey(name: 'tax_id_type') required String? taxIdType,

    /// UUID do usuário cirurgião-dentista designado como Responsável Técnico.
    @JsonKey(name: 'technical_director_user_id')
    required String? technicalDirectorUserId,

    /// Nome fantasia exibido em documentos e interface.
    @JsonKey(name: 'trade_name') required String tradeName,

    /// UUID da unidade ativa resolvida via X-Unit-Id ou unidade padrão.
    @JsonKey(name: 'unit_id') required String unitId,

    /// Versão otimista de clinic_profiles para ETag e If-Match.
    required int version,

    /// A URL to the JSON Schema for this object.
    /// Incorrect name has been replaced. Original name: `$schema`.
    @JsonKey(name: '\$schema') String? schema,
  }) = _ClinicProfileDto;

  factory ClinicProfileDto.fromJson(Map<String, Object?> json) =>
      _$ClinicProfileDtoFromJson(json);
}
