import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_typography.dart';

abstract final class AppTheme {
  static ThemeData get light => _make(Brightness.light, KraftColors.light);
  static ThemeData get dark => _make(Brightness.dark, KraftColors.dark);
  static ThemeData _make(Brightness b, KraftColors colors) => ThemeData(
      brightness: b,
      useMaterial3: true,
      scaffoldBackgroundColor: colors.paper,
      colorScheme:
          ColorScheme.fromSeed(seedColor: colors.accent, brightness: b),
      extensions: [colors],
      textTheme: TextTheme(
          bodyMedium: AppTypography.body, titleLarge: AppTypography.h1));
}
