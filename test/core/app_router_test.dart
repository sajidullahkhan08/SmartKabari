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
import 'package:smartkabari/domain/models/app_settings.dart';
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
  Profile? profile = _customer,
  AppSettings settings = AppSettings.fallback,
  FakeSettingsRepository? settingsRepo,
  FakeCollectorRepository? collector,
  FakeAdminRepository? admin,
}) async {
  await tester.binding.setSurfaceSize(const Size(1080, 2400));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final container = ProviderContainer(
    overrides: [
      authRepositoryProvider
          .overrideWithValue(FakeAuthRepository(userId: profile?.id)),
      adminRepositoryProvider.overrideWithValue(admin ?? FakeAdminRepository()),
      profileRepositoryProvider
          .overrideWithValue(FakeProfileRepository(profile ?? _customer)),
      catalogRepositoryProvider
          .overrideWithValue(FakeCatalogRepository(materials: _materials)),
      customerBookingRepositoryProvider
          .overrideWithValue(FakeCustomerBookingRepository()),
      collectorRepositoryProvider
          .overrideWithValue(collector ?? FakeCollectorRepository()),
      notificationRepositoryProvider
          .overrideWithValue(FakeNotificationRepository()),
      savedAddressRepositoryProvider
          .overrideWithValue(FakeSavedAddressRepository()),
      supportRepositoryProvider.overrideWithValue(FakeSupportRepository()),
      initialSettingsProvider.overrideWithValue(settings),
      settingsRepositoryProvider
          .overrideWithValue(settingsRepo ?? FakeSettingsRepository()),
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
    expect(find.text('Scrap rates'), findsOneWidget);
    expect(app.router.state.matchedLocation, AppRoutes.catalog);
    expect(tester.widget<LedgerTabBar>(find.byType(LedgerTabBar)).index, 1);

    await tester.tap(tab('Pickups'));
    await tester.pumpAndSettle();
    expect(find.text('Your pickups'), findsOneWidget);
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

  testWidgets('signed-out first run opens the welcome chooser', (tester) async {
    final app = await _pumpApp(
      tester,
      profile: null,
      settings: const AppSettings(),
    );
    expect(app.router.state.matchedLocation, AppRoutes.welcome);
    expect(find.text('I have scrap to sell'), findsOneWidget);

    await tester.tap(find.text('Continue as customer'));
    await tester.pumpAndSettle();

    expect(app.router.state.matchedLocation, AppRoutes.signup);
    expect(app.router.state.uri.queryParameters['role'], 'customer');
    expect(find.text('Create your account'), findsOneWidget);
    expect(
      app.container.read(settingsControllerProvider).welcomeSeen,
      isTrue,
    );
  });

  testWidgets('signed-out welcome previews the walkthrough before signup',
      (tester) async {
    final app = await _pumpApp(
      tester,
      profile: null,
      settings: const AppSettings(),
    );
    await tester.tap(find.text('How it works').last);
    await tester.pumpAndSettle();

    expect(app.router.state.matchedLocation, AppRoutes.walkthrough);
    expect(app.router.state.uri.queryParameters['role'], 'collector');
    expect(find.text('HOW IT WORKS \u00b7 KABARIWALA'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(app.router.state.matchedLocation, AppRoutes.signup);
    expect(app.router.state.uri.queryParameters['role'], 'collector');
  });

  testWidgets('signed-in customer lands on the unseen customer walkthrough',
      (tester) async {
    final app = await _pumpApp(
      tester,
      settings: const AppSettings(welcomeSeen: true),
    );
    expect(app.router.state.matchedLocation, AppRoutes.walkthrough);
    expect(app.router.state.uri.queryParameters['role'], 'customer');
    expect(find.text('HOW IT WORKS \u00b7 CUSTOMER'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(app.router.state.matchedLocation, AppRoutes.customerHome);
    expect(find.text('Assalam-o-Alaikum, Ayesha'), findsOneWidget);
    expect(
      app.container.read(settingsControllerProvider).customerWalkthroughSeen,
      isTrue,
    );
  });

  testWidgets('signed-in collector lands on the unseen collector walkthrough',
      (tester) async {
    final app = await _pumpApp(
      tester,
      profile: _collector,
      settings: const AppSettings(welcomeSeen: true),
    );
    expect(app.router.state.matchedLocation, AppRoutes.walkthrough);
    expect(app.router.state.uri.queryParameters['role'], 'collector');
    expect(find.text('HOW IT WORKS \u00b7 KABARIWALA'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(app.router.state.matchedLocation, AppRoutes.collectorJobs);
    expect(find.text('Jobs near you'), findsOneWidget);
    expect(
      app.container.read(settingsControllerProvider).collectorWalkthroughSeen,
      isTrue,
    );
  });

  testWidgets('seen walkthrough route redirects to the role home',
      (tester) async {
    final app = await _pumpApp(
      tester,
      settings: const AppSettings(
        welcomeSeen: true,
        customerWalkthroughSeen: true,
        collectorWalkthroughSeen: true,
      ),
    );
    app.router.go(
      '${AppRoutes.walkthrough}?role=customer',
    );
    await tester.pumpAndSettle();

    expect(app.router.state.matchedLocation, AppRoutes.customerHome);
    expect(find.text('HOW IT WORKS \u00b7 CUSTOMER'), findsNothing);
  });

  testWidgets('admin route is hidden from ordinary users', (tester) async {
    final app = await _pumpApp(tester);
    app.router.go(AppRoutes.admin);
    await tester.pumpAndSettle();
    expect(app.router.state.matchedLocation, AppRoutes.customerHome);
    expect(find.text('Kabariwala review'), findsNothing);
  });

  testWidgets('admin route opens for admins', (tester) async {
    final app = await _pumpApp(
      tester,
      profile: _customer,
      admin: FakeAdminRepository(isAdminValue: true),
    );
    app.router.go(AppRoutes.admin);
    await tester.pumpAndSettle();
    expect(app.router.state.matchedLocation, AppRoutes.admin);
    expect(find.text('Kabariwala review'), findsOneWidget);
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
    expect(find.text('Your earnings'), findsOneWidget);
    expect(app.router.state.matchedLocation, AppRoutes.collectorEarnings);

    await tester.tap(tab('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Save changes'), findsOneWidget);
    expect(app.router.state.matchedLocation, AppRoutes.collectorProfile);

    await tester.tap(tab('Jobs'));
    await tester.pumpAndSettle();
    expect(find.text('Jobs near you'), findsOneWidget);
    expect(app.router.state.matchedLocation, AppRoutes.collectorJobs);
  });
}
