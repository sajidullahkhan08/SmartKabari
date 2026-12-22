import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../domain/enums.dart';
import '../../domain/models/booking.dart';
import '../../domain/models/receipt.dart';
import '../config/areas.dart';
import '../config/slots.dart';
import '../error/app_failure.dart';
import '../formatting/dates.dart';
import '../formatting/money.dart';
import '../formatting/weight.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import '../validators/validators.dart';
import 'offline_banner.dart';

enum MoneyStyle { hero, body, mono }

/// Small haptic helpers that no-op when haptics are unavailable (for example
/// in widget tests or on desktop).
abstract final class AppHaptics {
  static void tap() {
    HapticFeedback.selectionClick();
  }

  static void success() {
    HapticFeedback.lightImpact();
  }

  static void warn() {
    HapticFeedback.mediumImpact();
  }
}

/// Motion duration that collapses to zero when the platform asks for reduced
/// motion.
Duration motionDuration(BuildContext context, Duration base) =>
    MediaQuery.disableAnimationsOf(context) ? Duration.zero : base;

KraftColors _colors(BuildContext context) =>
    Theme.of(context).extension<KraftColors>() ?? KraftColors.light;

class LedgerTabItem {
  const LedgerTabItem({required this.label, required this.icon});
  final String label;
  final IconData icon;
}

class PaperScaffold extends StatelessWidget {
  const PaperScaffold({
    super.key,
    required this.child,
    this.appBar,
    this.bottomBar,
    this.padding = const EdgeInsets.fromLTRB(
      AppTokens.gutter,
      AppTokens.space12,
      AppTokens.gutter,
      0,
    ),
  });

  final Widget child;
  final PreferredSizeWidget? appBar;
  final Widget? bottomBar;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    return Scaffold(
      backgroundColor: colors.paper,
      appBar: appBar,
      bottomNavigationBar: bottomBar,
      body: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _GrainPainter(colors.ink)),
            ),
          ),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const OfflineBanner(),
                Expanded(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: AppTokens.contentMax,
                      ),
                      child: Padding(padding: padding, child: child),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Standard screen header: optional back/leading slot, mono kicker, serif
/// title, optional subtitle and trailing action. Auth, onboarding and empty
/// screens use `center: true`.
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.kicker,
    this.subtitle,
    this.onBack,
    this.leading,
    this.action,
    this.center = false,
    this.bottomGap = AppTokens.space24,
  });

  final String title;
  final String? kicker;
  final String? subtitle;
  final VoidCallback? onBack;
  final Widget? leading;
  final Widget? action;
  final bool center;
  final double bottomGap;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    final heading = Column(
      crossAxisAlignment:
          center ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (kicker != null) ...[
          Text(
            kicker!.toUpperCase(),
            textAlign: center ? TextAlign.center : TextAlign.left,
            style: AppTypography.label.copyWith(color: colors.moss),
          ),
          const SizedBox(height: AppTokens.space8),
        ],
        Text(
          title,
          textAlign: center ? TextAlign.center : TextAlign.left,
          style: AppTypography.h1.copyWith(color: colors.ink),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: AppTokens.space8),
          Text(
            subtitle!,
            textAlign: center ? TextAlign.center : TextAlign.left,
            style: AppTypography.body.copyWith(color: colors.inkSoft),
          ),
        ],
      ],
    );

    final backButton = onBack == null
        ? leading
        : IconButton(
            onPressed: onBack,
            tooltip: 'Back',
            icon: Icon(Icons.arrow_back, color: colors.ink),
          );

    if (center) {
      return Padding(
        padding: EdgeInsets.only(bottom: bottomGap),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (backButton != null || action != null)
              Row(
                children: [
                  if (backButton != null)
                    backButton
                  else
                    const SizedBox(width: 48),
                  const Spacer(),
                  if (action != null) action! else const SizedBox(width: 48),
                ],
              ),
            heading,
          ],
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.only(bottom: bottomGap),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (backButton != null) ...[
            Padding(
                padding: const EdgeInsets.only(right: AppTokens.space4),
                child: backButton),
          ],
          Expanded(child: heading),
          if (action != null)
            Padding(
              padding: const EdgeInsets.only(left: AppTokens.space8),
              child: action,
            ),
        ],
      ),
    );
  }
}

class _GrainPainter extends CustomPainter {
  _GrainPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.01)
      ..style = PaintingStyle.fill;
    final random = math.Random(19);
    final count = (size.width * size.height / 900).clamp(80, 1600).toInt();
    for (var i = 0; i < count; i++) {
      final dx = random.nextDouble() * size.width;
      final dy = random.nextDouble() * size.height;
      canvas.drawCircle(Offset(dx, dy), 0.7, paint);
    }
  }

  @override
  bool shouldRepaint(_GrainPainter oldDelegate) => oldDelegate.color != color;
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.kicker,
    required this.title,
    this.actionLabel,
    this.onAction,
    this.trailing,
  });

  final String kicker;
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                kicker.toUpperCase(),
                style: AppTypography.label.copyWith(color: colors.moss),
              ),
              const SizedBox(height: AppTokens.space4),
              Text(
                title,
                style: AppTypography.h2.copyWith(color: colors.ink),
              ),
            ],
          ),
        ),
        if (actionLabel != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: colors.moss,
              padding: const EdgeInsets.symmetric(horizontal: AppTokens.space8),
            ),
            child: Text(actionLabel!),
          ),
        if (trailing != null) ...[
          if (actionLabel != null) const SizedBox(width: AppTokens.space4),
          trailing!,
        ],
      ],
    );
  }
}

class LedgerTabBar extends StatelessWidget {
  const LedgerTabBar({
    super.key,
    required this.items,
    required this.index,
    required this.onTap,
  });

