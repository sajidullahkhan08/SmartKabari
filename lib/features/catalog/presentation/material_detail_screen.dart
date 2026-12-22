import 'package:flutter/material.dart' hide Material;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/error/app_failure.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../../core/formatting/money.dart';
import '../../../domain/models/material.dart';
import 'widgets/material_row.dart';

/// Loads one material for S07. Not part of the shared provider contract.
final materialDetailProvider =
    FutureProvider.autoDispose.family<Material, String>((ref, id) async {
  try {
    return await ref.watch(catalogRepositoryProvider).fetchMaterial(id);
  } on AppFailure catch (failure) {
    if (!failure.isRetryable) {
      throw AppFailure(
        code: failure.code,
        message: 'This material is no longer listed.',
        isRetryable: false,
      );
    }
    rethrow;
  } on StateError {
    throw const AppFailure(
      code: 'MATERIAL_NOT_FOUND',
      message: 'This material is no longer listed.',
      isRetryable: false,
    );
  } catch (_) {
    throw const AppFailure(
      code: 'MATERIAL',
      message: 'We could not load this material.',
      isRetryable: true,
    );
  }
});

class MaterialDetailScreen extends ConsumerWidget {
  const MaterialDetailScreen({super.key, required this.materialId});
  final String materialId;

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.catalog);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(materialDetailProvider(materialId));

    return PaperScaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back',
          onPressed: () => _back(context),
        ),
      ),
      child: detail.when(
        loading: () => const LoadingBlock(lines: 6),
        error: (error, _) {
          final failure = error is AppFailure
              ? error
              : const AppFailure(
                  code: 'MATERIAL',
                  message: 'We could not load this material.',
                  isRetryable: true,
                );
          return ErrorState(
            failure: failure,
            onRetry: failure.isRetryable
                ? () => ref.invalidate(materialDetailProvider(materialId))
                : null,
          );
        },
        data: (material) => _MaterialBody(
          material: material,
          onEstimate: () => context.pop(material),
        ),
      ),
    );
  }
}

class _MaterialBody extends StatelessWidget {
  const _MaterialBody({required this.material, required this.onEstimate});

  final Material material;
  final VoidCallback onEstimate;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final description = material.description?.trim();
    final safetyNote = categorySafetyNote(material.category);
    return ListView(
      padding: const EdgeInsets.only(top: AppTokens.space4, bottom: 32),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: colors.mossSoft,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      categoryIcon(material.category),
                      size: 24,
                      color: colors.moss,
                    ),
                  ),
                  const SizedBox(width: AppTokens.space12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          categoryLabel(material.category).toUpperCase(),
                          style:
                              AppTypography.label.copyWith(color: colors.moss),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          material.name,
                          style: AppTypography.h2.copyWith(color: colors.ink),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.space16),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: AppTokens.space4,
                children: [
                  MoneyText(
                    paisa: material.pricePerKgPaisa,
                    style: MoneyStyle.hero,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppTokens.space4),
                    child: Text(
                      '/kg',
                      style: AppTypography.bodyStrong
                          .copyWith(color: colors.inkSoft),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.space8),
              Text(
                'Reference price \u00b7 updated ${relativePriceAge(material.updatedAt)}',
                style: AppTypography.caption.copyWith(color: colors.inkMuted),
              ),
              if (description != null && description.isNotEmpty) ...[
                const SizedBox(height: AppTokens.space12),
                Text(
                  description,
                  style: AppTypography.body.copyWith(color: colors.inkSoft),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space16),
        _PriceExample(material: material),
        const SizedBox(height: AppTokens.space12),
        _AcceptanceCard(material: material),
        if (safetyNote != null) ...[
          const SizedBox(height: AppTokens.space12),
          InfoNote(
            text: safetyNote,
            icon: material.category == 'battery'
                ? Icons.warning_amber_outlined
                : Icons.info_outline,
          ),
        ],
        const SizedBox(height: AppTokens.space12),
        const InfoNote(
          text:
              'Final price is based on the weight recorded at pickup. This is a reference rate.',
        ),
        const SizedBox(height: AppTokens.space24),
        PrimaryButton(
          label: 'Estimate value',
          icon: Icons.calculate_outlined,
          expand: true,
          onPressed: onEstimate,
        ),
        const SizedBox(height: AppTokens.space12),
        SecondaryButton(
          label: 'Add to estimate',
          expand: true,
          onPressed: onEstimate,
        ),
      ],
    );
  }
}

