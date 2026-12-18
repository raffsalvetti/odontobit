import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:odontobit/app/odontobit_app.dart';
import 'package:odontobit/core/auth/auth_token_provider.dart';
import 'package:odontobit/core/network/dio_client.dart';
import 'package:odontobit/core/network/safe_http_logger.dart';
import 'package:odontobit/core/storage/session_id_storage.dart';
import 'package:odontobit/core/storage/session_storage_backend.dart';
import 'package:odontobit/generated/api/export.dart';

import '../../support/test_fixtures.dart';

class _CapturingJsonAdapter implements HttpClientAdapter {
  RequestOptions? lastOptions;
  String? capturedBody;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastOptions = options;
    if (requestStream != null) {
      final bytes = <int>[];
      await for (final chunk in requestStream) {
        bytes.addAll(chunk);
      }
      capturedBody = utf8.decode(bytes);
    }
    return ResponseBody.fromString(
      jsonEncode(<String, Object?>{
        'accepted': <Object?>[],
        'pending_documents': <Object?>[],
      }),
      201,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }
}

void main() {
  group('RedactingHttpLogger — proteção contra vazamento de segredos', () {
    test('redige Bearer tokens e JWTs em mensagens e metadados sensíveis', () {
      const secretJwt = 'eyJhbGciOiJSUzI1NiIsInR5cCI6IkpXVCJ9.payload.sig';
      final recorded = <String>[];
      final logger = RedactingHttpLogger(sink: recorded.add);

      expect(
        RedactingHttpLogger.redactSensitive('Authorization: Bearer $secretJwt'),
        'Authorization: Bearer [REDACTED]',
      );
      expect(
        RedactingHttpLogger.redactSensitive('token=$secretJwt'),
        'token=[REDACTED_JWT]',
      );

      logger.logError(
        method: 'POST',
        path: '/api/v1/auth/sessions',
        statusCode: 401,
        errorCode: 'AUTH_TOKEN_INVALID',
        requestId: 'req-001',
        metadata: <String, Object?>{
          'authorization': 'Bearer $secretJwt',
          'token': secretJwt,
          'detail': 'Falha com Bearer $secretJwt',
          'attempt': 1,
        },
      );

      expect(recorded, hasLength(1));
      final line = recorded.single;
      expect(line, isNot(contains(secretJwt)));
      expect(line, contains('authorization: [REDACTED]'));
      expect(line, contains('token: [REDACTED]'));
      expect(line, contains('Bearer [REDACTED]'));
      expect(line, contains('attempt: 1'));
    });
  });

  group('resolveSupportedUiLocale — resolução dinâmica de locale BCP 47', () {
    const supported = <Locale>[
      Locale('pt'),
      Locale('pt', 'BR'),
      Locale('es'),
      Locale('es', 'BO'),
    ];

    test(
      'faz match exato de idioma e região independentemente de separador',
      () {
        expect(
          resolveSupportedUiLocale('pt-BR', supportedLocales: supported),
          const Locale('pt', 'BR'),
        );
        expect(
          resolveSupportedUiLocale('es_bo', supportedLocales: supported),
          const Locale('es', 'BO'),
        );
      },
    );

    test('faz fallback para idioma base quando região não é suportada', () {
      expect(
        resolveSupportedUiLocale('es-Latn-AR', supportedLocales: supported),
        const Locale('es'),
      );
    });

    test('retorna null para entrada vazia ou idioma sem suporte', () {
      expect(
        resolveSupportedUiLocale(null, supportedLocales: supported),
        isNull,
      );
      expect(resolveSupportedUiLocale('', supportedLocales: supported), isNull);
      expect(
        resolveSupportedUiLocale('fr-CA', supportedLocales: supported),
        isNull,
      );
    });
  });

  group('createAuthenticatedDio — serialização JSON de DTOs Freezed', () {
    test(
      'serializa RecordLegalAcceptancesHttpInputBody como JSON válido com Content-Type application/json',
      () async {
        final adapter = _CapturingJsonAdapter();
        final sessionStorage = BrowserSessionIdStorage(InMemorySessionStorage())
          ..writeSessionId('sess-01');
        final authProvider = MockAuthTokenProvider();
        when(authProvider.getTokenSnapshot).thenAnswer(
          (_) async => AuthTokenSnapshot(
            token: 'jwt-valid',
            expiresAtUtc: DateTime.utc(2026, 12, 18, 13),
          ),
        );
        final dio = createAuthenticatedDio(
          baseUrl: 'http://localhost:8080',
          authTokenProvider: authProvider,
          sessionIdStorage: sessionStorage,
          clock: FakeClock(DateTime.utc(2026, 12, 18, 12)),
          unitIdReader: () => 'unit-01',
          httpClientAdapter: adapter,
        );
        final client = ClinicClient(dio);

        await client.recordClinicLegalAcceptances(
          body: RecordLegalAcceptancesHttpInputBody(
            documents: <AcceptLegalDocumentInput>[
              AcceptLegalDocumentInput(
                documentSha256: 'a' * 64,
                documentType: AcceptLegalDocumentInputDocumentType.termsOfUse,
                documentVersion: 'v1.0',
              ),
            ],
          ),
        );

        expect(
          adapter.lastOptions?.contentType,
          contains(Headers.jsonContentType),
        );
        expect(adapter.capturedBody, isNotNull);
        final decoded =
            jsonDecode(adapter.capturedBody!) as Map<String, Object?>;
        final docs = decoded['documents']! as List<Object?>;
        expect(docs, hasLength(1));
        final first = docs.first! as Map<String, Object?>;
        expect(first['document_type'], 'TERMS_OF_USE');
        expect(first['document_version'], 'v1.0');
        expect(first['document_sha256'], 'a' * 64);
      },
    );
  });
}