  final List<LedgerTabItem> items;
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    return Container(
      decoration: BoxDecoration(
        color: colors.kraft,
        border: Border(top: BorderSide(color: colors.ruleStrong)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: Semantics(
                  selected: i == index,
                  button: true,
                  label: items[i].label,
                  child: InkWell(
                    onTap: () => onTap(i),
                    child: SizedBox(
                      height: 64,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            items[i].icon,
                            size: 24,
                            color: i == index ? colors.moss : colors.inkSoft,
                          ),
                          const SizedBox(height: AppTokens.space4),
                          Text(
                            items[i].label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption.copyWith(
                              color: i == index ? colors.ink : colors.inkSoft,
                              fontWeight: i == index
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                          const SizedBox(height: AppTokens.space4),
                          AnimatedContainer(
                            duration: AppTokens.durationFast,
                            curve: AppTokens.curveEnter,
                            height: 3,
                            width: i == index ? 24 : 0,
                            decoration: BoxDecoration(
                              color: colors.moss,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class PrimaryButton extends StatefulWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
  final bool expand;

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    final enabled = widget.onPressed != null && !widget.loading;
    final foreground = enabled ? colors.onForest : colors.inkMuted;
    final background = enabled ? colors.moss : colors.rule;

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
        onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
        onTap: enabled
            ? () {
                AppHaptics.tap();
                widget.onPressed!();
              }
            : null,
        child: AnimatedContainer(
          duration: motionDuration(context, AppTokens.durationFast),
          curve: AppTokens.curveEnter,
          width: widget.expand ? double.infinity : null,
          constraints: const BoxConstraints(
            minHeight: AppTokens.controlLg,
            minWidth: 48,
          ),
          transform: Matrix4.translationValues(
            _pressed ? 2 : 0,
            _pressed ? 2 : 0,
            0,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.space16,
            vertical: AppTokens.space12,
          ),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            boxShadow: enabled && !_pressed ? colors.hardShadow : const [],
          ),
          child: Row(
            mainAxisAlignment: widget.expand
                ? MainAxisAlignment.center
                : MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.loading) ...[
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: foreground,
                  ),
                ),
                const SizedBox(width: AppTokens.space8),
              ] else if (widget.icon != null) ...[
                Icon(widget.icon, size: 20, color: foreground),
                const SizedBox(width: AppTokens.space8),
              ],
              Flexible(
                child: Text(
                  widget.label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.button.copyWith(color: foreground),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.danger = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool danger;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    final color = danger ? colors.rust : colors.ink;
    final enabled = onPressed != null;
    final button = OutlinedButton.icon(
      onPressed: onPressed,
      icon: icon == null ? null : Icon(icon, size: 20),
      label: Text(
        label,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        disabledForegroundColor: colors.inkMuted,
        backgroundColor: colors.paperRaised,
        minimumSize: Size(expand ? double.infinity : 48, AppTokens.controlLg),
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space12,
          vertical: AppTokens.space12,
        ),
        side: BorderSide(
          color: enabled ? colors.ruleStrong : colors.rule,
          width: 1,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        ),
        textStyle: AppTypography.button,
      ),
    );
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: expand ? SizedBox(width: double.infinity, child: button) : button,
    );
  }
}

class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.helper,
    this.error,
    this.keyboardType,
    this.maxLength,
    this.maxLines = 1,
    this.onChanged,
    this.enabled = true,
    this.obscureText = false,
    this.textInputAction,
    this.autofillHints,
    this.suffix,
  });

  final String label;
  final TextEditingController? controller;
  final String? helper, error;
  final TextInputType? keyboardType;
  final int? maxLength;
  final int maxLines;
  final ValueChanged<String>? onChanged;
  final bool enabled, obscureText;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.label.copyWith(color: colors.inkSoft),
        ),
        const SizedBox(height: AppTokens.space4),
        Semantics(
          label: label,
          child: TextField(
            controller: controller,
            enabled: enabled,
            obscureText: obscureText,
            onChanged: onChanged,
            keyboardType: keyboardType,
            maxLength: maxLength,
            maxLines: maxLines,
            textInputAction: textInputAction,
            autofillHints: autofillHints,
            style: AppTypography.body.copyWith(color: colors.ink),
            decoration: InputDecoration(
              counterText: '',
              suffixIcon: suffix,
            ),
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: AppTokens.space4),
          Text(
            error!,
            style: AppTypography.caption.copyWith(color: colors.rust),
          ),
        ] else if (helper != null) ...[
          const SizedBox(height: AppTokens.space4),
          Text(
            helper!,
            style: AppTypography.caption.copyWith(color: colors.inkMuted),
          ),
        ],
      ],
    );
  }
}

class KgField extends StatefulWidget {
  const KgField({
    super.key,
    required this.label,
    required this.grams,
    required this.onChanged,
    this.minGrams = 100,
    this.maxGrams = 500000,
    this.showUnitToggle = false,
    this.presetsGrams = const [],
    this.helper,
    this.onValidityChanged,
  });

  final String label;
  final int grams;
  final ValueChanged<int> onChanged;
  final int minGrams;
  final int maxGrams;

  /// Shows a kg/g switch so small amounts can be typed in grams.
  final bool showUnitToggle;

  /// Quick-pick weights shown as chips under the field.
  final List<int> presetsGrams;
  final String? helper;

  /// Reports whether the current text parses to a valid weight in range.
  final ValueChanged<bool>? onValidityChanged;

  @override
  State<KgField> createState() => _KgFieldState();
}

