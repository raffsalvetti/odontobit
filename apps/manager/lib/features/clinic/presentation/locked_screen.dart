import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Tela de bloqueio automático por inatividade (`RF-CLI-007`, `CA-14`, `CA-24`).
class LockedScreen extends ConsumerStatefulWidget {
  const LockedScreen({super.key});

  @override
  ConsumerState<LockedScreen> createState() => _LockedScreenState();
}

class _LockedScreenState extends ConsumerState<LockedScreen> {
  @override
  Widget build(BuildContext context) {
    throw UnimplementedError('LockedScreen.build');
  }
}
