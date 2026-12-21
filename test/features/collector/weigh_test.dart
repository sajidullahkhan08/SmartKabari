import 'dart:async';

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
import 'package:smartkabari/domain/models/booking_item.dart';
import 'package:smartkabari/features/collector/presentation/collector_weigh_screen.dart';

import '../../fakes/fake_repositories.dart';

const _newspaper = BookingItem(
  id: 'i1',
  materialId: 'm-news',
  materialName: 'Newspaper',
  estimatedGrams: 10000,
  pricePerKgPaisa: 3000,
);
const _plastic = BookingItem(
  id: 'i2',
  materialId: 'm-plastic',
  materialName: 'Plastic bottles',
  estimatedGrams: 5000,
  pricePerKgPaisa: 6000,
);
const _ewaste = BookingItem(
  id: 'i3',
  materialId: 'm-ewaste',
  materialName: 'E-waste',
  estimatedGrams: 2000,
  pricePerKgPaisa: 32000,
);

Booking _booking(
  BookingStatus status, {
  List<BookingItem> items = const [_newspaper, _plastic, _ewaste],
  int? finalTotalPaisa,
}) =>
    Booking(
      id: 'b1',
      slipNo: 'SK-261206-0001',
      status: status,
      addressLine: 'House 12, Street 4, G-11/3',
      area: 'G-11',
      city: 'Islamabad',
      pickupDate: DateTime(2026, 12, 6),
      slot: PickupSlot.morning,
      estimatedTotalPaisa: 124000,
      finalTotalPaisa: finalTotalPaisa,
      items: items,
      customerName: 'Ayesha Khan',
      customerPhone: '03001234567',
    );

/// What the server stores after `submit_weights` for 9.6 / 4.9 / 0 kg.
BookingItem _recorded(BookingItem item, int grams, int lineTotal) =>
    BookingItem(
      id: item.id,
      materialId: item.materialId,
      materialName: item.materialName,
      estimatedGrams: item.estimatedGrams,
      pricePerKgPaisa: item.pricePerKgPaisa,
      actualGrams: grams,
      lineTotalPaisa: lineTotal,
    );

final _weighed = _booking(
  BookingStatus.weighed,
  items: [
    _recorded(_newspaper, 9600, 28800),
    _recorded(_plastic, 4900, 29400),
    _recorded(_ewaste, 0, 0),
  ],
  finalTotalPaisa: 58200,
);

/// Extends the shared fake to play the server's part: `startBooking` moves
/// the booking to `inProgress`, `submitWeights` records the submitted map,
/// returns [returnedTotal] and moves the booking to [afterSubmit].
class _ServerRepository extends FakeCollectorRepository {
  _ServerRepository({super.jobs, this.returnedTotal = 0, this.afterSubmit});

  final int returnedTotal;
  final Booking? afterSubmit;
  Map<String, int>? submitted;
  Completer<void>? gate;

  @override
  Future<void> startBooking(String id) async {
    await super.startBooking(id);
    jobs = [_booking(BookingStatus.inProgress)];
  }

  @override
  Future<int> submitWeights(String id, Map<String, int> g) async {
    calls.add('submitWeights:$id');
    await gate?.future;
    if (failure != null) throw failure!;
    submitted = Map.of(g);
    if (afterSubmit != null) jobs = [afterSubmit!];
    return returnedTotal;
  }
}

Widget _app(FakeCollectorRepository repo) {
  final router = GoRouter(
    initialLocation: '/collector/active/b1',
    routes: [
      GoRoute(
        path: '/collector/active',
        builder: (_, __) => const Scaffold(body: Text('Active list')),
      ),
      GoRoute(
        path: '/collector/active/:bookingId',
        builder: (_, state) =>
            CollectorWeighScreen(bookingId: state.pathParameters['bookingId']!),
      ),
    ],
  );
  return ProviderScope(
    overrides: [collectorRepositoryProvider.overrideWithValue(repo)],
    child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
  );
}