class _KgFieldState extends State<KgField> {
  late final TextEditingController _controller;
  final _focus = FocusNode();
  bool _gramsUnit = false;
  bool _invalidText = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _display(widget.grams));
  }

  String _display(int grams) {
    if (_gramsUnit) return '$grams';
    final value = grams / 1000;
    if (value == value.roundToDouble()) return value.toStringAsFixed(0);
    return value.toStringAsFixed(3).replaceFirst(RegExp(r'0+$'), '');
  }

  @override
  void didUpdateWidget(KgField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.grams != widget.grams && !_focus.hasFocus) {
      _controller.text = _display(widget.grams);
      _invalidText = false;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _setUnit(bool grams) {
    if (_gramsUnit == grams) return;
    setState(() {
      _gramsUnit = grams;
      _invalidText = false;
      _controller.text = _display(widget.grams);
    });
    widget.onValidityChanged?.call(true);
  }

  void _onTextChanged(String value) {
    final parsed =
        _gramsUnit ? Weight.parseGrams(value) : Weight.parseKg(value);
    final valid = parsed != null &&
        parsed >= widget.minGrams &&
        parsed <= widget.maxGrams;
    if (valid) {
      if (_invalidText) setState(() => _invalidText = false);
      if (parsed != widget.grams) widget.onChanged(parsed);
    } else if (!_invalidText) {
      setState(() => _invalidText = true);
    }
    widget.onValidityChanged?.call(valid);
  }

  void _applyPreset(int grams) {
    AppHaptics.tap();
    _focus.unfocus();
    setState(() {
      _invalidText = false;
      _controller.text = _display(grams);
    });
    widget.onValidityChanged?.call(true);
    widget.onChanged(grams);
  }

  String get _rangeLabel {
    if (_gramsUnit) {
      return '${widget.minGrams}–${widget.maxGrams} g';
    }
    return '${(widget.minGrams / 1000).toStringAsFixed(1)}-${(widget.maxGrams / 1000).toStringAsFixed(0)} kg';
  }

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    final unitLabel = _gramsUnit ? 'g' : 'kg';
    final helper = widget.helper ?? _rangeLabel;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppTokens.space8,
          runSpacing: AppTokens.space4,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Text(
              widget.label,
              style: AppTypography.label.copyWith(color: colors.inkSoft),
            ),
            if (widget.showUnitToggle)
              SegmentedControl<bool>(
                dense: true,
                value: _gramsUnit,
                options: const [
                  (value: false, label: 'kg'),
                  (value: true, label: 'g'),
                ],
                onChanged: _setUnit,
              ),
          ],
        ),
        const SizedBox(height: AppTokens.space4),
        Semantics(
          label: widget.label,
          child: TextField(
            controller: _controller,
            focusNode: _focus,
            keyboardType: TextInputType.numberWithOptions(
              decimal: !_gramsUnit,
            ),
            style: AppTypography.money.copyWith(color: colors.ink),
            onChanged: _onTextChanged,
            decoration: InputDecoration(
              suffixIcon: Padding(
                padding: const EdgeInsets.only(right: AppTokens.space12),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    unitLabel,
                    style: AppTypography.label.copyWith(color: colors.inkMuted),
                  ),
                ),
              ),
              helperText: helper,
              errorText: _invalidText
                  ? 'Enter a weight between ${_gramsUnit ? '${widget.minGrams} g and ${widget.maxGrams} g' : _rangeLabel}.'
                  : null,
            ),
          ),
        ),
        if (widget.presetsGrams.isNotEmpty) ...[
          const SizedBox(height: AppTokens.space8),
          Wrap(
            spacing: AppTokens.space8,
            runSpacing: AppTokens.space4,
            children: [
              for (final grams in widget.presetsGrams)
                ChoiceChip(
                  label: Text(Weight.formatGrams(grams)),
                  selected: widget.grams == grams,
                  onSelected: (_) => _applyPreset(grams),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class MoneyText extends StatelessWidget {
  const MoneyText({
    super.key,
    required this.paisa,
    this.style = MoneyStyle.body,
    this.color,
  });

  final int paisa;
  final MoneyStyle style;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    final base = switch (style) {
      MoneyStyle.hero => AppTypography.moneyXl,
      MoneyStyle.body => AppTypography.money,
      MoneyStyle.mono => AppTypography.money,
    };
    return Text(
      Money.format(paisa),
      style: base.copyWith(color: color ?? colors.ink),
    );
  }
}

class StampChip extends StatelessWidget {
  const StampChip({
    super.key,
    required BookingStatus this.status,
    this.compact = false,
  }) : accountStatus = null;

  /// Account-state stamp (ACTIVE / PENDING / SUSPENDED) for the profile.
  const StampChip.account({
    super.key,
    required AccountStatus this.accountStatus,
    this.compact = false,
  }) : status = null;

  final BookingStatus? status;
  final AccountStatus? accountStatus;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    final color = switch (status) {
      BookingStatus.requested => colors.ochreInk,
      BookingStatus.accepted => colors.teal,
      BookingStatus.inProgress => colors.ochreInk,
      BookingStatus.weighed => colors.teal,
      BookingStatus.completed => colors.moss,
      BookingStatus.cancelled => colors.rust,
      null => switch (accountStatus!) {
          AccountStatus.pending => colors.ochreInk,
          AccountStatus.active => colors.moss,
          AccountStatus.suspended => colors.rust,
        },
    };
    final icon = switch (status) {
      BookingStatus.requested => Icons.hourglass_empty,
      BookingStatus.accepted => Icons.how_to_reg,
      BookingStatus.inProgress => Icons.local_shipping_outlined,
      BookingStatus.weighed => Icons.scale_outlined,
      BookingStatus.completed => Icons.check_circle_outline,
      BookingStatus.cancelled => Icons.cancel_outlined,
      null => switch (accountStatus!) {
          AccountStatus.pending => Icons.hourglass_empty,
          AccountStatus.active => Icons.verified_user_outlined,
          AccountStatus.suspended => Icons.block_outlined,
        },
    };
    final angle = switch (status) {
      BookingStatus.requested => -0.052,
      BookingStatus.accepted => -0.035,
      BookingStatus.inProgress => -0.017,
      BookingStatus.weighed => 0.0,
      BookingStatus.completed => 0.017,
      BookingStatus.cancelled => 0.035,
      null => switch (accountStatus!) {
          AccountStatus.pending => -0.03,
          AccountStatus.active => 0.017,
          AccountStatus.suspended => 0.035,
        },
    };
    final text = status != null
        ? status!.wire.replaceAll('_', ' ').toUpperCase()
        : switch (accountStatus!) {
            AccountStatus.pending => 'PENDING',
            AccountStatus.active => 'ACTIVE',
            AccountStatus.suspended => 'SUSPENDED',
          };

    return Semantics(
      label: 'Status: $text',
      child: Transform.rotate(
        angle: angle,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? AppTokens.space8 : AppTokens.space12,
            vertical: compact ? AppTokens.space4 : AppTokens.space8,
          ),
          decoration: BoxDecoration(
            color: colors.paperRaised,
            borderRadius: BorderRadius.circular(AppTokens.radiusXs),
            border: Border.all(color: color, width: 1.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: AppTokens.space4),
              Flexible(
                child: Text(
                  text,
                  style: AppTypography.label.copyWith(
                    color: color,
                    fontSize: 12,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class WeighSlipCard extends StatelessWidget {
  const WeighSlipCard({
    super.key,
    required this.slipNo,
    required this.child,
    this.footer,
  });

  final String slipNo;
  final Widget child;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    return Container(
      decoration: BoxDecoration(
        color: colors.paperRaised,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: colors.rule),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppTokens.space12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    slipNo,
                    style: AppTypography.label.copyWith(color: colors.ink),
                  ),
                ),
                Text(
                  'SMARTKABARI',
                  style: AppTypography.label.copyWith(
                    color: colors.inkMuted,
                    letterSpacing: 1.6,
                  ),
                ),
              ],
            ),
          ),
          const PerforatedDivider(),
          Padding(
            padding: const EdgeInsets.all(AppTokens.space16),
            child: child,
          ),
          if (footer != null) ...[
            const PerforatedDivider(),
            Padding(
              padding: const EdgeInsets.all(AppTokens.space16),
              child: footer!,
            ),
          ],
        ],
      ),
    );
  }
}

class ReceiptCard extends StatelessWidget {
  const ReceiptCard({super.key, required this.receipt, required this.booking});

  final Receipt receipt;
  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    return WeighSlipCard(
      slipNo: booking.slipNo,
      footer: Text(
        'Cash received. Thank you for keeping scrap in the loop.',
        style: AppTypography.caption.copyWith(color: colors.inkMuted),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'CASH PAYMENT RECEIPT',
            style: AppTypography.label.copyWith(color: colors.ochreInk),
          ),
          const SizedBox(height: AppTokens.space8),
          Text(
            receipt.receiptNo,
            style: AppTypography.title.copyWith(color: colors.ink),
          ),
          const SizedBox(height: AppTokens.space16),
          MoneyText(paisa: receipt.amountPaisa, style: MoneyStyle.hero),
          const SizedBox(height: AppTokens.space16),
          LedgerRow(
            label: 'Method',
            value: receipt.method.toUpperCase(),
          ),
          LedgerRow(
            label: 'Paid on',
            value: Dates.formatDate(receipt.paidAt),
          ),
          LedgerRow(
            label: 'Items',
            value: '${booking.items.length}',
          ),
          LedgerRow(
            label: 'Pickup',
            value: Dates.formatPickup(booking.pickupDate, booking.slot),
            strong: true,
          ),
        ],
      ),
    );
  }
}

class PerforatedDivider extends StatelessWidget {
  const PerforatedDivider({super.key, this.dash = 4, this.gap = 4});

