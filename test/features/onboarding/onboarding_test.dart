import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:smartkabari/core/di/providers.dart';
import 'package:smartkabari/core/theme/app_theme.dart';
import 'package:smartkabari/domain/enums.dart';
import 'package:smartkabari/domain/models/app_settings.dart';
import 'package:smartkabari/domain/models/profile.dart';
import 'package:smartkabari/features/onboarding/presentation/walkthrough_screen.dart';
import 'package:smartkabari/features/onboarding/presentation/welcome_screen.dart';

import '../../fakes/fake_repositories.dart';

const _collector = Profile(
  id: 'collector-1',
  fullName: 'Bilal Ahmed',
  phone: '03009876543',
  city: 'Islamabad',
  area: 'G-10',
  role: UserRole.collector,
  accountStatus: AccountStatus.active,
);

Widget _app({
  required Widget home,
  AppSettings settings = const AppSettings(),
  FakeSettingsRepository? settingsRepo,
  FakeAuthRepository? auth,
  FakeProfileRepository? profiles,
}) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, __) => home),
      GoRoute(
        path: '/login',
        builder: (_, __) => const Scaffold(body: Text('Login screen')),
      ),
      GoRoute(
        path: '/signup',
        builder: (_, state) => Scaffold(
          body: Text('Signup ${state.uri.queryParameters['role']}'),
        ),
      ),
      GoRoute(
        path: '/walkthrough',
        builder: (_, state) => Scaffold(
          body: Text('Walkthrough ${state.uri.queryParameters['role']}'),
        ),
      ),
      GoRoute(
        path: '/help',
        builder: (_, __) => const Scaffold(body: Text('Help screen')),
      ),
      GoRoute(
        path: '/privacy',
        builder: (_, __) => const Scaffold(body: Text('Privacy screen')),
      ),
      GoRoute(
        path: '/terms',
        builder: (_, __) => const Scaffold(body: Text('Terms screen')),
      ),
      GoRoute(
        path: '/customer/home',
        builder: (_, __) => const Scaffold(body: Text('Customer home')),
      ),
      GoRoute(
        path: '/collector/jobs',
        builder: (_, __) => const Scaffold(body: Text('Collector jobs')),
      ),
    ],
  );
  return ProviderScope(
    overrides: [
      initialSettingsProvider.overrideWithValue(settings),
      settingsRepositoryProvider
          .overrideWithValue(settingsRepo ?? FakeSettingsRepository()),
      if (auth != null) authRepositoryProvider.overrideWithValue(auth),
      if (profiles != null)
        profileRepositoryProvider.overrideWithValue(profiles),
    ],
    child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
  );
}

void _useLargeSurface(WidgetTester tester) {
  final view = TestWidgetsFlutterBinding.ensureInitialized()
      .platformDispatcher
      .views
      .first;
  view.physicalSize = const Size(1080, 2400);
  view.devicePixelRatio = 1;
  addTearDown(() {
    view.resetPhysicalSize();
    view.resetDevicePixelRatio();
  });
}

void main() {
  testWidgets('welcome explains both roles and links to help and legal pages',
      (tester) async {
    _useLargeSurface(tester);
    await tester.pumpWidget(_app(home: const WelcomeScreen()));
    await tester.pumpAndSettle();

    expect(find.text('SmartKabari'), findsOneWidget);
    expect(find.text('I have scrap to sell'), findsOneWidget);
    expect(find.text('I collect scrap'), findsOneWidget);
    expect(find.text('Continue as customer'), findsOneWidget);
    expect(find.text('Continue as kabariwala'), findsOneWidget);
    expect(find.text('How it works'), findsNWidgets(2));
    expect(find.text('I already have an account'), findsOneWidget);

    await tester.tap(find.text('Privacy'));
    await tester.pumpAndSettle();
    expect(find.text('Privacy screen'), findsOneWidget);
  });

  testWidgets('customer sign-up marks welcome seen and carries the role',
      (tester) async {
    _useLargeSurface(tester);
    final repo = FakeSettingsRepository();
    await tester.pumpWidget(
      _app(home: const WelcomeScreen(), settingsRepo: repo),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue as customer'));
    await tester.pumpAndSettle();

    expect(find.text('Signup customer'), findsOneWidget);
    expect(repo.saved?.welcomeSeen, isTrue);
  });

  testWidgets('kabariwala sign-up carries the collector role', (tester) async {
    _useLargeSurface(tester);
    await tester.pumpWidget(_app(home: const WelcomeScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue as kabariwala'));
    await tester.pumpAndSettle();

    expect(find.text('Signup collector'), findsOneWidget);
  });

  testWidgets(
      'existing account goes to login and how-it-works opens role preview',
      (tester) async {
    _useLargeSurface(tester);
    await tester.pumpWidget(_app(home: const WelcomeScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('How it works').last);
    await tester.pumpAndSettle();
    expect(find.text('Walkthrough collector'), findsOneWidget);
  });

  testWidgets('existing account link goes to login', (tester) async {
    _useLargeSurface(tester);
    await tester.pumpWidget(_app(home: const WelcomeScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('I already have an account'));
    await tester.pumpAndSettle();
    expect(find.text('Login screen'), findsOneWidget);
  });

  testWidgets(
      'signed-out customer walkthrough steps through and ends at signup',
      (tester) async {
    _useLargeSurface(tester);
    final repo = FakeSettingsRepository();
    await tester.pumpWidget(_app(
      home: const WalkthroughScreen(role: 'customer'),
      settingsRepo: repo,
    ));
    await tester.pumpAndSettle();

    expect(find.text('HOW IT WORKS · CUSTOMER'), findsOneWidget);
    expect(find.text('See today\u2019s rates'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Book a two-hour window'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Weighed honestly'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Confirm & get paid in cash'), findsOneWidget);
    expect(find.text('Get started'), findsOneWidget);
    expect(find.text('Next'), findsNothing);

    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.text('Signup customer'), findsOneWidget);
    expect(repo.saved?.welcomeSeen, isTrue);
  });

  testWidgets('signed-in collector skip marks the collector walkthrough seen',
      (tester) async {
    _useLargeSurface(tester);
    final repo = FakeSettingsRepository();
    await tester.pumpWidget(_app(
      home: const WalkthroughScreen(role: 'collector'),
      settingsRepo: repo,
      auth: FakeAuthRepository(userId: 'collector-1'),
      profiles: FakeProfileRepository(_collector),
    ));
    await tester.pumpAndSettle();

    expect(find.text('HOW IT WORKS · KABARIWALA'), findsOneWidget);
    expect(find.text('Find open pickups nearby'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(find.text('Collector jobs'), findsOneWidget);
    expect(repo.saved?.collectorWalkthroughSeen, isTrue);
    expect(repo.saved?.customerWalkthroughSeen, isFalse);
  });

  testWidgets('walkthrough exposes step progress to TalkBack', (tester) async {
    _useLargeSurface(tester);
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app(
      home: const WalkthroughScreen(role: 'customer'),
    ));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Step 1 of 4'), findsOneWidget);
    expect(find.bySemanticsLabel('Step 4 of 4'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('welcome and walkthrough fit at 200% text scale', (tester) async {
    _useLargeSurface(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(_app(home: const WelcomeScreen()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('I have scrap to sell'), findsOneWidget);

    await tester.pumpWidget(_app(
      home: const WalkthroughScreen(role: 'customer'),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('See today\u2019s rates'), findsOneWidget);
  });
}
