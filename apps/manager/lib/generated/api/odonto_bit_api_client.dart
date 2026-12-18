// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:dio/dio.dart';

import 'clients/auth_client.dart';
import 'clients/clinic_client.dart';
import 'clients/modules_client.dart';
import 'clients/health_client.dart';
import 'clients/public_client.dart';
import 'clients/localization_client.dart';

/// OdontoBit API `v0.1.0`
class OdontoBitApiClient {
  OdontoBitApiClient(Dio dio, {String? baseUrl})
    : _dio = dio,
      _baseUrl = baseUrl;

  final Dio _dio;
  final String? _baseUrl;

  static String get version => '0.1.0';

  AuthClient? _auth;
  ClinicClient? _clinic;
  ModulesClient? _modules;
  HealthClient? _health;
  PublicClient? _public;
  LocalizationClient? _localization;

  AuthClient get auth => _auth ??= AuthClient(_dio, baseUrl: _baseUrl);

  ClinicClient get clinic => _clinic ??= ClinicClient(_dio, baseUrl: _baseUrl);

  ModulesClient get modules =>
      _modules ??= ModulesClient(_dio, baseUrl: _baseUrl);

  HealthClient get health => _health ??= HealthClient(_dio, baseUrl: _baseUrl);

  PublicClient get public => _public ??= PublicClient(_dio, baseUrl: _baseUrl);

  LocalizationClient get localization =>
      _localization ??= LocalizationClient(_dio, baseUrl: _baseUrl);
}