  final double dash, gap;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    return SizedBox(
      height: 1,
      width: double.infinity,
      child: CustomPaint(
        painter:
            _DashedLinePainter(color: colors.ruleStrong, dash: dash, gap: gap),
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  _DashedLinePainter(
      {required this.color, required this.dash, required this.gap});
  final Color color;
  final double dash, gap;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    var x = 0.0;
    while (x < size.width) {
      canvas.drawLine(
          Offset(x, 0), Offset(math.min(x + dash, size.width), 0), paint);
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(_DashedLinePainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.dash != dash ||
      oldDelegate.gap != gap;
}

class LedgerRow extends StatelessWidget {
  const LedgerRow({
    super.key,
    required this.label,
    required this.value,
    this.leading,
    this.strong = false,
  });

  final String label, value;
  final Widget? leading;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final labelWidget = Text(
      label,
      style: AppTypography.label.copyWith(
        color: colors.inkSoft,
        fontSize: 11,
        letterSpacing: 0.6,
      ),
    );
    final valueWidget = Text(
      value,
      textAlign: stacked ? TextAlign.left : TextAlign.right,
      style: (strong ? AppTypography.money : AppTypography.body).copyWith(
        color: colors.ink,
        fontWeight: strong ? FontWeight.w600 : FontWeight.w400,
      ),
    );
    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.rule)),
      ),
      padding: const EdgeInsets.symmetric(vertical: AppTokens.space8),
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (leading != null) ...[
                  leading!,
                  const SizedBox(height: AppTokens.space4),
                ],
                labelWidget,
                const SizedBox(height: AppTokens.space4),
                valueWidget,
              ],
            )
          : Row(
              children: [
                if (leading != null) ...[
                  leading!,
                  const SizedBox(width: AppTokens.space8),
                ],
                Expanded(child: labelWidget),
                const SizedBox(width: AppTokens.space8),
                Flexible(child: valueWidget),
              ],
            ),
    );
  }
}

class BookingTimeline extends StatelessWidget {
  const BookingTimeline({super.key, required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    final stages = booking.status == BookingStatus.cancelled
        ? const [BookingStatus.requested, BookingStatus.cancelled]
        : const [
            BookingStatus.requested,
            BookingStatus.accepted,
            BookingStatus.inProgress,
            BookingStatus.weighed,
            BookingStatus.completed,
          ];
    final current = stages.indexOf(booking.status);

    return Column(
      children: [
        for (var i = 0; i < stages.length; i++)
          _TimelineStep(
            status: stages[i],
            done: current >= 0 && i < current,
            active: i == current,
            first: i == 0,
            last: i == stages.length - 1,
            timestamp: _timestampFor(stages[i]),
            colors: colors,
          ),
      ],
    );
  }

  DateTime? _timestampFor(BookingStatus status) => switch (status) {
        BookingStatus.requested => booking.createdAt,
        BookingStatus.accepted => booking.acceptedAt,
        BookingStatus.inProgress => booking.startedAt,
        BookingStatus.weighed => booking.weighedAt,
        BookingStatus.completed => booking.completedAt,
        BookingStatus.cancelled => booking.cancelledAt,
      };
}

class _TimelineStep extends StatelessWidget {
  const _TimelineStep({
    required this.status,
    required this.done,
    required this.active,
    required this.first,
    required this.last,
    required this.timestamp,
    required this.colors,
  });

  final BookingStatus status;
  final bool done, active, first, last;
  final DateTime? timestamp;
  final KraftColors colors;

  @override
  Widget build(BuildContext context) {
    final color = done
        ? colors.moss
        : active
            ? colors.ochreInk
            : colors.inkMuted;
    return Semantics(
      label:
          '${status.label}${active ? ', current step' : done ? ', completed' : ''}',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: done || active ? color : colors.paperRaised,
                    border: Border.all(color: color, width: 1.5),
                  ),
                  child: done
                      ? Icon(Icons.check, size: 14, color: colors.paperRaised)
                      : active
                          ? Icon(Icons.circle,
                              size: 8, color: colors.paperRaised)
                          : null,
                ),
                if (!last)
                  Container(width: 1.5, height: 28, color: colors.rule),
              ],
            ),
          ),
          const SizedBox(width: AppTokens.space12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppTokens.space12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    status.label,
                    style: (active
                            ? AppTypography.bodyStrong
                            : AppTypography.body)
                        .copyWith(color: active ? colors.ink : colors.inkSoft),
                  ),
                  if (timestamp != null)
                    Text(
                      Dates.formatDateTime(timestamp!),
                      style: AppTypography.caption
                          .copyWith(color: colors.inkMuted),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title, message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTokens.space24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: colors.mossSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 28, color: colors.moss),
            ),
            const SizedBox(height: AppTokens.space16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTypography.h2.copyWith(color: colors.ink),
            ),
            const SizedBox(height: AppTokens.space8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(color: colors.inkSoft),
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: AppTokens.space24),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280),
                child: SecondaryButton(
                  label: actionLabel!,
                  onPressed: onAction,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.failure, this.onRetry});

  final AppFailure failure;

  /// Retry action. Pass `null` when retrying cannot help (for example a
  /// material that is no longer listed); the action button is then hidden.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final retry = onRetry;
    return Semantics(
      liveRegion: true,
      child: EmptyState(
        icon: Icons.error_outline,
        title: 'Something needs another look',
        message: failure.message,
        actionLabel: retry == null ? null : 'Try again',
        onAction: retry,
      ),
    );
  }
}

class LoadingBlock extends StatelessWidget {
  const LoadingBlock({super.key, this.lines = 3});

