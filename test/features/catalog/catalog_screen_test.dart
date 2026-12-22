import 'package:flutter/material.dart' hide Material;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartkabari/core/di/providers.dart';
import 'package:smartkabari/core/error/app_failure.dart';
import 'package:smartkabari/core/widgets/widgets.dart';
import 'package:smartkabari/domain/models/material.dart';
import 'package:smartkabari/features/catalog/presentation/catalog_screen.dart';
import 'package:smartkabari/features/catalog/presentation/widgets/material_row.dart';

import '../../fakes/fake_repositories.dart';

Material _material(
  String id,
  String name,
  String category,
  int pricePaisa, {
  String? slug,
  String? description,
  DateTime? updatedAt,
}) =>
    Material(
      id: id,
      slug: slug ?? id,
      name: name,
      category: category,
      pricePerKgPaisa: pricePaisa,
      updatedAt: updatedAt ?? DateTime(2026, 12, 10),
      description: description,
    );

List<String> _rowNames(WidgetTester tester) => tester
    .widgetList<MaterialRow>(find.byType(MaterialRow))
    .map((row) => row.material.name)
    .toList();

Future<void> _tapChip(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

Future<void> _openSortSheet(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Sort by'));
  await tester.pumpAndSettle();
}

Future<void> _chooseSort(WidgetTester tester, String label) async {
  await _openSortSheet(tester);
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

final _materials = [
  _material('m1', 'Newspaper', 'paper', 3000, slug: 'newspaper'),
  _material('m2', 'Cardboard', 'paper', 2200),
  _material('m3', 'Plastic bottles', 'plastic', 6000),
  _material('m4', 'Hard plastic', 'plastic', 3500),
  _material('m5', 'Aluminium', 'metal', 32000),
  _material('m6', 'Iron / steel', 'metal', 9000),
  _material('m7', 'Glass bottles', 'glass', 200),
  _material('m8', 'E-waste', 'e_waste', 15000),
];

Widget _app(FakeCatalogRepository repository) => ProviderScope(
      overrides: [
        catalogRepositoryProvider.overrideWithValue(repository),
      ],
      child: const MaterialApp(home: CatalogScreen()),
    );

void _setView(Size size) {
  final view = TestWidgetsFlutterBinding.ensureInitialized()
      .platformDispatcher
      .views
      .first;
  view.physicalSize = size;
  view.devicePixelRatio = 1;
}

void main() {
  setUp(() => _setView(const Size(1080, 2400)));

  tearDown(() {
    final view = TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .views
        .first;
    view.resetPhysicalSize();
    view.resetDevicePixelRatio();
  });

  testWidgets('renders all eight materials with their reference prices',
      (tester) async {
    await tester.pumpWidget(
      _app(FakeCatalogRepository(materials: _materials)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Scrap rates'), findsOneWidget);
    expect(find.byType(MaterialRow), findsNWidgets(8));
    expect(find.text('Newspaper'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(MaterialRow),
        matching: find.text('E-waste'),
      ),
      findsOneWidget,
    );
    final prices = tester
        .widgetList<PriceTag>(find.byType(PriceTag))
        .map((tag) => tag.pricePerKgPaisa)
        .toList();
    expect(prices, [3000, 2200, 6000, 3500, 32000, 9000, 200, 15000]);
    expect(
      find.descendant(
        of: find.byType(MaterialRow),
        matching: find.textContaining('updated'),
      ),
      findsNWidgets(8),
    );
  });

  testWidgets('search with no match shows the empty state and can be cleared',
      (tester) async {
    await tester.pumpWidget(
      _app(FakeCatalogRepository(materials: _materials)),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();

    expect(find.text('Nothing matches "zzz"'), findsOneWidget);
    expect(find.byType(MaterialRow), findsNothing);

    await tester.tap(find.text('Clear search'));
    await tester.pumpAndSettle();

    expect(find.byType(MaterialRow), findsNWidgets(8));
  });

  testWidgets('sort menu offers all four orders and reorders the rows',
      (tester) async {
    await tester.pumpWidget(
      _app(FakeCatalogRepository(materials: _materials)),
    );
    await tester.pumpAndSettle();

    expect(_rowNames(tester), [
      'Newspaper',
      'Cardboard',
      'Plastic bottles',
      'Hard plastic',
      'Aluminium',
      'Iron / steel',
      'Glass bottles',
      'E-waste',
    ]);

    await _openSortSheet(tester);
    expect(find.text('Listed order'), findsWidgets);
    expect(find.text('Name (A–Z)'), findsOneWidget);
    expect(find.text('Price: high to low'), findsOneWidget);
    expect(find.text('Recently updated'), findsOneWidget);

    await tester.tap(find.text('Name (A–Z)').last);
    await tester.pumpAndSettle();
    expect(_rowNames(tester), [
      'Aluminium',
      'Cardboard',
      'E-waste',
      'Glass bottles',
      'Hard plastic',
      'Iron / steel',
      'Newspaper',
      'Plastic bottles',
    ]);

    await _chooseSort(tester, 'Price: high to low');
    expect(_rowNames(tester), [
      'Aluminium',
      'E-waste',
      'Iron / steel',
      'Plastic bottles',
      'Hard plastic',
      'Newspaper',
      'Cardboard',
      'Glass bottles',
    ]);

    await _chooseSort(tester, 'Listed order');
    expect(_rowNames(tester).first, 'Newspaper');
    expect(_rowNames(tester).last, 'E-waste');
  });

  testWidgets('recently updated sorts by newest price change and shows age',
      (tester) async {
    final now = DateTime.now();
    final materials = [
      _material('m1', 'Newspaper', 'paper', 3000,
          updatedAt: now.subtract(const Duration(minutes: 30))),
      _material('m2', 'Cardboard', 'paper', 2200,
          updatedAt: now.subtract(const Duration(minutes: 1))),
      _material('m3', 'Plastic bottles', 'plastic', 6000,
          updatedAt: now.subtract(const Duration(minutes: 10))),
    ];
    await tester.pumpWidget(_app(FakeCatalogRepository(materials: materials)));
    await tester.pumpAndSettle();

    expect(find.textContaining('Rates updated'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(MaterialRow),
        matching: find.textContaining('updated'),
      ),
      findsNWidgets(3),
    );

    await _chooseSort(tester, 'Recently updated');
    expect(_rowNames(tester), [
      'Cardboard',
      'Plastic bottles',
      'Newspaper',
    ]);
  });

  testWidgets('error state retries and calls the repository twice',
      (tester) async {
    final repository = FakeCatalogRepository(materials: _materials)
      ..failure = const AppFailure(
        code: 'NETWORK',
        message: 'Check your connection and try again.',
        isRetryable: true,
      );
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text('Check your connection and try again.'), findsOneWidget);
    expect(find.byType(MaterialRow), findsNothing);

    repository.failure = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(
      repository.calls.where((call) => call == 'fetchMaterials').length,
      2,
    );
    expect(find.byType(MaterialRow), findsNWidgets(8));
  });

  testWidgets('category chip filters the rows', (tester) async {
    await tester.pumpWidget(
      _app(FakeCatalogRepository(materials: _materials)),
    );
    await tester.pumpAndSettle();

    await _tapChip(tester, 'Metal');

    expect(find.byType(MaterialRow), findsNWidgets(2));
    expect(find.text('Aluminium'), findsOneWidget);
    expect(find.text('Iron / steel'), findsOneWidget);
    expect(find.text('Newspaper'), findsNothing);

    await _tapChip(tester, 'Glass');

    expect(find.byType(MaterialRow), findsOneWidget);
    expect(find.text('Glass bottles'), findsOneWidget);
  });

  testWidgets(
      'new categories filter, search finds copper wire and batteries show a safety note',
      (tester) async {
    final materials = [
      ..._materials,
      _material('m9', 'Cotton rags', 'textile', 1500,
          description: 'Old cotton clothes and rags, clean and dry.'),
      _material('m10', 'Copper wire', 'metal', 95000,
          slug: 'copper-wire', description: 'Copper wire, dry and coiled.'),
      _material('m11', 'Lead-acid battery', 'battery', 12000,
          description: 'Keep intact, tape terminals, do not puncture.'),
    ];
    await tester.pumpWidget(
      _app(FakeCatalogRepository(materials: materials)),
    );
    await tester.pumpAndSettle();

    // Grouped "All" view lists every category heading.
    expect(find.text('TEXTILE'), findsOneWidget);
    expect(find.text('BATTERIES'), findsOneWidget);

    await _tapChip(tester, 'Textile');
    expect(find.byType(MaterialRow), findsOneWidget);
    expect(find.text('Cotton rags'), findsOneWidget);
    expect(find.text('Newspaper'), findsNothing);

    await _tapChip(tester, 'All');
    await tester.enterText(find.byType(TextField).first, 'copper wire');
    await tester.pumpAndSettle();
    expect(find.text('Copper wire'), findsOneWidget);
    expect(find.byType(MaterialRow), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '');
    await tester.pumpAndSettle();
    await _tapChip(tester, 'Batteries');

    expect(find.text('Lead-acid battery'), findsOneWidget);
    expect(find.textContaining('Batteries are hazardous'), findsOneWidget);
  });
}
