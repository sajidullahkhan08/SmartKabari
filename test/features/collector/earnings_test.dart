import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:smartkabari/core/di/providers.dart';
import 'package:smartkabari/core/error/app_failure.dart';
import 'package:smartkabari/core/router/routes.dart';
import 'package:smartkabari/core/theme/app_theme.dart';
import 'package:smartkabari/core/widgets/widgets.dart';
import 'package:smartkabari/domain/models/collector_earnings.dart';
import 'package:smartkabari/features/collector/presentation/collector_earnings_screen.dart';

import '../../fakes/fake_repositories.dart';

final _entries = [
  EarningsEntry(
    slipNo: 'SK-261206-0001',
    amountPaisa: 115800,
    paidAt: DateTime(2026, 12, 6),
  ),
  EarningsEntry(
    slipNo: 'SK-261207-0002',
    amountPaisa: 42050,
    paidAt: DateTime(2026, 12, 7),
  ),
];

Widget _app(FakeCollectorRepository repo) {
  final router = GoRouter(
    initialLocation: AppRoutes.collectorEarnings,
    routes: [
      GoRoute(
        path: AppRoutes.collectorEarnings,
        builder: (_, __) => const CollectorEarningsScreen(),
      ),
      GoRoute(
        path: '/customer/pickups/:bookingId/receipt',
        builder: (_, state) => Scaffold(
          appBar: AppBar(),
          body: Text('Receipt ${state.pathParameters['bookingId']}'),
        ),
      ),
    ],
  );
  return ProviderScope(
    overrides: [collectorRepositoryProvider.overrideWithValue(repo)],
    child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
  );
}

Finder _segment(String label) => find.descendant(
      of: find.byType(SegmentedControl<EarningsPeriod>),
      matching: find.text(label),
    );

/// Matches rendered text only, so the search field's own value is ignored.
Finder _textContaining(String value) => find.byWidgetPredicate(
      (widget) => widget is Text && (widget.data ?? '').contains(value),
    );