Future<void> _tapButton(WidgetTester tester, String label) async {
  final button = find.text(label);
  await tester.ensureVisible(button);
  await tester.tap(button);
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

  testWidgets('a booking not in my jobs shows the not-assigned state',
      (tester) async {
    final repo = FakeCollectorRepository(jobs: const []);
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    expect(repo.calls, ['fetchMyCollectorJobs']);
    expect(find.text('This pickup is not assigned to you.'), findsOneWidget);
    expect(find.byType(KgField), findsNothing);
  });

  testWidgets('accepted shows customer contact and Start trip, then the form',
      (tester) async {
    final repo = _ServerRepository(jobs: [_booking(BookingStatus.accepted)]);
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    expect(find.text('Ayesha'), findsOneWidget);
    expect(find.text('Ayesha Khan'), findsNothing);
    expect(find.text('03001234567'), findsOneWidget);
    expect(find.text('House 12, Street 4, G-11/3'), findsOneWidget);
    expect(find.text('G-11 · Islamabad'), findsOneWidget);
    expect(find.text('ACCEPTED'), findsOneWidget);
    expect(find.text('Est. 10 kg'), findsOneWidget);
    expect(find.byType(KgField), findsNothing);
    expect(find.text('Record weights'), findsNothing);

    await _tapButton(tester, 'Start trip');
    await tester.pumpAndSettle();

    expect(repo.calls, contains('startBooking:b1'));
    // Status comes from the re-read booking, never set locally.
    expect(repo.calls.where((c) => c == 'fetchMyCollectorJobs').length, 2);
    expect(find.text('IN PROGRESS'), findsOneWidget);
    expect(find.byType(KgField), findsNWidgets(3));
    expect(find.text('Start trip'), findsNothing);
  });

  testWidgets('Start trip failure shows the message and keeps the state',
      (tester) async {
    final repo =
        FakeCollectorRepository(jobs: [_booking(BookingStatus.accepted)]);
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();
    repo.failure = const AppFailure(
      code: 'INVALID_STATE',
      message: 'This pickup has already moved on.',
      isRetryable: false,
    );

    await _tapButton(tester, 'Start trip');
    await tester.pumpAndSettle();

    expect(find.text('This pickup already moved on.'), findsOneWidget);
    expect(find.text('ACCEPTED'), findsOneWidget);
    expect(find.byType(KgField), findsNothing);
  });

  testWidgets('inProgress shows the form prefilled and no total',
      (tester) async {
    final repo = FakeCollectorRepository(jobs: [
      _booking(BookingStatus.inProgress, items: [
        _newspaper,
        _recorded(_plastic, 4500, 27000),
        _ewaste,
      ]),
    ]);
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    expect(find.byType(KgField), findsNWidgets(3));
    final fields = tester.widgetList<KgField>(find.byType(KgField)).toList();
    expect(fields.map((f) => f.grams), [10000, 4500, 2000]);
    expect(
        fields.every((f) => f.minGrams == 0 && f.maxGrams == 500000), isTrue);
    expect(
      find.text(
          'Record the weight for every material, including items the customer '
          'did not hand over. Enter 0 for those.'),
      findsOneWidget,
    );
    expect(find.text('Final amount is calculated after you record weights.'),
        findsOneWidget);
    expect(find.text('Final total'), findsNothing);
    expect(find.text('Rs 1,240'), findsNothing);
    expect(find.text('Rs 270'), findsNothing);
    expect(find.text('Record weights'), findsOneWidget);
  });

  testWidgets(
      'submit sends every material id including 0 kg and shows the returned '
      'total', (tester) async {
    // The re-read booking has no final total, so anything shown must be the
    // integer the RPC returned. 123456 is deliberately not what Dart would
    // compute from these weights.
    final repo = _ServerRepository(
      jobs: [_booking(BookingStatus.inProgress)],
      returnedTotal: 123456,
      afterSubmit: _booking(BookingStatus.weighed, items: [
        _recorded(_newspaper, 9600, 28800),
        _recorded(_plastic, 4900, 29400),
        _recorded(_ewaste, 0, 0),
      ]),
    );
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '9.6');
    await tester.enterText(fields.at(1), '4.9');
    await tester.enterText(fields.at(2), '0');
    await tester.pump();
    expect(find.text('Final total'), findsNothing);

    await _tapButton(tester, 'Record weights');
    await tester.pumpAndSettle();

    expect(repo.submitted, {
      'm-news': 9600,
      'm-plastic': 4900,
      'm-ewaste': 0,
    });
    expect(find.text('Final total'), findsOneWidget);
    expect(find.text('Rs 1,234.56'), findsOneWidget);
    final hero = tester.widget<MoneyText>(find.ancestor(
        of: find.text('Rs 1,234.56'), matching: find.byType(MoneyText)));
    expect(hero.style, MoneyStyle.hero);
    // Re-read from the server: read-only, line totals from the database.
    expect(find.text('WEIGHED'), findsOneWidget);
    expect(find.byType(KgField), findsNothing);
    expect(find.text('Rs 288'), findsOneWidget);
    expect(find.text('Rs 294'), findsOneWidget);
    expect(find.text('Rs 0'), findsOneWidget);
    expect(find.text('Waiting for the customer to confirm.'), findsOneWidget);
  });

  testWidgets('demo weights show the server total Rs 1,158', (tester) async {
    final repo = _ServerRepository(
      jobs: [_booking(BookingStatus.inProgress)],
      returnedTotal: 115800,
      afterSubmit: _booking(BookingStatus.weighed,
          items: [
            _recorded(_newspaper, 9600, 28800),
            _recorded(_plastic, 4900, 29400),
            _recorded(_ewaste, 1800, 57600),
          ],
          finalTotalPaisa: 115800),
    );
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '9.6');
    await tester.enterText(fields.at(1), '4.9');
    await tester.enterText(fields.at(2), '1.8');
    await _tapButton(tester, 'Record weights');
    await tester.pumpAndSettle();

    expect(
        repo.submitted, {'m-news': 9600, 'm-plastic': 4900, 'm-ewaste': 1800});
    expect(find.text('Rs 1,158'), findsOneWidget);
  });

  testWidgets('button is disabled while submitting', (tester) async {
    final repo = _ServerRepository(
      jobs: [_booking(BookingStatus.inProgress)],
      returnedTotal: 1,
    )..gate = Completer<void>();
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    await _tapButton(tester, 'Record weights');
    await tester.pump();
    await _tapButton(tester, 'Record weights');
    await tester.pump();

    expect(repo.calls.where((c) => c == 'submitWeights:b1'), hasLength(1));
    expect(find.text('Final total'), findsNothing);
    repo.gate!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('INVALID_QUANTITY shows the weight range message',
      (tester) async {
    final repo = _ServerRepository(jobs: [_booking(BookingStatus.inProgress)]);
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();
    repo.failure = const AppFailure(
      code: 'INVALID_QUANTITY',
      message: 'Check the weights. Each material needs a valid amount.',
      isRetryable: false,
    );

    await _tapButton(tester, 'Record weights');
    await tester.pumpAndSettle();

    expect(find.text('Weights must be between 0 and 500 kg.'), findsOneWidget);
    expect(find.text('Final total'), findsNothing);
    expect(find.text('IN PROGRESS'), findsOneWidget);
    expect(find.byType(KgField), findsNWidgets(3));
  });

  testWidgets('INVALID_STATE shows moved-on message and refreshes',
      (tester) async {
    final repo = _ServerRepository(jobs: [_booking(BookingStatus.inProgress)]);
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();
    repo.failure = const AppFailure(
      code: 'INVALID_STATE',
      message: 'This pickup has already moved on.',
      isRetryable: false,
    );

    await _tapButton(tester, 'Record weights');
    await tester.pumpAndSettle();
    expect(find.text('This pickup already moved on.'), findsOneWidget);

    // The customer cancelled meanwhile.
    repo
      ..failure = null
      ..jobs = [_booking(BookingStatus.cancelled)];
    await _tapButton(tester, 'Refresh');
    await tester.pumpAndSettle();

    expect(find.text('This pickup is not ready for weighing'), findsOneWidget);
    expect(find.byType(KgField), findsNothing);
  });

  testWidgets('NOT_PARTICIPANT shows the access message', (tester) async {
    final repo = _ServerRepository(jobs: [_booking(BookingStatus.inProgress)]);
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();
    repo.failure = const AppFailure(
      code: 'NOT_PARTICIPANT',
      message: "You don't have access to this pickup.",
      isRetryable: false,
    );

    await _tapButton(tester, 'Record weights');
    await tester.pumpAndSettle();
    expect(find.text("You don't have access to this pickup."), findsOneWidget);
  });

  testWidgets('weighed is read-only with server line totals and final total',
      (tester) async {
    final repo = FakeCollectorRepository(jobs: [_weighed]);
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    expect(find.byType(KgField), findsNothing);
    expect(find.text('Record weights'), findsNothing);
    expect(find.text('Start trip'), findsNothing);
    expect(find.text('Actual 9.6 kg'), findsOneWidget);
    expect(find.text('Actual 4.9 kg'), findsOneWidget);
    expect(find.text('Actual 0 kg'), findsOneWidget);
    expect(find.text('Rs 288'), findsOneWidget);
    expect(find.text('Rs 294'), findsOneWidget);
    expect(find.text('Rs 0'), findsOneWidget);
    expect(find.text('Final total'), findsOneWidget);
    expect(find.text('Rs 582'), findsOneWidget);
    expect(find.text('Waiting for the customer to confirm.'), findsOneWidget);
    expect(repo.calls.where((c) => c.startsWith('submitWeights')), isEmpty);
  });

  testWidgets('other statuses are not ready for weighing', (tester) async {
    await tester.pumpWidget(_app(FakeCollectorRepository(
        jobs: [_booking(BookingStatus.completed, finalTotalPaisa: 115800)])));
    await tester.pumpAndSettle();

    expect(find.text('This pickup is not ready for weighing'), findsOneWidget);
    expect(find.byType(KgField), findsNothing);
  });

  testWidgets('estimated-weight warning is shown only while weighing',
      (tester) async {
    const title = 'Estimated — adjust to actual weight';
    await tester.pumpWidget(_app(
        FakeCollectorRepository(jobs: [_booking(BookingStatus.inProgress)])));
    await tester.pumpAndSettle();
    expect(find.text(title), findsOneWidget);
    expect(
      find.text(
        'The customer estimate is a guide only. Enter what the scale shows; '
        'SmartKabari recalculates the final total.',
      ),
      findsOneWidget,
    );

    // Dispose the ProviderScope so the next case builds fresh controller state.
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await tester.pumpWidget(_app(
        FakeCollectorRepository(jobs: [_booking(BookingStatus.accepted)])));
    await tester.pumpAndSettle();
    expect(find.text(title), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await tester.pumpWidget(_app(FakeCollectorRepository(jobs: [_weighed])));
    await tester.pumpAndSettle();
    expect(find.text(title), findsNothing);
  });

  testWidgets('progress semantics announce the current step', (tester) async {
    final handle = tester.ensureSemantics();

    await tester.pumpWidget(_app(
        FakeCollectorRepository(jobs: [_booking(BookingStatus.accepted)])));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(RegExp(r'^Step 1 of 3: Trip')),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await tester.pumpWidget(_app(
        FakeCollectorRepository(jobs: [_booking(BookingStatus.inProgress)])));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(RegExp(r'^Step 2 of 3: Weigh')),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await tester.pumpWidget(_app(FakeCollectorRepository(jobs: [_weighed])));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(RegExp(r'^Step 3 of 3: Confirm')),
      findsOneWidget,
    );
    handle.dispose();
  });

  for (final booking in [
    _booking(BookingStatus.accepted),
    _booking(BookingStatus.inProgress),
    _weighed,
  ]) {
    testWidgets('${booking.status.wire} fits at 200% text scale',
        (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(_app(FakeCollectorRepository(jobs: [booking])));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('SK-261206-0001'), findsOneWidget);
    });
  }
}
