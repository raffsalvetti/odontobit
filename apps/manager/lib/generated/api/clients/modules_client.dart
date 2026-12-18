// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import '../models/tenant_modules_http_output_body.dart';

part 'modules_client.g.dart';

@RestApi()
abstract class ModulesClient {
  factory ModulesClient(Dio dio, {String? baseUrl}) = _ModulesClient;

  /// Lista módulos, limites comerciais e uso do tenant autenticado.
  ///
  /// Retorna o catálogo efetivo de módulos do tenant (contracted_enabled, operational_enabled, effective_enabled e dependências), além do resumo de assinatura, plan_limits e uso agregado.
  ///
  /// [xSessionId] - UUID da sessão ativa em user_sessions.
  ///
  /// [xUnitId] - UUID opcional da unidade de atendimento selecionada.
  @GET('/api/v1/modules')
  Future<TenantModulesHttpOutputBody> listTenantModules({
    @Header('X-Session-Id') String? xSessionId,
    @Header('X-Unit-Id') String? xUnitId,
  });
}
