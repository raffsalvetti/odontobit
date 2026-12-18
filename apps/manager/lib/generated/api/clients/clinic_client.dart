// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import '../models/legal_acceptances_view.dart';
import '../models/record_legal_acceptances_http_input_body.dart';
import '../models/record_legal_acceptances_result.dart';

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
}
