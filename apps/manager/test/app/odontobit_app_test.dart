import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:odontobit/app/odontobit_app.dart';
import 'package:odontobit/core/config/app_config.dart';

void main() {
  testWidgets('OdontoBitApp renderiza esqueleto modular', (tester) async {
    const config = AppConfig(
      apiBaseUrl: 'http://localhost:8080',
      useFirebaseEmulator: true,
      firebaseProjectId: 'demo-odontobit',
    );

    await tester.pumpWidget(const OdontoBitApp(config: config));

    expect(find.byKey(const Key('odontobit-bootstrap')), findsOneWidget);
    expect(find.byType(SelectionArea), findsOneWidget);
    expect(find.text('OdontoBit'), findsOneWidget);
    expect(find.byIcon(Icons.add), findsNothing);
  });

  test('AppConfig e formatEtag aplicam padrões locais da Onda 0', () {
    final config = AppConfig.fromEnvironment();
    expect(config.apiBaseUrl, 'http://localhost:8080');
    expect(config.useFirebaseEmulator, isFalse);
    expect(config.firebaseProjectId, 'demo-odontobit');
    expect(formatEtag(7), '"v7"');
  });
}
