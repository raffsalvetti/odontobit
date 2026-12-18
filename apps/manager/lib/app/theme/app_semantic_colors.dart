import 'package:flutter/material.dart';

/// Grupo semântico de cores (base/container + contraste garantido + borda).
@immutable
class SemanticColorGroup {
  const SemanticColorGroup({
    required this.base,
    required this.onBase,
    required this.container,
    required this.onContainer,
    this.border,
  });

  final Color base;
  final Color onBase;
  final Color container;
  final Color onContainer;
  final Color? border;

  /// Borda de reforço explícita (ex.: `clinicalAlert`) ou [base] como padrão.
  Color get effectiveBorder => border ?? base;

  SemanticColorGroup copyWith({
    Color? base,
    Color? onBase,
    Color? container,
    Color? onContainer,
    Color? border,
  }) {
    return SemanticColorGroup(
      base: base ?? this.base,
      onBase: onBase ?? this.onBase,
      container: container ?? this.container,
      onContainer: onContainer ?? this.onContainer,
      border: border ?? this.border,
    );
  }

  static SemanticColorGroup lerp(
    SemanticColorGroup a,
    SemanticColorGroup b,
    double t,
  ) {
    return SemanticColorGroup(
      base: Color.lerp(a.base, b.base, t) ?? a.base,
      onBase: Color.lerp(a.onBase, b.onBase, t) ?? a.onBase,
      container: Color.lerp(a.container, b.container, t) ?? a.container,
      onContainer: Color.lerp(a.onContainer, b.onContainer, t) ?? a.onContainer,
      border: Color.lerp(a.border, b.border, t),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SemanticColorGroup &&
          base == other.base &&
          onBase == other.onBase &&
          container == other.container &&
          onContainer == other.onContainer &&
          border == other.border;

  @override
  int get hashCode => Object.hash(base, onBase, container, onContainer, border);
}

/// Padrão gráfico obrigatório para cada estado do odontograma (`RF-CLN-003`),
/// garantindo acessibilidade independente de percepção de cor.
enum OdontogramVisualPattern {
  diagonalHatch,
  solidFill,
  dottedOutline,
  badgePin,
  crossMark,
  focusRing,
}

/// Token visual de um estado do odontograma (traço, preenchimento e padrão).
@immutable
class OdontogramStateToken {
  const OdontogramStateToken({
    required this.stroke,
    required this.fill,
    required this.pattern,
  });

  final Color stroke;
  final Color fill;
  final OdontogramVisualPattern pattern;

  OdontogramStateToken copyWith({
    Color? stroke,
    Color? fill,
    OdontogramVisualPattern? pattern,
  }) {
    return OdontogramStateToken(
      stroke: stroke ?? this.stroke,
      fill: fill ?? this.fill,
      pattern: pattern ?? this.pattern,
    );
  }

  static OdontogramStateToken lerp(
    OdontogramStateToken a,
    OdontogramStateToken b,
    double t,
  ) {
    return OdontogramStateToken(
      stroke: Color.lerp(a.stroke, b.stroke, t) ?? a.stroke,
      fill: Color.lerp(a.fill, b.fill, t) ?? a.fill,
      pattern: t < 0.5 ? a.pattern : b.pattern,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OdontogramStateToken &&
          stroke == other.stroke &&
          fill == other.fill &&
          pattern == other.pattern;

  @override
  int get hashCode => Object.hash(stroke, fill, pattern);
}

/// Tokens semânticos do odontograma (`MOD-CLIN` / `RF-CLN-003`).
@immutable
class OdontogramTokens {
  const OdontogramTokens({
    required this.planned,
    required this.completed,
    required this.preExisting,
    required this.note,
    required this.missing,
    required this.selected,
  });

  static const OdontogramTokens light = OdontogramTokens(
    planned: OdontogramStateToken(
      stroke: Color(0xFFDC2626),
      fill: Color(0xFFFEE2E2),
      pattern: OdontogramVisualPattern.diagonalHatch,
    ),
    completed: OdontogramStateToken(
      stroke: Color(0xFF075985),
      fill: Color(0xFFBAE6FD),
      pattern: OdontogramVisualPattern.solidFill,
    ),
    preExisting: OdontogramStateToken(
      stroke: Color(0xFF475569),
      fill: Color(0xFFE2E8F0),
      pattern: OdontogramVisualPattern.dottedOutline,
    ),
    note: OdontogramStateToken(
      stroke: Color(0xFFB45309),
      fill: Color(0xFFFEF3C7),
      pattern: OdontogramVisualPattern.badgePin,
    ),
    missing: OdontogramStateToken(
      stroke: Color(0xFF64748B),
      fill: Color(0xFFF1F5F9),
      pattern: OdontogramVisualPattern.crossMark,
    ),
    selected: OdontogramStateToken(
      stroke: Color(0xFF0B6E99),
      fill: Color(0xFFD6EEF9),
      pattern: OdontogramVisualPattern.focusRing,
    ),
  );

  final OdontogramStateToken planned;
  final OdontogramStateToken completed;
  final OdontogramStateToken preExisting;
  final OdontogramStateToken note;
  final OdontogramStateToken missing;
  final OdontogramStateToken selected;

  OdontogramTokens copyWith({
    OdontogramStateToken? planned,
    OdontogramStateToken? completed,
    OdontogramStateToken? preExisting,
    OdontogramStateToken? note,
    OdontogramStateToken? missing,
    OdontogramStateToken? selected,
  }) {
    return OdontogramTokens(
      planned: planned ?? this.planned,
      completed: completed ?? this.completed,
      preExisting: preExisting ?? this.preExisting,
      note: note ?? this.note,
      missing: missing ?? this.missing,
      selected: selected ?? this.selected,
    );
  }

  static OdontogramTokens lerp(
    OdontogramTokens a,
    OdontogramTokens b,
    double t,
  ) {
    return OdontogramTokens(
      planned: OdontogramStateToken.lerp(a.planned, b.planned, t),
      completed: OdontogramStateToken.lerp(a.completed, b.completed, t),
      preExisting: OdontogramStateToken.lerp(a.preExisting, b.preExisting, t),
      note: OdontogramStateToken.lerp(a.note, b.note, t),
      missing: OdontogramStateToken.lerp(a.missing, b.missing, t),
      selected: OdontogramStateToken.lerp(a.selected, b.selected, t),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OdontogramTokens &&
          planned == other.planned &&
          completed == other.completed &&
          preExisting == other.preExisting &&
          note == other.note &&
          missing == other.missing &&
          selected == other.selected;

  @override
  int get hashCode =>
      Object.hash(planned, completed, preExisting, note, missing, selected);
}

/// Estilo visual de um status/evento na agenda (`MOD-AGE` / `RF-AGE-007`):
/// barra lateral (`accent`), fundo suave (`background`), texto/ícone de alto
/// contraste (`foreground`) e ícone Material obrigatório.
@immutable
class AgendaStatusStyle {
  const AgendaStatusStyle({
    required this.accent,
    required this.background,
    required this.foreground,
    required this.icon,
    this.strikethroughTitle = false,
    this.hatchedBackground = false,
    this.dashedBorderWhenNonBlocking = false,
  });

  final Color accent;
  final Color background;
  final Color foreground;
  final IconData icon;
  final bool strikethroughTitle;
  final bool hatchedBackground;
  final bool dashedBorderWhenNonBlocking;

  AgendaStatusStyle copyWith({
    Color? accent,
    Color? background,
    Color? foreground,
    IconData? icon,
    bool? strikethroughTitle,
    bool? hatchedBackground,
    bool? dashedBorderWhenNonBlocking,
  }) {
    return AgendaStatusStyle(
      accent: accent ?? this.accent,
      background: background ?? this.background,
      foreground: foreground ?? this.foreground,
      icon: icon ?? this.icon,
      strikethroughTitle: strikethroughTitle ?? this.strikethroughTitle,
      hatchedBackground: hatchedBackground ?? this.hatchedBackground,
      dashedBorderWhenNonBlocking:
          dashedBorderWhenNonBlocking ?? this.dashedBorderWhenNonBlocking,
    );
  }

  static AgendaStatusStyle lerp(
    AgendaStatusStyle a,
    AgendaStatusStyle b,
    double t,
  ) {
    return AgendaStatusStyle(
      accent: Color.lerp(a.accent, b.accent, t) ?? a.accent,
      background: Color.lerp(a.background, b.background, t) ?? a.background,
      foreground: Color.lerp(a.foreground, b.foreground, t) ?? a.foreground,
      icon: t < 0.5 ? a.icon : b.icon,
      strikethroughTitle: t < 0.5 ? a.strikethroughTitle : b.strikethroughTitle,
      hatchedBackground: t < 0.5 ? a.hatchedBackground : b.hatchedBackground,
      dashedBorderWhenNonBlocking: t < 0.5
          ? a.dashedBorderWhenNonBlocking
          : b.dashedBorderWhenNonBlocking,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AgendaStatusStyle &&
          accent == other.accent &&
          background == other.background &&
          foreground == other.foreground &&
          icon == other.icon &&
          strikethroughTitle == other.strikethroughTitle &&
          hatchedBackground == other.hatchedBackground &&
          dashedBorderWhenNonBlocking == other.dashedBorderWhenNonBlocking;

  @override
  int get hashCode => Object.hash(
    accent,
    background,
    foreground,
    icon,
    strikethroughTitle,
    hatchedBackground,
    dashedBorderWhenNonBlocking,
  );
}

/// Mapeamento completo dos estados de consulta e eventos administrativos
/// (`MOD-AGE` / `RF-AGE-007`).
@immutable
class AgendaStatusTokens {
  const AgendaStatusTokens({
    required this.preScheduled,
    required this.scheduled,
    required this.confirmed,
    required this.confirmedOnline,
    required this.waiting,
    required this.inProgress,
    required this.completed,
    required this.rescheduled,
    required this.cancelled,
    required this.noShow,
    required this.block,
    required this.commitment,
  });

  static const AgendaStatusTokens light = AgendaStatusTokens(
    preScheduled: AgendaStatusStyle(
      accent: Color(0xFF6366F1),
      background: Color(0xFFEEF2FF),
      foreground: Color(0xFF312E81),
      icon: Icons.schedule_send_outlined,
    ),
    scheduled: AgendaStatusStyle(
      accent: Color(0xFF0284C7),
      background: Color(0xFFE0F2FE),
      foreground: Color(0xFF0C4A6E),
      icon: Icons.event_outlined,
    ),
    confirmed: AgendaStatusStyle(
      accent: Color(0xFF16A34A),
      background: Color(0xFFDCFCE7),
      foreground: Color(0xFF14532D),
      icon: Icons.check_circle_outline,
    ),
    confirmedOnline: AgendaStatusStyle(
      accent: Color(0xFF0F766E),
      background: Color(0xFFCCFBF1),
      foreground: Color(0xFF134E4A),
      icon: Icons.verified_outlined,
    ),
    waiting: AgendaStatusStyle(
      accent: Color(0xFFD97706),
      background: Color(0xFFFEF3C7),
      foreground: Color(0xFF78350F),
      icon: Icons.hourglass_top_outlined,
    ),
    inProgress: AgendaStatusStyle(
      accent: Color(0xFF0B6E99),
      background: Color(0xFFD6EEF9),
      foreground: Color(0xFF06344A),
      icon: Icons.medical_services_outlined,
    ),
    completed: AgendaStatusStyle(
      accent: Color(0xFF475569),
      background: Color(0xFFF1F5F9),
      foreground: Color(0xFF334155),
      icon: Icons.task_alt,
    ),
    rescheduled: AgendaStatusStyle(
      accent: Color(0xFF7C3AED),
      background: Color(0xFFF3E8FF),
      foreground: Color(0xFF4C1D95),
      icon: Icons.event_repeat_outlined,
    ),
    cancelled: AgendaStatusStyle(
      accent: Color(0xFF64748B),
      background: Color(0xFFF8FAFC),
      foreground: Color(0xFF475569),
      icon: Icons.cancel_outlined,
      strikethroughTitle: true,
    ),
    noShow: AgendaStatusStyle(
      accent: Color(0xFFDC2626),
      background: Color(0xFFFEE2E2),
      foreground: Color(0xFF7F1D1D),
      icon: Icons.person_off_outlined,
    ),
    block: AgendaStatusStyle(
      accent: Color(0xFF94A3B8),
      background: Color(0xFFE2E8F0),
      foreground: Color(0xFF334155),
      icon: Icons.block,
      hatchedBackground: true,
    ),
    commitment: AgendaStatusStyle(
      accent: Color(0xFF64748B),
      background: Color(0xFFF8FAFC),
      foreground: Color(0xFF334155),
      icon: Icons.sticky_note_2_outlined,
      dashedBorderWhenNonBlocking: true,
    ),
  );

  final AgendaStatusStyle preScheduled;
  final AgendaStatusStyle scheduled;
  final AgendaStatusStyle confirmed;
  final AgendaStatusStyle confirmedOnline;
  final AgendaStatusStyle waiting;
  final AgendaStatusStyle inProgress;
  final AgendaStatusStyle completed;
  final AgendaStatusStyle rescheduled;
  final AgendaStatusStyle cancelled;
  final AgendaStatusStyle noShow;
  final AgendaStatusStyle block;
  final AgendaStatusStyle commitment;

  AgendaStatusTokens copyWith({
    AgendaStatusStyle? preScheduled,
    AgendaStatusStyle? scheduled,
    AgendaStatusStyle? confirmed,
    AgendaStatusStyle? confirmedOnline,
    AgendaStatusStyle? waiting,
    AgendaStatusStyle? inProgress,
    AgendaStatusStyle? completed,
    AgendaStatusStyle? rescheduled,
    AgendaStatusStyle? cancelled,
    AgendaStatusStyle? noShow,
    AgendaStatusStyle? block,
    AgendaStatusStyle? commitment,
  }) {
    return AgendaStatusTokens(
      preScheduled: preScheduled ?? this.preScheduled,
      scheduled: scheduled ?? this.scheduled,
      confirmed: confirmed ?? this.confirmed,
      confirmedOnline: confirmedOnline ?? this.confirmedOnline,
      waiting: waiting ?? this.waiting,
      inProgress: inProgress ?? this.inProgress,
      completed: completed ?? this.completed,
      rescheduled: rescheduled ?? this.rescheduled,
      cancelled: cancelled ?? this.cancelled,
      noShow: noShow ?? this.noShow,
      block: block ?? this.block,
      commitment: commitment ?? this.commitment,
    );
  }

  static AgendaStatusTokens lerp(
    AgendaStatusTokens a,
    AgendaStatusTokens b,
    double t,
  ) {
    return AgendaStatusTokens(
      preScheduled: AgendaStatusStyle.lerp(a.preScheduled, b.preScheduled, t),
      scheduled: AgendaStatusStyle.lerp(a.scheduled, b.scheduled, t),
      confirmed: AgendaStatusStyle.lerp(a.confirmed, b.confirmed, t),
      confirmedOnline: AgendaStatusStyle.lerp(
        a.confirmedOnline,
        b.confirmedOnline,
        t,
      ),
      waiting: AgendaStatusStyle.lerp(a.waiting, b.waiting, t),
      inProgress: AgendaStatusStyle.lerp(a.inProgress, b.inProgress, t),
      completed: AgendaStatusStyle.lerp(a.completed, b.completed, t),
      rescheduled: AgendaStatusStyle.lerp(a.rescheduled, b.rescheduled, t),
      cancelled: AgendaStatusStyle.lerp(a.cancelled, b.cancelled, t),
      noShow: AgendaStatusStyle.lerp(a.noShow, b.noShow, t),
      block: AgendaStatusStyle.lerp(a.block, b.block, t),
      commitment: AgendaStatusStyle.lerp(a.commitment, b.commitment, t),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AgendaStatusTokens &&
          preScheduled == other.preScheduled &&
          scheduled == other.scheduled &&
          confirmed == other.confirmed &&
          confirmedOnline == other.confirmedOnline &&
          waiting == other.waiting &&
          inProgress == other.inProgress &&
          completed == other.completed &&
          rescheduled == other.rescheduled &&
          cancelled == other.cancelled &&
          noShow == other.noShow &&
          block == other.block &&
          commitment == other.commitment;

  @override
  int get hashCode => Object.hash(
    preScheduled,
    scheduled,
    confirmed,
    confirmedOnline,
    waiting,
    inProgress,
    completed,
    rescheduled,
    cancelled,
    noShow,
    block,
    commitment,
  );
}

/// Extensão de tema com os tokens semânticos globais e de domínio clínico do
/// OdontoBit. Todos os campos são obrigatórios com `copyWith` e `lerp`
/// implementados para permitir introduzir `AppSemanticColors.dark()` no futuro
/// sem refatoração nas features.
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.success,
    required this.warning,
    required this.info,
    required this.clinicalAlert,
    required this.odontogram,
    required this.agenda,
  });

  static const AppSemanticColors light = AppSemanticColors(
    success: SemanticColorGroup(
      base: Color(0xFF15803D),
      onBase: Color(0xFFFFFFFF),
      container: Color(0xFFDCFCE7),
      onContainer: Color(0xFF14532D),
    ),
    warning: SemanticColorGroup(
      base: Color(0xFFB45309),
      onBase: Color(0xFFFFFFFF),
      container: Color(0xFFFEF3C7),
      onContainer: Color(0xFF78350F),
    ),
    info: SemanticColorGroup(
      base: Color(0xFF0369A1),
      onBase: Color(0xFFFFFFFF),
      container: Color(0xFFE0F2FE),
      onContainer: Color(0xFF0C4A6E),
    ),
    clinicalAlert: SemanticColorGroup(
      base: Color(0xFFB91C1C),
      onBase: Color(0xFFFFFFFF),
      container: Color(0xFFFEE2E2),
      onContainer: Color(0xFF7F1D1D),
      border: Color(0xFFDC2626),
    ),
    odontogram: OdontogramTokens.light,
    agenda: AgendaStatusTokens.light,
  );

  final SemanticColorGroup success;
  final SemanticColorGroup warning;
  final SemanticColorGroup info;
  final SemanticColorGroup clinicalAlert;
  final OdontogramTokens odontogram;
  final AgendaStatusTokens agenda;

  /// Lê [AppSemanticColors] do [ThemeData] ativo no [context].
  static AppSemanticColors of(BuildContext context) {
    return Theme.of(context).extension<AppSemanticColors>()!;
  }

  /// Versão anulável para cenários de teste isolados sem [AppTheme.light].
  static AppSemanticColors? maybeOf(BuildContext context) {
    return Theme.of(context).extension<AppSemanticColors>();
  }

  @override
  AppSemanticColors copyWith({
    SemanticColorGroup? success,
    SemanticColorGroup? warning,
    SemanticColorGroup? info,
    SemanticColorGroup? clinicalAlert,
    OdontogramTokens? odontogram,
    AgendaStatusTokens? agenda,
  }) {
    return AppSemanticColors(
      success: success ?? this.success,
      warning: warning ?? this.warning,
      info: info ?? this.info,
      clinicalAlert: clinicalAlert ?? this.clinicalAlert,
      odontogram: odontogram ?? this.odontogram,
      agenda: agenda ?? this.agenda,
    );
  }

  @override
  AppSemanticColors lerp(
    covariant ThemeExtension<AppSemanticColors>? other,
    double t,
  ) {
    if (other is! AppSemanticColors) {
      return this;
    }
    return AppSemanticColors(
      success: SemanticColorGroup.lerp(success, other.success, t),
      warning: SemanticColorGroup.lerp(warning, other.warning, t),
      info: SemanticColorGroup.lerp(info, other.info, t),
      clinicalAlert: SemanticColorGroup.lerp(
        clinicalAlert,
        other.clinicalAlert,
        t,
      ),
      odontogram: OdontogramTokens.lerp(odontogram, other.odontogram, t),
      agenda: AgendaStatusTokens.lerp(agenda, other.agenda, t),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppSemanticColors &&
          success == other.success &&
          warning == other.warning &&
          info == other.info &&
          clinicalAlert == other.clinicalAlert &&
          odontogram == other.odontogram &&
          agenda == other.agenda;

  @override
  int get hashCode =>
      Object.hash(success, warning, info, clinicalAlert, odontogram, agenda);
}
