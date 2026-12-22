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
          material.slug.toLowerCase().contains(query) ||
          categoryLabel(material.category).toLowerCase().contains(query) ||
          (material.description?.toLowerCase().contains(query) ?? false);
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

  Future<void> _openSortSheet() async {
    final picked = await showLedgerSheet<CatalogSort>(
      context: context,
      builder: (_) => _SortSheet(selected: _sort),
    );
    if (picked != null && mounted) {
      setState(() => _sort = picked);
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
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final materials = ref.watch(catalogControllerProvider);

    return PaperScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PageHeader(
            kicker: 'CATALOGUE',
            title: 'Scrap rates',
            subtitle: 'Islamabad \u00b7 per kg',
            bottomGap: AppTokens.space16,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: AppTextField(
                  label: 'Search',
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value),
                  textInputAction: TextInputAction.search,
                  suffix: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: _clearSearch,
                          icon: Icon(Icons.close, color: colors.inkSoft),
                        ),
                ),
              ),
              const SizedBox(width: AppTokens.space8),
              Tooltip(
                message: 'Sort by',
                child: InkWell(
                  onTap: _openSortSheet,
                  borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  child: Container(
                    width: AppTokens.controlMd,
                    height: AppTokens.controlMd,
                    decoration: BoxDecoration(
                      color: colors.paperRaised,
                      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      border: Border.all(color: colors.ruleStrong),
                    ),
                    child: Icon(Icons.swap_vert, color: colors.ink),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          CategoryChips(
            selected: _category,
            onSelected: (value) => setState(() => _category = value),
          ),
          if (categorySafetyNote(_category ?? '') case final note?) ...[
            const SizedBox(height: AppTokens.space12),
            InfoNote(
              text: note,
              icon: _category == 'battery'
                  ? Icons.warning_amber_outlined
                  : Icons.info_outline,
            ),
          ],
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
              data: (all) => _buildLoaded(context, all),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoaded(BuildContext context, List<Material> all) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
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
    final shown = _filter(all);
    if (shown.isEmpty) {
      final trimmed = _query.trim();
      final bySearch = trimmed.isNotEmpty;
      return EmptyState(
        icon: Icons.search,
        title: bySearch
            ? 'Nothing matches "$trimmed"'
            : 'No ${_categoryName(_category)} materials listed',
        message: 'Try a broader word, or clear the search.',
        actionLabel: bySearch ? 'Clear search' : 'Show all',
        onAction:
            bySearch ? _clearSearch : () => setState(() => _category = null),
      );
    }

    final latest = all
        .map((material) => material.updatedAt)
        .reduce((a, b) => a.isAfter(b) ? a : b);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(Icons.schedule, size: 14, color: colors.inkMuted),
            const SizedBox(width: AppTokens.space4),
            Expanded(
              child: Text(
                'Rates updated ${relativePriceAge(latest)}',
                style: AppTypography.caption.copyWith(color: colors.inkMuted),
              ),
            ),
            TextButton.icon(
              onPressed: _openSortSheet,
              icon: const Icon(Icons.swap_vert, size: 18),
              label: Text(_sort.label),
              style: TextButton.styleFrom(
                foregroundColor: colors.inkSoft,
                minimumSize: const Size(48, 40),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.space8,
                ),
                textStyle: AppTypography.caption.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        Text(
          '${shown.length} ${shown.length == 1 ? 'material' : 'materials'}',
          style: AppTypography.caption.copyWith(color: colors.inkMuted),
        ),
        const SizedBox(height: AppTokens.space8),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: AppTokens.space24),
              child: _MaterialList(
                shown: shown,
                groupByCategory: _category == null &&
                    _sort == CatalogSort.listed &&
                    _query.trim().isEmpty,
                onTap: _openMaterial,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MaterialList extends StatelessWidget {
  const _MaterialList({
    required this.shown,
    required this.groupByCategory,
    required this.onTap,
  });

  final List<Material> shown;
  final bool groupByCategory;
  final ValueChanged<Material> onTap;

  @override
  Widget build(BuildContext context) {
    if (!groupByCategory) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < shown.length; i++) ...[
            if (i > 0) const SizedBox(height: AppTokens.space8),
            MaterialRow(material: shown[i], onTap: () => onTap(shown[i])),
          ],
        ],
      );
    }
    final known = {
      for (final option in categoryOptions)
        if (option.value != null) option.value!,
    };
    final sections = <({String label, List<Material> items})>[];
    for (final option in categoryOptions) {
      final value = option.value;
      if (value == null) continue;
      final items =
          shown.where((material) => material.category == value).toList();
      if (items.isNotEmpty) sections.add((label: option.label, items: items));
    }
    final other =
        shown.where((material) => !known.contains(material.category)).toList();
    if (other.isNotEmpty) sections.add((label: 'Other', items: other));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var s = 0; s < sections.length; s++) ...[
          if (s > 0) const SizedBox(height: AppTokens.space20),
          _CategoryHeader(
            label: sections[s].label,
            count: sections[s].items.length,
          ),
          const SizedBox(height: AppTokens.space8),
          for (var i = 0; i < sections[s].items.length; i++) ...[
            if (i > 0) const SizedBox(height: AppTokens.space8),
            MaterialRow(
              material: sections[s].items[i],
              onTap: () => onTap(sections[s].items[i]),
            ),
          ],
        ],
      ],
    );
  }
}

class _CategoryHeader extends StatelessWidget {
  const _CategoryHeader({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            label.toUpperCase(),
            style: AppTypography.label.copyWith(
              color: colors.moss,
              fontSize: 11,
              letterSpacing: 1.1,
            ),
          ),
        ),
        Text(
          '$count',
          style: AppTypography.caption.copyWith(color: colors.inkMuted),
        ),
      ],
    );
  }
}

class _SortSheet extends StatelessWidget {
  const _SortSheet({required this.selected});

  final CatalogSort selected;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppTokens.gutter,
          AppTokens.space12,
          AppTokens.gutter,
          AppTokens.space16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'SORT BY',
              style: AppTypography.label.copyWith(color: colors.moss),
            ),
            const SizedBox(height: AppTokens.space8),
            for (final sort in CatalogSort.values)
              Semantics(
                button: true,
                selected: sort == selected,
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    sort.label,
                    style: AppTypography.bodyStrong.copyWith(
                      color: sort == selected ? colors.moss : colors.ink,
                    ),
                  ),
                  trailing: sort == selected
                      ? Icon(Icons.check_circle, color: colors.moss, size: 20)
                      : null,
                  onTap: () {
                    AppHaptics.tap();
                    Navigator.of(context).pop(sort);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CatalogSkeleton extends StatelessWidget {
  const _CatalogSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 6,
      separatorBuilder: (_, __) => const SizedBox(height: AppTokens.space8),
      itemBuilder: (_, __) => const SizedBox(
        height: 72,
        child: SkeletonCard(lines: 2),
      ),
    );
  }
}
