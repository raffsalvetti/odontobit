import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:odontobit/app/odontobit_app.dart';
import 'package:odontobit/core/network/safe_http_logger.dart';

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
}
