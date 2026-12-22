import 'package:flutter/material.dart' hide Material;
import 'package:flutter_test/flutter_test.dart';
import 'package:smartkabari/domain/models/material.dart';
import 'package:smartkabari/features/catalog/presentation/widgets/category_meta.dart';

Material _material(String id, String category) => Material(
      id: id,
      slug: id,
      name: 'Material $id',
      category: category,
      pricePerKgPaisa: 1000,
      updatedAt: DateTime(2026, 12, 10),
    );

const _wireCategories = [
  'paper',
  'plastic',
  'metal',
  'glass',
  'e_waste',
  'textile',
  'rubber',
  'battery',
  'organic',
  'construction',
];

void main() {
  test('category metadata covers every category option', () {
    final values = categoryOptions
        .where((option) => option.value != null)
        .map((option) => option.value!)
        .toList();
    expect(values, _wireCategories);
    expect(categoryOptions.first.value, isNull);
    expect(categoryOptions.first.label, 'All');

    for (final option in categoryOptions.where((o) => o.value != null)) {
      expect(categoryLabel(option.value!), option.label);
      expect(
        categoryIcon(option.value!),
        isNot(Icons.inventory_2_outlined),
        reason: 'no distinct icon for ${option.value}',
      );
    }
  });

  test('unknown category keys fall back sensibly', () {
    expect(categoryLabel('mystery'), 'Mystery');
    expect(categoryLabel(''), 'Other');
    expect(categoryIcon('mystery'), Icons.inventory_2_outlined);
    expect(categorySafetyNote('mystery'), isNull);
    expect(categorySafetyNote('paper'), isNull);
  });

  test('hazardous categories carry a safety note', () {
    expect(categorySafetyNote('battery'), contains('hazardous'));
    expect(categorySafetyNote('organic'), contains('sealed container'));
  });

  test('curated price strip picks one material per category first', () {
    final items = [
      _material('paper-1', 'paper'),
      _material('paper-2', 'paper'),
      _material('textile-1', 'textile'),
      _material('metal-1', 'metal'),
      _material('plastic-1', 'plastic'),
      _material('glass-1', 'glass'),
      _material('rubber-1', 'rubber'),
      _material('e_waste-1', 'e_waste'),
    ];
    final strip = curatedPriceStrip(items);
    expect(strip.length, 6);
    expect(
      strip.map((material) => material.category).toList(),
      ['paper', 'plastic', 'metal', 'glass', 'e_waste', 'textile'],
    );
    expect(strip.map((material) => material.id).toList(), [
      'paper-1',
      'plastic-1',
      'metal-1',
      'glass-1',
      'e_waste-1',
      'textile-1',
    ]);
  });

  test('curated price strip keeps short lists as-is and fills gaps', () {
    final short = [
      _material('paper-1', 'paper'),
      _material('metal-1', 'metal'),
    ];
    expect(
      curatedPriceStrip(short).map((m) => m.id).toList(),
      ['paper-1', 'metal-1'],
    );

    final mixed = [
      _material('unknown-1', 'mystery'),
      _material('metal-1', 'metal'),
      _material('metal-2', 'metal'),
      _material('paper-1', 'paper'),
      _material('paper-2', 'paper'),
      _material('textile-1', 'textile'),
      _material('glass-1', 'glass'),
    ];
    final strip = curatedPriceStrip(mixed, limit: 4);
    expect(strip.length, 4);
    expect(
      strip.map((material) => material.id).toList(),
      ['paper-1', 'metal-1', 'glass-1', 'textile-1'],
    );
  });
}
