import 'package:flutter/material.dart' hide Material;

import '../../../../core/formatting/dates.dart';
import '../../../../core/formatting/money.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../domain/models/material.dart';
import 'category_meta.dart';

export 'category_meta.dart'
    show
        CategoryOption,
        categoryIcon,
        categoryLabel,
        categoryOptions,
        categorySafetyNote;

/// Short relative age such as `2 h ago`.
String relativePriceAge(DateTime updatedAt, {DateTime? now}) {
  final reference = (now ?? DateTime.now()).toUtc();
  final updated = updatedAt.toUtc();
  final diff = reference.difference(updated);
  if (diff.isNegative || diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) return '${diff.inHours} h ago';
  if (diff.inDays < 30) return '${diff.inDays} d ago';
  return Dates.formatDate(updatedAt);
}

/// Compact catalogue row: category icon disc, material name with category +
/// age caption, and a right-aligned monospaced price. At large text scales
/// the price drops under the caption so nothing clips.
class MaterialRow extends StatelessWidget {
  const MaterialRow({
    super.key,
    required this.material,
    required this.onTap,
    this.now,
  });

  final Material material;
  final VoidCallback onTap;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final category = categoryLabel(material.category);
    final age = relativePriceAge(material.updatedAt, now: now);
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final price = PriceTag(pricePerKgPaisa: material.pricePerKgPaisa);

    return Semantics(
      button: true,
      label:
          '${material.name}, $category, ${Money.format(material.pricePerKgPaisa)} per kg, updated $age',
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space12,
          vertical: 10,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colors.mossSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  categoryIcon(material.category),
                  size: 20,
                  color: colors.moss,
                ),
              ),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      material.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.title.copyWith(color: colors.ink),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$category \u00b7 updated $age',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        color: colors.inkMuted,
                      ),
                    ),
                    if (stacked) ...[
                      const SizedBox(height: AppTokens.space8),
                      price,
                    ],
                  ],
                ),
              ),
              if (!stacked) ...[
                const SizedBox(width: AppTokens.space8),
                price,
              ],
              const SizedBox(width: AppTokens.space4),
              Icon(Icons.chevron_right, color: colors.inkMuted),
            ],
          ),
        ),
      ),
    );
  }
}