  final int lines;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    return Semantics(
      label: 'Loading',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < lines; i++)
            FractionallySizedBox(
              widthFactor: switch (i % 3) {
                0 => 1,
                1 => 0.82,
                _ => 0.6,
              },
              child: Container(
                height: 12,
                margin: const EdgeInsets.only(bottom: AppTokens.space8),
                decoration: BoxDecoration(
                  color: colors.rule,
                  borderRadius: BorderRadius.circular(AppTokens.radiusXs),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Field-styled trigger that opens the searchable [AreaPickerSheet].
class AreaDropdown extends StatelessWidget {
  const AreaDropdown({
    super.key,
    required this.value,
    required this.onChanged,
    this.label = 'Area',
  });

  final String? value;
  final ValueChanged<String?> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    return AppDropdownField(
      label: label,
      value: value,
      hint: 'Select area',
      onTap: () async {
        final result = await showAreaPicker(context, initial: value);
        if (result == null) return;
        onChanged(result.isEmpty ? null : result);
      },
    );
  }
}

/// Opens the searchable area picker. Returns the chosen area name, `''` when
/// "All areas" was chosen in filter mode ([allowAll]), or `null` if closed.
Future<String?> showAreaPicker(
  BuildContext context, {
  String? initial,
  bool allowAll = false,
}) {
  return showLedgerSheet<String>(
    context: context,
    builder: (_) => AreaPickerSheet(initial: initial, allowAll: allowAll),
  );
}

class AreaPickerSheet extends StatefulWidget {
  const AreaPickerSheet({super.key, this.initial, this.allowAll = false});

  final String? initial;
  final bool allowAll;

  @override
  State<AreaPickerSheet> createState() => _AreaPickerSheetState();
}

/// Recently chosen areas for the current app session, shown at the top of
/// the picker when no search query is active.
final List<String> _recentAreas = [];

class _AreaPickerSheetState extends State<AreaPickerSheet> {
  final _search = TextEditingController();
  final _manual = TextEditingController();
  String _query = '';
  int _groupIndex = 0; // 0 = all groups
  bool _manualOpen = false;
  String? _manualError;

  @override
  void dispose() {
    _search.dispose();
    _manual.dispose();
    super.dispose();
  }

  void _choose(String area) {
    AppHaptics.tap();
    _recentAreas.remove(area);
    _recentAreas.insert(0, area);
    if (_recentAreas.length > 3) {
      _recentAreas.removeRange(3, _recentAreas.length);
    }
    Navigator.of(context).pop(area);
  }

  void _submitManual() {
    final value = _manual.text.trim();
    final error = Validators.areaError(value);
    if (error != null) {
      setState(() {
        _manualError = error;
      });
      return;
    }
    _choose(value);
  }

  Widget _optionTile(AreaEntry entry, {String? caption}) {
    final colors = _colors(context);
    final selected = entry.name == widget.initial;
    return ListTile(
      title: Text(
        entry.name,
        style: AppTypography.bodyStrong.copyWith(
          color: selected ? colors.moss : colors.ink,
        ),
      ),
      subtitle:
          caption == null ? null : Text(caption, style: AppTypography.caption),
      trailing: selected
          ? Icon(Icons.check_circle, color: colors.moss, size: 20)
          : null,
      onTap: () => _choose(entry.name),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    final height = MediaQuery.sizeOf(context).height * 0.82;
    final query = _query.trim();
    final groups = Areas.groups;
    final groupLabels = ['All', for (final g in groups) g.label];

    return SizedBox(
      height: height,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.gutter,
              AppTokens.space8,
              AppTokens.space8,
              0,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Select area',
                    style: AppTypography.h2.copyWith(color: colors.ink),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  tooltip: 'Close',
                  icon: Icon(Icons.close, color: colors.inkSoft),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.gutter,
              AppTokens.space8,
              AppTokens.gutter,
              AppTokens.space8,
            ),
            child: Semantics(
              label: 'Search areas',
              child: TextField(
                controller: _search,
                onChanged: (value) => setState(() => _query = value),
                textInputAction: TextInputAction.search,
                style: AppTypography.body.copyWith(color: colors.ink),
                decoration: InputDecoration(
                  hintText: 'Search sector, society or village',
                  prefixIcon: Icon(Icons.search, color: colors.inkSoft),
                  suffixIcon: query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _search.clear();
                            setState(() => _query = '');
                          },
                          icon: Icon(Icons.close, color: colors.inkSoft),
                        ),
                ),
              ),
            ),
          ),
          if (query.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: AppTokens.space8),
              child: FilterChipRow(
                labels: groupLabels,
                selectedIndex: _groupIndex,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.gutter,
                ),
                fadeEdges: false,
                onSelected: (index) => setState(() => _groupIndex = index),
              ),
            ),
          Expanded(child: _buildList(query, groups)),
          if (_manualOpen)
            Container(
              padding: const EdgeInsets.fromLTRB(
                AppTokens.gutter,
                AppTokens.space12,
                AppTokens.gutter,
                AppTokens.space12,
              ),
              decoration: BoxDecoration(
                color: colors.paperRaised,
                border: Border(top: BorderSide(color: colors.rule)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppTextField(
                    label: 'Area name',
                    controller: _manual,
                    maxLength: Validators.maxAreaLength,
                    error: _manualError,
                    helper: 'Type the locality name as you know it',
                    textInputAction: TextInputAction.done,
                    onChanged: (_) {
                      if (_manualError != null) {
                        setState(() => _manualError = null);
                      }
                    },
                  ),
                  const SizedBox(height: AppTokens.space12),
                  Row(
                    children: [
                      Expanded(
                        child: SecondaryButton(
                          label: 'Cancel',
                          onPressed: () => setState(() {
                            _manualOpen = false;
                            _manualError = null;
                          }),
                        ),
                      ),
                      const SizedBox(width: AppTokens.space12),
                      Expanded(
                        child: PrimaryButton(
                          label: 'Use this area',
                          onPressed: _submitManual,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            )
          else
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppTokens.gutter,
                  AppTokens.space8,
                  AppTokens.gutter,
                  AppTokens.space12,
                ),
                child: OutlinedButton.icon(
                  onPressed: () => setState(() => _manualOpen = true),
                  icon: const Icon(Icons.add_location_alt_outlined, size: 20),
                  label: const Text("Can't find your area? Add it manually"),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildList(String query, List<AreaGroup> groups) {
    final children = <Widget>[];
    if (query.isNotEmpty) {
      final results = Areas.search(query);
      for (final entry in results) {
        final group = Areas.groupFor(entry.name);
        children.add(_optionTile(entry, caption: group?.label));
      }
      final existsExact = results.any(
        (entry) => normalizeArea(entry.name) == normalizeArea(query),
      );
      if (results.isEmpty) {
        children.add(_emptyResults(query));
      } else if (!existsExact) {
        children.add(_useCustomTile(query));
      }
    } else {
      if (widget.allowAll) {
        children.add(
          ListTile(
            leading: Icon(Icons.public, color: _colors(context).inkSoft),
            title: Text(
              'All areas',
              style: AppTypography.bodyStrong.copyWith(
                color: widget.initial == null
                    ? _colors(context).moss
                    : _colors(context).ink,
              ),
            ),
            onTap: () => Navigator.of(context).pop(''),
          ),
        );
      }
      if (_recentAreas.isNotEmpty && _groupIndex == 0) {
        children.add(_header('RECENT'));
        for (final name in _recentAreas) {
          children.add(_optionTile(AreaEntry(name)));
        }
      }
      for (var gi = 0; gi < groups.length; gi++) {
        if (_groupIndex != 0 && _groupIndex != gi + 1) continue;
        final group = groups[gi];
        children.add(_header(group.label.toUpperCase(), hint: group.hint));
        for (final entry in group.areas) {
          children.add(_optionTile(entry));
        }
      }
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.space8,
        0,
        AppTokens.space8,
        AppTokens.space24,
      ),
      children: children,
    );
  }

  Widget _header(String text, {String? hint}) {
    final colors = _colors(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.space8,
        AppTokens.space16,
        AppTokens.space8,
        AppTokens.space4,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            text,
            style: AppTypography.label.copyWith(color: colors.moss),
          ),
          if (hint != null) ...[
            const SizedBox(height: 2),
            Text(
              hint,
              style: AppTypography.caption.copyWith(color: colors.inkMuted),
            ),
          ],
        ],
      ),
    );
  }

  Widget _emptyResults(String query) {
    final colors = _colors(context);
    return Padding(
      padding: const EdgeInsets.all(AppTokens.space24),
      child: Column(
        children: [
          Icon(Icons.travel_explore, size: 32, color: colors.inkMuted),
          const SizedBox(height: AppTokens.space12),
          Text(
            'No matching area for "$query"',
            textAlign: TextAlign.center,
            style: AppTypography.bodyStrong.copyWith(color: colors.ink),
          ),
          const SizedBox(height: AppTokens.space4),
          Text(
            'You can add it manually below.',
            textAlign: TextAlign.center,
            style: AppTypography.caption.copyWith(color: colors.inkMuted),
          ),
          const SizedBox(height: AppTokens.space8),
          _useCustomTile(query),
        ],
      ),
    );
  }

  Widget _useCustomTile(String query) {
    final colors = _colors(context);
    return ListTile(
      leading: Icon(Icons.add_location_alt_outlined, color: colors.moss),
      title: Text(
        'Use "$query"',
        style: AppTypography.bodyStrong.copyWith(color: colors.moss),
      ),
      subtitle: const Text('Add this locality as typed'),
      onTap: () {
        final value = query.trim();
        if (value.length >= 2 && value.length <= 64) _choose(value);
      },
    );
  }
}

class SlotPicker extends StatelessWidget {
  const SlotPicker({
    super.key,
    required this.date,
    required this.slot,
    required this.onChanged,
  });

  final DateTime? date;
  final PickupSlot? slot;
  final void Function(DateTime, PickupSlot) onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    final today = DateUtils.dateOnly(DateTime.now());
    final dates = [for (var i = 0; i <= 14; i++) today.add(Duration(days: i))];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Pickup date',
            style: AppTypography.label.copyWith(color: colors.inkSoft)),
        const SizedBox(height: AppTokens.space8),
        SizedBox(
          height: MediaQuery.textScalerOf(context).scale(44).clamp(44, 60),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: dates.length,
            separatorBuilder: (_, __) =>
                const SizedBox(width: AppTokens.space8),
            itemBuilder: (context, index) {
              final day = dates[index];
              final selected = date != null && DateUtils.isSameDay(date, day);
              return _DayPill(
                label: index == 0 ? 'Today' : DateFormat('EEE d').format(day),
                selected: selected,
                onTap: () => onChanged(day, slot ?? Slots.all.first),
              );
            },
          ),
        ),
        const SizedBox(height: AppTokens.space16),
        Text('Time slot',
            style: AppTypography.label.copyWith(color: colors.inkSoft)),
        const SizedBox(height: AppTokens.space8),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < Slots.all.length; i++) ...[
                if (i > 0) const SizedBox(width: AppTokens.space8),
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final option = Slots.all[i];
                      final range = option.label
                          .replaceFirst(option.shortLabel, '')
                          .replaceFirst(RegExp(r'^[\s—–-]+'), '')
                          .trim();
                      return SelectableCard(
                        selected: slot?.wire == option.wire,
                        onTap: () => onChanged(date ?? today, option),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              option.shortLabel,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodyStrong.copyWith(
                                color: colors.ink,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              range,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              style: AppTypography.caption.copyWith(
                                color: colors.inkSoft,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _DayPill extends StatelessWidget {
  const _DayPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.moss : colors.paperRaised,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? colors.moss : colors.ruleStrong),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            AppHaptics.tap();
            onTap();
          },
          child: Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: AppTokens.space16),
            child: Text(
              label,
              style: AppTypography.bodyStrong.copyWith(
                color: selected ? colors.onForest : colors.inkSoft,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PriceTag extends StatelessWidget {
  const PriceTag({super.key, required this.pricePerKgPaisa});

  final int pricePerKgPaisa;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: Money.format(pricePerKgPaisa),
            style: AppTypography.money.copyWith(color: colors.ink),
          ),
          TextSpan(
            text: '/kg',
            style: AppTypography.caption.copyWith(color: colors.inkMuted),
          ),
        ],
      ),
    );
  }
}

