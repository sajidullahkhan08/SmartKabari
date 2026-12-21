import 'package:flutter/material.dart' hide Material;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:smartkabari/core/di/providers.dart';
import 'package:smartkabari/core/error/app_failure.dart';
import 'package:smartkabari/core/router/routes.dart';
import 'package:smartkabari/core/theme/app_theme.dart';
import 'package:smartkabari/domain/models/material.dart';
import 'package:smartkabari/features/catalog/presentation/catalog_screen.dart';
import 'package:smartkabari/features/catalog/presentation/material_detail_screen.dart';
import 'package:smartkabari/features/catalog/presentation/widgets/material_row.dart';

import '../../fakes/fake_repositories.dart';

Material _material(
  String id,
  String name,
  String category,
  int pricePaisa, {
  String? description,
  DateTime? updatedAt,
}) =>
    Material(
      id: id,
      slug: id,
      name: name,
      category: category,
      pricePerKgPaisa: pricePaisa,
      updatedAt: updatedAt ?? DateTime.now().subtract(const Duration(hours: 2)),
      description: description,
    );

Widget _app(
  FakeCatalogRepository repository, {
  String location = '/customer/catalog/m1',
}) {
  final router = GoRouter(
    initialLocation: location,
    routes: [
      GoRoute(
        path: '/customer/catalog',
        builder: (_, __) => const CatalogScreen(),
      ),
      GoRoute(
        path: '/customer/catalog/:id',
        builder: (_, state) => MaterialDetailScreen(
          materialId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.estimate,
        builder: (_, state) => Scaffold(
          body: Text('Estimate ${(state.extra as List?)?.length ?? 0}'),
        ),
      ),
    ],
  );
  return ProviderScope(
    overrides: [catalogRepositoryProvider.overrideWithValue(repository)],
    child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
  );
}

void _setLargeView() {
  final view = TestWidgetsFlutterBinding.ensureInitialized()
      .platformDispatcher
      .views
      .first;
  view.physicalSize = const Size(1080, 2400);
  view.devicePixelRatio = 1;
}

void main() {
  setUp(_setLargeView);

  tearDown(() {
    final view = TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .views
        .first;
    view.resetPhysicalSize();
    view.resetDevicePixelRatio();
  });

  testWidgets('renders price, example, description and acceptance lists',
      (tester) async {
    final repo = FakeCatalogRepository(materials: [
      _material(
        'm1',
        'Newspaper',
        'paper',
        3000,
        description: 'Clean dry newspapers and magazines.',
      ),
    ]);
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    expect(find.text('PAPER'), findsOneWidget);
    expect(find.text('Newspaper'), findsOneWidget);
    expect(find.text('/kg'), findsOneWidget);
    expect(find.text('Reference price · updated 2 h ago'), findsOneWidget);
    expect(
      find.text('Clean dry newspapers and magazines.'),
      findsOneWidget,
    );
    expect(find.text('PRICE EXAMPLE'), findsOneWidget);
    expect(find.text('1 kg = Rs 30'), findsOneWidget);
    expect(find.text('10 kg = Rs 300'), findsOneWidget);
    expect(
      find.text(
          'Example only — final amount uses the weight recorded at pickup.'),
      findsOneWidget,
    );
    expect(find.text('WHAT WE ACCEPT'), findsOneWidget);
    expect(find.text('We accept'), findsOneWidget);
    expect(find.text('• Clean newspapers and magazines'), findsOneWidget);
    expect(find.text('• Dry paper bundles'), findsOneWidget);
    expect(find.text("We don't accept"), findsOneWidget);
    expect(find.text('• Wet or oily paper'), findsOneWidget);
    expect(
      find.text('• Tissues and food-soiled paper'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Final price is based on the weight recorded at pickup. This is a '
        'reference rate.',
      ),
      findsOneWidget,
    );
    expect(find.text('Estimate with this'), findsOneWidget);
    expect(find.text('Add to estimate'), findsOneWidget);
    expect(repo.calls, contains('fetchMaterial:m1'));
  });

  testWidgets('plastic and e-waste materials show their own guidance',
      (tester) async {
    final repo = FakeCatalogRepository(materials: [
      _material('m1', 'Plastic bottles', 'plastic', 6000),
      _material('m2', 'E-waste', 'e_waste', 15000),
    ]);
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    expect(find.text('PLASTIC'), findsOneWidget);
    expect(find.text('• PET and plastic bottles'), findsOneWidget);
    expect(find.text('• Rinsed and drained'), findsOneWidget);
    expect(find.text('• Oily or food-soiled containers'), findsOneWidget);
    expect(find.text('• Mixed dirty plastic'), findsOneWidget);
    expect(find.text('We accept'), findsOneWidget);

    await tester.pumpWidget(_app(repo, location: '/customer/catalog/m2'));
    await tester.pumpAndSettle();

    expect(find.text('E-WASTE'), findsOneWidget);
    expect(find.text('• Wire, chargers and circuit boards'), findsOneWidget);
    expect(find.text('• Small appliances and parts'), findsOneWidget);
    expect(find.text('• Leaking or swollen batteries'), findsOneWidget);
    expect(find.text('• Large appliances'), findsOneWidget);
  });

  testWidgets('Estimate with this returns the material to the catalogue flow',
      (tester) async {
    final repo = FakeCatalogRepository(materials: [
      _material('m1', 'Newspaper', 'paper', 3000),
    ]);
    await tester.pumpWidget(_app(repo, location: AppRoutes.catalog));
    await tester.pumpAndSettle();

    expect(find.byType(MaterialRow), findsOneWidget);
    await tester.tap(find.byType(MaterialRow));
    await tester.pumpAndSettle();
    expect(find.text('WHAT WE ACCEPT'), findsOneWidget);

    await tester.ensureVisible(find.text('Estimate with this'));
    await tester.tap(find.text('Estimate with this'));
    await tester.pumpAndSettle();

    expect(find.text('Estimate 1'), findsOneWidget);
  });

  testWidgets('Add to estimate also returns the material', (tester) async {
    final repo = FakeCatalogRepository(materials: [
      _material('m1', 'Cardboard', 'paper', 2200),
    ]);
    await tester.pumpWidget(_app(repo, location: AppRoutes.catalog));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(MaterialRow));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Add to estimate'));
    await tester.tap(find.text('Add to estimate'));
    await tester.pumpAndSettle();

    expect(find.text('Estimate 1'), findsOneWidget);
  });

  testWidgets('back pops and falls back to the catalogue', (tester) async {
    final repo = FakeCatalogRepository(materials: [
      _material('m1', 'Newspaper', 'paper', 3000),
    ]);
    await tester.pumpWidget(_app(repo, location: AppRoutes.catalog));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(MaterialRow));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(MaterialRow), findsOneWidget);

    await tester.tap(find.byType(MaterialRow));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Materials'), findsOneWidget);
  });

  testWidgets('retryable failure shows the error and retries', (tester) async {
    final repo = FakeCatalogRepository(materials: [
      _material('m1', 'Newspaper', 'paper', 3000),
    ])
      ..failure = const AppFailure(
        code: 'NETWORK',
        message: 'Check your connection and try again.',
        isRetryable: true,
      );
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    expect(find.text('Check your connection and try again.'), findsOneWidget);
    expect(find.text('Newspaper'), findsNothing);

    repo.failure = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Newspaper'), findsOneWidget);
    expect(
      repo.calls.where((call) => call == 'fetchMaterial:m1').length,
      2,
    );
  });

  testWidgets('missing material maps to the no-longer-listed message',
      (tester) async {
    final repo = FakeCatalogRepository(materials: []);
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    expect(find.text('This material is no longer listed.'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('non-retryable failure maps to the no-longer-listed message',
      (tester) async {
    final repo = FakeCatalogRepository(materials: [
      _material('m1', 'Newspaper', 'paper', 3000),
    ])
      ..failure = const AppFailure(
        code: 'NOT_FOUND',
        message: 'Row not found',
        isRetryable: false,
      );
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    expect(find.text('This material is no longer listed.'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('material detail fits at 200% text scale', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final repo = FakeCatalogRepository(materials: [
      _material(
        'm1',
        'Newspaper',
        'paper',
        3000,
        description: 'Clean dry newspapers and magazines.',
      ),
    ]);
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Estimate with this'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Estimate with this'), findsOneWidget);
  });
}
