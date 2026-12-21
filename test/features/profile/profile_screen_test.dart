import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:smartkabari/core/di/providers.dart';
import 'package:smartkabari/core/error/app_failure.dart';
import 'package:smartkabari/core/router/routes.dart';
import 'package:smartkabari/core/theme/app_theme.dart';
import 'package:smartkabari/core/widgets/widgets.dart';
import 'package:smartkabari/domain/enums.dart';
import 'package:smartkabari/domain/models/app_notification.dart';
import 'package:smartkabari/domain/models/app_settings.dart';
import 'package:smartkabari/domain/models/booking.dart';
import 'package:smartkabari/domain/models/collector_earnings.dart';
import 'package:smartkabari/domain/models/profile.dart';
import 'package:smartkabari/features/profile/presentation/profile_screen.dart';

import '../../fakes/fake_repositories.dart';

const _profile = Profile(
  id: 'user-1',
  fullName: 'Ayesha Khan',
  phone: '03001234567',
  city: 'Islamabad',
  area: 'G-11',
  role: UserRole.customer,
  accountStatus: AccountStatus.active,
);

Profile _collectorProfile() => Profile(
      id: 'collector-1',
      fullName: 'Bilal Ahmed',
      phone: '03009876543',
      city: 'Islamabad',
      area: 'G-10',
      role: UserRole.collector,
      accountStatus: AccountStatus.active,
      statusReason: 'Documents verified',
      approvedAt: DateTime(2026, 1, 15),
      deletionRequestedAt: DateTime(2026, 12, 20),
      createdAt: DateTime(2026, 1, 10),
    );

Booking _job(String id, BookingStatus status) => Booking(
      id: id,
      slipNo: 'SK-$id',
      status: status,
      addressLine: 'House 1, Street 2',
      area: 'G-10',
      city: 'Islamabad',
      pickupDate: DateTime(2026, 12, 1),
      slot: PickupSlot.morning,
      estimatedTotalPaisa: 100000,
      items: const [],
    );

GoRouter _router() => GoRouter(
      initialLocation: AppRoutes.customerProfile,
      routes: [
        GoRoute(
          path: AppRoutes.customerProfile,
          builder: (_, __) => const ProfileScreen(),
        ),
        for (final entry in const {
          AppRoutes.activity: 'Activity screen',
          AppRoutes.customerAddresses: 'Saved addresses screen',
          AppRoutes.help: 'Help screen',
          AppRoutes.support: 'Support screen',
          AppRoutes.privacy: 'Privacy screen',
          AppRoutes.terms: 'Terms screen',
        }.entries)
          GoRoute(
            path: entry.key,
            builder: (_, __) => Scaffold(
              appBar: AppBar(title: const Text('Back')),
              body: Text(entry.value),
            ),
          ),
      ],
    );

