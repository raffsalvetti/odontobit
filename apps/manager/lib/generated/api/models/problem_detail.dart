// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

import 'error_detail.dart';

part 'problem_detail.freezed.dart';
part 'problem_detail.g.dart';

@Freezed()
abstract class ProblemDetail with _$ProblemDetail {
  const factory ProblemDetail({
    /// Código de erro de domínio do OdontoBit.
    required String code,

    /// Descrição legível e segura para o cliente.
    required String detail,

    /// Identificador de correlação da requisição.
    @JsonKey(name: 'request_id') required String requestId,

    /// Código de status HTTP.
    required int status,

    /// Resumo curto do erro HTTP.
    required String title,

    /// URI de tipo do problema conforme RFC 9457.
    required String type,

    /// A URL to the JSON Schema for this object.
    /// Incorrect name has been replaced. Original name: `$schema`.
    @JsonKey(name: '\$schema') String? schema,

    /// Módulos dependentes ainda ativos quando o erro for MODULE_DEPENDENCY_CONFLICT.
    @JsonKey(name: 'active_dependents') List<String>? activeDependents,

    /// Uso atual contabilizado quando o erro for PLAN_LIMIT_EXCEEDED.
    @JsonKey(name: 'current_usage') int? currentUsage,

    /// Detalhes por campo em erros de validação.
    List<ErrorDetail>? errors,

    /// Campo afetado em erros de validação de domínio/localização.
    String? field,

    /// Chave da cota comercial excedida quando o erro for PLAN_LIMIT_EXCEEDED.
    @JsonKey(name: 'limit_key') String? limitKey,

    /// Teto máximo permitido pelo plano quando o erro for PLAN_LIMIT_EXCEEDED.
    @JsonKey(name: 'max_allowed') int? maxAllowed,

    /// Dependências obrigatórias ausentes quando o erro for MODULE_DEPENDENCY_CONFLICT.
    @JsonKey(name: 'missing_dependencies') List<String>? missingDependencies,

    /// Código do módulo desativado quando o erro for MODULE_DISABLED.
    String? module,

    /// Parâmetros estruturados auxiliares para tradução no cliente.
    Map<String, String>? params,

    /// Código estruturado traduzível do motivo da falha.
    @JsonKey(name: 'reason_code') String? reasonCode,
  }) = _ProblemDetail;

  factory ProblemDetail.fromJson(Map<String, Object?> json) =>
      _$ProblemDetailFromJson(json);
}
