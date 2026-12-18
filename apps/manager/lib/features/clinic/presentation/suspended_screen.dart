import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Tela bloqueante para tenants em `SUSPENDED` ou `PENDING_PAYMENT` (`CA-10`).
class SuspendedScreen extends ConsumerWidget {
  const SuspendedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    throw UnimplementedError('SuspendedScreen.build');
  }
}
