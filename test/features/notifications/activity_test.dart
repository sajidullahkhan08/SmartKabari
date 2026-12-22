import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:smartkabari/core/di/providers.dart';
import 'package:smartkabari/core/error/app_failure.dart';
import 'package:smartkabari/core/formatting/dates.dart';
import 'package:smartkabari/core/theme/app_theme.dart';
import 'package:smartkabari/domain/enums.dart';
import 'package:smartkabari/domain/models/app_notification.dart';
import 'package:smartkabari/domain/models/app_settings.dart';
import 'package:smartkabari/domain/models/profile.dart';
import 'package:smartkabari/features/notifications/presentation/activity_screen.dart';
import 'package:smartkabari/features/notifications/presentation/notification_bell.dart';

import '../../fakes/fake_repositories.dart';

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

List<AppNotification> _notes() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final yesterday = today.subtract(const Duration(days: 1));
  final earlier = today.subtract(const Duration(days: 3));
  return [
    AppNotification(
      id: 1,
      kind: 'booking_accepted',
      title: 'Kabariwala assigned',
      body: 'Rashid Ali accepted your pickup.',
      bookingId: 'b1',
      createdAt: today.add(const Duration(hours: 1)),
    ),
    AppNotification(
      id: 2,
      kind: 'booking_completed',
      title: 'Pickup completed',
      body: 'Cash payment confirmed. Receipt ready.',
      bookingId: 'b2',
      createdAt: yesterday.add(const Duration(hours: 1)),
      readAt: yesterday.add(const Duration(hours: 2)),
    ),
    AppNotification(
      id: 3,
      kind: 'support_update',
      title: 'Support replied',
      body: 'We answered your request.',
      createdAt: earlier.add(const Duration(hours: 1)),
    ),
  ];
}

