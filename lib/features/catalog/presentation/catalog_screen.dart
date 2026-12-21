import 'package:flutter/material.dart' hide Material;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_failure.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/inputs/booking_item_input.dart';
import '../../../domain/models/material.dart';
import '../application/catalog_controller.dart';
import 'widgets/category_chips.dart';
import 'widgets/material_row.dart';

class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({super.key});

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

enum CatalogSort {
  listed('Listed order'),
  name('Name (A–Z)'),
  price('Price: high to low'),
  updated('Recently updated');

  const CatalogSort(this.label);
  final String label;
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  String? _category;
  CatalogSort _sort = CatalogSort.listed;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Material> _filter(List<Material> materials) {
    final query = _query.trim().toLowerCase();
    final result = materials.where((material) {
      final matchesCategory = _category == null ||
          material.category.toLowerCase() == _category!.toLowerCase();
      final matchesQuery = query.isEmpty ||
          material.name.toLowerCase().contains(query) ||
          material.slug.toLowerCase().contains(query);
      return matchesCategory && matchesQuery;
    }).toList();
    switch (_sort) {
      case CatalogSort.listed:
        break;
      case CatalogSort.name:
        result.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
      case CatalogSort.price:
        result.sort((a, b) => b.pricePerKgPaisa.compareTo(a.pricePerKgPaisa));
      case CatalogSort.updated:
        result.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    }
    return result;
  }

  Future<void> _refresh() =>
      ref.read(catalogControllerProvider.notifier).refresh();

  Future<void> _openMaterial(Material material) async {
    final picked =
        await context.push<Material>(AppRoutes.materialDetail(material.id));
    if (picked != null && mounted) {
      context.push(
        AppRoutes.estimate,
        extra: [BookingItemInput(materialId: picked.id, grams: 1000)],
      );
    }
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _query = '');
  }

  String _categoryName(String? wire) =>
      categoryOptions.firstWhere((option) => option.value == wire).label;

  @override
  Widget build(BuildContext context) {
    final materials = ref.watch(catalogControllerProvider);

    return PaperScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            kicker: 'REFERENCE PRICES',
            title: 'Materials',
          ),
          const SizedBox(height: AppTokens.space12),
          AppTextField(
            label: 'Search',
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value),
            textInputAction: TextInputAction.search,
          ),
          const SizedBox(height: AppTokens.space12),
          CategoryChips(
            selected: _category,
            onSelected: (value) => setState(() => _category = value),
          ),
          const SizedBox(height: AppTokens.space8),
          Wrap(
            spacing: AppTokens.space12,
            runSpacing: AppTokens.space4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Sort',
                    style: AppTypography.caption.copyWith(
                      color: (Theme.of(context).extension<KraftColors>() ??
                              KraftColors.light)
                          .inkSoft,
                    ),
                  ),
                  const SizedBox(width: AppTokens.space8),
                  DropdownButton<CatalogSort>(
                    value: _sort,
                    isDense: true,
                    underline: const SizedBox.shrink(),
                    style: AppTypography.body.copyWith(
                      color: (Theme.of(context).extension<KraftColors>() ??
                              KraftColors.light)
                          .ink,
                    ),
                    items: [
                      for (final sort in CatalogSort.values)
                        DropdownMenuItem(value: sort, child: Text(sort.label)),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _sort = value);
                    },
                  ),
                ],
              ),
              if (materials.valueOrNull case final loaded?
                  when loaded.isNotEmpty)
                Text(
                  'Price list refreshed ${relativePriceAge(loaded.map((m) => m.updatedAt).reduce((a, b) => a.isAfter(b) ? a : b))}',
                  style: AppTypography.caption.copyWith(
                    color: (Theme.of(context).extension<KraftColors>() ??
                            KraftColors.light)
                        .inkMuted,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          Expanded(
            child: materials.when(
              loading: () => const _CatalogSkeleton(),
              error: (error, _) => ErrorState(
                failure: error is AppFailure
                    ? error
                    : const AppFailure(
                        code: 'CATALOG',
                        message: 'We could not load the reference prices.',
                        isRetryable: true,
                      ),
                onRetry: () => ref.invalidate(catalogControllerProvider),
              ),
              data: (all) {
                final shown = _filter(all);
                if (shown.isEmpty) {
                  if (all.isEmpty) {
                    return RefreshIndicator(
                      onRefresh: _refresh,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: const [
                          SizedBox(
                            height: 320,
                            child: EmptyState(
                              icon: Icons.sell_outlined,
                              title: 'No materials listed yet',
                              message:
                                  'Reference rates will appear here once they are published.',
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  final trimmed = _query.trim();
                  final bySearch = trimmed.isNotEmpty;
                  return EmptyState(
                    icon: Icons.search,
                    title: bySearch
                        ? 'Nothing matches "$trimmed"'
                        : 'No ${_categoryName(_category)} materials listed',
                    message: 'Try a broader word, or clear the search.',
                    actionLabel: bySearch ? 'Clear search' : 'Show all',
                    onAction: bySearch
                        ? _clearSearch
                        : () => setState(() => _category = null),
                  );
                }
                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: AppTokens.space24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var index = 0; index < shown.length; index++) ...[
                          if (index > 0)
                            const SizedBox(height: AppTokens.space8),
                          MaterialRow(
                            material: shown[index],
                            onTap: () => _openMaterial(shown[index]),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CatalogSkeleton extends StatelessWidget {
  const _CatalogSkeleton();

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 6,
      separatorBuilder: (_, __) => const SizedBox(height: AppTokens.space8),
      itemBuilder: (_, __) => Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.all(AppTokens.space12),
        decoration: BoxDecoration(
          color: colors.paperRaised,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          border: Border.all(color: colors.rule),
        ),
        child: const LoadingBlock(lines: 2),
      ),
    );
  }
}
