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
      child: Material(
        color: colors.paperRaised,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          side: BorderSide(color: colors.rule),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.all(AppTokens.space16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (isNew) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppTokens.space8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.ochreSoft,
                                  borderRadius: BorderRadius.circular(
                                    AppTokens.radiusSm,
                                  ),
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
                              const SizedBox(width: AppTokens.space8),
                            ],
                            Expanded(
                              child: Text(
                                '${job.area} · ${job.city}',
                                style: AppTypography.title
                                    .copyWith(color: colors.ink),
                              ),
                            ),
                            const SizedBox(width: AppTokens.space8),
                            MoneyText(paisa: job.estimatedTotalPaisa),
                          ],
                        ),
                        const SizedBox(height: AppTokens.space4),
                        Text(
                          pickup,
                          style: AppTypography.body
                              .copyWith(color: colors.inkSoft),
                        ),
                        const SizedBox(height: AppTokens.space4),
                        Text(
                          quantity,
                          style: AppTypography.caption
                              .copyWith(color: colors.inkMuted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppTokens.space12),
                  Text(
                    'View',
                    style: AppTypography.bodyStrong.copyWith(color: colors.ink),
                  ),
                  Icon(Icons.chevron_right, size: 24, color: colors.ink),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