class InfoNote extends StatelessWidget {
  const InfoNote({
    super.key,
    required this.text,
    this.icon = Icons.info_outline,
  });

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    return Container(
      padding: const EdgeInsets.all(AppTokens.space12),
      decoration: BoxDecoration(
        color: colors.ochreSoft,
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        border: Border(left: BorderSide(color: colors.ochre, width: 2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: colors.ochreInk),
          const SizedBox(width: AppTokens.space8),
          Expanded(
            child: Text(
              text,
              style: AppTypography.body.copyWith(color: colors.ink),
            ),
          ),
        ],
      ),
    );
  }
}

enum BannerTone { info, success, warning, error }

/// Shared inline message banner with a live region for screen readers.
class StatusBanner extends StatelessWidget {
  const StatusBanner({
    super.key,
    required this.message,
    this.title,
    this.tone = BannerTone.info,
    this.actionLabel,
    this.onAction,
    this.icon,
  });

  final String message;
  final String? title;
  final BannerTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    final (accent, soft, defaultIcon) = switch (tone) {
      BannerTone.info => (colors.teal, colors.tealSoft, Icons.info_outline),
      BannerTone.success => (
          colors.moss,
          colors.mossSoft,
          Icons.check_circle_outline
        ),
      BannerTone.warning => (
          colors.ochreInk,
          colors.ochreSoft,
          Icons.warning_amber_outlined
        ),
      BannerTone.error => (colors.rust, colors.rustSoft, Icons.error_outline),
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppTokens.space12),
        decoration: BoxDecoration(
          color: soft,
          borderRadius: BorderRadius.circular(AppTokens.radiusSm),
          border: Border(left: BorderSide(color: accent, width: 3)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon ?? defaultIcon, size: 20, color: accent),
            const SizedBox(width: AppTokens.space8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title != null) ...[
                    Text(
                      title!,
                      style:
                          AppTypography.bodyStrong.copyWith(color: colors.ink),
                    ),
                    const SizedBox(height: AppTokens.space4),
                  ],
                  Text(
                    message,
                    style: AppTypography.body.copyWith(
                      color: tone == BannerTone.info ? colors.ink : accent,
                    ),
                  ),
                  if (actionLabel != null && onAction != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: onAction,
                        style: TextButton.styleFrom(
                          foregroundColor: accent,
                          minimumSize: const Size(48, 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTokens.space8,
                          ),
                          textStyle: AppTypography.bodyStrong,
                        ),
                        child: Text(actionLabel!),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Generic segmented control used for theme choice, filters and unit toggles.
class SegmentedControl<T> extends StatelessWidget {
  const SegmentedControl({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    this.dense = false,
    this.semanticLabel,
  });

  final T value;
  final List<({T value, String label})> options;
  final ValueChanged<T> onChanged;
  final bool dense;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    final children = <Widget>[
      for (var i = 0; i < options.length; i++) ...[
        if (i > 0) const SizedBox(width: AppTokens.space4),
        Expanded(
          child: _Segment<T>(
            option: options[i],
            selected: options[i].value == value,
            dense: dense,
            onTap: () {
              AppHaptics.tap();
              onChanged(options[i].value);
            },
          ),
        ),
      ],
    ];
    final row = Row(mainAxisSize: MainAxisSize.min, children: children);
    return Semantics(
      label: semanticLabel,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: colors.kraft,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          border: Border.all(color: colors.rule),
        ),
        child: dense ? row : SizedBox(width: double.infinity, child: row),
      ),
    );
  }
}

class _Segment<T> extends StatelessWidget {
  const _Segment({
    required this.option,
    required this.selected,
    required this.dense,
    required this.onTap,
  });

