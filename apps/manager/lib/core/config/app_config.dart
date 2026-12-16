/// Configuração de tempo de compilação injetada via `--dart-define`.
class AppConfig {
  const AppConfig({
    required this.apiBaseUrl,
    required this.useFirebaseEmulator,
    required this.firebaseProjectId,
  });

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
    );
  }

  final String apiBaseUrl;
  final bool useFirebaseEmulator;
  final String firebaseProjectId;
}

/// Formata o cabeçalho HTTP `If-Match` no padrão `"v<int>"` (`contratos-api-mvp.md` §2.2).
String formatEtag(int version) => '"v$version"';
