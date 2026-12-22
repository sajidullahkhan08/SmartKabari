import 'package:flutter/material.dart' hide Material;

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../domain/models/material.dart';
import '../../../catalog/presentation/widgets/material_row.dart';

/// Opens the shared material picker used by Estimate and Request pickup.
/// Selected rows stay visible but disabled; returns the picked material or
/// `null` when dismissed.
Future<Material?> showMaterialPickerSheet(
  BuildContext context, {
  required List<Material> materials,
  required Set<String> selectedIds,
}) {
  return showLedgerSheet<Material>(
    context: context,
    builder: (_) => MaterialPickerSheet(
      materials: materials,
      selectedIds: selectedIds,
    ),
  );
}

/// Searchable material list grouped by category. Works with the full
/// catalogue, so new materials appear without any code change.
class MaterialPickerSheet extends StatefulWidget {
  const MaterialPickerSheet({
    super.key,
    required this.materials,
    required this.selectedIds,
  });

  final List<Material> materials;
  final Set<String> selectedIds;

  @override
  State<MaterialPickerSheet> createState() => _MaterialPickerSheetState();
}

class _MaterialPickerSheetState extends State<MaterialPickerSheet> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(Material material, String query) {
    if (query.isEmpty) return true;
    return material.name.toLowerCase().contains(query) ||
        material.slug.toLowerCase().contains(query) ||
        categoryLabel(material.category).toLowerCase().contains(query);
  }

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final query = _query.trim().toLowerCase();
    final matches = [
      for (final material in widget.materials)
        if (_matches(material, query)) material,
    ];

    final rows = <Widget>[];
    if (query.isEmpty) {
      final known = <String>{};
      for (final option in categoryOptions) {
        final category = option.value;
        if (category == null) continue;
        known.add(category);
        final group = [
          for (final material in matches)
            if (material.category == category) material,
        ];
        if (group.isEmpty) continue;
        rows.add(_GroupHeader(label: option.label, count: group.length));
        for (final material in group) {
          rows.add(_buildRow(material));
        }
      }
      // Categories the app does not know yet still render — never hide items.
      final others = [
        for (final material in matches)
          if (!known.contains(material.category)) material,
      ];
      if (others.isNotEmpty) {
        rows.add(_GroupHeader(label: 'Other', count: others.length));
        for (final material in others) {
          rows.add(_buildRow(material));
        }
      }
    } else {
      for (final material in matches) {
        rows.add(_buildRow(material));
      }
    }

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.8,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.space16,
              AppTokens.space4,
              AppTokens.space8,
              AppTokens.space8,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Add material',
                    style: AppTypography.h2.copyWith(color: colors.ink),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTokens.space16),
            child: AppTextField(
              label: 'Search materials',
              controller: _search,
              textInputAction: TextInputAction.search,
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          const SizedBox(height: AppTokens.space8),
          const PerforatedDivider(),
          if (widget.materials.isEmpty)
            Padding(
              padding: const EdgeInsets.all(AppTokens.space24),
              child: Text(
                'No materials are listed yet.',
                style: AppTypography.body.copyWith(color: colors.inkSoft),
              ),
            )
          else if (matches.isEmpty)
            Padding(
              padding: const EdgeInsets.all(AppTokens.space24),
              child: Text(
                'No materials match "${_query.trim()}".',
                style: AppTypography.body.copyWith(color: colors.inkSoft),
              ),
            )
          else
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.only(bottom: AppTokens.space16),
                children: rows,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRow(Material material) {
    final selected = widget.selectedIds.contains(material.id);
    return _PickerRow(
      material: material,
      selected: selected,
      onTap: selected ? null : () => Navigator.of(context).pop(material),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.label, required this.count});
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.space16,
        AppTokens.space12,
        AppTokens.space16,
        AppTokens.space4,
      ),
      child: Text(
        '${label.toUpperCase()} · $count',
        style: AppTypography.label.copyWith(color: colors.moss),
      ),
    );
  }
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({
    required this.material,
    required this.selected,
    required this.onTap,
  });

  final Material material;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return Semantics(
      button: true,
      enabled: !selected,
      label: '${material.name}${selected ? ', already added' : ''}',
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.space16,
              vertical: AppTokens.space8,
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: selected ? colors.paperSunken : colors.mossSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    categoryIcon(material.category),
                    size: 18,
                    color: selected ? colors.inkMuted : colors.moss,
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
                        style: AppTypography.bodyStrong.copyWith(
                          color: selected ? colors.inkMuted : colors.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        categoryLabel(material.category),
                        style: AppTypography.caption.copyWith(
                          color: colors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppTokens.space8),
                PriceTag(pricePerKgPaisa: material.pricePerKgPaisa),
                const SizedBox(width: AppTokens.space12),
                if (selected)
                  Text(
                    'Added',
                    style: AppTypography.label.copyWith(
                      color: colors.inkMuted,
                      fontSize: 11,
                    ),
                  )
                else
                  Icon(Icons.add_circle_outline, color: colors.moss),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
