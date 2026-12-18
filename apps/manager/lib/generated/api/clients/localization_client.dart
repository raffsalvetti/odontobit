// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import '../models/public_localization_countries_response_body.dart';

part 'localization_client.g.dart';

@RestApi()
abstract class LocalizationClient {
  factory LocalizationClient(Dio dio, {String? baseUrl}) = _LocalizationClient;

  /// Lista pacotes de localização disponíveis.
  ///
  /// Retorna os metadados tipados dos pacotes de localização registrados em memória (GENERIC e MOD-LOC-<ISO>) sem exigir login.
  ///
  /// [locale] - Idioma preferido em formato BCP 47 opcional para localização dos metadados.
  @GET('/public/v1/localization/countries')
  Future<PublicLocalizationCountriesResponseBody>
  listPublicLocalizationCountries({@Query('locale') String? locale});
}
