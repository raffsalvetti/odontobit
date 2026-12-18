import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:odontobit/core/auth/auth_token_provider.dart';
import 'package:odontobit/core/config/app_config.dart';
import 'package:odontobit/core/network/api_exceptions.dart';
import 'package:odontobit/core/network/dio_client.dart';
import 'package:odontobit/core/network/dio_interceptors.dart';
import 'package:odontobit/core/storage/session_draft_storage.dart';
import 'package:odontobit/core/storage/session_id_storage.dart';
import 'package:odontobit/core/storage/session_storage_backend.dart';

import '../../support/test_fixtures.dart';

final RegExp _uuidV4Regex = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
  caseSensitive: false,
);

void main() {
  test(
    'CA-02 — Interceptor Dio anexa headers obrigatórios, renova ID Token e preserva If-Match explícito sem duplicação',
    () async {
      final clock = FakeClock(DateTime.utc(2026, 12, 18, 12));
      final rawStorage = InMemorySessionStorage();
      final sessionIdStorage = BrowserSessionIdStorage(rawStorage);
      sessionIdStorage.writeSessionId('sess-01');

      final tokenProvider = MockAuthTokenProvider();
      when(tokenProvider.getTokenSnapshot).thenAnswer(
        (_) async => AuthTokenSnapshot(
          token: 'expiring-token',
          expiresAtUtc: clock.nowUtc().add(const Duration(minutes: 2)),
        ),
      );
      when(
        () => tokenProvider.getIdToken(forceRefresh: true),
      ).thenAnswer((_) async => 'fresh-id-token-01');

      final adapter = FakeHttpClientAdapter((options, attempt) async {
        return buildJsonResponseBody(<String, Object?>{'ok': true});
      });

      final dio = createAuthenticatedDio(
        baseUrl: 'http://localhost:8080',
        authTokenProvider: tokenProvider,
        sessionIdStorage: sessionIdStorage,
        clock: clock,
        unitIdReader: () => 'unit-01',
        httpClientAdapter: adapter,
      );

      await dio.patch<Map<String, Object?>>(
        '/api/v1/clinic/profile',
        data: const <String, Object?>{'trade_name': 'Clínica Nova'},
        options: Options(
          headers: <String, Object>{'If-Match': formatEtag(3)},
          extra: const <String, Object>{
            OdontoBitRequestExtra.requiresIdempotencyKey: true,
          },
        ),
      );

      verify(() => tokenProvider.getIdToken(forceRefresh: true)).called(1);
      expect(adapter.recordedRequests, hasLength(1));

      final sentHeaders = adapter.recordedRequests.single.headers;
      expect(sentHeaders['Authorization'], 'Bearer fresh-id-token-01');
      expect(sentHeaders['X-Session-Id'], 'sess-01');
      expect(sentHeaders['X-Unit-Id'], 'unit-01');
      expect(
        sentHeaders['Idempotency-Key'],
        allOf(isA<String>(), matches(_uuidV4Regex)),
      );
      expect(sentHeaders['If-Match'], '"v3"');
      final ifMatchKeys = sentHeaders.keys
          .where((key) => key.toLowerCase() == 'if-match')
          .toList();
      expect(ifMatchKeys, hasLength(1));
    },
  );

  group(
    'CA-05 — Resposta 401 aplica 1 retry em AUTH_TOKEN_INVALID e limpa sessão, X-Session-Id e rascunhos em falha definitiva ou SESSION_REVOKED',
    () {
      const scope = DraftScope(tenantId: 'tenant-1', userId: 'user-1');

      test(
        'CA-05 — SESSION_REVOKED limpa sessão, remove X-Session-Id e rascunhos imediatamente sem retry',
        () async {
          final clock = FakeClock(DateTime.utc(2026, 12, 18, 12));
          final rawStorage = InMemorySessionStorage();
          final sessionIdStorage = BrowserSessionIdStorage(rawStorage);
          final draftStorage = ScopedSessionDraftStorage(rawStorage);
          sessionIdStorage.writeSessionId('sess-99');
          draftStorage.saveDraft(
            scope: scope,
            draftKey: 'evolution-1',
            payload: '{"notes":"rascunho clínico"}',
          );

          final tokenProvider = MockAuthTokenProvider();
          when(tokenProvider.getTokenSnapshot).thenAnswer(
            (_) async => AuthTokenSnapshot(
              token: 'active-token',
              expiresAtUtc: clock.nowUtc().add(const Duration(minutes: 40)),
            ),
          );

          ApiException? cleanupError;
          var redirectedToLogin = false;

          final adapter = FakeHttpClientAdapter((options, attempt) async {
            return buildProblemDetailResponseBody(
              statusCode: 401,
              code: ApiErrorCodes.sessionRevoked,
              detail: 'Sessão encerrada remotamente.',
            );
          });

          final dio = createAuthenticatedDio(
            baseUrl: 'http://localhost:8080',
            authTokenProvider: tokenProvider,
            sessionIdStorage: sessionIdStorage,
            clock: clock,
            unitIdReader: () => 'unit-01',
            httpClientAdapter: adapter,
            onAuthFailureCleanup: (error) {
              cleanupError = error;
              sessionIdStorage.clearSessionId();
              draftStorage.clearAll();
              redirectedToLogin = true;
            },
          );

          await expectLater(
            dio.get<Map<String, Object?>>('/api/v1/auth/me'),
            throwsA(
              isA<DioException>().having(
                (e) => e.error,
                'error',
                isA<SessionRevokedException>(),
              ),
            ),
          );

          verifyNever(() => tokenProvider.getIdToken(forceRefresh: true));
          expect(adapter.recordedRequests, hasLength(1));
          expect(cleanupError, isA<SessionRevokedException>());
          expect(sessionIdStorage.readSessionId(), isNull);
          expect(
            draftStorage.readDraft(scope: scope, draftKey: 'evolution-1'),
            isNull,
          );
          expect(redirectedToLogin, isTrue);
        },
      );

      test(
        'CA-05 — AUTH_TOKEN_INVALID com retry bem-sucedido renova token uma vez e preserva sessão e rascunhos',
        () async {
          final clock = FakeClock(DateTime.utc(2026, 12, 18, 12));
          final rawStorage = InMemorySessionStorage();
          final sessionIdStorage = BrowserSessionIdStorage(rawStorage);
          final draftStorage = ScopedSessionDraftStorage(rawStorage);
          sessionIdStorage.writeSessionId('sess-99');
          draftStorage.saveDraft(
            scope: scope,
            draftKey: 'evolution-1',
            payload: '{"notes":"rascunho clínico"}',
          );

          final tokenProvider = MockAuthTokenProvider();
          when(tokenProvider.getTokenSnapshot).thenAnswer(
            (_) async => AuthTokenSnapshot(
              token: 'stale-token',
              expiresAtUtc: clock.nowUtc().add(const Duration(minutes: 40)),
            ),
          );
          when(
            () => tokenProvider.getIdToken(forceRefresh: true),
          ).thenAnswer((_) async => 'renewed-token');

          var cleanupCalled = false;
          final adapter = FakeHttpClientAdapter((options, attempt) async {
            if (attempt == 0) {
              return buildProblemDetailResponseBody(
                statusCode: 401,
                code: ApiErrorCodes.authTokenInvalid,
                detail: 'ID Token expirado.',
              );
            }
            return buildJsonResponseBody(<String, Object?>{'status': 'ok'});
          });

          final dio = createAuthenticatedDio(
            baseUrl: 'http://localhost:8080',
            authTokenProvider: tokenProvider,
            sessionIdStorage: sessionIdStorage,
            clock: clock,
            unitIdReader: () => 'unit-01',
            httpClientAdapter: adapter,
            onAuthFailureCleanup: (_) {
              cleanupCalled = true;
            },
          );

          final response = await dio.get<Map<String, Object?>>(
            '/api/v1/auth/me',
          );

          expect(response.statusCode, 200);
          verify(() => tokenProvider.getIdToken(forceRefresh: true)).called(1);
          expect(adapter.recordedRequests, hasLength(2));
          expect(
            adapter.recordedRequests[1].headers['Authorization'],
            'Bearer renewed-token',
          );
          expect(cleanupCalled, isFalse);
          expect(sessionIdStorage.readSessionId(), 'sess-99');
          expect(
            draftStorage.readDraft(scope: scope, draftKey: 'evolution-1'),
            '{"notes":"rascunho clínico"}',
          );
        },
      );

      test(
        'CA-05 — AUTH_TOKEN_INVALID com falha no retry único limpa sessão, X-Session-Id e rascunhos',
        () async {
          final clock = FakeClock(DateTime.utc(2026, 12, 18, 12));
          final rawStorage = InMemorySessionStorage();
          final sessionIdStorage = BrowserSessionIdStorage(rawStorage);
          final draftStorage = ScopedSessionDraftStorage(rawStorage);
          sessionIdStorage.writeSessionId('sess-99');
          draftStorage.saveDraft(
            scope: scope,
            draftKey: 'evolution-1',
            payload: '{"notes":"rascunho clínico"}',
          );

          final tokenProvider = MockAuthTokenProvider();
          when(tokenProvider.getTokenSnapshot).thenAnswer(
            (_) async => AuthTokenSnapshot(
              token: 'stale-token',
              expiresAtUtc: clock.nowUtc().add(const Duration(minutes: 40)),
            ),
          );
          when(
            () => tokenProvider.getIdToken(forceRefresh: true),
          ).thenAnswer((_) async => 'still-invalid-token');

          ApiException? cleanupError;
          var redirectedToLogin = false;

          final adapter = FakeHttpClientAdapter((options, attempt) async {
            return buildProblemDetailResponseBody(
              statusCode: 401,
              code: ApiErrorCodes.authTokenInvalid,
              detail: 'ID Token inválido.',
            );
          });

          final dio = createAuthenticatedDio(
            baseUrl: 'http://localhost:8080',
            authTokenProvider: tokenProvider,
            sessionIdStorage: sessionIdStorage,
            clock: clock,
            unitIdReader: () => 'unit-01',
            httpClientAdapter: adapter,
            onAuthFailureCleanup: (error) {
              cleanupError = error;
              sessionIdStorage.clearSessionId();
              draftStorage.clearAll();
              redirectedToLogin = true;
            },
          );

          await expectLater(
            dio.get<Map<String, Object?>>('/api/v1/auth/me'),
            throwsA(
              isA<DioException>().having(
                (e) => e.error,
                'error',
                isA<AuthTokenInvalidException>(),
              ),
            ),
          );

          verify(() => tokenProvider.getIdToken(forceRefresh: true)).called(1);
          expect(adapter.recordedRequests, hasLength(2));
          expect(cleanupError, isA<AuthTokenInvalidException>());
          expect(sessionIdStorage.readSessionId(), isNull);
          expect(
            draftStorage.readDraft(scope: scope, draftKey: 'evolution-1'),
            isNull,
          );
          expect(redirectedToLogin, isTrue);
        },
      );
    },
  );

  group(
    'CA-13 — Interceptor Dio converte erros RFC 9457 operacionais em exceções tipadas sem vazar segredos',
    () {
      const secretJwt = 'eyJhbGciOiJSUzI1NiIsInR5cCI6IkpXVCJ9.secret-payload';

      Future<({Object? error, SpySafeHttpLogger logger})> executeErrorCase({
        required int statusCode,
        required String code,
        Map<String, Object?> extraFields = const <String, Object?>{},
        Map<String, List<String>> headers = const <String, List<String>>{},
      }) async {
        final clock = FakeClock(DateTime.utc(2026, 12, 18, 12));
        final rawStorage = InMemorySessionStorage();
        final sessionIdStorage = BrowserSessionIdStorage(rawStorage);
        final tokenProvider = MockAuthTokenProvider();
        when(tokenProvider.getTokenSnapshot).thenAnswer(
          (_) async => AuthTokenSnapshot(
            token: secretJwt,
            expiresAtUtc: clock.nowUtc().add(const Duration(minutes: 40)),
          ),
        );

        final logger = SpySafeHttpLogger();
        final adapter = FakeHttpClientAdapter((options, attempt) async {
          return buildProblemDetailResponseBody(
            statusCode: statusCode,
            code: code,
            extraFields: extraFields,
            headers: headers,
          );
        });

        final dio = createAuthenticatedDio(
          baseUrl: 'http://localhost:8080',
          authTokenProvider: tokenProvider,
          sessionIdStorage: sessionIdStorage,
          clock: clock,
          unitIdReader: () => 'unit-01',
          logger: logger,
          httpClientAdapter: adapter,
        );

        Object? caughtError;
        try {
          await dio.post<Map<String, Object?>>('/api/v1/users');
        } on DioException catch (e) {
          caughtError = e.error;
        }
        return (error: caughtError, logger: logger);
      }

      test(
        'CA-13 — 403 PLAN_LIMIT_EXCEEDED lança PlanLimitExceededException preservando limit_key/current_usage/max_allowed sem vazar JWT',
        () async {
          final result = await executeErrorCase(
            statusCode: 403,
            code: ApiErrorCodes.planLimitExceeded,
            extraFields: const <String, Object?>{
              'limit_key': 'max_active_dentists',
              'current_usage': 5,
              'max_allowed': 5,
            },
          );

          expect(result.error, isA<PlanLimitExceededException>());
          final exception = result.error! as PlanLimitExceededException;
          expect(exception.limitKey, 'max_active_dentists');
          expect(exception.currentUsage, 5);
          expect(exception.maxAllowed, 5);
          expect(exception.toString(), isNot(contains(secretJwt)));
          expect(result.logger.entries, isNotEmpty);
          for (final entry in result.logger.entries) {
            expect(entry.serializeForInspection(), isNot(contains(secretJwt)));
            expect(entry.serializeForInspection(), isNot(contains('Bearer ')));
          }
        },
      );

      test(
        'CA-13 — 412 CONCURRENT_MODIFICATION lança ConcurrentModificationFailure sem vazar JWT',
        () async {
          final result = await executeErrorCase(
            statusCode: 412,
            code: ApiErrorCodes.concurrentModification,
            headers: const <String, List<String>>{
              'ETag': <String>['"v4"'],
            },
          );

          expect(result.error, isA<ConcurrentModificationFailure>());
          final exception = result.error! as ConcurrentModificationFailure;
          expect(exception.statusCode, 412);
          expect(exception.code, ApiErrorCodes.concurrentModification);
          expect(exception.currentEtag, '"v4"');
          expect(exception.toString(), isNot(contains(secretJwt)));
          expect(result.logger.entries, isNotEmpty);
          for (final entry in result.logger.entries) {
            expect(entry.serializeForInspection(), isNot(contains(secretJwt)));
            expect(entry.serializeForInspection(), isNot(contains('Bearer ')));
          }
        },
      );

      test(
        'CA-13 — 429 RATE_LIMIT_EXCEEDED lança RateLimitExceededException preservando Retry-After sem vazar JWT',
        () async {
          final result = await executeErrorCase(
            statusCode: 429,
            code: ApiErrorCodes.rateLimitExceeded,
            headers: const <String, List<String>>{
              'Retry-After': <String>['45'],
            },
          );

          expect(result.error, isA<RateLimitExceededException>());
          final exception = result.error! as RateLimitExceededException;
          expect(exception.statusCode, 429);
          expect(exception.retryAfterSeconds, 45);
          expect(exception.toString(), isNot(contains(secretJwt)));
          expect(result.logger.entries, isNotEmpty);
          for (final entry in result.logger.entries) {
            expect(entry.serializeForInspection(), isNot(contains(secretJwt)));
            expect(entry.serializeForInspection(), isNot(contains('Bearer ')));
          }
        },
      );
    },
  );
}
