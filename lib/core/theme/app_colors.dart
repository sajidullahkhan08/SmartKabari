import 'package:flutter/material.dart';

abstract final class AppColors {
  static const ink = Color(0xFF24201C),
      paper = Color(0xFFF6F0E5),
      kraft = Color(0xFFC9A77B),
      rust = Color(0xFF9B3D28),
      moss = Color(0xFF48634A),
      slate = Color(0xFF53606A),
      darkPaper = Color(0xFF1F1B18);
}

class KraftColors extends ThemeExtension<KraftColors> {
  const KraftColors(
      {required this.paper, required this.ink, required this.accent});
  final Color paper, ink, accent;
  static const light = KraftColors(
      paper: AppColors.paper, ink: AppColors.ink, accent: AppColors.rust);
  static const dark = KraftColors(
      paper: AppColors.darkPaper,
      ink: AppColors.paper,
      accent: AppColors.kraft);
  @override
  KraftColors copyWith({Color? paper, Color? ink, Color? accent}) =>
      KraftColors(
          paper: paper ?? this.paper,
          ink: ink ?? this.ink,
          accent: accent ?? this.accent);
  @override
  KraftColors lerp(ThemeExtension<KraftColors>? other, double t) => this;
}
