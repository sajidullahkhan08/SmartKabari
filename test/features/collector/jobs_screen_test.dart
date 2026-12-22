import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:smartkabari/core/di/providers.dart';
import 'package:smartkabari/core/error/app_failure.dart';
import 'package:smartkabari/core/theme/app_theme.dart';
import 'package:smartkabari/core/widgets/widgets.dart';
import 'package:smartkabari/domain/enums.dart';
import 'package:smartkabari/domain/models/booking.dart';
import 'package:smartkabari/domain/models/open_job.dart';
import 'package:smartkabari/features/collector/presentation/collector_jobs_screen.dart';
import 'package:smartkabari/features/collector/presentation/widgets/job_card.dart';

import '../../fakes/fake_repositories.dart';

OpenJob _job(
  String id,
  String area, {
  String slip = 'SK-261206-0001',
  DateTime? pickupDate,
  PickupSlot slot = PickupSlot.morning,
  int totalGrams = 17000,
  int estimatedTotalPaisa = 115800,
}) =>
    OpenJob(
      id: id,
      slipNo: slip,
      area: area,
      city: 'Islamabad',
      pickupDate: pickupDate ?? DateTime(2026, 12, 6),
      slot: slot,
      itemCount: 3,
      totalGrams: totalGrams,
      estimatedTotalPaisa: estimatedTotalPaisa,
    );

/// The private side of the same booking. None of this may reach the list.
final _private = Booking(
  id: 'j1',
  slipNo: 'SK-261206-0001',
  status: BookingStatus.requested,
  addressLine: 'House 12, Street 4, G-11/3',
  area: 'G-11',
  city: 'Islamabad',
  pickupDate: DateTime(2026, 12, 6),
  slot: PickupSlot.morning,
  estimatedTotalPaisa: 115800,
  items: const [],
  customerName: 'Ayesha Khan',
  customerPhone: '03001234567',
  notes: 'Ring the bell twice',
);

Widget _app(FakeCollectorRepository repo) {
  final router = GoRouter(
    initialLocation: '/collector/jobs',
    routes: [
      GoRoute(
        path: '/collector/jobs',
        builder: (_, __) => const CollectorJobsScreen(),
      ),
      GoRoute(
        path: '/collector/jobs/:bookingId',
        builder: (_, state) => Scaffold(
          appBar: AppBar(),
          body: Text('Detail ${state.pathParameters['bookingId']}'),
        ),
      ),
    ],
  );
  return ProviderScope(
    overrides: [
      collectorRepositoryProvider.overrideWithValue(repo),
      notificationRepositoryProvider
          .overrideWithValue(FakeNotificationRepository()),
    ],
    child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
  );
}

List<String> _cardIds(WidgetTester tester) => tester
    .widgetList<JobCard>(find.byType(JobCard))
    .map((card) => card.job.id)
    .toList();