Widget _app({
  required FakeNotificationRepository notes,
  Widget home = const ActivityScreen(),
  Profile profile = _customer,
}) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, __) => home),
      GoRoute(
        path: '/activity',
        builder: (_, __) => const ActivityScreen(),
      ),
      GoRoute(
        path: '/customer/pickups/:bookingId/receipt',
        builder: (_, state) => Scaffold(
          body: Text('Receipt ${state.pathParameters['bookingId']}'),
        ),
      ),
      GoRoute(
        path: '/customer/pickups/:bookingId',
        builder: (_, state) => Scaffold(
          body: Text('Pickup detail ${state.pathParameters['bookingId']}'),
        ),
      ),
      GoRoute(
        path: '/collector/active',
        builder: (_, __) => const Scaffold(body: Text('Collector active')),
      ),
    ],
  );
  return ProviderScope(
    overrides: [
      notificationRepositoryProvider.overrideWithValue(notes),
      initialSettingsProvider.overrideWithValue(const AppSettings()),
      settingsRepositoryProvider.overrideWithValue(FakeSettingsRepository()),
      authRepositoryProvider
          .overrideWithValue(FakeAuthRepository(userId: profile.id)),
      profileRepositoryProvider
          .overrideWithValue(FakeProfileRepository(profile)),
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
  testWidgets('groups notifications into Today, Yesterday and Earlier',
      (tester) async {
    _useLargeSurface(tester);
    await tester.pumpWidget(_app(
      notes: FakeNotificationRepository(notifications: _notes()),
    ));
    await tester.pumpAndSettle();

    final now = DateTime.now();
    final earlierDay = DateTime(now.year, now.month, now.day)
        .subtract(const Duration(days: 3));
    final earlierLabel = Dates.formatDate(earlierDay).toUpperCase();
    expect(find.text('TODAY'), findsOneWidget);
    expect(find.text('YESTERDAY'), findsOneWidget);
    expect(find.text(earlierLabel), findsOneWidget);
    expect(find.text('Kabariwala assigned'), findsOneWidget);
    expect(find.text('Pickup completed'), findsOneWidget);
    expect(find.text('Support replied'), findsOneWidget);
    expect(find.text('Mark all read'), findsOneWidget);

    final todayY = tester.getTopLeft(find.text('TODAY')).dy;
    final assignedY = tester.getTopLeft(find.text('Kabariwala assigned')).dy;
    final yesterdayY = tester.getTopLeft(find.text('YESTERDAY')).dy;
    expect(todayY, lessThan(assignedY));
    expect(assignedY, lessThan(yesterdayY));
  });

  testWidgets('unread tiles announce their state; read ones do not',
      (tester) async {
    _useLargeSurface(tester);
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app(
      notes: FakeNotificationRepository(notifications: _notes()),
    ));
    await tester.pumpAndSettle();

    expect(
      find.bySemanticsLabel(
        'Unread. Kabariwala assigned. Rashid Ali accepted your pickup.',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        'Pickup completed. Cash payment confirmed. Receipt ready.',
      ),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('mark all read calls the repository and clears the action',
      (tester) async {
    _useLargeSurface(tester);
    final notes = FakeNotificationRepository(notifications: _notes());
    await tester.pumpWidget(_app(notes: notes));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mark all read'));
    await tester.pumpAndSettle();

    expect(notes.calls, contains('markAllRead'));
    expect(notes.notifications.every((note) => note.isRead), isTrue);
    expect(find.text('Mark all read'), findsNothing);
  });

  testWidgets('opening an unread pickup note marks it read and opens detail',
      (tester) async {
    _useLargeSurface(tester);
    final notes = FakeNotificationRepository(notifications: _notes());
    await tester.pumpWidget(_app(notes: notes));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kabariwala assigned'));
    await tester.pumpAndSettle();

    expect(notes.calls, contains('markRead:1'));
    expect(find.text('Pickup detail b1'), findsOneWidget);
  });

  testWidgets('opening a completed note goes straight to the receipt',
      (tester) async {
    _useLargeSurface(tester);
    final notes = FakeNotificationRepository(notifications: _notes());
    await tester.pumpWidget(_app(notes: notes));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pickup completed'));
    await tester.pumpAndSettle();

    expect(notes.calls, isNot(contains('markRead:2')));
    expect(find.text('Receipt b2'), findsOneWidget);
  });

  testWidgets('collector notifications open the active pickups tab',
      (tester) async {
    _useLargeSurface(tester);
    final notes = FakeNotificationRepository(notifications: [
      AppNotification(
        id: 9,
        kind: 'booking_assigned',
        title: 'New pickup assigned',
        body: 'Open your active pickups to start the trip.',
        bookingId: 'b9',
        createdAt: DateTime.now(),
      ),
    ]);
    await tester.pumpWidget(_app(notes: notes, profile: _collector));
    await tester.pumpAndSettle();

    await tester.tap(find.text('New pickup assigned'));
    await tester.pumpAndSettle();

    expect(notes.calls, contains('markRead:9'));
    expect(find.text('Collector active'), findsOneWidget);
  });

  testWidgets('empty feed shows the empty state', (tester) async {
    _useLargeSurface(tester);
    await tester.pumpWidget(_app(notes: FakeNotificationRepository()));
    await tester.pumpAndSettle();

    expect(find.text('No activity yet'), findsOneWidget);
    expect(
      find.text('Pickup updates and account messages will appear here.'),
      findsOneWidget,
    );
    expect(find.text('Mark all read'), findsNothing);
  });

  testWidgets('load failure shows the error and retry reloads the feed',
      (tester) async {
    _useLargeSurface(tester);
    final notes = FakeNotificationRepository(notifications: _notes())
      ..failure = const AppFailure(
        code: 'NETWORK',
        message: 'Check your connection and try again.',
        isRetryable: true,
      );
    await tester.pumpWidget(_app(notes: notes));
    await tester.pumpAndSettle();

    expect(find.text('Check your connection and try again.'), findsOneWidget);
    expect(find.text('Kabariwala assigned'), findsNothing);

    notes.failure = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Kabariwala assigned'), findsOneWidget);
  });

  testWidgets('mark all failure keeps the unread action and shows a snack',
      (tester) async {
    _useLargeSurface(tester);
    final notes = FakeNotificationRepository(notifications: _notes())
      ..markFailure = const AppFailure(
        code: 'NETWORK',
        message: 'Check your connection and try again.',
        isRetryable: true,
      );
    await tester.pumpWidget(_app(notes: notes));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mark all read'));
    await tester.pumpAndSettle();

    expect(find.text('Check your connection and try again.'), findsOneWidget);
    expect(find.text('Mark all read'), findsOneWidget);
  });

  testWidgets('bell shows the unread count and opens Activity', (tester) async {
    _useLargeSurface(tester);
    await tester.pumpWidget(_app(
      notes: FakeNotificationRepository(notifications: _notes()),
      home: Scaffold(
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: AppBar(actions: const [NotificationBell()]),
        ),
        body: const Text('Home body'),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Activity, 2 unread'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);

    await tester.tap(find.byType(NotificationBell));
    await tester.pumpAndSettle();
    expect(find.text('TODAY'), findsOneWidget);
  });

  testWidgets('bell caps the badge at 9+', (tester) async {
    _useLargeSurface(tester);
    final many = [
      for (var i = 1; i <= 11; i++)
        AppNotification(
          id: i,
          kind: 'booking_accepted',
          title: 'Update $i',
          body: 'Body $i',
          createdAt: DateTime.now(),
        ),
    ];
    await tester.pumpWidget(_app(
      notes: FakeNotificationRepository(notifications: many),
      home: Scaffold(
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: AppBar(actions: const [NotificationBell()]),
        ),
        body: const Text('Home body'),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Activity, 11 unread'), findsOneWidget);
    expect(find.text('9+'), findsOneWidget);
  });

  testWidgets('activity fits at 200% text scale', (tester) async {
    _useLargeSurface(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(_app(
      notes: FakeNotificationRepository(notifications: _notes()),
    ));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Kabariwala assigned'), findsOneWidget);
  });
}
