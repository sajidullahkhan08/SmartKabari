import 'package:flutter/material.dart';

/// Brand palette anchored to the SmartKabari logo (forest, leaf green, lime)
/// and the Kraft Ledger paper/ink identity. Widgets read [KraftColors],
/// never raw values.
abstract final class AppColors {
  // Light
  static const paper = Color(0xFFF5F1E7);
  static const paperRaised = Color(0xFFFFFDF8);
  static const paperSunken = Color(0xFFEFE9DC);
  static const ink = Color(0xFF14201A);
  static const inkSoft = Color(0xFF44524A);
  static const inkMuted = Color(0xFF66736A);
  static const rule = Color(0xFFDAD0BD);
  static const ruleStrong = Color(0xFFB7AA92);

  /// Logo-derived greens. `moss` is kept as the interaction primary.
  static const forest = Color(0xFF0B4A26);
  static const forestDeep = Color(0xFF033A1A);
  static const leaf = Color(0xFF128309);
  static const lime = Color(0xFF78CA10);

  static const moss = forest;
  static const mossDeep = forestDeep;
  static const mossSoft = Color(0xFFDCEFE0);
  static const leafSoft = Color(0xFFE6F4E6);
  static const onForest = Color(0xFFFFFFFF);

  static const ochre = Color(0xFFB4740A);
  static const ochreInk = Color(0xFF8A5A00);
  static const ochreSoft = Color(0xFFF2E3C4);
  static const kraft = Color(0xFFE9DCC3);
  static const rust = Color(0xFFA33A24);
  static const rustSoft = Color(0xFFF3DDD6);
  static const teal = Color(0xFF2C5F63);
  static const tealSoft = Color(0xFFDCE8E8);

  // Dark
  static const night = Color(0xFF0E130F);
  static const nightRaised = Color(0xFF161D18);
  static const nightSurface = Color(0xFF121914);
  static const paperText = Color(0xFFEDF2EC);
  static const textSoft = Color(0xFFB8C4BA);
  static const textMuted = Color(0xFF8E9B91);
  static const nightRule = Color(0xFF2A342D);
  static const nightRuleStrong = Color(0xFF3B473F);
  static const nightPrimary = Color(0xFF2FBF63);
  static const nightPrimaryDeep = Color(0xFFB7E2BF);
  static const nightPrimarySoft = Color(0xFF17301E);
  static const nightLeaf = Color(0xFF78CA10);
  static const nightLeafSoft = Color(0xFF17301E);
  static const nightOnPrimary = Color(0xFF06170D);
  static const nightKraft = Color(0xFF2A2F27);
  static const ochreLight = Color(0xFFE8B65E);
  static const rustLight = Color(0xFFE68E77);
  static const tealLight = Color(0xFF8CC3C7);
}

/// Semantic colours for the active theme.
class KraftColors extends ThemeExtension<KraftColors> {
  const KraftColors({
    required this.paper,
    required this.paperRaised,
    required this.paperSunken,
    required this.ink,
    required this.inkSoft,
    required this.inkMuted,
    required this.rule,
    required this.ruleStrong,
    required this.moss,
    required this.mossDeep,
    required this.mossSoft,
    required this.leaf,
    required this.leafSoft,
    required this.lime,
    required this.onForest,
    required this.ochre,
    required this.ochreInk,
    required this.ochreSoft,
    required this.kraft,
    required this.rust,
    required this.rustSoft,
    required this.teal,
    required this.tealSoft,
  });

  final Color paper;
  final Color paperRaised;

  /// Slightly darker surface tier for inset areas (scaffold wells, rails).
  final Color paperSunken;
  final Color ink;
  final Color inkSoft;
  final Color inkMuted;
  final Color rule;
  final Color ruleStrong;

  /// Primary interaction colour (forest in light, bright leaf-green in dark).
  final Color moss;
  final Color mossDeep;
  final Color mossSoft;

  /// Logo leaf green for positive accents and highlights.
  final Color leaf;
  final Color leafSoft;
  final Color lime;

  /// Foreground colour that sits on top of [moss] fills.
  final Color onForest;
  final Color ochre;
  final Color ochreInk;
  final Color ochreSoft;
  final Color kraft;
  final Color rust;
  final Color rustSoft;
  final Color teal;
  final Color tealSoft;

  bool get isDark => paper.computeLuminance() < 0.2;

  /// Offset "hard shadow" used by primary buttons and raised tiles. It is
  /// forest-toned in light mode and omitted in dark mode, where elevation is
  /// expressed with surface tiers and 1-px borders instead.
  List<BoxShadow> get hardShadow => isDark
      ? const []
      : const [
          BoxShadow(
            offset: Offset(2, 2),
            blurRadius: 0,
            color: AppColors.forestDeep,
          ),
        ];

