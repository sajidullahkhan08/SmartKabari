import 'package:flutter/material.dart' hide Material;

import '../../../../domain/models/material.dart';

/// One entry in the catalogue's category filter row.
class CategoryOption {
  const CategoryOption(this.label, this.value);

  /// Human label shown on the chip and as the group heading.
  final String label;

  /// Wire value stored in `materials.category`. `null` means **All**.
  final String? value;
}

/// Every category in the catalogue, in display order. Must stay in sync with
/// the `materials_category_check` constraint in the database.
const categoryOptions = [
  CategoryOption('All', null),
  CategoryOption('Paper & Cardboard', 'paper'),
  CategoryOption('Plastic', 'plastic'),
  CategoryOption('Metal', 'metal'),
  CategoryOption('Glass', 'glass'),
  CategoryOption('E-waste', 'e_waste'),
  CategoryOption('Textile', 'textile'),
  CategoryOption('Rubber', 'rubber'),
  CategoryOption('Batteries', 'battery'),
  CategoryOption('Organic & Wood', 'organic'),
  CategoryOption('Construction', 'construction'),
];

/// Human label for a category wire value. Unknown values are title-cased so
/// a new category added on the server still renders sensibly.
String categoryLabel(String category) => switch (category) {
      'paper' => 'Paper & Cardboard',
      'plastic' => 'Plastic',
      'metal' => 'Metal',
      'glass' => 'Glass',
      'e_waste' => 'E-waste',
      'textile' => 'Textile',
      'rubber' => 'Rubber',
      'battery' => 'Batteries',
      'organic' => 'Organic & Wood',
      'construction' => 'Construction',
      _ => category.isEmpty
          ? 'Other'
          : '${category[0].toUpperCase()}${category.substring(1)}',
    };

/// Icon used in the category disc on rows and detail headers.
IconData categoryIcon(String category) => switch (category) {
      'paper' => Icons.description_outlined,
      'plastic' => Icons.recycling,
      'metal' => Icons.hardware_outlined,
      'glass' => Icons.wine_bar_outlined,
      'e_waste' => Icons.memory_outlined,
      'textile' => Icons.checkroom_outlined,
      'rubber' => Icons.tire_repair,
      'battery' => Icons.battery_charging_full,
      'organic' => Icons.eco_outlined,
      'construction' => Icons.construction_outlined,
      _ => Icons.inventory_2_outlined,
    };

/// Safety or handling note shown as an `InfoNote` when this category is
/// selected or a material from it is opened. `null` for ordinary categories.
String? categorySafetyNote(String category) => switch (category) {
      'battery' =>
        'Batteries are hazardous: keep them intact, tape the terminals and do '
            'not puncture or crush them.',
      'organic' =>
        'Keep organic waste and used cooking oil in a sealed container.',
      _ => null,
    };

/// Curated selection for the home price strip: the first material of each
/// category (in display order), then any remaining items to fill [limit].
/// Returns the input unchanged when it already fits.
List<Material> curatedPriceStrip(List<Material> items, {int limit = 6}) {
  if (items.length <= limit) return List.of(items);
  final picked = <Material>[];
  final seenIds = <String>{};
  for (final option in categoryOptions) {
    if (picked.length >= limit) break;
    final key = option.value;
    if (key == null) continue;
    for (final material in items) {
      if (material.category.toLowerCase() == key) {
        picked.add(material);
        seenIds.add(material.id);
        break;
      }
    }
  }
  for (final material in items) {
    if (picked.length >= limit) break;
    if (seenIds.add(material.id)) picked.add(material);
  }
  return picked;
}
