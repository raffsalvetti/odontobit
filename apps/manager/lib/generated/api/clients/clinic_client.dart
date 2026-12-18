// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import '../models/clinic_localization_dto.dart';
import '../models/legal_acceptances_view.dart';
import '../models/record_legal_acceptances_http_input_body.dart';
import '../models/record_legal_acceptances_result.dart';
import '../models/update_clinic_localization_http_input_body.dart';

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
}
