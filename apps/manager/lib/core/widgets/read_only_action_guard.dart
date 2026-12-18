import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Construtor de controle sensível ao modo `READ_ONLY` (`RN-MOD-004`, `RF-PAC-009`).
typedef ReadOnlyActionBuilder =
    Widget Function(BuildContext context, {required bool isEnabled});

/// Desabilita controles de mutação operacional quando `tenant_status == READ_ONLY`,
/// preservando ações marcadas com [allowInReadOnly] (ex.: exportação legal `RF-PAC-009`).
class ReadOnlyActionGuard extends ConsumerWidget {
  const ReadOnlyActionGuard({
    required this.builder,
    this.allowInReadOnly = false,
    super.key,
  });

  final ReadOnlyActionBuilder builder;
  final bool allowInReadOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    throw UnimplementedError('ReadOnlyActionGuard.build');
  }
}
