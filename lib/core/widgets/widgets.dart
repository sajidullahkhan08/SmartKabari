import 'dart:math' as math;

import 'package:flutter/material.dart';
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

enum MoneyStyle { hero, body, mono }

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
    this.padding = const EdgeInsets.all(16),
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
          SafeArea(child: Padding(padding: padding, child: child)),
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
  });

  final String kicker;
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                kicker.toUpperCase(),
                style: AppTypography.label.copyWith(color: colors.ochreInk),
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
            style: TextButton.styleFrom(foregroundColor: colors.ink),
            child: Text(actionLabel!),
          ),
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
                            color: i == index ? colors.ink : colors.inkSoft,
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
                            color: colors.ochre,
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
    final foreground = enabled
        ? (colors.isDark ? colors.paper : colors.paperRaised)
        : colors.inkMuted;
    final background = enabled ? colors.moss : colors.rule;

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
        onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
        onTap: enabled ? widget.onPressed : null,
        child: AnimatedContainer(
          duration: AppTokens.durationFast,
          curve: AppTokens.curveEnter,
          width: widget.expand ? double.infinity : null,
          constraints: const BoxConstraints(minHeight: 48),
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
            borderRadius: BorderRadius.circular(AppTokens.radiusSm),
            border: Border.all(color: colors.ink, width: 1),
            boxShadow:
                enabled && !_pressed ? const [AppTokens.hardShadow] : const [],
          ),
          child: Row(
            mainAxisAlignment: widget.expand
                ? MainAxisAlignment.center
                : MainAxisAlignment.start,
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
                Icon(widget.icon, size: 24, color: foreground),
                const SizedBox(width: AppTokens.space8),
              ],
              Flexible(
                child: Text(
                  widget.label,
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyStrong.copyWith(color: foreground),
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
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    final color = danger ? colors.rust : colors.ink;
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: onPressed,
          icon: icon == null ? null : Icon(icon, size: 20),
          label: Text(label),
          style: OutlinedButton.styleFrom(
            foregroundColor: color,
            disabledForegroundColor: colors.inkMuted,
            backgroundColor: colors.paperRaised,
            minimumSize: const Size.fromHeight(48),
            side: BorderSide(
              color: enabled ? color : colors.rule,
              width: 1.5,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTokens.radiusSm),
            ),
            textStyle: AppTypography.bodyStrong,
          ),
        ),
      ),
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
  });

  final String label;
  final int grams;
  final ValueChanged<int> onChanged;
  final int minGrams;
  final int maxGrams;

  @override
  State<KgField> createState() => _KgFieldState();
}

