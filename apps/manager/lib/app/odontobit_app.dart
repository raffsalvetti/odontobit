import 'package:flutter/material.dart';
import 'package:odontobit/core/config/app_config.dart';

/// Raiz da aplicação OdontoBit Manager (esqueleto modular pós-Onda 0).
class OdontoBitApp extends StatelessWidget {
  const OdontoBitApp({super.key, this.config});

  final AppConfig? config;

  static const Color _brandSeedColor = Color(0xFF0B6E99);

  @override
  Widget build(BuildContext context) {
    final effectiveConfig = config ?? AppConfig.fromEnvironment();
    return MaterialApp(
      title: 'OdontoBit',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: _brandSeedColor),
      ),
      home: _BootstrapScreen(config: effectiveConfig),
    );
  }
}

class _BootstrapScreen extends StatelessWidget {
  const _BootstrapScreen({required this.config});

  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SelectionArea(
      child: Scaffold(
        key: const Key('odontobit-bootstrap'),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('OdontoBit', style: theme.textTheme.headlineMedium),
                  const SizedBox(height: 12),
                  Text(
                    'Ambiente configurado para ${config.apiBaseUrl}',
                    style: theme.textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
