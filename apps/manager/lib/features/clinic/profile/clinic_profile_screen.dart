import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:odontobit/app/keys/widget_keys.dart';

/// Tela Configurações -> Dados da Clínica e Identidade Visual (`US-02-01a`).
/// Stub mínimo da fase Contract/Red para validação comportamental de `CA-19..CA-22`.
class ClinicProfileScreen extends ConsumerWidget {
  const ClinicProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const Padding(
      key: AppWidgetKeys.clinicProfileScreen,
      padding: EdgeInsets.all(24),
      child: SizedBox.shrink(),
    );
  }
}
