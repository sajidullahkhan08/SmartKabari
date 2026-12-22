import 'package:flutter/material.dart';

import '../../../../core/formatting/dates.dart';
import '../../../../core/formatting/money.dart';
import '../../../../core/formatting/weight.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../domain/models/open_job.dart';

/// A card for one open pickup. It renders only [OpenJob] fields: area, city,
/// estimate, date/slot and quantity. Never customer identity or address.
class JobCard extends StatelessWidget {
  const JobCard({
    super.key,
    required this.job,
    required this.onTap,
    this.isNew = false,
  });

  final OpenJob job;
  final VoidCallback onTap;
  final bool isNew;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final pickup = Dates.formatPickup(job.pickupDate, job.slot);
    final quantity =
        '${job.itemCount} materials · ${Weight.formatGrams(job.totalGrams)}';

    return Semantics(
      button: true,
      label:
          '${isNew ? 'New. ' : ''}Open pickup in ${job.area}, ${job.city}. $pickup. $quantity. '
          'Estimate ${Money.format(job.estimatedTotalPaisa)}.',
      excludeSemantics: true,
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.all(AppTokens.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isNew) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.space8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: colors.ochreSoft,
                    borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                    border: Border.all(color: colors.ochre),
                  ),
                  child: Text(
                    'NEW',
                    style: AppTypography.label.copyWith(
                      color: colors.ochreInk,
                      fontSize: 10,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.space8),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${job.area} · ${job.city}',
                        style: AppTypography.title.copyWith(color: colors.ink),
                      ),
                      const SizedBox(height: AppTokens.space4),
                      Text(
                        pickup,
                        style: AppTypography.body.copyWith(
                          color: colors.inkSoft,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppTokens.space8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    MoneyText(paisa: job.estimatedTotalPaisa),
                    const SizedBox(height: 2),
                    Text(
                      'Estimate',
                      style: AppTypography.caption.copyWith(
                        color: colors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppTokens.space12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    quantity,
                    style: AppTypography.caption.copyWith(
                      color: colors.inkMuted,
                    ),
                  ),
                ),
                const SizedBox(width: AppTokens.space8),
                Text(
                  'View',
                  style: AppTypography.bodyStrong.copyWith(color: colors.ink),
                ),
                Icon(Icons.chevron_right, size: 22, color: colors.ink),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
