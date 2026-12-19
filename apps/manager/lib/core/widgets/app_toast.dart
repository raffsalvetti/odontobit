import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:odontobit/app/keys/widget_keys.dart';
import 'package:odontobit/app/theme/app_semantic_colors.dart';
import 'package:odontobit/app/theme/app_tokens.dart';
import 'package:odontobit/generated/l10n/app_localizations.dart';

/// Criticidade visual e comportamental de uma notificação flutuante pós-ação.
enum AppToastSeverity {
  /// Falha operacional ou erro retornado pelo servidor (vermelho — `8s`).
  error,

  /// Atenção, aviso de conflito ou alerta não-bloqueante (amarelo — `6s`).
  warning,

  /// Informação orientativa de apoio (azul — `4s`).
  info,

  /// Confirmação de ação concluída com sucesso (verde — `4s`).
  success;

  /// Duração padrão de auto-fechamento conforme a criticidade.
  Duration get defaultDuration => switch (this) {
    AppToastSeverity.error => const Duration(seconds: 8),
    AppToastSeverity.warning => const Duration(seconds: 6),
    AppToastSeverity.info => const Duration(seconds: 4),
    AppToastSeverity.success => const Duration(seconds: 4),
  };
}

/// Ação secundária opcional exibida em um toast (ex.: *Recarregar* em conflito).
@immutable
class AppToastAction {
  const AppToastAction({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;
}

/// Modelo imutável de uma notificação flutuante gerenciada por [AppToastController].
@immutable
class AppToastMessage {
  const AppToastMessage({
    required this.id,
    required this.severity,
    required this.message,
    required this.duration,
    this.title,
    this.action,
  });

  final String id;
  final AppToastSeverity severity;
  final String message;
  final String? title;
  final Duration duration;
  final AppToastAction? action;
}

/// Controlador reativo global das notificações flutuantes pós-ação.
///
/// Mantém no máximo [maxVisibleToasts] mensagens empilhadas simultaneamente
/// (mais recente no topo) e deduplica disparos idênticos consecutivos.
class AppToastController extends Notifier<List<AppToastMessage>> {
  static const int maxVisibleToasts = 3;

  int _sequence = 0;

  @override
  List<AppToastMessage> build() => const <AppToastMessage>[];

  /// Exibe uma notificação flutuante com a [severity] especificada.
  String show({
    required AppToastSeverity severity,
    required String message,
    String? title,
    Duration? duration,
    AppToastAction? action,
  }) {
    final trimmedMessage = message.trim();
    final trimmedTitle = title?.trim();
    final id = 'toast-${++_sequence}';
    final entry = AppToastMessage(
      id: id,
      severity: severity,
      message: trimmedMessage,
      title: (trimmedTitle == null || trimmedTitle.isEmpty)
          ? null
          : trimmedTitle,
      duration: duration ?? severity.defaultDuration,
      action: action,
    );

    final remaining = state
        .where(
          (existing) =>
              !(existing.severity == entry.severity &&
                  existing.title == entry.title &&
                  existing.message == entry.message),
        )
        .toList();

    final next = <AppToastMessage>[entry, ...remaining];
    state = next.length > maxVisibleToasts
        ? List<AppToastMessage>.unmodifiable(next.sublist(0, maxVisibleToasts))
        : List<AppToastMessage>.unmodifiable(next);
    return id;
  }

  /// Exibe notificação de **erro** (vermelho, auto-fechamento em `8s`).
  String showError(
    String message, {
    String? title,
    Duration? duration,
    AppToastAction? action,
  }) => show(
    severity: AppToastSeverity.error,
    message: message,
    title: title,
    duration: duration,
    action: action,
  );

  /// Exibe notificação de **atenção** (amarelo, auto-fechamento em `6s`).
  String showWarning(
    String message, {
    String? title,
    Duration? duration,
    AppToastAction? action,
  }) => show(
    severity: AppToastSeverity.warning,
    message: message,
    title: title,
    duration: duration,
    action: action,
  );

  /// Exibe notificação de **informação** (azul, auto-fechamento em `4s`).
  String showInfo(
    String message, {
    String? title,
    Duration? duration,
    AppToastAction? action,
  }) => show(
    severity: AppToastSeverity.info,
    message: message,
    title: title,
    duration: duration,
    action: action,
  );

  /// Exibe notificação de **sucesso** (verde, auto-fechamento em `4s`).
  String showSuccess(
    String message, {
    String? title,
    Duration? duration,
    AppToastAction? action,
  }) => show(
    severity: AppToastSeverity.success,
    message: message,
    title: title,
    duration: duration,
    action: action,
  );

  /// Remove uma notificação específica pelo [id].
  void dismiss(String id) {
    final next = state.where((toast) => toast.id != id).toList();
    if (next.length != state.length) {
      state = List<AppToastMessage>.unmodifiable(next);
    }
  }

  /// Remove todas as notificações flutuantes visíveis.
  void clearAll() {
    if (state.isNotEmpty) {
      state = const <AppToastMessage>[];
    }
  }
}

/// Provider global de notificações flutuantes pós-ação.
final appToastProvider =
    NotifierProvider<AppToastController, List<AppToastMessage>>(
      AppToastController.new,
    );

/// Hospedeiro global de notificações flutuantes, montado no `builder` do
/// `MaterialApp` para permanecer sempre visível no canto superior direito
/// abaixo da `AppBar` (ou topo centralizado em telas compactas), acima de
/// scroll, side sheets e diálogos.
class AppToastHost extends StatelessWidget {
  const AppToastHost({
    required this.child,
    this.topOffset = AppLayout.toastTopOffset,
    super.key,
  });

  final Widget child;
  final double topOffset;

  @override
  Widget build(BuildContext context) {
    return Stack(
      key: AppWidgetKeys.toastHost,
      children: <Widget>[
        child,
        Positioned.fill(
          child: Overlay.wrap(child: _AppToastViewport(topOffset: topOffset)),
        ),
      ],
    );
  }
}

class _AppToastViewport extends ConsumerWidget {
  const _AppToastViewport({required this.topOffset});

  final double topOffset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final toasts = ref.watch(appToastProvider);
    if (toasts.isEmpty) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = AppBreakpoints.isCompact(constraints.maxWidth);
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              topOffset,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Align(
              alignment: isCompact ? Alignment.topCenter : Alignment.topRight,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: isCompact ? 0 : AppLayout.toastMinWidth,
                  maxWidth: AppLayout.toastMaxWidth,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (var i = 0; i < toasts.length; i++) ...<Widget>[
                      if (i > 0) const SizedBox(height: AppSpacing.sm),
                      AppToastCard(
                        key: AppWidgetKeys.toastCard(toasts[i].id),
                        toast: toasts[i],
                        onDismiss: () => ref
                            .read(appToastProvider.notifier)
                            .dismiss(toasts[i].id),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Cartão visual individual de uma notificação flutuante pós-ação.
///
/// Usa fundo suave (`*Container`), borda reforçada (`1.5px`), ícone semântico,
/// pausa automática no hover (Web/Desktop) e fechamento explícito acessível.
class AppToastCard extends StatefulWidget {
  const AppToastCard({required this.toast, required this.onDismiss, super.key});

  final AppToastMessage toast;
  final VoidCallback onDismiss;

  @override
  State<AppToastCard> createState() => _AppToastCardState();
}

class _AppToastCardState extends State<AppToastCard> {
  static const Duration _tickInterval = Duration(milliseconds: 200);

  Timer? _autoDismissTimer;
  late Duration _remaining;
  bool _isHovered = false;
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    _remaining = widget.toast.duration;
    _startTimer();
  }

  @override
  void didUpdateWidget(covariant AppToastCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.toast.id != widget.toast.id) {
      _dismissed = false;
      _remaining = widget.toast.duration;
      _startTimer();
    }
  }

  void _startTimer() {
    _autoDismissTimer?.cancel();
    if (_remaining <= Duration.zero) {
      return;
    }
    _autoDismissTimer = Timer.periodic(_tickInterval, (_) {
      if (_isHovered || _dismissed) {
        return;
      }
      _remaining -= _tickInterval;
      if (_remaining <= Duration.zero) {
        _triggerDismiss();
      }
    });
  }

  void _triggerDismiss() {
    if (_dismissed) {
      return;
    }
    _dismissed = true;
    _autoDismissTimer?.cancel();
    _autoDismissTimer = null;
    widget.onDismiss();
  }

  @override
  void dispose() {
    _autoDismissTimer?.cancel();
    _autoDismissTimer = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final semantic = AppSemanticColors.maybeOf(context);
    final closeTooltip =
        Localizations.of<AppLocalizations>(
          context,
          AppLocalizations,
        )?.closeButton ??
        MaterialLocalizations.of(context).closeButtonTooltip;

    final ({Color background, Color border, Color foreground, IconData icon})
    style = switch (widget.toast.severity) {
      AppToastSeverity.error => (
        background: colorScheme.errorContainer,
        border: colorScheme.error,
        foreground: colorScheme.onErrorContainer,
        icon: Icons.error_outline,
      ),
      AppToastSeverity.warning => (
        background: semantic?.warning.container ?? colorScheme.errorContainer,
        border: semantic?.warning.effectiveBorder ?? colorScheme.error,
        foreground:
            semantic?.warning.onContainer ?? colorScheme.onErrorContainer,
        icon: Icons.warning_amber_rounded,
      ),
      AppToastSeverity.info => (
        background: semantic?.info.container ?? colorScheme.primaryContainer,
        border: semantic?.info.effectiveBorder ?? colorScheme.primary,
        foreground:
            semantic?.info.onContainer ?? colorScheme.onPrimaryContainer,
        icon: Icons.info_outline,
      ),
      AppToastSeverity.success => (
        background:
            semantic?.success.container ?? colorScheme.secondaryContainer,
        border: semantic?.success.effectiveBorder ?? colorScheme.secondary,
        foreground:
            semantic?.success.onContainer ?? colorScheme.onSecondaryContainer,
        icon: Icons.check_circle_outline,
      ),
    };

    final action = widget.toast.action;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      builder: (context, progress, child) {
        return Opacity(
          opacity: progress,
          child: Transform.translate(
            offset: Offset(0, (1 - progress) * -8),
            child: child,
          ),
        );
      },
      child: Semantics(
        liveRegion: true,
        container: true,
        child: MouseRegion(
          onEnter: (_) => _isHovered = true,
          onExit: (_) => _isHovered = false,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: style.background,
              borderRadius: AppRadius.borderLg,
              border: Border.all(
                color: style.border,
                width: AppLayout.toastBorderWidth,
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: colorScheme.shadow.withValues(alpha: 0.12),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Material(
              type: MaterialType.transparency,
              borderRadius: AppRadius.borderLg,
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.xs,
                  AppSpacing.md,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xxs),
                      child: Icon(
                        style.icon,
                        size: 20,
                        color: style.foreground,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          if (widget.toast.title != null) ...<Widget>[
                            Text(
                              widget.toast.title!,
                              style: textTheme.titleSmall?.copyWith(
                                color: style.foreground,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xxs),
                          ],
                          Text(
                            widget.toast.message,
                            style: textTheme.bodyMedium?.copyWith(
                              color: style.foreground,
                            ),
                          ),
                          if (action != null) ...<Widget>[
                            const SizedBox(height: AppSpacing.xs),
                            TextButton(
                              key: AppWidgetKeys.toastActionButton(
                                widget.toast.id,
                              ),
                              style: TextButton.styleFrom(
                                foregroundColor: style.foreground,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: AppSpacing.xs,
                                ),
                                minimumSize: const Size(0, 32),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: () {
                                action.onPressed();
                                _triggerDismiss();
                              },
                              child: Text(action.label),
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      key: AppWidgetKeys.toastDismissButton(widget.toast.id),
                      tooltip: closeTooltip,
                      icon: Icon(
                        Icons.close,
                        size: 18,
                        color: style.foreground,
                      ),
                      visualDensity: VisualDensity.compact,
                      onPressed: _triggerDismiss,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
