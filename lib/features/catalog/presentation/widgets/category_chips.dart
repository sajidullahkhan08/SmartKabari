import 'package:flutter/material.dart';

import '../../../../core/widgets/widgets.dart';
import 'category_meta.dart';

export 'category_meta.dart'
    show
        CategoryOption,
        categoryIcon,
        categoryLabel,
        categoryOptions,
        categorySafetyNote;

/// Horizontally scrolling category filter built on the shared [FilterChipRow].
class CategoryChips extends StatelessWidget {
  const CategoryChips({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final index =
        categoryOptions.indexWhere((option) => option.value == selected);
    return FilterChipRow(
      labels: [for (final option in categoryOptions) option.label],
      selectedIndex: index < 0 ? 0 : index,
      onSelected: (i) => onSelected(categoryOptions[i].value),
    );
  }
}
