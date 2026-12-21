import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartkabari/core/connectivity/connectivity_bus.dart';
import 'package:smartkabari/core/di/providers.dart';
import 'package:smartkabari/core/error/app_failure.dart';
import 'package:smartkabari/core/theme/app_theme.dart';
import 'package:smartkabari/core/widgets/offline_banner.dart';
import 'package:smartkabari/domain/models/app_settings.dart';
import 'package:smartkabari/domain/models/saved_address.dart';
import 'package:smartkabari/features/addresses/application/saved_addresses_controller.dart';

import '../../fakes/fake_repositories.dart';

const _saved = SavedAddress(
  id: 'a1',
  label: 'Home',
  addressLine: 'House 12, Street 4, G-11/3',
  area: 'G-11',
  city: 'Islamabad',
);

ProviderContainer _container({
  FakeSettingsRepository? settingsRepo,
  AppSettings? initial,
}) {
  final container = ProviderContainer(
    overrides: [
      settingsRepositoryProvider
          .overrideWithValue(settingsRepo ?? FakeSettingsRepository()),
      initialSettingsProvider.overrideWithValue(initial),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Widget _bannerApp() => MaterialApp(
      theme: AppTheme.light,
      home: const Scaffold(body: OfflineBanner()),
    );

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
  setUp(ConnectivityBus.instance.reset);
  tearDown(ConnectivityBus.instance.reset);

  group('themeModeFor', () {
    test('maps every theme preference to Flutter ThemeMode', () {
      expect(themeModeFor(AppThemePreference.system), ThemeMode.system);
      expect(themeModeFor(AppThemePreference.light), ThemeMode.light);
      expect(themeModeFor(AppThemePreference.dark), ThemeMode.dark);
    });

    test('parses known wire values and falls back to system', () {
      expect(AppThemePreference.fromWire('light'), AppThemePreference.light);
      expect(AppThemePreference.fromWire('dark'), AppThemePreference.dark);
      expect(AppThemePreference.fromWire('system'), AppThemePreference.system);
      expect(AppThemePreference.fromWire(null), AppThemePreference.system);
      expect(
          AppThemePreference.fromWire('nonsense'), AppThemePreference.system);
      expect(AppThemePreference.dark.wire, 'dark');
    });
  });

  group('SettingsController', () {
    testWidgets('uses preloaded settings without loading from storage',
        (tester) async {
      await tester.pumpWidget(const SizedBox());
      final repo = FakeSettingsRepository();
      final container = _container(
        settingsRepo: repo,
        initial: const AppSettings(
          themePreference: AppThemePreference.dark,
          welcomeSeen: true,
        ),
      );
      final state = container.read(settingsControllerProvider);

      expect(state.themePreference, AppThemePreference.dark);
      expect(state.welcomeSeen, isTrue);
      expect(repo.calls, isEmpty);
    });

    testWidgets('starts on the safe fallback and loads stored settings',
        (tester) async {
      await tester.pumpWidget(const SizedBox());
      final repo = FakeSettingsRepository(
        initial: const AppSettings(
          themePreference: AppThemePreference.light,
          welcomeSeen: true,
          customerWalkthroughSeen: true,
          priceAlerts: true,
        ),
      );
      final container = _container(settingsRepo: repo);

      expect(container.read(settingsControllerProvider).welcomeSeen, isTrue);
      expect(
        container.read(settingsControllerProvider).themePreference,
        AppThemePreference.system,
      );

      await tester.pump();
      await tester.pump();

      final state = container.read(settingsControllerProvider);
      expect(repo.calls, ['load']);
      expect(state.themePreference, AppThemePreference.light);
      expect(state.priceAlerts, isTrue);
    });

    testWidgets('keeps the fallback when storage load fails', (tester) async {
      await tester.pumpWidget(const SizedBox());
      final repo = FakeSettingsRepository()
        ..loadFailure = const AppFailure(
          code: 'STORAGE',
          message: 'Local storage unavailable.',
          isRetryable: false,
        );
      final container = _container(settingsRepo: repo);

      // First read starts on the fallback and schedules the storage load.
      expect(
        container.read(settingsControllerProvider).themePreference,
        AppThemePreference.system,
      );
      await tester.pump();
      await tester.pump();

      final state = container.read(settingsControllerProvider);
      expect(repo.calls, ['load']);
      expect(state.welcomeSeen, isTrue);
      expect(state.customerWalkthroughSeen, isTrue);
      expect(state.collectorWalkthroughSeen, isTrue);
      expect(state.themePreference, AppThemePreference.system);
    });

    testWidgets('mutations update state and persist each setting',
        (tester) async {
      await tester.pumpWidget(const SizedBox());
      final repo = FakeSettingsRepository();
      final container = _container(
        settingsRepo: repo,
        initial: const AppSettings(),
      );
      final controller = container.read(settingsControllerProvider.notifier);
      final sub = container.listen(settingsControllerProvider, (_, __) {});
      addTearDown(sub.close);

      await controller.setTheme(AppThemePreference.dark);
      var state = container.read(settingsControllerProvider);
      expect(state.themePreference, AppThemePreference.dark);
      expect(repo.saved?.themePreference, AppThemePreference.dark);

      await controller.markWelcomeSeen();
      expect(container.read(settingsControllerProvider).welcomeSeen, isTrue);
      expect(repo.saved?.welcomeSeen, isTrue);

      await controller.markWalkthroughSeen(isCollector: false);
      state = container.read(settingsControllerProvider);
      expect(state.customerWalkthroughSeen, isTrue);
      expect(state.collectorWalkthroughSeen, isFalse);
      expect(repo.saved?.customerWalkthroughSeen, isTrue);

      await controller.markWalkthroughSeen(isCollector: true);
      state = container.read(settingsControllerProvider);
      expect(state.collectorWalkthroughSeen, isTrue);
      expect(repo.saved?.collectorWalkthroughSeen, isTrue);

      await controller.setBookingUpdates(false);
      expect(
          container.read(settingsControllerProvider).bookingUpdates, isFalse);
      expect(repo.saved?.bookingUpdates, isFalse);

      await controller.setPickupReminders(false);
      expect(
        container.read(settingsControllerProvider).pickupReminders,
        isFalse,
      );
      expect(repo.saved?.pickupReminders, isFalse);

      await controller.setPriceAlerts(true);
      expect(container.read(settingsControllerProvider).priceAlerts, isTrue);
      expect(repo.saved?.priceAlerts, isTrue);
      expect(repo.calls.where((c) => c == 'save').length, 7);
    });

    testWidgets('a save failure keeps the new value for the session',
        (tester) async {
      await tester.pumpWidget(const SizedBox());
      final repo = FakeSettingsRepository()
        ..saveFailure = const AppFailure(
          code: 'STORAGE',
          message: 'Local storage unavailable.',
          isRetryable: false,
        );
      final container = _container(
        settingsRepo: repo,
        initial: const AppSettings(),
      );
      final controller = container.read(settingsControllerProvider.notifier);
      final sub = container.listen(settingsControllerProvider, (_, __) {});
      addTearDown(sub.close);

      await controller.setTheme(AppThemePreference.light);

      expect(
        container.read(settingsControllerProvider).themePreference,
        AppThemePreference.light,
      );
      expect(repo.saved, isNull);
    });

    testWidgets('a local mutation wins over a slower storage load',
        (tester) async {
      await tester.pumpWidget(const SizedBox());
      final repo = _SlowLoadSettingsRepository(
        initial: const AppSettings(themePreference: AppThemePreference.light),
      );
      final container = ProviderContainer(
        overrides: [settingsRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);
      final sub = container.listen(settingsControllerProvider, (_, __) {});
      addTearDown(sub.close);

      await container
          .read(settingsControllerProvider.notifier)
          .setTheme(AppThemePreference.dark);
      repo.complete();
      await tester.pump();
      await tester.pump();

      expect(
        container.read(settingsControllerProvider).themePreference,
        AppThemePreference.dark,
      );
    });
  });

  group('ConnectivityBus', () {
    test('network and timeout failures flip offline; server replies recover',
        () {
      final bus = ConnectivityBus.instance;
      expect(bus.isOffline, isFalse);

      bus.reportFailure('NETWORK');
      expect(bus.isOffline, isTrue);
      expect(bus.epoch.value, 0);

      // Repeating a network failure while already offline does not re-bump.
      bus.reportFailure('NETWORK');
      expect(bus.isOffline, isTrue);
      expect(bus.epoch.value, 0);

      bus.reportFailure('VALIDATION');
      expect(bus.isOffline, isFalse);
      expect(bus.epoch.value, 1);

      bus.reportFailure('TIMEOUT');
      expect(bus.isOffline, isTrue);
      bus.reportOnline();
      expect(bus.isOffline, isFalse);
      expect(bus.epoch.value, 2);
    });

    test('reportOnline while already online does not bump the epoch', () {
      final bus = ConnectivityBus.instance;
      bus.reportOnline();
      bus.reportOnline();
      expect(bus.epoch.value, 0);
    });

    test('ping without Supabase config just mirrors the offline flag',
        () async {
      final bus = ConnectivityBus.instance;
      expect(await bus.ping(), isTrue);
      bus.reportFailure('NETWORK');
      expect(await bus.ping(), isFalse);
      expect(bus.retrying.value, isFalse);
    });

    test('reset clears every signal', () {
      final bus = ConnectivityBus.instance;
      bus.reportFailure('NETWORK');
      bus.retrying.value = true;
      bus.reset();
      expect(bus.isOffline, isFalse);
      expect(bus.retrying.value, isFalse);
      expect(bus.epoch.value, 0);
    });
  });

  group('ReconnectSignal', () {
    testWidgets('notifies listeners only when the epoch advances',
        (tester) async {
      await tester.pumpWidget(const SizedBox());
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final signal = container.read(reconnectSignalProvider);
      var notifications = 0;
      void listener() => notifications++;
      signal.addListener(listener);
      addTearDown(() => signal.removeListener(listener));

      ConnectivityBus.instance.reportOnline();
      expect(notifications, 0);

      ConnectivityBus.instance.reportFailure('NETWORK');
      expect(notifications, 0);

      ConnectivityBus.instance.reportOnline();
      expect(notifications, 1);
    });

    testWidgets('saved addresses refetch when connectivity returns',
        (tester) async {
      await tester.pumpWidget(const SizedBox());
      final repo = FakeSavedAddressRepository(addresses: const [_saved]);
      final container = ProviderContainer(
        overrides: [savedAddressRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);
      final sub = container.listen(savedAddressesProvider, (_, __) {});

      final initial = await container.read(savedAddressesProvider.future);
      expect(initial, hasLength(1));
      expect(
        repo.calls.where((c) => c == 'fetchMyAddresses').length,
        1,
      );

      ConnectivityBus.instance.reportFailure('NETWORK');
      ConnectivityBus.instance.reportOnline();
      await tester.pump();
      await tester.pump();
      final refreshed = await container.read(savedAddressesProvider.future);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump(const Duration(milliseconds: 1));

      expect(refreshed, hasLength(1));
      expect(
        repo.calls.where((c) => c == 'fetchMyAddresses').length,
        2,
      );

      // Close the listener while the fake clock is still running so the
      // auto-dispose cleanup timers are drained before the test ends.
      sub.close();
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump(const Duration(milliseconds: 1));
    });
  });

  group('OfflineBanner', () {
    testWidgets('is hidden while online', (tester) async {
      _useLargeSurface(tester);
      await tester.pumpWidget(_bannerApp());
      await tester.pump();

      expect(
          find.text("You're offline. Retrying automatically…"), findsNothing);
      expect(find.text('Retry now'), findsNothing);
    });

    testWidgets('appears when offline and offers a manual retry',
        (tester) async {
      _useLargeSurface(tester);
      await tester.pumpWidget(_bannerApp());
      await tester.pump();

      ConnectivityBus.instance.reportFailure('NETWORK');
      await tester.pump();
      await tester.pump();

      expect(
        find.text("You're offline. Retrying automatically…"),
        findsOneWidget,
      );
      expect(find.text('Retry now'), findsOneWidget);

      ConnectivityBus.instance.reportOnline();
      await tester.pump();
      await tester.pump();

      expect(
          find.text("You're offline. Retrying automatically…"), findsNothing);
    });

    testWidgets('shows the retrying copy and disables the button while pinging',
        (tester) async {
      _useLargeSurface(tester);
      await tester.pumpWidget(_bannerApp());
      await tester.pump();

      ConnectivityBus.instance.reportFailure('TIMEOUT');
      ConnectivityBus.instance.retrying.value = true;
      await tester.pump();

      expect(find.text('Checking connection…'), findsOneWidget);
      final button = tester.widget<TextButton>(
        find.widgetWithText(TextButton, 'Retry now'),
      );
      expect(button.onPressed, isNull);

      ConnectivityBus.instance.retrying.value = false;
      await tester.pump();
      expect(
        find.text("You're offline. Retrying automatically…"),
        findsOneWidget,
      );
    });

    testWidgets('announces offline state as a live region and fits at 200%',
        (tester) async {
      _useLargeSurface(tester);
      final handle = tester.ensureSemantics();
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(_bannerApp());
      ConnectivityBus.instance.reportFailure('NETWORK');
      await tester.pump();
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(
        find.text("You're offline. Retrying automatically…"),
        findsOneWidget,
      );
      final live = find.bySemanticsLabel(
        "You're offline. Retrying automatically…",
      );
      expect(live, findsOneWidget);
      expect(
        tester.getSemantics(live).flagsCollection.isLiveRegion,
        isTrue,
      );
      handle.dispose();
    });
  });
}

class _SlowLoadSettingsRepository extends FakeSettingsRepository {
  _SlowLoadSettingsRepository({super.initial});
  final _gate = Completer<AppSettings>();

  void complete() => _gate.complete(initial);

  @override
  Future<AppSettings> load() {
    calls.add('load');
    return _gate.future;
  }
}