Future<void> _chooseSort(WidgetTester tester, String label) async {
  await tester.tap(find.byTooltip('Sort by'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

Future<void> _pickArea(WidgetTester tester, String area) async {
  await tester.tap(find.byType(AppDropdownField));
  await tester.pumpAndSettle();
  final sheet = find.byType(AreaPickerSheet);
  await tester.enterText(
    find.descendant(of: sheet, matching: find.byType(TextField)),
    area,
  );
  await tester.pumpAndSettle();
  await tester.tap(
    find
        .descendant(of: sheet, matching: find.widgetWithText(ListTile, area))
        .first,
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    final view = TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .views
        .first;
    view.physicalSize = const Size(1080, 2400);
    view.devicePixelRatio = 1;
  });

  tearDown(() {
    final view = TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .views
        .first;
    view.resetPhysicalSize();
    view.resetDevicePixelRatio();
  });

  testWidgets('renders header, caption and job cards', (tester) async {
    final repo = FakeCollectorRepository(
      openJobs: [_job('j1', 'G-11'), _job('j2', 'G-10', slip: 'SK-2')],
    );
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    expect(find.text('Jobs near you'), findsOneWidget);
    expect(
        find.text('No names or addresses until you accept.'), findsOneWidget);
    expect(find.byType(JobCard), findsNWidgets(2));
    expect(find.text('G-11 · Islamabad'), findsOneWidget);
    expect(find.text('3 materials · 17 kg'), findsNWidgets(2));
    expect(find.text('Rs 1,158'), findsNWidgets(2));
    expect(find.text('Sun 6 Dec · Morning'), findsNWidgets(2));
    expect(find.text('View'), findsNWidgets(2));
    expect(repo.calls, contains('fetchOpenJobs'));
  });

  testWidgets('never renders customer identity, phone, address or notes',
      (tester) async {
    final repo = FakeCollectorRepository(openJobs: [_job('j1', 'G-11')])
      ..jobs = [_private];
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    final texts = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? t.textSpan?.toPlainText() ?? '')
        .join('\n');
    for (final secret in [
      _private.customerName!,
      _private.customerPhone!,
      _private.addressLine,
      _private.notes!,
    ]) {
      expect(texts, isNot(contains(secret)));
      expect(find.textContaining(secret), findsNothing);
    }
    for (final key in ['customerName', 'customerPhone', 'addressLine']) {
      expect(find.byKey(ValueKey(key)), findsNothing);
    }
    // The screen consumes only OpenJob; it never reads collector bookings.
    expect(repo.calls, isNot(contains('fetchMyCollectorJobs')));
  });

  testWidgets('area chips filter the loaded list locally', (tester) async {
    final repo = FakeCollectorRepository(
      openJobs: [_job('j1', 'G-11'), _job('j2', 'G-10', slip: 'SK-2')],
    );
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();
    final fetches = repo.calls.length;

    await _pickArea(tester, 'G-10');
    expect(find.byType(JobCard), findsOneWidget);
    expect(find.text('G-10 · Islamabad'), findsOneWidget);
    expect(find.text('G-11 · Islamabad'), findsNothing);

    await tester.tap(find.byTooltip('Clear area filter'));
    await tester.pumpAndSettle();
    expect(find.byType(JobCard), findsNWidgets(2));
    expect(repo.calls.length, fetches, reason: 'filtering is local');
  });

  testWidgets('empty list shows the empty state', (tester) async {
    await tester.pumpWidget(_app(FakeCollectorRepository()));
    await tester.pumpAndSettle();

    expect(find.text('No open pickups right now'), findsOneWidget);
    expect(
      find.text('Pull to refresh or check again in a few minutes.'),
      findsOneWidget,
    );
  });

  testWidgets('error shows ErrorState and retry refetches', (tester) async {
    final repo = FakeCollectorRepository(openJobs: [_job('j1', 'G-11')])
      ..failure = const AppFailure(
        code: 'NETWORK',
        message: 'Check your connection and try again.',
        isRetryable: true,
      );
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    expect(find.text('Check your connection and try again.'), findsOneWidget);
    repo.failure = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byType(JobCard), findsOneWidget);
  });

  testWidgets('tapping a card opens the job detail route', (tester) async {
    final repo = FakeCollectorRepository(openJobs: [_job('j1', 'G-11')]);
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(JobCard));
    await tester.pumpAndSettle();
    expect(find.text('Detail j1'), findsOneWidget);
  });

  testWidgets(
      'sort menu reorders the local list by soonest, weight, value, area',
      (tester) async {
    final repo = FakeCollectorRepository(openJobs: [
      _job(
        'j1',
        'G-11',
        pickupDate: DateTime(2026, 12, 6),
        totalGrams: 17000,
        estimatedTotalPaisa: 115800,
      ),
      _job(
        'j2',
        'G-10',
        slip: 'SK-2',
        pickupDate: DateTime(2026, 12, 7),
        slot: PickupSlot.evening,
        totalGrams: 25000,
        estimatedTotalPaisa: 150000,
      ),
      _job(
        'j3',
        'G-12',
        slip: 'SK-3',
        pickupDate: DateTime(2026, 12, 5),
        slot: PickupSlot.afternoon,
        totalGrams: 5000,
        estimatedTotalPaisa: 200000,
      ),
    ]);
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();
    final fetches = repo.calls.length;

    expect(_cardIds(tester), ['j3', 'j1', 'j2']);

    await tester.tap(find.byTooltip('Sort by'));
    await tester.pumpAndSettle();
    expect(find.text('Soonest first'), findsWidgets);
    expect(find.text('Heaviest first'), findsOneWidget);
    expect(find.text('Highest value'), findsOneWidget);
    expect(find.text('Area (A–Z)'), findsOneWidget);
    await tester.tap(find.text('Heaviest first').last);
    await tester.pumpAndSettle();
    expect(_cardIds(tester), ['j2', 'j1', 'j3']);

    await _chooseSort(tester, 'Highest value');
    expect(_cardIds(tester), ['j3', 'j2', 'j1']);

    await _chooseSort(tester, 'Area (A–Z)');
    expect(_cardIds(tester), ['j2', 'j1', 'j3']);

    await _chooseSort(tester, 'Soonest first');
    expect(_cardIds(tester), ['j3', 'j1', 'j2']);
    expect(repo.calls.length, fetches, reason: 'sorting is local');
  });

  testWidgets('newly arriving pickups get a NEW badge until opened',
      (tester) async {
    final handle = tester.ensureSemantics();
    final repo = FakeCollectorRepository(openJobs: [_job('j1', 'G-11')]);
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();
    expect(_cardIds(tester), ['j1']);
    expect(find.text('NEW'), findsNothing);

    repo.openJobs = [_job('j1', 'G-11'), _job('j2', 'G-10', slip: 'SK-2')];
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(_cardIds(tester), ['j1', 'j2']);
    final cards = tester.widgetList<JobCard>(find.byType(JobCard)).toList();
    expect(cards[0].isNew, isFalse);
    expect(cards[1].isNew, isTrue);
    expect(find.text('NEW'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'^New\. Open pickup in G-10')),
      findsOneWidget,
    );

    await tester.tap(find.byType(JobCard).at(1));
    await tester.pumpAndSettle();
    expect(find.text('Detail j2'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    final after = tester.widgetList<JobCard>(find.byType(JobCard)).toList();
    expect(after.every((card) => !card.isNew), isTrue);
    expect(find.text('NEW'), findsNothing);
    handle.dispose();
  });

  testWidgets('jobs screen fits at 200% text scale', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final repo = FakeCollectorRepository(
      openJobs: [_job('j1', 'G-11'), _job('j2', 'G-10', slip: 'SK-2')],
    );
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(JobCard), findsNWidgets(2));
  });
}