  static const light = KraftColors(
    paper: AppColors.paper,
    paperRaised: AppColors.paperRaised,
    paperSunken: AppColors.paperSunken,
    ink: AppColors.ink,
    inkSoft: AppColors.inkSoft,
    inkMuted: AppColors.inkMuted,
    rule: AppColors.rule,
    ruleStrong: AppColors.ruleStrong,
    moss: AppColors.moss,
    mossDeep: AppColors.mossDeep,
    mossSoft: AppColors.mossSoft,
    leaf: AppColors.leaf,
    leafSoft: AppColors.leafSoft,
    lime: AppColors.lime,
    onForest: AppColors.onForest,
    ochre: AppColors.ochre,
    ochreInk: AppColors.ochreInk,
    ochreSoft: AppColors.ochreSoft,
    kraft: AppColors.kraft,
    rust: AppColors.rust,
    rustSoft: AppColors.rustSoft,
    teal: AppColors.teal,
    tealSoft: AppColors.tealSoft,
  );

  static const dark = KraftColors(
    paper: AppColors.night,
    paperRaised: AppColors.nightRaised,
    paperSunken: AppColors.nightSurface,
    ink: AppColors.paperText,
    inkSoft: AppColors.textSoft,
    inkMuted: AppColors.textMuted,
    rule: AppColors.nightRule,
    ruleStrong: AppColors.nightRuleStrong,
    moss: AppColors.nightPrimary,
    mossDeep: AppColors.nightPrimaryDeep,
    mossSoft: AppColors.nightPrimarySoft,
    leaf: AppColors.nightLeaf,
    leafSoft: AppColors.nightLeafSoft,
    lime: Color(0xFF9BEA2A),
    onForest: AppColors.nightOnPrimary,
    ochre: AppColors.ochreLight,
    ochreInk: AppColors.ochreLight,
    ochreSoft: Color(0xFF332A18),
    kraft: AppColors.nightKraft,
    rust: AppColors.rustLight,
    rustSoft: Color(0xFF3A241F),
    teal: AppColors.tealLight,
    tealSoft: Color(0xFF1F3032),
  );

  @override
  KraftColors copyWith({
    Color? paper,
    Color? paperRaised,
    Color? paperSunken,
    Color? ink,
    Color? inkSoft,
    Color? inkMuted,
    Color? rule,
    Color? ruleStrong,
    Color? moss,
    Color? mossDeep,
    Color? mossSoft,
    Color? leaf,
    Color? leafSoft,
    Color? lime,
    Color? onForest,
    Color? ochre,
    Color? ochreInk,
    Color? ochreSoft,
    Color? kraft,
    Color? rust,
    Color? rustSoft,
    Color? teal,
    Color? tealSoft,
  }) =>
      KraftColors(
        paper: paper ?? this.paper,
        paperRaised: paperRaised ?? this.paperRaised,
        paperSunken: paperSunken ?? this.paperSunken,
        ink: ink ?? this.ink,
        inkSoft: inkSoft ?? this.inkSoft,
        inkMuted: inkMuted ?? this.inkMuted,
        rule: rule ?? this.rule,
        ruleStrong: ruleStrong ?? this.ruleStrong,
        moss: moss ?? this.moss,
        mossDeep: mossDeep ?? this.mossDeep,
        mossSoft: mossSoft ?? this.mossSoft,
        leaf: leaf ?? this.leaf,
        leafSoft: leafSoft ?? this.leafSoft,
        lime: lime ?? this.lime,
        onForest: onForest ?? this.onForest,
        ochre: ochre ?? this.ochre,
        ochreInk: ochreInk ?? this.ochreInk,
        ochreSoft: ochreSoft ?? this.ochreSoft,
        kraft: kraft ?? this.kraft,
        rust: rust ?? this.rust,
        rustSoft: rustSoft ?? this.rustSoft,
        teal: teal ?? this.teal,
        tealSoft: tealSoft ?? this.tealSoft,
      );

  @override
  KraftColors lerp(ThemeExtension<KraftColors>? other, double t) {
    if (other is! KraftColors) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return KraftColors(
      paper: mix(paper, other.paper),
      paperRaised: mix(paperRaised, other.paperRaised),
      paperSunken: mix(paperSunken, other.paperSunken),
      ink: mix(ink, other.ink),
      inkSoft: mix(inkSoft, other.inkSoft),
      inkMuted: mix(inkMuted, other.inkMuted),
      rule: mix(rule, other.rule),
      ruleStrong: mix(ruleStrong, other.ruleStrong),
      moss: mix(moss, other.moss),
      mossDeep: mix(mossDeep, other.mossDeep),
      mossSoft: mix(mossSoft, other.mossSoft),
      leaf: mix(leaf, other.leaf),
      leafSoft: mix(leafSoft, other.leafSoft),
      lime: mix(lime, other.lime),
      onForest: mix(onForest, other.onForest),
      ochre: mix(ochre, other.ochre),
      ochreInk: mix(ochreInk, other.ochreInk),
      ochreSoft: mix(ochreSoft, other.ochreSoft),
      kraft: mix(kraft, other.kraft),
      rust: mix(rust, other.rust),
      rustSoft: mix(rustSoft, other.rustSoft),
      teal: mix(teal, other.teal),
      tealSoft: mix(tealSoft, other.tealSoft),
    );
  }
}