  final ({T value, String label}) option;
  final bool selected;
  final bool dense;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    return Semantics(
      button: true,
      selected: selected,
      label: option.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        child: AnimatedContainer(
          duration: motionDuration(context, AppTokens.durationFast),
          curve: AppTokens.curveEnter,
          constraints: BoxConstraints(minHeight: dense ? 36 : 44),
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(
            horizontal: dense ? AppTokens.space8 : AppTokens.space8,
            vertical: dense ? AppTokens.space4 : AppTokens.space8,
          ),
          decoration: BoxDecoration(
            color: selected ? colors.moss : Colors.transparent,
            borderRadius: BorderRadius.circular(AppTokens.radiusSm),
            boxShadow: selected ? colors.hardShadow : const [],
          ),
          child: Text(
            option.label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: (dense ? AppTypography.caption : AppTypography.bodyStrong)
                .copyWith(
              color: selected ? colors.onForest : colors.inkSoft,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}

/// Equal-width selectable card used for role choices, time slots and similar
/// single-choice groups. Selected state matches the segmented control.
class SelectableCard extends StatelessWidget {
  const SelectableCard({
    super.key,
    required this.selected,
    required this.onTap,
    required this.child,
    this.center = true,
  });

  final bool selected;
  final VoidCallback? onTap;
  final Widget child;
  final bool center;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.mossSoft : colors.paperRaised,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          side: BorderSide(
            color: selected ? colors.moss : colors.ruleStrong,
            width: selected ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap == null
              ? null
              : () {
                  AppHaptics.tap();
                  onTap!();
                },
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: 64,
              minWidth: 48,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space12,
                vertical: AppTokens.space12,
              ),
              child: Align(
                alignment: center ? Alignment.center : Alignment.centerLeft,
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A lightweight skeleton placeholder. It fades in once and holds still so it
/// works with reduced motion and never blocks `pumpAndSettle` in tests.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.height = 14,
    this.widthFactor = 1,
    this.radius = AppTokens.radiusXs,
  });

  final double height;
  final double widthFactor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    return FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: widthFactor,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: colors.rule,
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }
}

class SkeletonCard extends StatelessWidget {
  const SkeletonCard({super.key, this.lines = 3});

  final int lines;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    return Container(
      padding: const EdgeInsets.all(AppTokens.space16),
      decoration: BoxDecoration(
        color: colors.paperRaised,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: colors.rule),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < lines; i++) ...[
            if (i > 0) const SizedBox(height: AppTokens.space8),
            SkeletonBox(widthFactor: i == 0 ? 0.55 : (i.isEven ? 0.9 : 0.75)),
          ],
        ],
      ),
    );
  }
}

/// The one card container used across the app: raised paper surface, hairline
/// border, 16-px radius and optional tap feedback.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(AppTokens.cardPad),
    this.color,
    this.borderColor,
    this.radius = AppTokens.radiusLg,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: borderColor ?? colors.rule),
    );
    return Material(
      color: color ?? colors.paperRaised,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? Padding(padding: padding, child: child)
          : InkWell(
              onTap: () {
                AppHaptics.tap();
                onTap!();
              },
              child: Padding(padding: padding, child: child),
            ),
    );
  }
}

/// Lays out action tiles in equal-width columns. Tiles in the same row are
/// stretched to the same height, and a partial last row is padded with empty
/// cells so no tile becomes an orphan.
class ActionGrid extends StatelessWidget {
  const ActionGrid({
    super.key,
    required this.children,
    this.columns = 2,
    this.spacing = AppTokens.space12,
  });

  final List<Widget> children;
  final int columns;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var start = 0; start < children.length; start += columns) {
      final cells = <Widget>[];
      for (var c = 0; c < columns; c++) {
        if (c > 0) cells.add(SizedBox(width: spacing));
        final index = start + c;
        cells.add(
          Expanded(
            child: index < children.length
                ? children[index]
                : const SizedBox.shrink(),
          ),
        );
      }
      if (rows.isNotEmpty) rows.add(SizedBox(height: spacing));
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: cells,
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}

