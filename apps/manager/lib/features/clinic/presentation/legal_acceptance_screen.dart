import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Tela bloqueante de aceite de Termos de Uso e DPA (`403 LEGAL_ACCEPTANCE_REQUIRED`, `CA-08`, `CA-09`).
///
/// Consulta `GET /api/v1/clinic/legal-acceptances` e `GET /public/v1/legal/documents/{type}/{version}`
/// somente quando o usuário possui `core:clinic:configure` ou `core:clinic:view`.
class LegalAcceptanceScreen extends ConsumerStatefulWidget {
  const LegalAcceptanceScreen({super.key});

  @override
  ConsumerState<LegalAcceptanceScreen> createState() =>
      _LegalAcceptanceScreenState();
}

class _LegalAcceptanceScreenState extends ConsumerState<LegalAcceptanceScreen> {
  @override
  Widget build(BuildContext context) {
    throw UnimplementedError('LegalAcceptanceScreen.build');
  }
}
