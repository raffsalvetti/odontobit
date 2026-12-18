// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import '../models/session_bootstrap.dart';
import '../models/update_auth_me_http_input_body.dart';
import '../models/update_password_http_input_body.dart';

part 'auth_client.g.dart';

@RestApi()
abstract class AuthClient {
  factory AuthClient(Dio dio, {String? baseUrl}) = _AuthClient;

  /// Consulta bootstrap atualizado da sessão autenticada.
  ///
  /// Retorna contexto efetivo do usuário, tenant, unidade, localização, módulos ativos e permissões RBAC lidas imediatamente do PostgreSQL.
  ///
  /// [xSessionId] - UUID da sessão ativa em user_sessions.
  ///
  /// [xUnitId] - UUID opcional da unidade de atendimento selecionada.
  @GET('/api/v1/auth/me')
  Future<SessionBootstrap> getAuthMe({
    @Header('X-Session-Id') String? xSessionId,
    @Header('X-Unit-Id') String? xUnitId,
  });

  /// Atualiza a preferência pessoal de idioma da interface do usuário autenticado.
  ///
  /// Permite a qualquer usuário autenticado atualizar users.preferred_locale (tag BCP 47 válida ou null para herdar da clínica/unidade) sem alterar o CountryPack da clínica nem outros usuários, retornando o SessionBootstrap atualizado.
  ///
  /// [xSessionId] - UUID da sessão ativa em user_sessions.
  ///
  /// [xUnitId] - UUID opcional da unidade de atendimento selecionada.
  @PATCH('/api/v1/auth/me')
  Future<SessionBootstrap> updateAuthMe({
    @Body() required UpdateAuthMeHttpInputBody body,
    @Header('X-Session-Id') String? xSessionId,
    @Header('X-Unit-Id') String? xUnitId,
  });

  /// Altera a senha do usuário autenticado.
  ///
  /// Valida força contra NIST SP 800-63B e tenants.password_policy_json, atualiza a senha no Identity Platform, renova password_changed_at, revoga demais sessões e audita o evento.
  ///
  /// [xSessionId] - UUID da sessão ativa em user_sessions.
  ///
  /// [xUnitId] - UUID opcional da unidade de atendimento selecionada.
  @PUT('/api/v1/auth/password')
  Future<void> updateAuthPassword({
    @Body() required UpdatePasswordHttpInputBody body,
    @Header('X-Session-Id') String? xSessionId,
    @Header('X-Unit-Id') String? xUnitId,
  });

  /// Cria sessão autenticada e retorna bootstrap completo.
  ///
  /// Valida o ID Token (exigindo email_verified = true), promove INVITED para ACTIVE no 1º acesso, cria user_sessions, grava auditoria LOGIN e devolve o contexto regional e de segurança.
  ///
  /// [xUnitId] - UUID opcional da unidade de atendimento selecionada.
  @POST('/api/v1/auth/sessions')
  Future<SessionBootstrap> createAuthSession({
    @Header('X-Unit-Id') String? xUnitId,
  });

  /// Encerra exclusivamente a sessão atual.
  ///
  /// Marca revoked_at na sessão atual em user_sessions (sem revogar outros dispositivos) e registra LOGOUT em audit_logs.
  ///
  /// [xSessionId] - UUID da sessão ativa em user_sessions.
  ///
  /// [xUnitId] - UUID opcional da unidade de atendimento selecionada.
  @DELETE('/api/v1/auth/sessions/current')
  Future<void> deleteCurrentAuthSession({
    @Header('X-Session-Id') String? xSessionId,
    @Header('X-Unit-Id') String? xUnitId,
  });
}
