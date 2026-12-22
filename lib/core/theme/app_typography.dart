import 'package:flutter/material.dart';

/// Type scale from master §8.2 plus the redesign button role.
abstract final class AppTypography {
  static const _tabular = [FontFeature.tabularFigures()];

  static TextStyle get display => const TextStyle(
        fontFamily: 'Fraunces',
        fontSize: 34,
        height: 40 / 34,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.5,
      );
  static TextStyle get h1 => const TextStyle(
        fontFamily: 'Fraunces',
        fontSize: 28,
        height: 34 / 28,
        fontWeight: FontWeight.w600,
      );
  static TextStyle get h2 => const TextStyle(
        fontFamily: 'Fraunces',
        fontSize: 22,
        height: 28 / 22,
        fontWeight: FontWeight.w600,
      );
  static TextStyle get title => const TextStyle(
        fontFamily: 'InterTight',
        fontSize: 18,
        height: 24 / 18,
        fontWeight: FontWeight.w600,
      );
  static TextStyle get body => const TextStyle(
        fontFamily: 'InterTight',
        fontSize: 15,
        height: 22 / 15,
        fontWeight: FontWeight.w400,
      );
  static TextStyle get bodyStrong => body.copyWith(fontWeight: FontWeight.w600);
  static TextStyle get button => const TextStyle(
        fontFamily: 'InterTight',
        fontSize: 15,
        height: 20 / 15,
        fontWeight: FontWeight.w600,
      );
  static TextStyle get label => const TextStyle(
        fontFamily: 'IBMPlexMono',
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w500,
        letterSpacing: 1.2,
      );
  static TextStyle get caption => const TextStyle(
        fontFamily: 'InterTight',
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w400,
      );
  static TextStyle get moneyXl => const TextStyle(
        fontFamily: 'Fraunces',
        fontSize: 40,
        height: 44 / 40,
        fontWeight: FontWeight.w600,
        fontFeatures: _tabular,
      );
  static TextStyle get money => const TextStyle(
        fontFamily: 'IBMPlexMono',
        fontSize: 15,
        height: 20 / 15,
        fontWeight: FontWeight.w500,
        fontFeatures: _tabular,
      );
}