/// Equal-sized quick-action tile: icon disc + label, optional count badge.
class ActionTile extends StatelessWidget {
  const ActionTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.primary = false,
    this.badge,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool primary;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    final foreground = primary ? colors.onForest : colors.ink;
    final discColor =
        primary ? colors.onForest.withValues(alpha: 0.16) : colors.mossSoft;
    final iconColor = primary ? colors.onForest : colors.moss;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: primary ? colors.moss : colors.paperRaised,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusLg),
          side: BorderSide(
            color: primary ? colors.moss : colors.rule,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            AppHaptics.tap();
            onTap();
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 96),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space12,
                vertical: AppTokens.space16,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: discColor,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(icon, size: 20, color: iconColor),
                      ),
                      if (badge != null)
                        Positioned(
                          right: -6,
                          top: -6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colors.rust,
                              borderRadius:
                                  BorderRadius.circular(AppTokens.radiusPill),
                              border: Border.all(
                                color:
                                    primary ? colors.moss : colors.paperRaised,
                                width: 1.5,
                              ),
                            ),
                            child: Text(
                              badge!,
                              style: AppTypography.caption.copyWith(
                                color: colors.isDark
                                    ? const Color(0xFF2A120C)
                                    : const Color(0xFFFFFFFF),
                                fontWeight: FontWeight.w600,
                                fontSize: 10,
                                height: 1.1,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.space8),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyStrong.copyWith(
                      color: foreground,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Horizontally scrollable single-select chips with the same selected state
/// as [SegmentedControl]. When the selection changes, the selected chip is
/// scrolled into view.
class FilterChipRow extends StatefulWidget {
  const FilterChipRow({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
    this.padding = EdgeInsets.zero,
    this.fadeEdges = true,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final EdgeInsetsGeometry padding;
  final bool fadeEdges;

  @override
  State<FilterChipRow> createState() => _FilterChipRowState();
}

class _FilterChipRowState extends State<FilterChipRow> {
  final _controller = ScrollController();
  final _keys = <int, GlobalKey>{};

  @override
  void didUpdateWidget(covariant FilterChipRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _revealSelected());
    }
  }

  void _revealSelected() {
    if (!mounted) return;
    final context = _keys[widget.selectedIndex]?.currentContext;
    if (context == null) return;
    Scrollable.ensureVisible(
      context,
      alignment: 0.5,
      duration: motionDuration(context, AppTokens.durationBase),
      curve: AppTokens.curveEnter,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final row = SingleChildScrollView(
      controller: _controller,
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      padding: widget.padding,
      child: Row(
        children: [
          for (var i = 0; i < widget.labels.length; i++) ...[
            if (i > 0) const SizedBox(width: AppTokens.space8),
            _FilterPill(
              key: _keys.putIfAbsent(i, GlobalKey.new),
              label: widget.labels[i],
              selected: i == widget.selectedIndex,
              onTap: () => widget.onSelected(i),
            ),
          ],
        ],
      ),
    );
    if (!widget.fadeEdges) return row;
    return ShaderMask(
      shaderCallback: (bounds) => LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          Colors.white,
          Colors.white,
          Colors.white.withValues(alpha: 0.0),
        ],
        stops: const [0, 0.94, 1],
      ).createShader(bounds),
      blendMode: BlendMode.dstIn,
      child: Padding(
        padding: const EdgeInsets.only(right: AppTokens.space16),
        child: row,
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected ? colors.moss : colors.paperRaised,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? colors.moss : colors.ruleStrong),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            AppHaptics.tap();
            onTap();
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40, minWidth: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space16,
                vertical: AppTokens.space8,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    style: AppTypography.bodyStrong.copyWith(
                      color: selected ? colors.onForest : colors.inkSoft,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Field-styled dropdown trigger. The value is supplied by the caller, which
/// makes it usable for pickers such as the area sheet as well as simple menus.
class AppDropdownField extends StatelessWidget {
  const AppDropdownField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.hint = 'Select',
    this.icon = Icons.expand_more,
    this.enabled = true,
    this.error,
  });

  final String label;
  final String? value;
  final VoidCallback? onTap;
  final String hint;
  final IconData icon;
  final bool enabled;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.label.copyWith(color: colors.inkSoft),
        ),
        const SizedBox(height: AppTokens.space4),
        Semantics(
          button: true,
          label: label,
          value: value ?? hint,
          child: InkWell(
            onTap: enabled ? onTap : null,
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            child: InputDecorator(
              isEmpty: value == null,
              decoration: InputDecoration(
                enabled: enabled,
                errorText: error,
                suffixIcon: Icon(
                  icon,
                  color: colors.inkSoft,
                  size: AppTokens.iconMd,
                ),
                suffixIconConstraints: const BoxConstraints(
                  minWidth: 44,
                  minHeight: 44,
                ),
              ),
              child: Text(
                value ?? hint,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.body.copyWith(
                  color: value == null ? colors.inkMuted : colors.ink,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// First letters of the first and last word, e.g. "Sajidullah Khan" -> SK.
String initialsFor(String fullName) {
  final parts = fullName
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) {
    final word = parts.first;
    return (word.length >= 2 ? word.substring(0, 2) : word).toUpperCase();
  }
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}

/// Circular profile picture with an initials fallback. Always occupies the
/// same circle in every state (loading, image, error, initials).
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.initials,
    this.url,
    this.size = 48,
    this.onTap,
    this.showCameraBadge = false,
    this.uploading = false,
    this.semanticLabel,
  });

  final String initials;
  final String? url;
  final double size;
  final VoidCallback? onTap;
  final bool showCameraBadge;
  final bool uploading;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    final letterStyle = AppTypography.title.copyWith(
      color: colors.moss,
      fontSize: size * 0.34,
      height: 1.0,
    );
    Widget fallback() => Container(
          width: size,
          height: size,
          color: colors.mossSoft,
          alignment: Alignment.center,
          child: Text(initials, style: letterStyle),
        );
    final image = url == null
        ? fallback()
        : Image.network(
            url!,
            width: size,
            height: size,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, __, ___) => fallback(),
            loadingBuilder: (context, child, progress) =>
                progress == null ? child : fallback(),
          );
    final circle = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: colors.rule, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: image,
    );
    final withBadge = Stack(
      clipBehavior: Clip.none,
      children: [
        circle,
        if (uploading)
          Positioned.fill(
            child: ClipOval(
              child: Container(
                color: colors.ink.withValues(alpha: 0.45),
                alignment: Alignment.center,
                child: SizedBox(
                  width: size * 0.3,
                  height: size * 0.3,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: colors.paperRaised,
                  ),
                ),
              ),
            ),
          ),
        if (showCameraBadge)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: size * 0.32,
              height: size * 0.32,
              decoration: BoxDecoration(
                color: colors.moss,
                shape: BoxShape.circle,
                border: Border.all(color: colors.paper, width: 2),
              ),
              child: Icon(
                Icons.camera_alt_outlined,
                size: size * 0.17,
                color: colors.onForest,
              ),
            ),
          ),
      ],
    );
    final content = onTap == null
        ? withBadge
        : InkWell(
            onTap: () {
              AppHaptics.tap();
              onTap!();
            },
            customBorder: const CircleBorder(),
            child: withBadge,
          );
    return Semantics(
      button: onTap != null,
      image: true,
      label: semanticLabel ?? 'Profile picture of $initials',
      child: content,
    );
  }
}

enum _BrandMode { emblem, hero, wordmark }

/// In-app brand marks built from the assets derived from `Logo - SmartKabari`.
///
/// - [BrandMark.emblem]: the rounded emblem tile (with the tile border, no
///   wordmark) - used as the mark on auth screens and the dev gallery.
/// - [BrandMark.hero]: the full logo with built-in wordmark and tagline.
/// - [BrandMark.wordmark]: emblem + "SmartKabari" in Fraunces + tagline.
class BrandMark extends StatelessWidget {
  const BrandMark.emblem({super.key, this.size = 96})
      : _mode = _BrandMode.emblem;

  const BrandMark.hero({super.key, this.size = 184}) : _mode = _BrandMode.hero;

  const BrandMark.wordmark({super.key, this.size = 72})
      : _mode = _BrandMode.wordmark;

  final double size;
  final _BrandMode _mode;

  static const emblemAsset = 'assets/brand/logo_emblem.png';
  static const fullAsset = 'assets/brand/logo_full.png';
  static const tagline = 'Turn your waste into value';

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    switch (_mode) {
      case _BrandMode.hero:
        return Image.asset(
          fullAsset,
          width: size,
          height: size,
          fit: BoxFit.contain,
          semanticLabel: 'SmartKabari logo — $tagline',
        );
      case _BrandMode.emblem:
        return Image.asset(
          emblemAsset,
          width: size,
          height: size,
          fit: BoxFit.contain,
          semanticLabel: 'SmartKabari logo',
        );
      case _BrandMode.wordmark:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              emblemAsset,
              width: size,
              height: size,
              fit: BoxFit.contain,
              semanticLabel: 'SmartKabari logo',
            ),
            const SizedBox(height: AppTokens.space8),
            Text(
              'SmartKabari',
              textAlign: TextAlign.center,
              style: AppTypography.h2.copyWith(
                color: colors.ink,
                fontSize: 24,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              tagline,
              textAlign: TextAlign.center,
              style: AppTypography.caption.copyWith(color: colors.inkMuted),
            ),
          ],
        );
    }
  }
}

/// Opens a modal bottom sheet styled as a ledger sheet.
Future<T?> showLedgerSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  final colors = _colors(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: colors.paperRaised,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppTokens.radiusXl),
      ),
    ),
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppTokens.space8),
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: colors.ruleStrong,
                borderRadius: BorderRadius.circular(AppTokens.radiusPill),
              ),
            ),
          ),
          Flexible(child: builder(sheetContext)),
        ],
      ),
    ),
  );
}

void showAppSnack(BuildContext context, String message,
    {bool isError = false}) {
  final colors = _colors(context);
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: isError ? colors.rust : colors.ink,
    ),
  );
}

Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool danger = false,
}) async {
  final colors = _colors(context);
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          style: TextButton.styleFrom(foregroundColor: colors.inkSoft),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          style: TextButton.styleFrom(
            foregroundColor: danger ? colors.rust : colors.moss,
          ),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}
