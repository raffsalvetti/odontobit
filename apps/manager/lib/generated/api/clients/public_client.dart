// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import '../models/document_type.dart';
import '../models/public_legal_document_http_output_body.dart';

part 'public_client.g.dart';

@RestApi()
abstract class PublicClient {
  factory PublicClient(Dio dio, {String? baseUrl}) = _PublicClient;

  /// Consulta o texto versionado oficial de Termos de Uso ou DPA.
  ///
  /// Retorna o conteúdo oficial e o hash SHA-256 correspondente aos documentos legais vigentes referenciados por LegalDocumentSpec.content_url.
  ///
  /// [documentType] - Tipo do documento legal (TERMS_OF_USE ou DPA).
  ///
  /// [version] - Versão oficial do documento legal.
  @GET('/public/v1/legal/documents/{documentType}/{version}')
  Future<PublicLegalDocumentHttpOutputBody> getPublicLegalDocument({
    @Path('documentType') required DocumentType documentType,
    @Path('version') required String version,
  });
}