List<EarningsEntry> _recent() {
  final now = DateTime.now();
  return [
    EarningsEntry(slipNo: 'SK-TODAY', amountPaisa: 10000, paidAt: now),
    EarningsEntry(
      slipNo: 'SK-OLD',
      amountPaisa: 20000,
      paidAt: now.subtract(const Duration(days: 40)),
    ),
  ];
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

  testWidgets('total equals the sum of the visible entries', (tester) async {
    final earnings = CollectorEarnings(totalPaisa: 157850, entries: _entries);
    final repo = FakeCollectorRepository(earnings: earnings);
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    expect(repo.calls, ['fetchMyEarnings']);
    expect(find.text('Your earnings'), findsOneWidget);
    expect(
      earnings.entries.fold<int>(0, (sum, e) => sum + e.amountPaisa),
      earnings.totalPaisa,
    );
    // Hero total; the This month stat may show the same figure.
    expect(find.text('Rs 1,578.50'), findsWidgets);
    expect(find.text('From 2 completed pickups'), findsOneWidget);
    expect(find.text('2 completed pickups'), findsOneWidget);
  });

  testWidgets('each entry renders slip, date and amount', (tester) async {
    await tester.pumpWidget(_app(FakeCollectorRepository(
        earnings: CollectorEarnings(totalPaisa: 157850, entries: _entries))));
    await tester.pumpAndSettle();

    expect(find.text('SK-261206-0001 · 6 Dec 2026'), findsOneWidget);
    expect(find.text('SK-261207-0002 · 7 Dec 2026'), findsOneWidget);
    expect(find.text('Rs 1,158'), findsOneWidget);
    expect(find.text('Rs 420.50'), findsOneWidget);
  });

  testWidgets('empty state when nothing is earned yet', (tester) async {
    await tester.pumpWidget(_app(FakeCollectorRepository()));
    await tester.pumpAndSettle();

    expect(find.text('No earnings yet'), findsOneWidget);
    expect(
      find.text('Earnings appear here after a customer confirms a pickup.'),
      findsOneWidget,
    );
  });

  testWidgets('error state retries', (tester) async {
    final repo = FakeCollectorRepository(
        earnings: CollectorEarnings(totalPaisa: 157850, entries: _entries))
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
    expect(find.text('Rs 1,578.50'), findsWidgets);
    expect(find.text('From 2 completed pickups'), findsOneWidget);
  });

  testWidgets('summary cards total today, this week and this month',
      (tester) async {
    final entries = _recent();
    final repo = FakeCollectorRepository(
      earnings: CollectorEarnings(totalPaisa: 30000, entries: entries),
    );
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    // Three stat columns inside the hero card, plus the Today period segment.
    expect(find.text('Today'), findsNWidgets(2));
    expect(find.text('This week'), findsOneWidget);
    expect(find.text('This month'), findsOneWidget);
    // Each of the three stat columns shows Rs 100, and SK-TODAY's row does too.
    expect(find.text('Rs 100'), findsNWidgets(4));
    expect(find.text('From 2 completed pickups'), findsOneWidget);
    expect(find.text('2 completed pickups'), findsOneWidget);
    expect(find.textContaining('SK-TODAY'), findsOneWidget);
    expect(find.textContaining('SK-OLD'), findsOneWidget);
    expect(find.text('Rs 300'), findsOneWidget);
  });

  testWidgets('period segments filter the entries and update the live total',
      (tester) async {
    final handle = tester.ensureSemantics();
    final repo = FakeCollectorRepository(
      earnings: CollectorEarnings(totalPaisa: 30000, entries: _recent()),
    );
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    expect(find.textContaining('SK-TODAY'), findsOneWidget);
    expect(find.textContaining('SK-OLD'), findsOneWidget);
    expect(find.text('2 completed pickups'), findsOneWidget);

    await tester.tap(_segment('Today'));
    await tester.pumpAndSettle();
    expect(find.textContaining('SK-TODAY'), findsOneWidget);
    expect(find.textContaining('SK-OLD'), findsNothing);
    expect(find.text('1 completed pickups'), findsOneWidget);
    expect(find.bySemanticsLabel('Today earnings Rs 100'), findsOneWidget);

    await tester.tap(_segment('Week'));
    await tester.pumpAndSettle();
    expect(find.textContaining('SK-TODAY'), findsOneWidget);
    expect(find.textContaining('SK-OLD'), findsNothing);
    expect(find.bySemanticsLabel('Week earnings Rs 100'), findsOneWidget);

    await tester.tap(_segment('Month'));
    await tester.pumpAndSettle();
    expect(find.textContaining('SK-TODAY'), findsOneWidget);
    expect(find.textContaining('SK-OLD'), findsNothing);
    expect(find.bySemanticsLabel('Month earnings Rs 100'), findsOneWidget);

    await tester.tap(_segment('All'));
    await tester.pumpAndSettle();
    expect(find.textContaining('SK-TODAY'), findsOneWidget);
    expect(find.textContaining('SK-OLD'), findsOneWidget);
    expect(find.text('2 completed pickups'), findsOneWidget);
    expect(find.bySemanticsLabel('All time earnings Rs 300'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('search narrows by slip and Show all earnings resets the view',
      (tester) async {
    final handle = tester.ensureSemantics();
    final repo = FakeCollectorRepository(
      earnings: CollectorEarnings(totalPaisa: 30000, entries: _recent()),
    );
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'SK-OLD');
    await tester.pumpAndSettle();
    expect(_textContaining('SK-OLD'), findsOneWidget);
    expect(_textContaining('SK-TODAY'), findsNothing);
    expect(find.text('1 completed pickups'), findsOneWidget);
    expect(find.bySemanticsLabel('All time earnings Rs 200'), findsOneWidget);

    await tester.tap(_segment('Today'));
    await tester.pumpAndSettle();
    expect(find.text('No earnings match this view'), findsOneWidget);
    expect(
      find.text('Try another period or clear the slip number search.'),
      findsOneWidget,
    );
    expect(find.text('0 completed pickups'), findsOneWidget);
    expect(find.bySemanticsLabel('Today earnings Rs 0'), findsOneWidget);

    await tester.tap(find.text('Show all earnings'));
    await tester.pumpAndSettle();
    expect(_textContaining('SK-TODAY'), findsOneWidget);
    expect(_textContaining('SK-OLD'), findsOneWidget);
    expect(find.text('2 completed pickups'), findsOneWidget);
    expect(find.bySemanticsLabel('All time earnings Rs 300'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      isEmpty,
    );
    handle.dispose();
  });

  testWidgets('entries are grouped under a header for each day',
      (tester) async {
    final repo = FakeCollectorRepository(
      earnings: CollectorEarnings(totalPaisa: 157850, entries: _entries),
    );
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    expect(find.text('6 Dec 2026'), findsOneWidget);
    expect(find.text('7 Dec 2026'), findsOneWidget);
  });

  testWidgets('View receipt appears only when the entry has a booking id',
      (tester) async {
    final repo = FakeCollectorRepository(
      earnings: CollectorEarnings(
        totalPaisa: 157850,
        entries: [
          _entries.first,
          EarningsEntry(
            slipNo: 'SK-261207-0002',
            amountPaisa: 42050,
            paidAt: DateTime(2026, 12, 7),
            bookingId: 'b1',
          ),
        ],
      ),
    );
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    expect(find.text('View receipt'), findsOneWidget);
    await tester.ensureVisible(find.text('View receipt'));
    await tester.tap(find.text('View receipt'));
    await tester.pumpAndSettle();
    expect(find.text('Receipt b1'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Your earnings'), findsOneWidget);
  });

  testWidgets('earnings ledger fits at 200% text scale', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final repo = FakeCollectorRepository(
      earnings: CollectorEarnings(
        totalPaisa: 157850,
        entries: [
          _entries.first,
          EarningsEntry(
            slipNo: 'SK-261207-0002',
            amountPaisa: 42050,
            paidAt: DateTime(2026, 12, 7),
            bookingId: 'b1',
          ),
        ],
      ),
    );
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.text('View receipt'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('View receipt'), findsOneWidget);
  });
}
