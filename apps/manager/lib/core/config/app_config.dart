import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Configuração de tempo de compilação injetada via `--dart-define`.
class AppConfig {
  const AppConfig({
    required this.apiBaseUrl,
    required this.useFirebaseEmulator,
    required this.firebaseProjectId,
    String? firebaseEmulatorHost,
    int? firebaseEmulatorPort,
    String? firebaseApiKey,
    String? firebaseAppId,
    String? firebaseMessagingSenderId,
    String? firebaseAuthDomain,
  }) : firebaseEmulatorHost = firebaseEmulatorHost ?? 'localhost',
       firebaseEmulatorPort = firebaseEmulatorPort ?? 9099,
       firebaseApiKey = firebaseApiKey ?? '',
       firebaseAppId = firebaseAppId ?? '',
       firebaseMessagingSenderId = firebaseMessagingSenderId ?? '',
       firebaseAuthDomain = firebaseAuthDomain ?? '';

  factory AppConfig.fromEnvironment() {
    return const AppConfig(
      apiBaseUrl: String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'http://localhost:8080',
      ),
      useFirebaseEmulator: bool.fromEnvironment('USE_FIREBASE_EMULATOR'),
      firebaseProjectId: String.fromEnvironment(
        'FIREBASE_PROJECT_ID',
        defaultValue: 'demo-odontobit',
      ),
      firebaseEmulatorHost: String.fromEnvironment(
        'FIREBASE_EMULATOR_HOST',
        defaultValue: 'localhost',
      ),
      firebaseEmulatorPort: int.fromEnvironment(
        'FIREBASE_EMULATOR_PORT',
        defaultValue: 9099,
      ),
      firebaseApiKey: String.fromEnvironment('FIREBASE_API_KEY'),
      firebaseAppId: String.fromEnvironment('FIREBASE_APP_ID'),
      firebaseMessagingSenderId: String.fromEnvironment(
        'FIREBASE_MESSAGING_SENDER_ID',
      ),
      firebaseAuthDomain: String.fromEnvironment('FIREBASE_AUTH_DOMAIN'),
    );
  }

  final String apiBaseUrl;
  final bool useFirebaseEmulator;
  final String firebaseProjectId;
  final String firebaseEmulatorHost;
  final int firebaseEmulatorPort;
  final String firebaseApiKey;
  final String firebaseAppId;
  final String firebaseMessagingSenderId;
  final String firebaseAuthDomain;

  /// Constrói [FirebaseOptions] com defaults seguros quando [useFirebaseEmulator] está ativo.
  FirebaseOptions toFirebaseOptions() {
    final effectiveApiKey = firebaseApiKey.isNotEmpty
        ? firebaseApiKey
        : (useFirebaseEmulator ? 'demo-api-key' : '');
    final effectiveAppId = firebaseAppId.isNotEmpty
        ? firebaseAppId
        : (useFirebaseEmulator ? '1:000000000000:web:demo-odontobit' : '');
    final effectiveSenderId = firebaseMessagingSenderId.isNotEmpty
        ? firebaseMessagingSenderId
        : (useFirebaseEmulator ? '000000000000' : '');
    final effectiveAuthDomain = firebaseAuthDomain.isNotEmpty
        ? firebaseAuthDomain
        : '$firebaseProjectId.firebaseapp.com';

    return FirebaseOptions(
      apiKey: effectiveApiKey,
      appId: effectiveAppId,
      messagingSenderId: effectiveSenderId,
      projectId: firebaseProjectId,
      authDomain: effectiveAuthDomain,
    );
  }
}

/// Formata o cabeçalho HTTP `If-Match` no padrão `"v<int>"` (`contratos-api-mvp.md` §2.2).
String formatEtag(int version) => '"v$version"';

/// Provider global da configuração de ambiente da aplicação.
final appConfigProvider = Provider<AppConfig>(
  (ref) => AppConfig.fromEnvironment(),
);
