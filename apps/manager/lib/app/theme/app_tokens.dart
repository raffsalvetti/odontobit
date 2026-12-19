import 'package:flutter/material.dart';

/// Classes de largura responsiva Material 3 (`360px` → widescreen).
enum AppWindowSizeClass { compact, medium, expanded }

/// Escala de espaçamento baseada em grade de `4px`.
abstract final class AppSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double section = 48;
}

/// Raios de borda canônicos do Design System OdontoBit.
abstract final class AppRadius {
  static const double sm = 6;
  static const double md = 8;
  static const double lg = 12;
  static const double xl = 16;
  static const double pill = 999;

  static const BorderRadius borderSm = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius borderMd = BorderRadius.all(Radius.circular(md));
  static const BorderRadius borderLg = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius borderXl = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius borderPill = BorderRadius.all(
    Radius.circular(pill),
  );
}

/// Larguras, alturas e espessuras canônicas de layout e densidade operacional.
abstract final class AppLayout {
  static const double formMinMaxWidth = 720;
  static const double formMaxWidth = 960;

  static const double sideSheetCompactWidth = 440;
  static const double sideSheetWideWidth = 560;
  static const double waitingRoomWidth = 380;

  static const double dialogMinWidth = 440;
  static const double dialogMaxWidth = 520;
  static const double pdfDialogMaxWidth = 960;

  static const double editorialMaxWidth = 1240;
  static const double pageMaxWidth = 1440;

  static const double inputHeightDesktop = 44;
  static const double inputHeightTouch = 48;
  static const double tableRowHeight = 50;
  static const double minTouchTarget = kMinInteractiveDimension;

  static const double agendaCardAccentWidth = 4;
  static const double hairlineBorderWidth = 1;
  static const double toastBorderWidth = 1.5;
  static const double focusRingWidth = 2;

  static const double toastMinWidth = 320;
  static const double toastMaxWidth = 400;
  static const double toastTopOffset = kToolbarHeight + AppSpacing.lg;
}

/// Breakpoints Material 3 (`compact < 600`, `medium 600..1023`, `expanded >= 1024`).
abstract final class AppBreakpoints {
  static const double minSupportedWidth = 360;
  static const double compactMax = 600;
  static const double expandedMin = 1024;

  static AppWindowSizeClass classify(double width) {
    if (width < compactMax) {
      return AppWindowSizeClass.compact;
    }
    if (width < expandedMin) {
      return AppWindowSizeClass.medium;
    }
    return AppWindowSizeClass.expanded;
  }

  static bool isCompact(double width) => width < compactMax;

  static bool isMedium(double width) =>
      width >= compactMax && width < expandedMin;

  static bool isExpanded(double width) => width >= expandedMin;
}