class _KgFieldState extends State<KgField> {
  late final TextEditingController _controller;
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _display(widget.grams));
  }

  String _display(int grams) {
    final value = grams / 1000;
    if (value == value.roundToDouble()) return value.toStringAsFixed(0);
    return value.toStringAsFixed(3).replaceFirst(RegExp(r'0+$'), '');
  }

  @override
  void didUpdateWidget(KgField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.grams != widget.grams && !_focus.hasFocus) {
      _controller.text = _display(widget.grams);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: AppTypography.label.copyWith(color: colors.inkSoft),
        ),
        const SizedBox(height: AppTokens.space4),
        Semantics(
          label: widget.label,
          child: TextField(
            controller: _controller,
            focusNode: _focus,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: AppTypography.money.copyWith(color: colors.ink),
            onChanged: (value) {
              final grams = Weight.parseKg(value);
              if (grams != null &&
                  grams >= widget.minGrams &&
                  grams <= widget.maxGrams) {
                widget.onChanged(grams);
              }
            },
            decoration: InputDecoration(
              suffixIcon: Padding(
                padding: const EdgeInsets.only(right: AppTokens.space12),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    'kg',
                    style: AppTypography.label.copyWith(color: colors.inkMuted),
                  ),
                ),
              ),
              helperText:
                  '${(widget.minGrams / 1000).toStringAsFixed(1)}-${(widget.maxGrams / 1000).toStringAsFixed(0)} kg',
            ),
          ),
        ),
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
  const StampChip({super.key, required this.status, this.compact = false});

  final BookingStatus status;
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
    };
    final icon = switch (status) {
      BookingStatus.requested => Icons.hourglass_empty,
      BookingStatus.accepted => Icons.how_to_reg,
      BookingStatus.inProgress => Icons.local_shipping_outlined,
      BookingStatus.weighed => Icons.scale_outlined,
      BookingStatus.completed => Icons.check_circle_outline,
      BookingStatus.cancelled => Icons.cancel_outlined,
    };
    final angle = switch (status) {
      BookingStatus.requested => -0.052,
      BookingStatus.accepted => -0.035,
      BookingStatus.inProgress => -0.017,
      BookingStatus.weighed => 0.0,
      BookingStatus.completed => 0.017,
      BookingStatus.cancelled => 0.035,
    };
    final text = status.wire.replaceAll('_', ' ').toUpperCase();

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
    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.rule)),
      ),
      padding: const EdgeInsets.symmetric(vertical: AppTokens.space8),
      child: Row(
        children: [
          if (leading != null) ...[
            leading!,
            const SizedBox(width: AppTokens.space8),
          ],
          Expanded(
            child: Text(
              label,
              style: (strong ? AppTypography.bodyStrong : AppTypography.body)
                  .copyWith(color: colors.inkSoft),
            ),
          ),
          const SizedBox(width: AppTokens.space8),
          Text(
            value,
            textAlign: TextAlign.right,
            style: (strong ? AppTypography.money : AppTypography.body).copyWith(
              color: colors.ink,
              fontWeight: strong ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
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
                      Dates.formatDate(timestamp!),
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
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: colors.kraft,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 24, color: colors.ink),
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
              SecondaryButton(label: actionLabel!, onPressed: onAction),
            ],
          ],
        ),
      ),
    );
  }
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.failure, required this.onRetry});

  final AppFailure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: EmptyState(
        icon: Icons.error_outline,
        title: 'Something needs another look',
        message: failure.message,
        actionLabel: 'Try again',
        onAction: onRetry,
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
    final colors = _colors(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.label.copyWith(color: colors.inkSoft)),
        const SizedBox(height: AppTokens.space4),
        Semantics(
          label: label,
          child: DropdownButtonFormField<String>(
            key: ValueKey(value),
            initialValue: value,
            items: [
              for (final area in Areas.all)
                DropdownMenuItem(value: area, child: Text(area)),
            ],
            onChanged: onChanged,
            style: AppTypography.body.copyWith(color: colors.ink),
          ),
        ),
      ],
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
        const SizedBox(height: AppTokens.space4),
        SizedBox(
          height: MediaQuery.textScalerOf(context).scale(48),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: dates.length,
            separatorBuilder: (_, __) =>
                const SizedBox(width: AppTokens.space8),
            itemBuilder: (context, index) {
              final day = dates[index];
              final selected = date != null && DateUtils.isSameDay(date, day);
              return ChoiceChip(
                label: Text(
                    index == 0 ? 'Today' : DateFormat('EEE d').format(day)),
                selected: selected,
                onSelected: (_) => onChanged(day, slot ?? Slots.all.first),
              );
            },
          ),
        ),
        const SizedBox(height: AppTokens.space16),
        Text('Time slot',
            style: AppTypography.label.copyWith(color: colors.inkSoft)),
        const SizedBox(height: AppTokens.space4),
        Wrap(
          spacing: AppTokens.space8,
          runSpacing: AppTokens.space8,
          children: [
            for (final option in Slots.all)
              ChoiceChip(
                label: Text(option.label),
                selected: slot?.wire == option.wire,
                onSelected: (_) => onChanged(date ?? today, option),
              ),
          ],
        ),
      ],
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
