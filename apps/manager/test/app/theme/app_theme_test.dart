import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:odontobit/app/theme/app_semantic_colors.dart';
import 'package:odontobit/app/theme/app_theme.dart';
import 'package:odontobit/app/theme/app_tokens.dart';
import 'package:odontobit/app/theme/app_typography.dart';

void main() {
  group('AppTheme.light — ColorScheme e identidade visual Material 3', () {
    test(
      'define paleta oficial Modo Claro e superfícies frias de alto contraste',
      () {
        final theme = AppTheme.light();
        final scheme = theme.colorScheme;

        expect(theme.useMaterial3, isTrue);
        expect(scheme.brightness, Brightness.light);
        expect(theme.scaffoldBackgroundColor, scheme.surface);

        expect(scheme.primary, const Color(0xFF0B6E99));
        expect(scheme.onPrimary, const Color(0xFFFFFFFF));
        expect(scheme.primaryContainer, const Color(0xFFD6EEF9));
        expect(scheme.onPrimaryContainer, const Color(0xFF06344A));

        expect(scheme.secondary, const Color(0xFF0F766E));
        expect(scheme.onSecondary, const Color(0xFFFFFFFF));
        expect(scheme.secondaryContainer, const Color(0xFFD3F3EE));
        expect(scheme.onSecondaryContainer, const Color(0xFF093B36));

        expect(scheme.surface, const Color(0xFFF8FAFC));
        expect(scheme.surfaceContainerLowest, const Color(0xFFFFFFFF));
        expect(scheme.surfaceContainerLow, const Color(0xFFF1F5F9));
        expect(scheme.surfaceContainer, const Color(0xFFE8EEF4));
        expect(scheme.surfaceContainerHighest, const Color(0xFFDCE4EE));

        expect(scheme.onSurface, const Color(0xFF0F172A));
        expect(scheme.onSurfaceVariant, const Color(0xFF475569));
        expect(scheme.outline, const Color(0xFF64748B));
        expect(scheme.outlineVariant, const Color(0xFFCBD5E1));

        expect(scheme.error, const Color(0xFFB91C1C));
        expect(scheme.onError, const Color(0xFFFFFFFF));
        expect(scheme.errorContainer, const Color(0xFFFEE2E2));
        expect(scheme.onErrorContainer, const Color(0xFF7F1D1D));
      },
    );

    test('aplica superfícies flat + hairline e registra AppSemanticColors', () {
      final theme = AppTheme.light();
      final semantic = theme.extension<AppSemanticColors>();

      expect(semantic, equals(AppSemanticColors.light));
      expect(theme.cardTheme.elevation, 0);
      expect(theme.cardTheme.color, theme.colorScheme.surfaceContainerLowest);
      expect(theme.appBarTheme.elevation, 0);
      expect(theme.appBarTheme.scrolledUnderElevation, 0);
      expect(theme.dataTableTheme.dataRowMinHeight, AppLayout.tableRowHeight);
    });
  });

  group('AppTypography — Escala Inter e números tabulares', () {
    test('define escala tipográfica canônica com família Inter', () {
      final theme = AppTheme.light();
      final textTheme = theme.textTheme;

      expect(textTheme.displaySmall?.fontFamily, 'Inter');
      expect(textTheme.displaySmall?.fontSize, 36);
      expect(textTheme.displaySmall?.fontWeight, FontWeight.w700);

      expect(textTheme.headlineLarge?.fontSize, 28);
      expect(textTheme.headlineLarge?.fontWeight, FontWeight.w700);

      expect(textTheme.headlineSmall?.fontSize, 22);
      expect(textTheme.headlineSmall?.fontWeight, FontWeight.w600);

      expect(textTheme.titleLarge?.fontSize, 18);
      expect(textTheme.titleLarge?.fontWeight, FontWeight.w600);

      expect(textTheme.titleMedium?.fontSize, 16);
      expect(textTheme.titleMedium?.fontWeight, FontWeight.w600);

      expect(textTheme.titleSmall?.fontSize, 14);
      expect(textTheme.titleSmall?.fontWeight, FontWeight.w600);

      expect(textTheme.bodyLarge?.fontSize, 15);
      expect(textTheme.bodyLarge?.fontWeight, FontWeight.w400);

      expect(textTheme.bodyMedium?.fontSize, 14);
      expect(textTheme.bodyMedium?.fontWeight, FontWeight.w400);

      expect(textTheme.bodySmall?.fontSize, 12);
      expect(textTheme.bodySmall?.fontWeight, FontWeight.w400);

      expect(textTheme.labelLarge?.fontSize, 14);
      expect(textTheme.labelLarge?.fontWeight, FontWeight.w600);

      expect(textTheme.labelMedium?.fontSize, 12);
      expect(textTheme.labelMedium?.fontWeight, FontWeight.w600);

      expect(textTheme.labelSmall?.fontSize, 11);
      expect(textTheme.labelSmall?.fontWeight, FontWeight.w500);
    });

    test('tabular() adiciona FontFeature.tabularFigures sem duplicar', () {
      const baseStyle = TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontSize: 14,
        fontFeatures: <FontFeature>[FontFeature.slashedZero()],
      );

      final tabularStyle = AppTypography.tabular(baseStyle);
      expect(
        tabularStyle.fontFeatures,
        containsAll(<FontFeature>[
          const FontFeature.slashedZero(),
          const FontFeature.tabularFigures(),
        ]),
      );

      final idempotent = AppTypography.tabular(tabularStyle);
      expect(
        idempotent.fontFeatures?.length,
        tabularStyle.fontFeatures?.length,
      );
    });
  });

  group('AppSemanticColors — Globais, Odontograma e Agenda', () {
    test(
      'expõe tokens globais, odontograma e agenda conforme especificação',
      () {
        const semantic = AppSemanticColors.light;

        // Globais
        expect(semantic.success.base, const Color(0xFF15803D));
        expect(semantic.success.container, const Color(0xFFDCFCE7));
        expect(semantic.warning.base, const Color(0xFFB45309));
        expect(semantic.warning.container, const Color(0xFFFEF3C7));
        expect(semantic.info.base, const Color(0xFF0369A1));
        expect(semantic.info.container, const Color(0xFFE0F2FE));
        expect(semantic.clinicalAlert.base, const Color(0xFFB91C1C));
        expect(semantic.clinicalAlert.effectiveBorder, const Color(0xFFDC2626));

        // Odontograma (cor + padrão gráfico obrigatório)
        expect(semantic.odontogram.planned.stroke, const Color(0xFFDC2626));
        expect(
          semantic.odontogram.planned.pattern,
          OdontogramVisualPattern.diagonalHatch,
        );
        expect(
          semantic.odontogram.completed.pattern,
          OdontogramVisualPattern.solidFill,
        );
        expect(
          semantic.odontogram.preExisting.pattern,
          OdontogramVisualPattern.dottedOutline,
        );
        expect(
          semantic.odontogram.note.pattern,
          OdontogramVisualPattern.badgePin,
        );
        expect(
          semantic.odontogram.missing.pattern,
          OdontogramVisualPattern.crossMark,
        );
        expect(
          semantic.odontogram.selected.pattern,
          OdontogramVisualPattern.focusRing,
        );

        // Agenda (barra lateral + fundo + texto/ícone + modificadores visuais)
        expect(semantic.agenda.preScheduled.icon, Icons.schedule_send_outlined);
        expect(semantic.agenda.scheduled.icon, Icons.event_outlined);
        expect(semantic.agenda.confirmed.icon, Icons.check_circle_outline);
        expect(semantic.agenda.confirmedOnline.icon, Icons.verified_outlined);
        expect(semantic.agenda.waiting.icon, Icons.hourglass_top_outlined);
        expect(
          semantic.agenda.inProgress.icon,
          Icons.medical_services_outlined,
        );
        expect(semantic.agenda.completed.icon, Icons.task_alt);
        expect(semantic.agenda.rescheduled.icon, Icons.event_repeat_outlined);
        expect(semantic.agenda.cancelled.strikethroughTitle, isTrue);
        expect(semantic.agenda.noShow.icon, Icons.person_off_outlined);
        expect(semantic.agenda.block.hatchedBackground, isTrue);
        expect(semantic.agenda.commitment.dashedBorderWhenNonBlocking, isTrue);
      },
    );

    test('suporta copyWith e lerp com contrato pronto para dark() futuro', () {
      const a = AppSemanticColors.light;
      final b = a.copyWith(
        warning: a.warning.copyWith(
          base: const Color(0xFFF59E0B),
          container: const Color(0xFF451A03),
        ),
        odontogram: a.odontogram.copyWith(
          planned: a.odontogram.planned.copyWith(
            stroke: const Color(0xFFF87171),
          ),
        ),
        agenda: a.agenda.copyWith(
          inProgress: a.agenda.inProgress.copyWith(
            accent: const Color(0xFF38BDF8),
          ),
        ),
      );

      expect(a.lerp(null, 0.5), equals(a));
      expect(a.lerp(b, 0), equals(a));
      expect(a.lerp(b, 1), equals(b));

      final mid = a.lerp(b, 0.5);
      expect(mid.warning.base, Color.lerp(a.warning.base, b.warning.base, 0.5));
      expect(
        mid.odontogram.planned.stroke,
        Color.lerp(
          a.odontogram.planned.stroke,
          b.odontogram.planned.stroke,
          0.5,
        ),
      );
      expect(
        mid.agenda.inProgress.accent,
        Color.lerp(a.agenda.inProgress.accent, b.agenda.inProgress.accent, 0.5),
      );
    });
  });

  group('AppTokens — Espaçamentos, raios, layout e breakpoints', () {
    test('classifica corretamente compact, medium e expanded', () {
      expect(AppBreakpoints.classify(360), AppWindowSizeClass.compact);
      expect(AppBreakpoints.classify(599), AppWindowSizeClass.compact);
      expect(AppBreakpoints.isCompact(599), isTrue);

      expect(AppBreakpoints.classify(600), AppWindowSizeClass.medium);
      expect(AppBreakpoints.classify(1023), AppWindowSizeClass.medium);
      expect(AppBreakpoints.isMedium(800), isTrue);

      expect(AppBreakpoints.classify(1024), AppWindowSizeClass.expanded);
      expect(AppBreakpoints.classify(1440), AppWindowSizeClass.expanded);
      expect(AppBreakpoints.isExpanded(1280), isTrue);
    });

    test('mantém constantes de grade 4px, raios e dimensões operacionais', () {
      expect(AppSpacing.xxs, 2);
      expect(AppSpacing.xs, 4);
      expect(AppSpacing.sm, 8);
      expect(AppSpacing.md, 12);
      expect(AppSpacing.lg, 16);
      expect(AppSpacing.xl, 24);
      expect(AppSpacing.xxl, 32);
      expect(AppSpacing.section, 48);

      expect(AppRadius.sm, 6);
      expect(AppRadius.md, 8);
      expect(AppRadius.lg, 12);
      expect(AppRadius.xl, 16);
      expect(AppRadius.pill, 999);

      expect(AppLayout.minTouchTarget, kMinInteractiveDimension);
      expect(AppLayout.sideSheetCompactWidth, 440);
      expect(AppLayout.sideSheetWideWidth, 560);
      expect(AppLayout.pageMaxWidth, 1440);
    });
  });

  group('Integração com Widget Tree e empacotamento local da fonte Inter', () {
    testWidgets('resolve AppSemanticColors.of(context) na árvore do app', (
      tester,
    ) async {
      AppSemanticColors? resolved;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Builder(
            builder: (context) {
              resolved = AppSemanticColors.of(context);
              return const Scaffold(body: SizedBox.shrink());
            },
          ),
        ),
      );

      expect(resolved, equals(AppSemanticColors.light));
    });

    testWidgets('carrega os 4 pesos .ttf da fonte Inter via rootBundle', (
      tester,
    ) async {
      const assets = <String>[
        'assets/fonts/inter/Inter-Regular.ttf',
        'assets/fonts/inter/Inter-Medium.ttf',
        'assets/fonts/inter/Inter-SemiBold.ttf',
        'assets/fonts/inter/Inter-Bold.ttf',
      ];

      for (final asset in assets) {
        final data = await rootBundle.load(asset);
        expect(
          data.lengthInBytes,
          greaterThan(0),
          reason: 'Asset vazio: $asset',
        );
      }
    });
  });
}