class _PriceExample extends StatelessWidget {
  const _PriceExample({required this.material});
  final Material material;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final tenKgPaisa = material.pricePerKgPaisa * 10;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PRICE EXAMPLE',
            style: AppTypography.label.copyWith(color: colors.moss),
          ),
          const SizedBox(height: AppTokens.space8),
          Text(
            '1 kg = ${Money.format(material.pricePerKgPaisa)}',
            style: AppTypography.bodyStrong.copyWith(color: colors.ink),
          ),
          const SizedBox(height: AppTokens.space4),
          Text(
            '10 kg = ${Money.format(tenKgPaisa)}',
            style: AppTypography.body.copyWith(color: colors.inkSoft),
          ),
          const SizedBox(height: AppTokens.space4),
          Text(
            'Example only \u2014 final amount uses the weight recorded at pickup.',
            style: AppTypography.caption.copyWith(color: colors.inkMuted),
          ),
        ],
      ),
    );
  }
}

class _AcceptanceCard extends StatelessWidget {
  const _AcceptanceCard({required this.material});
  final Material material;

  List<String> get _accept {
    final name = material.name.toLowerCase();
    if (name.contains('newspaper')) {
      return const ['Clean newspapers and magazines', 'Dry paper bundles'];
    }
    if (name.contains('cardboard')) {
      return const ['Dry cardboard boxes', 'Flattened cartons'];
    }
    switch (material.category) {
      case 'paper':
        return const ['Clean paper and notebooks', 'Dry paper bundles'];
      case 'plastic':
        if (name.contains('bottle')) {
          return const ['PET and plastic bottles', 'Rinsed and drained'];
        }
        return const ['Clean hard plastic', 'Rinsed containers'];
      case 'metal':
        return const ['Clean iron, steel and aluminium', 'Dry scrap metal'];
      case 'glass':
        return const ['Whole bottles and jars', 'Rinsed glass'];
      case 'e_waste':
        return const [
          'Wire, chargers and circuit boards',
          'Small appliances and parts',
        ];
      case 'textile':
        return const [
          'Clean, dry clothes and fabric',
          'Bagged rags and textiles'
        ];
      case 'rubber':
        return const ['Whole tyres, tubes and mats', 'Clean, dry rubber'];
      case 'battery':
        return const [
          'Intact lead-acid, UPS and lithium-ion batteries',
          'Terminals taped, no leaks',
        ];
      case 'organic':
        return const [
          'Kitchen and garden waste',
          'Used cooking oil in a sealed container',
        ];
      case 'construction':
        return const ['Bricks, rubble and tiles', 'Clean, sorted offcuts'];
    }
    return const ['Clean, dry material sorted by type'];
  }

  List<String> get _reject {
    final name = material.name.toLowerCase();
    if (name.contains('newspaper')) {
      return const ['Wet or oily paper', 'Tissues and food-soiled paper'];
    }
    switch (material.category) {
      case 'paper':
        return const [
          'Soiled, wet or laminated paper',
          'Waxed or food packaging',
        ];
      case 'plastic':
        return const ['Oily or food-soiled containers', 'Mixed dirty plastic'];
      case 'metal':
        return const [
          'Sealed gas cylinders',
          'Leaking or pressurised containers',
        ];
      case 'glass':
        return const [
          'Loose sharp shards without a container',
          'Mirrors and window glass',
        ];
      case 'e_waste':
        return const ['Leaking or swollen batteries', 'Large appliances'];
      case 'textile':
        return const ['Wet, oily or mouldy fabric', 'Mixed non-textile waste'];
      case 'rubber':
        return const [
          'Oil-soaked or burnt rubber',
          'Mixed with plastic or wood'
        ];
      case 'battery':
        return const [
          'Swollen, punctured or leaking batteries',
          'Loose wet-cell acid',
        ];
      case 'organic':
        return const ['Plastic or mixed rubbish', 'Toxic or chemical waste'];
      case 'construction':
        return const ['Asbestos or insulation', 'Mixed debris with plastic'];
    }
    return const ['Soiled, mixed or hazardous items'];
  }

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    Widget group(
            String title, List<String> items, Color accent, IconData icon) =>
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: accent),
                const SizedBox(width: AppTokens.space4),
                Expanded(
                  child: Text(
                    title,
                    style: AppTypography.bodyStrong.copyWith(color: colors.ink),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.space4),
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: AppTokens.space4),
                child: Text(
                  '\u2022 $item',
                  style: AppTypography.body.copyWith(color: colors.inkSoft),
                ),
              ),
          ],
        );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'WHAT WE ACCEPT',
            style: AppTypography.label.copyWith(color: colors.moss),
          ),
          const SizedBox(height: AppTokens.space8),
          group('We accept', _accept, colors.moss, Icons.check_circle_outline),
          const SizedBox(height: AppTokens.space8),
          group(
            "We don't accept",
            _reject,
            colors.rust,
            Icons.cancel_outlined,
          ),
        ],
      ),
    );
  }
}
