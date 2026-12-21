import 'package:flutter/material.dart';

import '../../../../core/formatting/money.dart';
import '../../../../core/formatting/weight.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../domain/models/booking_item.dart';

/// One booked material on the weigh screen.
///
/// - [WeightLine.new]: editable kg field (0–500 kg). Shows no money total;
///   the final amount comes only from the server.
/// - [WeightLine.recorded]: read-only actual grams and the line total stored
///   by the server.
class WeightLine extends StatelessWidget {
  const WeightLine({
    super.key,
    required this.item,
    required int this.grams,
    required ValueChanged<int> this.onChanged,
    this.onValidityChanged,
  });

  const WeightLine.recorded({super.key, required this.item})
      : grams = null,
        onChanged = null,
        onValidityChanged = null;

  final BookingItem item;
  final int? grams;
  final ValueChanged<int>? onChanged;
  final ValueChanged<bool>? onValidityChanged;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final onChanged = this.onChanged;

    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.rule)),
      ),
      padding: const EdgeInsets.symmetric(vertical: AppTokens.space12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppTokens.space8,
            runSpacing: AppTokens.space4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                item.materialName,
                style: AppTypography.bodyStrong.copyWith(color: colors.ink),
              ),
              PriceTag(pricePerKgPaisa: item.pricePerKgPaisa),
            ],
          ),
          const SizedBox(height: AppTokens.space4),
          Text(
            onChanged != null
                ? 'Estimated ${Weight.formatGrams(item.estimatedGrams)} — '
                    'adjust to actual weight'
                : 'Estimated ${Weight.formatGrams(item.estimatedGrams)}',
            style: AppTypography.caption.copyWith(
              color: onChanged != null ? colors.ochreInk : colors.inkMuted,
            ),
          ),
          const SizedBox(height: AppTokens.space8),
          if (onChanged != null)
            KgField(
              label: 'Actual weight of ${item.materialName}',
              grams: grams!,
              minGrams: 0,
              maxGrams: 500000,
              showUnitToggle: true,
              presetsGrams: const [0, 500, 1000, 5000, 10000],
              helper:
                  'Tap a preset or switch kg/g. Enter 0 if not handed over.',
              onChanged: onChanged,
              onValidityChanged: onValidityChanged,
            )
          else
            _Recorded(item: item, colors: colors),
        ],
      ),
    );
  }
}

class _Recorded extends StatelessWidget {
  const _Recorded({required this.item, required this.colors});

  final BookingItem item;
  final KraftColors colors;

  @override
  Widget build(BuildContext context) {
    final actual = item.actualGrams;
    final line = item.lineTotalPaisa;
    final actualText = actual == null ? '—' : Weight.formatGrams(actual);
    final lineText = line == null ? '—' : Money.format(line);

    return Semantics(
      label: '${item.materialName}: actual $actualText, line total $lineText',
      excludeSemantics: true,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: AppTokens.space8,
        runSpacing: AppTokens.space4,
        children: [
          Text(
            'Actual $actualText',
            style: AppTypography.body.copyWith(color: colors.inkSoft),
          ),
          Text(
            lineText,
            style: AppTypography.money.copyWith(color: colors.ink),
          ),
        ],
      ),
    );
  }
}
