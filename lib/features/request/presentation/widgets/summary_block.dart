import 'package:flutter/material.dart';

import '../../../../core/formatting/weight.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/widgets.dart';

class SummaryBlock extends StatelessWidget {
  const SummaryBlock({
    super.key,
    required this.itemCount,
    required this.totalGrams,
    required this.estimatePaisa,
    this.area,
    this.addressLine,
    this.pickupLabel,
    this.notes,
  });

  final int itemCount;
  final int totalGrams;
  final int estimatePaisa;
  final String? area;
  final String? addressLine;
  final String? pickupLabel;
  final String? notes;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;

    return Container(
      padding: const EdgeInsets.all(AppTokens.space12),
      decoration: BoxDecoration(
        color: colors.paperRaised,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: colors.rule),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SUMMARY',
            style: AppTypography.label.copyWith(color: colors.ochreInk),
          ),
          const SizedBox(height: AppTokens.space8),
          if (stacked) ...[
            _SummaryLine(label: 'Materials', value: '$itemCount'),
            _SummaryLine(
              label: 'Total weight',
              value: Weight.formatGrams(totalGrams),
            ),
          ] else ...[
            LedgerRow(label: 'Materials', value: '$itemCount'),
            LedgerRow(
              label: 'Total weight',
              value: Weight.formatGrams(totalGrams),
            ),
          ],
          if (!stacked) ...[
            if (pickupLabel != null)
              LedgerRow(label: 'Pickup', value: pickupLabel!),
            if (area != null) LedgerRow(label: 'Area', value: area!),
            if (addressLine != null)
              LedgerRow(label: 'Address', value: addressLine!),
            if (notes != null) LedgerRow(label: 'Notes', value: notes!),
          ] else ...[
            if (pickupLabel != null)
              _SummaryLine(label: 'Pickup', value: pickupLabel!),
            if (area != null) _SummaryLine(label: 'Area', value: area!),
            if (addressLine != null)
              _SummaryLine(label: 'Address', value: addressLine!),
            if (notes != null) _SummaryLine(label: 'Notes', value: notes!),
          ],
          const SizedBox(height: AppTokens.space12),
          Text(
            'Estimated value',
            style: AppTypography.caption.copyWith(color: colors.inkMuted),
          ),
          const SizedBox(height: AppTokens.space4),
          MoneyText(paisa: estimatePaisa, style: MoneyStyle.hero),
          const SizedBox(height: AppTokens.space12),
          const InfoNote(
            text:
                'The final amount is calculated from the weights recorded at pickup.',
          ),
        ],
      ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.rule)),
      ),
      padding: const EdgeInsets.symmetric(vertical: AppTokens.space8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.body.copyWith(color: colors.inkSoft),
          ),
          const SizedBox(height: AppTokens.space4),
          Text(
            value,
            style: AppTypography.bodyStrong.copyWith(color: colors.ink),
          ),
        ],
      ),
    );
  }
}
