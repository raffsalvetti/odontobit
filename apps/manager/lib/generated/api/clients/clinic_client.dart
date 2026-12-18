// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import '../models/clinic_localization_dto.dart';
import '../models/clinic_logo_upload_urldto.dart';
import '../models/clinic_profile_dto.dart';
import '../models/confirm_clinic_logo_upload_dto.dart';
import '../models/confirm_clinic_logo_upload_http_input_body.dart';
import '../models/create_clinic_logo_upload_urlhttp_input_body.dart';
import '../models/legal_acceptances_view.dart';
import '../models/record_legal_acceptances_http_input_body.dart';
import '../models/record_legal_acceptances_result.dart';
import '../models/update_clinic_localization_http_input_body.dart';
import '../models/update_clinic_profile_http_input_body.dart';

part 'clinic_client.g.dart';

@RestApi()
abstract class ClinicClient {
  factory ClinicClient(Dio dio, {String? baseUrl}) = _ClinicClient;

  /// Consulta Termos de Uso/DPA vigentes, pendências e histórico.
  ///
  /// Retorna os documentos legais vigentes da plataforma, pendências atuais e histórico append-only de tenant_legal_acceptances.
  ///
  /// [xSessionId] - UUID da sessão ativa em user_sessions.
  ///
  /// [xUnitId] - UUID opcional da unidade de atendimento selecionada.
  @GET('/api/v1/clinic/legal-acceptances')
  Future<LegalAcceptancesView> listClinicLegalAcceptances({
    @Header('X-Session-Id') String? xSessionId,
    @Header('X-Unit-Id') String? xUnitId,
  });

  /// Registra aceite versionado de Termos de Uso e DPA.
  ///
  /// Grava aceite legal append-only em tenant_legal_acceptances exclusivamente pelo Administrador da Clínica (core:clinic:configure) e audita o evento.
  ///
  /// [xSessionId] - UUID da sessão ativa em user_sessions.
  ///
  /// [xUnitId] - UUID opcional da unidade de atendimento selecionada.
  @POST('/api/v1/clinic/legal-acceptances')
  Future<RecordLegalAcceptancesResult> recordClinicLegalAcceptances({
    @Body() required RecordLegalAcceptancesHttpInputBody body,
    @Header('X-Session-Id') String? xSessionId,
    @Header('X-Unit-Id') String? xUnitId,
  });

  /// Consulta a localização regional efetiva da clínica/unidade e pacotes disponíveis.
  ///
  /// Resolve parâmetros regionais efetivos via coalesce(unit, tenant), expõe data_region somente leitura, pacote ativo (MOD-LOC-<ISO> ou GENERIC), pacotes inclusos em todos os planos, preferência pessoal de idioma, ETag e ClientLocalizationMetadata.
  ///
  /// [xSessionId] - UUID da sessão ativa em user_sessions.
  ///
  /// [xUnitId] - UUID opcional da unidade de atendimento selecionada.
  @GET('/api/v1/clinic/localization')
  Future<ClinicLocalizationDto> getClinicLocalization({
    @Header('X-Session-Id') String? xSessionId,
    @Header('X-Unit-Id') String? xUnitId,
  });

  /// Alterna a configuração regional da clínica/unidade com confirmação explícita e ETag.
  ///
  /// Valida ISO 3166-1 alpha-2, BCP 47, ISO 4217, fuso IANA, If-Match e confirm_impact=true; atualiza unidade/tenant atomicamente, sincroniza MOD-LOC-<ISO> em tenant_entitlements preservando histórico/data_region e grava diff completo em audit_logs.
  ///
  /// [xSessionId] - UUID da sessão ativa em user_sessions.
  ///
  /// [xUnitId] - UUID opcional da unidade de atendimento selecionada.
  ///
  /// [ifMatch] - ETag esperado da versão atual da unidade (formato "v<version>"). Obrigatório para evitar lost updates (412 CONCURRENT_MODIFICATION).
  @PUT('/api/v1/clinic/localization')
  Future<ClinicLocalizationDto> updateClinicLocalization({
    @Body() required UpdateClinicLocalizationHttpInputBody body,
    @Header('X-Session-Id') String? xSessionId,
    @Header('X-Unit-Id') String? xUnitId,
    @Header('If-Match') String? ifMatch,
  });

