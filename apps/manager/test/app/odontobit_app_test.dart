import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:odontobit/app/keys/widget_keys.dart';
import 'package:odontobit/core/config/app_config.dart';
import 'package:odontobit/core/network/dio_client.dart';
import 'package:odontobit/core/network/dio_interceptors.dart';

import '../support/test_fixtures.dart';

void main() {
  testWidgets(
    'OdontoBitApp renderiza raiz modular sob ProviderScope e redireciona não autenticado para /login',
    (tester) async {
      await pumpTestOdontoBitApp(tester);

      expect(find.byKey(AppWidgetKeys.loginScreen), findsOneWidget);
      expect(find.byType(SelectionArea), findsOneWidget);
    },
  );

  test(
    'AppConfig, toFirebaseOptions (emulator defaults), formatEtag e createUploadDio limpo',
    () {
      final defaultConfig = AppConfig.fromEnvironment();
      expect(defaultConfig.apiBaseUrl, 'http://localhost:8080');
      expect(defaultConfig.useFirebaseEmulator, isFalse);
      expect(defaultConfig.firebaseProjectId, 'demo-odontobit');
      expect(formatEtag(7), '"v7"');

      const emulatorConfig = AppConfig(
        apiBaseUrl: 'http://localhost:8080',
        useFirebaseEmulator: true,
        firebaseProjectId: 'demo-odontobit',
      );
      final firebaseOptions = emulatorConfig.toFirebaseOptions();
      expect(firebaseOptions.projectId, 'demo-odontobit');
      expect(firebaseOptions.apiKey, isNotEmpty);
      expect(firebaseOptions.appId, isNotEmpty);

      final uploadDio = createUploadDio();
      expect(
        uploadDio.interceptors.whereType<AuthAndSessionInterceptor>(),
        isEmpty,
      );
    },
  );
}
