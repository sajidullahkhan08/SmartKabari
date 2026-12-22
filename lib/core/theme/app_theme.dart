import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_tokens.dart';
import 'app_typography.dart';

abstract final class AppTheme {
  static ThemeData get light => _make(Brightness.light, KraftColors.light);
  static ThemeData get dark => _make(Brightness.dark, KraftColors.dark);

  static ThemeData _make(Brightness brightness, KraftColors c) {
    final scheme = ColorScheme.fromSeed(
      seedColor: c.moss,
      brightness: brightness,
    ).copyWith(
      primary: c.moss,
      onPrimary: c.onForest,
      secondary: c.leaf,
      onSecondary: c.isDark ? c.onForest : const Color(0xFFFFFFFF),
      surface: c.paper,
      onSurface: c.ink,
      surfaceContainerHighest: c.paperRaised,
      error: c.rust,
      onError: c.isDark ? const Color(0xFF2A120C) : const Color(0xFFFFFFFF),
      outline: c.ruleStrong,
      outlineVariant: c.rule,
    );

    final textTheme = TextTheme(
      displayLarge: AppTypography.display,
      displayMedium: AppTypography.h1,
      headlineLarge: AppTypography.h1,
      headlineMedium: AppTypography.h2,
      titleLarge: AppTypography.title,
      titleMedium: AppTypography.title,
      bodyLarge: AppTypography.body,
      bodyMedium: AppTypography.body,
      bodySmall: AppTypography.caption,
      labelLarge: AppTypography.label,
      labelMedium: AppTypography.label,
      labelSmall: AppTypography.caption,
    ).apply(bodyColor: c.ink, displayColor: c.ink);

    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
      borderSide: BorderSide(color: c.ruleStrong, width: 1),
    );

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
    );

    const chipShape = StadiumBorder();

    return ThemeData(
      brightness: brightness,
      useMaterial3: true,
      scaffoldBackgroundColor: c.paper,
      canvasColor: c.paper,
      colorScheme: scheme,
      extensions: [c],
      textTheme: textTheme,
      iconTheme: IconThemeData(color: c.inkSoft, size: AppTokens.iconMd),
      appBarTheme: AppBarTheme(
        backgroundColor: c.paper,
        foregroundColor: c.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppTypography.h2.copyWith(color: c.ink),
        iconTheme: IconThemeData(color: c.ink, size: AppTokens.iconMd),
      ),
      dividerTheme: DividerThemeData(color: c.rule, thickness: 1, space: 1),
      cardTheme: CardThemeData(
        color: c.paperRaised,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusLg),
          side: BorderSide(color: c.rule),
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: c.paperRaised,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space16,
          vertical: 14,
        ),
        border: inputBorder,
        enabledBorder: inputBorder,
        disabledBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: c.rule.withValues(alpha: 0.6)),
        ),
        focusedBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: c.moss, width: 2),
        ),
        errorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: c.rust, width: 2),
        ),
        focusedErrorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: c.rust, width: 2),
        ),
        labelStyle: AppTypography.body.copyWith(color: c.inkSoft),
        hintStyle: AppTypography.body.copyWith(color: c.inkMuted),
        errorStyle: AppTypography.caption.copyWith(color: c.rust),
        helperStyle: AppTypography.caption.copyWith(color: c.inkMuted),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: c.moss,
          foregroundColor: c.onForest,
          disabledBackgroundColor: c.rule,
          disabledForegroundColor: c.inkMuted,
          elevation: 0,
          shadowColor: Colors.transparent,
          minimumSize: const Size(48, AppTokens.controlLg),
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.space16,
            vertical: AppTokens.space12,
          ),
          shape: buttonShape,
          textStyle: AppTypography.button,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.ink,
          disabledForegroundColor: c.inkMuted,
          backgroundColor: c.paperRaised,
          minimumSize: const Size(48, AppTokens.controlLg),
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.space16,
            vertical: AppTokens.space12,
          ),
          side: BorderSide(color: c.ruleStrong, width: 1),
          shape: buttonShape,
          textStyle: AppTypography.button,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.moss,
          disabledForegroundColor: c.inkMuted,
          minimumSize: const Size(48, 40),
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.space12,
            vertical: AppTokens.space8,
          ),
          shape: buttonShape,
          textStyle: AppTypography.button,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.paperRaised,
        selectedColor: c.moss,
        disabledColor: c.kraft,
        checkmarkColor: c.onForest,
        showCheckmark: false,
        side: BorderSide(color: c.ruleStrong),
        labelStyle: AppTypography.body.copyWith(color: c.ink),
        secondaryLabelStyle: AppTypography.body.copyWith(color: c.onForest),
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space8,
          vertical: AppTokens.space4,
        ),
        shape: chipShape,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? c.moss
                : Colors.transparent,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.selected) ? c.onForest : c.inkSoft,
          ),
          side: WidgetStatePropertyAll(BorderSide(color: c.ruleStrong)),
          textStyle: WidgetStatePropertyAll(AppTypography.caption),
          shape: WidgetStatePropertyAll(buttonShape),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: c.moss,
        unselectedLabelColor: c.inkSoft,
        indicatorColor: c.moss,
        dividerColor: c.rule,
        labelStyle: AppTypography.bodyStrong,
        unselectedLabelStyle: AppTypography.body,
      ),
      listTileTheme: ListTileThemeData(
        textColor: c.ink,
        iconColor: c.inkSoft,
        titleTextStyle: AppTypography.bodyStrong.copyWith(color: c.ink),
        subtitleTextStyle: AppTypography.caption.copyWith(color: c.inkMuted),
        leadingAndTrailingTextStyle: AppTypography.money.copyWith(color: c.ink),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space8,
          vertical: 2,
        ),
        minVerticalPadding: AppTokens.space8,
        horizontalTitleGap: AppTokens.space12,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? c.onForest : c.inkSoft,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? c.moss : c.paperSunken,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? c.moss : c.ruleStrong,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.paperRaised,
        modalBackgroundColor: c.paperRaised,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalElevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppTokens.radiusXl),
          ),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: c.paperRaised,
        surfaceTintColor: Colors.transparent,
        elevation: 2,
        textStyle: AppTypography.body.copyWith(color: c.ink),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          side: BorderSide(color: c.rule),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: c.moss),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.ink,
        contentTextStyle: AppTypography.body.copyWith(color: c.paperRaised),
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.paperRaised,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: AppTypography.h2.copyWith(color: c.ink),
        contentTextStyle: AppTypography.body.copyWith(color: c.inkSoft),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusLg),
          side: BorderSide(color: c.rule),
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.moss,
        selectionColor: c.mossSoft,
        selectionHandleColor: c.moss,
      ),
    );
  }
}
