import 'package:flutter/material.dart' hide Material;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:smartkabari/core/di/providers.dart';
import 'package:smartkabari/core/router/app_router.dart';
import 'package:smartkabari/core/router/routes.dart';
import 'package:smartkabari/core/theme/app_theme.dart';
import 'package:smartkabari/core/widgets/widgets.dart';
import 'package:smartkabari/domain/enums.dart';
import 'package:smartkabari/domain/models/material.dart';
import 'package:smartkabari/domain/models/profile.dart';
import 'package:smartkabari/features/estimate/presentation/widgets/estimate_line_tile.dart';

import '../fakes/fake_repositories.dart';

const _customer = Profile(
  id: 'user-1',
  fullName: 'Ayesha Khan',
  phone: '03001234567',
  city: 'Islamabad',
  area: 'G-11',
  role: UserRole.customer,
  accountStatus: AccountStatus.active,
);

const _collector = Profile(
  id: 'collector-1',
  fullName: 'Bilal Ahmed',
  phone: '03009876543',
  city: 'Islamabad',
  area: 'G-10',
  role: UserRole.collector,
  accountStatus: AccountStatus.active,
);

final _materials = [
  Material(
    id: 'm1',
    slug: 'newspaper',
    name: 'Newspaper',
    category: 'paper',
    pricePerKgPaisa: 3000,
    updatedAt: DateTime(2026, 12, 10),
  ),
  Material(
    id: 'm2',
    slug: 'cardboard',
    name: 'Cardboard',
    category: 'paper',
    pricePerKgPaisa: 2200,
    updatedAt: DateTime(2026, 12, 10),
  ),
];

Future<({GoRouter router, ProviderContainer container})> _pumpApp(
  WidgetTester tester, {
  Profile profile = _customer,
  FakeCollectorRepository? collector,
}) async {
  await tester.binding.setSurfaceSize(const Size(1080, 2400));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final container = ProviderContainer(
    overrides: [
      authRepositoryProvider
          .overrideWithValue(FakeAuthRepository(userId: profile.id)),
      profileRepositoryProvider
          .overrideWithValue(FakeProfileRepository(profile)),
      catalogRepositoryProvider
          .overrideWithValue(FakeCatalogRepository(materials: _materials)),
      customerBookingRepositoryProvider
          .overrideWithValue(FakeCustomerBookingRepository()),
      collectorRepositoryProvider
          .overrideWithValue(collector ?? FakeCollectorRepository()),
    ],
  );
  addTearDown(container.dispose);
  final router = container.read(appRouterProvider);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.light,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (router: router, container: container);
}

void main() {
  testWidgets('catalogue selection carries into estimate and request',
      (tester) async {
    final app = await _pumpApp(tester);

    app.router.go(AppRoutes.catalog);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Newspaper'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add to estimate'));
    await tester.pumpAndSettle();

    expect(find.byType(EstimateLineTile), findsOneWidget);
    expect(tester.widget<KgField>(find.byType(KgField)).grams, 1000);
    expect(find.text('Rs 30'), findsNWidgets(2));

    await tester.tap(find.text('Continue to request'));
    await tester.pumpAndSettle();

    expect(find.text('Add materials'), findsNothing);
    expect(find.text('Newspaper'), findsOneWidget);
    expect(find.byType(KgField), findsOneWidget);
    expect(tester.widget<KgField>(find.byType(KgField)).grams, 1000);
  });

  testWidgets('estimate and request deep links open with empty state',
      (tester) async {
    final app = await _pumpApp(tester);

    app.router.go(AppRoutes.estimate);
    await tester.pumpAndSettle();
    expect(find.text('Build your estimate'), findsOneWidget);
    expect(find.byType(EstimateLineTile), findsNothing);

    app.router.go(AppRoutes.request);
    await tester.pumpAndSettle();
    expect(find.text('Add materials'), findsOneWidget);
    expect(find.byType(KgField), findsNothing);
  });

  testWidgets('customer bottom tabs switch branches in place', (
    tester,
  ) async {
    final app = await _pumpApp(tester);
    expect(app.router.state.matchedLocation, AppRoutes.customerHome);

    Finder tab(String label) => find.descendant(
          of: find.byType(LedgerTabBar),
          matching: find.text(label),
        );

    await tester.tap(tab('Rates'));
    await tester.pumpAndSettle();
    expect(find.text('Materials'), findsOneWidget);
    expect(app.router.state.matchedLocation, AppRoutes.catalog);
    expect(tester.widget<LedgerTabBar>(find.byType(LedgerTabBar)).index, 1);

    await tester.tap(tab('Pickups'));
    await tester.pumpAndSettle();
    expect(find.text('PICKUP LEDGER'), findsOneWidget);
    expect(app.router.state.matchedLocation, AppRoutes.pickups);

    await tester.tap(tab('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Save changes'), findsOneWidget);
    expect(app.router.state.matchedLocation, AppRoutes.customerProfile);

    await tester.tap(tab('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Assalam-o-Alaikum, Ayesha'), findsOneWidget);
    expect(app.router.state.matchedLocation, AppRoutes.customerHome);
  });

  testWidgets('collector bottom tabs switch branches in place', (
    tester,
  ) async {
    final app = await _pumpApp(tester, profile: _collector);
    expect(app.router.state.matchedLocation, AppRoutes.collectorJobs);

    Finder tab(String label) => find.descendant(
          of: find.byType(LedgerTabBar),
          matching: find.text(label),
        );

    await tester.tap(tab('Active'));
    await tester.pumpAndSettle();
    expect(find.text('Active pickups'), findsOneWidget);
    expect(app.router.state.matchedLocation, AppRoutes.collectorActive);
    expect(tester.widget<LedgerTabBar>(find.byType(LedgerTabBar)).index, 1);

    await tester.tap(tab('Earnings'));
    await tester.pumpAndSettle();
    expect(find.text('LEDGER'), findsOneWidget);
    expect(app.router.state.matchedLocation, AppRoutes.collectorEarnings);

    await tester.tap(tab('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Save changes'), findsOneWidget);
    expect(app.router.state.matchedLocation, AppRoutes.collectorProfile);

    await tester.tap(tab('Jobs'));
    await tester.pumpAndSettle();
    expect(find.text('Open pickups'), findsOneWidget);
    expect(app.router.state.matchedLocation, AppRoutes.collectorJobs);
  });
}
