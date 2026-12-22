import 'package:flutter/material.dart';

/// Spacing, radius, elevation, motion and layout tokens.
/// Layout rules live in `docs/UI_REDESIGN_PLAN.md` §2.5.
abstract final class AppTokens {
  static const space4 = 4.0;
  static const space8 = 8.0;
  static const space12 = 12.0;
  static const space16 = 16.0;
  static const space20 = 20.0;
  static const space24 = 24.0;
  static const space32 = 32.0;
  static const space48 = 48.0;

  /// Page gutters and layout rhythm.
  static const gutter = 20.0;
  static const contentMax = 560.0;
  static const sectionGap = 32.0;
  static const blockGap = 16.0;
  static const cardPad = 16.0;
  static const cardPadCompact = 12.0;

  /// Control heights.
  static const controlSm = 40.0;
  static const controlMd = 48.0;
  static const controlLg = 52.0;

  /// Icon sizes.
  static const iconSm = 18.0;
  static const iconMd = 22.0;
  static const iconLg = 28.0;

  static const radiusXs = 4.0;
  static const radiusSm = 8.0;
  static const radiusMd = 12.0;
  static const radiusLg = 16.0;
  static const radiusXl = 20.0;
  static const radiusPill = 999.0;

  static const durationFast = Duration(milliseconds: 120);
  static const durationBase = Duration(milliseconds: 180);
  static const durationSlow = Duration(milliseconds: 240);

  static const curveEnter = Curves.easeOutCubic;
  static const curveExit = Curves.easeInCubic;
}
