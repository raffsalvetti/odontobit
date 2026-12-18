import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:odontobit/app/odontobit_app.dart';
import 'package:odontobit/core/config/app_config.dart';
import 'package:odontobit/core/time/clinic_clock.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  ClinicClock.ensureTimeZonesInitialized();

  final config = AppConfig.fromEnvironment();
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(options: config.toFirebaseOptions());
  }
  if (config.useFirebaseEmulator) {
    await FirebaseAuth.instance.useAuthEmulator(
      config.firebaseEmulatorHost,
      config.firebaseEmulatorPort,
    );
  }
  if (kIsWeb) {
    await FirebaseAuth.instance.setPersistence(Persistence.SESSION);
  }

  runApp(
    ProviderScope(
      overrides: <Override>[appConfigProvider.overrideWithValue(config)],
      child: OdontoBitApp(config: config),
    ),
  );
}