  /// Confirma e promove upload de logomarca de staging para branding (fase 2).
  ///
  /// Valida objeto em staging (tamanho <= 2 MiB, magic bytes/decodificação PNG/JPEG, dimensões <= 4096x4096), revalida cota max_storage_bytes e If-Match atomicamente sob FOR UPDATE, promove para tenants/{tenant_id}/branding/, atualiza logo_size_bytes/storage_used_bytes e grava auditoria.
  ///
  /// [xSessionId] - UUID da sessão ativa em user_sessions.
  ///
  /// [xUnitId] - UUID opcional da unidade de atendimento selecionada.
  ///
  /// [ifMatch] - ETag esperado da versão atual de clinic_profiles (formato "v<version>"). Obrigatório para evitar lost updates (412 CONCURRENT_MODIFICATION).
  @POST('/api/v1/clinic/logo/confirm')
  Future<ConfirmClinicLogoUploadDto> confirmClinicLogoUpload({
    @Body() required ConfirmClinicLogoUploadHttpInputBody body,
    @Header('X-Session-Id') String? xSessionId,
    @Header('X-Unit-Id') String? xUnitId,
    @Header('If-Match') String? ifMatch,
  });

  /// Emite Signed URL temporária (fase 1) para upload seguro de logomarca da clínica.
  ///
  /// Valida variante (PRIMARY ou MONOCHROME), MIME permitido (image/png ou image/jpeg, sem SVG), limite de 2 MiB e cota max_storage_bytes pelo delta líquido antes de emitir Signed URL de staging com required_headers.
  ///
  /// [xSessionId] - UUID da sessão ativa em user_sessions.
  ///
  /// [xUnitId] - UUID opcional da unidade de atendimento selecionada.
  @POST('/api/v1/clinic/logo/upload-url')
  Future<ClinicLogoUploadUrldto> createClinicLogoUploadUrl({
    @Body() required CreateClinicLogoUploadUrlhttpInputBody body,
    @Header('X-Session-Id') String? xSessionId,
    @Header('X-Unit-Id') String? xUnitId,
  });

  /// Consulta o perfil institucional, branding e diretores técnicos elegíveis da clínica.
  ///
  /// Retorna os dados institucionais da unidade ativa sob RLS, diretores técnicos elegíveis, indicador clinical_docs_ready, Signed URLs temporárias das logomarcas e header ETag.
  ///
  /// [xSessionId] - UUID da sessão ativa em user_sessions.
  ///
  /// [xUnitId] - UUID opcional da unidade de atendimento selecionada.
  @GET('/api/v1/clinic/profile')
  Future<ClinicProfileDto> getClinicProfile({
    @Header('X-Session-Id') String? xSessionId,
    @Header('X-Unit-Id') String? xUnitId,
  });

  /// Atualiza o perfil institucional da clínica com validação por CountryPack e If-Match.
  ///
  /// Exige If-Match otimista, delega validação de documento fiscal, endereço e country_metadata ao CountryPack efetivo (preservando blocos legados inalterados — RN-LOC-004), valida Responsável Técnico (RN-CLI-003), persiste atomicamente e grava trilha append-only em audit_logs.
  ///
  /// [xSessionId] - UUID da sessão ativa em user_sessions.
  ///
  /// [xUnitId] - UUID opcional da unidade de atendimento selecionada.
  ///
  /// [ifMatch] - ETag esperado da versão atual de clinic_profiles (formato "v<version>"). Obrigatório para evitar lost updates (412 CONCURRENT_MODIFICATION).
  @PUT('/api/v1/clinic/profile')
  Future<ClinicProfileDto> updateClinicProfile({
    @Body() required UpdateClinicProfileHttpInputBody body,
    @Header('X-Session-Id') String? xSessionId,
    @Header('X-Unit-Id') String? xUnitId,
    @Header('If-Match') String? ifMatch,
  });
}
