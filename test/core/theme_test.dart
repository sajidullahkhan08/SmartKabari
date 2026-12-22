import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartkabari/core/theme/app_colors.dart';
import 'package:smartkabari/core/theme/app_theme.dart';
import 'package:smartkabari/core/theme/app_typography.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final lighter = la > lb ? la : lb;
  final darker = la > lb ? lb : la;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  test('light and dark themes expose the KraftColors extension', () {
    final light = AppTheme.light.extension<KraftColors>();
    final dark = AppTheme.dark.extension<KraftColors>();
    expect(light, isNotNull);
    expect(dark, isNotNull);
    expect(light!.isDark, isFalse);
    expect(dark!.isDark, isTrue);

    expect(AppTheme.light.brightness, Brightness.light);
    expect(AppTheme.dark.brightness, Brightness.dark);
    expect(AppTheme.light.scaffoldBackgroundColor, AppColors.paper);
    expect(AppTheme.dark.scaffoldBackgroundColor, AppColors.night);
    expect(AppTheme.light.colorScheme.primary, AppColors.forest);
    expect(AppTheme.dark.colorScheme.primary, AppColors.nightPrimary);
    expect(AppTheme.light.colorScheme.error, AppColors.rust);
    expect(AppTheme.light.textTheme.bodyMedium?.fontSize,
        AppTypography.body.fontSize);
    expect(AppTheme.light.inputDecorationTheme.filled, isTrue);
    expect(AppTheme.light.cardTheme.color, AppColors.paperRaised);
    expect(
      AppTheme.light.dialogTheme.backgroundColor,
      AppColors.paperRaised,
    );
    expect(
      AppTheme.dark.dialogTheme.backgroundColor,
      AppColors.nightRaised,
    );
    expect(
      AppTheme.light.dialogTheme.titleTextStyle?.fontSize,
      AppTypography.h2.fontSize,
    );
  });

  test('palette is anchored to logo forest and kraft paper', () {
    expect(KraftColors.light.moss, AppColors.forest);
    expect(KraftColors.light.mossDeep, AppColors.forestDeep);
    expect(KraftColors.light.leaf, AppColors.leaf);
    expect(KraftColors.light.lime, AppColors.lime);
    expect(KraftColors.light.paper, AppColors.paper);
    expect(KraftColors.light.paperRaised, AppColors.paperRaised);
    expect(KraftColors.dark.paper, AppColors.night);
    expect(KraftColors.dark.onForest, AppColors.nightOnPrimary);
  });

  test('hard shadow is a light-mode-only forest offset', () {
    final light = KraftColors.light.hardShadow;
    expect(light, hasLength(1));
    expect(light.first.offset, const Offset(2, 2));
    expect(light.first.blurRadius, 0);
    expect(light.first.color, AppColors.forestDeep);
    expect(KraftColors.dark.hardShadow, isEmpty);
  });

  test('core foreground/background pairs meet WCAG AA contrast', () {
    for (final colors in [KraftColors.light, KraftColors.dark]) {
      final label = colors.isDark ? 'dark' : 'light';
      expect(_contrast(colors.ink, colors.paper), greaterThanOrEqualTo(4.5),
          reason: '$label ink on paper');
      expect(
          _contrast(colors.ink, colors.paperRaised), greaterThanOrEqualTo(4.5),
          reason: '$label ink on paperRaised');
      expect(_contrast(colors.inkSoft, colors.paper), greaterThanOrEqualTo(4.5),
          reason: '$label inkSoft on paper');
      expect(_contrast(colors.onForest, colors.moss), greaterThanOrEqualTo(4.5),
          reason: '$label onForest on moss');
      expect(
          _contrast(colors.rust, colors.paperRaised), greaterThanOrEqualTo(4.5),
          reason: '$label rust on paperRaised');
    }
  });

  test('KraftColors.copyWith and lerp keep the theme interpolatable', () {
    const base = KraftColors.light;
    final changed = base.copyWith(moss: AppColors.lime);
    expect(changed.moss, AppColors.lime);
    expect(changed.paper, base.paper);

    final mid = base.lerp(KraftColors.dark, 0.5);
    expect(mid, isNotNull);
    expect(mid.paper, isNot(base.paper));
  });
}
