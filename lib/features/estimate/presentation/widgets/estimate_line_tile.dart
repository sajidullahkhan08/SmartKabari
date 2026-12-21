import 'package:flutter/material.dart';

import '../../../../core/pricing/estimate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/widgets.dart';
import '../../application/estimate_controller.dart';

class EstimateLineTile extends StatelessWidget {
  const EstimateLineTile({
    super.key,
    required this.line,
    required this.onGramsChanged,
    required this.onRemove,
  });

  final EstimateLine line;
  final ValueChanged<int> onGramsChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final lineTotal = Pricing.lineTotalPaisa(
      line.grams,
      line.material.pricePerKgPaisa,
    );
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final totalLabel = Text(
      'Line total',
      style: AppTypography.body.copyWith(color: colors.inkSoft),
    );
    final totalValue = MoneyText(paisa: lineTotal);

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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      line.material.name,
                      style: AppTypography.title.copyWith(color: colors.ink),
                    ),
                    const SizedBox(height: AppTokens.space4),
                    PriceTag(
                      pricePerKgPaisa: line.material.pricePerKgPaisa,
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onRemove,
                icon: const Icon(Icons.close),
                tooltip: 'Remove ${line.material.name}',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                color: colors.inkSoft,
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space8),
          KgField(
            label: 'Weight',
            grams: line.grams,
            onChanged: onGramsChanged,
            showUnitToggle: true,
            presetsGrams: const [500, 1000, 5000, 10000],
            helper:
                'Weight is entered now; the final weight is recorded at pickup.',
          ),
          if (!line.isValid) ...[
            const SizedBox(height: AppTokens.space8),
            Text(
              'Enter a weight between 0.1 and 500 kg.',
              style: AppTypography.caption.copyWith(color: colors.rust),
            ),
          ],
          const SizedBox(height: AppTokens.space8),
          if (stacked) ...[
            totalLabel,
            const SizedBox(height: AppTokens.space4),
            totalValue,
          ] else
            Row(
              children: [
                Expanded(child: totalLabel),
                const SizedBox(width: AppTokens.space8),
                Flexible(child: totalValue),
              ],
            ),
        ],
      ),
    );
  }
}
