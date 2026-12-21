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
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;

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
        data: (material) => ListView(
          children: [
            Text(
              categoryLabel(material.category).toUpperCase(),
              style: AppTypography.label.copyWith(color: colors.ochreInk),
            ),
            const SizedBox(height: AppTokens.space8),
            Text(
              material.name,
              style: AppTypography.display.copyWith(color: colors.ink),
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
              'Reference price · updated ${relativePriceAge(material.updatedAt)}',
              style: AppTypography.caption.copyWith(color: colors.inkMuted),
            ),
            if (material.description != null &&
                material.description!.trim().isNotEmpty) ...[
              const SizedBox(height: AppTokens.space24),
              Text(
                material.description!.trim(),
                style: AppTypography.body.copyWith(color: colors.inkSoft),
              ),
            ],
            const SizedBox(height: AppTokens.space24),
            _PriceExample(material: material),
            const SizedBox(height: AppTokens.space16),
            _AcceptanceCard(material: material),
            const SizedBox(height: AppTokens.space24),
            const InfoNote(
              text:
                  'Final price is based on the weight recorded at pickup. This is a reference rate.',
            ),
            const SizedBox(height: AppTokens.space24),
            PrimaryButton(
              label: 'Estimate with this',
              onPressed: () => context.pop(material),
            ),
            const SizedBox(height: AppTokens.space8),
            SecondaryButton(
              label: 'Add to estimate',
              onPressed: () => context.pop(material),
            ),
          ],
        ),
      ),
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
            'PRICE EXAMPLE',
            style: AppTypography.label.copyWith(color: colors.ochreInk),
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
            'Example only — final amount uses the weight recorded at pickup.',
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
    if (material.category == 'paper') {
      return const ['Clean paper and notebooks', 'Dry paper bundles'];
    }
    if (name.contains('bottle') && material.category == 'plastic') {
      return const ['PET and plastic bottles', 'Rinsed and drained'];
    }
    if (material.category == 'plastic') {
      return const ['Clean hard plastic', 'Rinsed containers'];
    }
    if (material.category == 'metal') {
      return const ['Clean iron, steel and aluminium', 'Dry scrap metal'];
    }
    if (material.category == 'glass') {
      return const ['Whole bottles and jars', 'Rinsed glass'];
    }
    if (material.category == 'e_waste') {
      return const [
        'Wire, chargers and circuit boards',
        'Small appliances and parts'
      ];
    }
    return const ['Clean, dry material sorted by type'];
  }

  List<String> get _reject {
    final name = material.name.toLowerCase();
    if (name.contains('newspaper')) {
      return const ['Wet or oily paper', 'Tissues and food-soiled paper'];
    }
    if (material.category == 'paper') {
      return const [
        'Soiled, wet or laminated paper',
        'Waxed or food packaging'
      ];
    }
    if (material.category == 'plastic') {
      return const ['Oily or food-soiled containers', 'Mixed dirty plastic'];
    }
    if (material.category == 'metal') {
      return const [
        'Sealed gas cylinders',
        'Leaking or pressurised containers'
      ];
    }
    if (material.category == 'glass') {
      return const [
        'Loose sharp shards without a container',
        'Mirrors and window glass'
      ];
    }
    if (material.category == 'e_waste') {
      return const ['Leaking or swollen batteries', 'Large appliances'];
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
                Text(
                  title,
                  style: AppTypography.bodyStrong.copyWith(color: colors.ink),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.space4),
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: AppTokens.space4),
                child: Text(
                  '• $item',
                  style: AppTypography.body.copyWith(color: colors.inkSoft),
                ),
              ),
          ],
        );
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
            'WHAT WE ACCEPT',
            style: AppTypography.label.copyWith(color: colors.ochreInk),
          ),
          const SizedBox(height: AppTokens.space8),
          group('We accept', _accept, colors.moss, Icons.check_circle_outline),
          const SizedBox(height: AppTokens.space8),
          group("We don't accept", _reject, colors.rust, Icons.cancel_outlined),
        ],
      ),
    );
  }
}