Widget _app({
  required FakeAuthRepository auth,
  required FakeProfileRepository profiles,
  FakeAdminRepository? admin,
  FakeCollectorRepository? collector,
  FakeNotificationRepository? notifications,
  FakeSettingsRepository? settingsRepo,
  AppSettings initialSettings = AppSettings.fallback,
}) =>
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        adminRepositoryProvider
            .overrideWithValue(admin ?? FakeAdminRepository()),
        profileRepositoryProvider.overrideWithValue(profiles),
        collectorRepositoryProvider
            .overrideWithValue(collector ?? FakeCollectorRepository()),
        notificationRepositoryProvider
            .overrideWithValue(notifications ?? FakeNotificationRepository()),
        savedAddressRepositoryProvider
            .overrideWithValue(FakeSavedAddressRepository()),
        supportRepositoryProvider.overrideWithValue(FakeSupportRepository()),
        settingsRepositoryProvider
            .overrideWithValue(settingsRepo ?? FakeSettingsRepository()),
        initialSettingsProvider.overrideWithValue(initialSettings),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light,
        routerConfig: _router(),
      ),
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

  testWidgets('renders avatar initials, role badge and read-only status',
      (tester) async {
    await tester.pumpWidget(_app(
      auth: FakeAuthRepository(userId: 'user-1'),
      profiles: FakeProfileRepository(_profile),
    ));
    await tester.pumpAndSettle();

    expect(find.text('AK'), findsOneWidget);
    expect(find.text('Ayesha Khan'), findsWidgets);
    expect(find.text('CUSTOMER'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.byType(AppTextField), findsNWidgets(3));
    expect(find.text('Full name'), findsOneWidget);
    expect(find.text('Phone'), findsOneWidget);
    expect(find.text('City'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
  });

  testWidgets('save calls updateMyProfile once and shows the snack',
      (tester) async {
    final auth = FakeAuthRepository(userId: 'user-1');
    final profiles = FakeProfileRepository(_profile);
    await tester.pumpWidget(_app(auth: auth, profiles: profiles));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField).at(0),
      'Ayesha Khan Updated',
    );
    await tester.pump();

    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(
      profiles.calls.where((call) => call == 'updateMyProfile').length,
      1,
    );
    expect(find.text('Profile updated.'), findsOneWidget);
  });

  testWidgets('PHONE_INVALID maps to the inline phone error', (tester) async {
    final auth = FakeAuthRepository(userId: 'user-1');
    final profiles = FakeProfileRepository(_profile);
    await tester.pumpWidget(_app(auth: auth, profiles: profiles));
    await tester.pumpAndSettle();

    profiles.failure = const AppFailure(
      code: 'PHONE_INVALID',
      message: 'Enter a valid Pakistani mobile number (03XX XXXXXXX).',
      isRetryable: false,
    );
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(
      find.text('Enter a valid Pakistani mobile number (03XX XXXXXXX).'),
      findsOneWidget,
    );
    expect(
      profiles.calls.where((call) => call == 'updateMyProfile').length,
      1,
    );
    expect(find.byIcon(Icons.error_outline), findsNothing);
    expect(find.text('Profile updated.'), findsNothing);
  });

  testWidgets('sign out dialog cancels and then confirms', (tester) async {
    final auth = FakeAuthRepository(userId: 'user-1');
    final profiles = FakeProfileRepository(_profile);
    await tester.pumpWidget(_app(auth: auth, profiles: profiles));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Sign out?'), findsOneWidget);
    expect(
      find.text('You will need to sign in again to request or track pickups.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(auth.calls, isNot(contains('signOut')));

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Sign out'),
      ),
    );
    await tester.pumpAndSettle();

    expect(auth.calls, contains('signOut'));
    expect(find.text('Please sign in'), findsOneWidget);
  });

  testWidgets('profile load error can be retried', (tester) async {
    final auth = FakeAuthRepository(userId: 'user-1');
    final profiles = FakeProfileRepository(_profile)
      ..failure = const AppFailure(
        code: 'NETWORK',
        message: 'Check your connection and try again.',
        isRetryable: true,
      );
    await tester.pumpWidget(_app(auth: auth, profiles: profiles));
    await tester.pumpAndSettle();

    expect(find.text('Check your connection and try again.'), findsOneWidget);

    profiles.failure = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('CUSTOMER'), findsOneWidget);
    expect(find.text('AK'), findsOneWidget);
  });

  testWidgets('hides Admin review from non-admins and shows it to admins',
      (tester) async {
    await tester.pumpWidget(_app(
      auth: FakeAuthRepository(userId: 'user-1'),
      profiles: FakeProfileRepository(_profile),
      admin: FakeAdminRepository(isAdminValue: false),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Admin review'), findsNothing);

    await tester.pumpWidget(_app(
      auth: FakeAuthRepository(userId: 'user-1'),
      profiles: FakeProfileRepository(_profile),
      admin: FakeAdminRepository(isAdminValue: true),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Admin review'), findsOneWidget);
  });

  testWidgets('theme choice and alert switches persist through settings',
      (tester) async {
    final settingsRepo = FakeSettingsRepository();
    await tester.pumpWidget(_app(
      auth: FakeAuthRepository(userId: 'user-1'),
      profiles: FakeProfileRepository(_profile),
      settingsRepo: settingsRepo,
    ));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ProfileScreen)),
    );
    expect(
      container.read(settingsControllerProvider).themePreference,
      AppThemePreference.system,
    );

    final themeControl = find.byType(SegmentedControl<AppThemePreference>);
    await tester.scrollUntilVisible(
      themeControl,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Appearance'), findsOneWidget);
    expect(
      find.descendant(of: themeControl, matching: find.text('System')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: themeControl, matching: find.text('Light')),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(of: themeControl, matching: find.text('Dark')),
    );
    await tester.pumpAndSettle();
    expect(
      container.read(settingsControllerProvider).themePreference,
      AppThemePreference.dark,
    );
    expect(settingsRepo.saved?.themePreference, AppThemePreference.dark);

    expect(find.text('Notifications'), findsOneWidget);
    expect(
      find.text(
        'Choose what you want to hear about. Preferences are saved on this '
        'device; push notifications are not enabled in this version.',
      ),
      findsOneWidget,
    );
    for (final title in [
      'Pickup updates',
      'Pickup reminders',
      'Price alerts',
    ]) {
      final tile = find.widgetWithText(SwitchListTile, title);
      await tester.scrollUntilVisible(
        tile,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(tile);
      await tester.pumpAndSettle();
    }

    final saved = settingsRepo.saved;
    expect(saved, isNotNull);
    expect(saved!.themePreference, AppThemePreference.dark);
    expect(saved.bookingUpdates, isFalse);
    expect(saved.pickupReminders, isFalse);
    expect(saved.priceAlerts, isTrue);
  });

  testWidgets('link tiles show unread count and navigate to each destination',
      (tester) async {
    final notifications = [
      AppNotification(
        id: 1,
        kind: 'booking_accepted',
        title: 'Kabariwala assigned',
        body: 'Rashid accepted your pickup.',
        createdAt: DateTime.now(),
      ),
      AppNotification(
        id: 2,
        kind: 'booking_completed',
        title: 'Pickup complete',
        body: 'Your pickup is closed.',
        createdAt: DateTime.now(),
      ),
      AppNotification(
        id: 3,
        kind: 'booking_accepted',
        title: 'Old update',
        body: 'Already read.',
        createdAt: DateTime.now(),
        readAt: DateTime.now(),
      ),
    ];
    await tester.pumpWidget(_app(
      auth: FakeAuthRepository(userId: 'user-1'),
      profiles: FakeProfileRepository(_profile),
      notifications: FakeNotificationRepository(notifications: notifications),
    ));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Activity & notifications'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('2 unread'), findsOneWidget);
    expect(
      find.text('Reuse your home or shop address'),
      findsOneWidget,
    );
    expect(find.text('Rates, estimates and receipts'), findsOneWidget);

    const links = [
      ('Activity & notifications', 'Activity screen'),
      ('Saved addresses', 'Saved addresses screen'),
      ('Help & FAQ', 'Help screen'),
      ('Contact support', 'Support screen'),
      ('Privacy policy', 'Privacy screen'),
      ('Terms of use', 'Terms screen'),
    ];
    for (final (title, marker) in links) {
      await tester.scrollUntilVisible(
        find.text(title),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
      expect(find.text(marker), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Ayesha Khan'), findsWidgets);
    }
  });

  testWidgets('collector sees stats, approval info and deletion badge',
      (tester) async {
    final profile = _collectorProfile();
    final collector = FakeCollectorRepository(
      jobs: [
        _job('j1', BookingStatus.completed),
        _job('j2', BookingStatus.completed),
        _job('j3', BookingStatus.accepted),
      ],
      earnings: const CollectorEarnings(totalPaisa: 157850, entries: []),
    );
    await tester.pumpWidget(_app(
      auth: FakeAuthRepository(userId: 'collector-1'),
      profiles: FakeProfileRepository(profile),
      collector: collector,
    ));
    await tester.pumpAndSettle();

    expect(find.text('Bilal Ahmed'), findsWidgets);
    expect(find.text('KABARIWALA'), findsWidgets);
    expect(find.text('DELETION PENDING'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Your record'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Your record'), findsOneWidget);
    expect(find.text('Completed jobs'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Total earnings'), findsOneWidget);
    expect(find.text('Rs 1,578.50'), findsOneWidget);
    expect(find.text('Approval status'), findsOneWidget);
    expect(find.text('Approved'), findsOneWidget);
    expect(find.text('Member since'), findsOneWidget);
    expect(find.text('10 Jan 2026'), findsOneWidget);
    expect(find.text('Admin note: Documents verified'), findsOneWidget);
    expect(
      collector.calls.where((call) => call == 'fetchMyCollectorJobs').length,
      1,
    );
    expect(
      collector.calls.where((call) => call == 'fetchMyEarnings').length,
      1,
    );

    await tester.scrollUntilVisible(
      find.text('Help & FAQ'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Saved addresses'), findsNothing);
    expect(find.text('How pickups and earnings work'), findsOneWidget);
  });

  testWidgets('profile fits at 200% text scale', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(_app(
      auth: FakeAuthRepository(userId: 'user-1'),
      profiles: FakeProfileRepository(_profile),
    ));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.text('Sign out'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Sign out'), findsOneWidget);
  });
}
