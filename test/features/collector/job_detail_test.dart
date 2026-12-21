import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:smartkabari/core/di/providers.dart';
import 'package:smartkabari/core/error/app_failure.dart';
import 'package:smartkabari/core/theme/app_theme.dart';
import 'package:smartkabari/domain/enums.dart';
import 'package:smartkabari/domain/models/open_job.dart';
import 'package:smartkabari/features/collector/presentation/collector_job_detail_screen.dart';

import '../../fakes/fake_repositories.dart';

final _job = OpenJob(
  id: 'j1',
  slipNo: 'SK-261206-0001',
  area: 'G-11',
  city: 'Islamabad',
  pickupDate: DateTime(2026, 12, 6),
  slot: PickupSlot.morning,
  itemCount: 3,
  totalGrams: 17000,
  estimatedTotalPaisa: 115800,
);

/// Holds `acceptBooking` open so the in-flight state can be observed.
class _SlowAcceptRepository extends FakeCollectorRepository {
  _SlowAcceptRepository({super.openJobs});
  final gate = Completer<void>();

  @override
  Future<void> acceptBooking(String id) async {
    calls.add('acceptBooking:$id');
    await gate.future;
  }
}

Widget _app(FakeCollectorRepository repo) {
  final router = GoRouter(
    initialLocation: '/collector/jobs/j1',
    routes: [
      GoRoute(
        path: '/collector/jobs',
        builder: (_, __) => const Scaffold(body: Text('Jobs list')),
      ),
      GoRoute(
        path: '/collector/jobs/:bookingId',
        builder: (_, state) => CollectorJobDetailScreen(
            bookingId: state.pathParameters['bookingId']!),
      ),
      GoRoute(
        path: '/collector/active/:bookingId',
        builder: (_, state) =>
            Scaffold(body: Text('Weigh ${state.pathParameters['bookingId']}')),
      ),
    ],
  );
  return ProviderScope(
    overrides: [collectorRepositoryProvider.overrideWithValue(repo)],
    child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
  );
}

Future<void> _acceptAndConfirm(WidgetTester tester) async {
  await tester.tap(find.text('Accept pickup'));
  await tester.pumpAndSettle();
  expect(find.text('Accept this pickup?'), findsOneWidget);
  await tester.tap(find.text('Accept'));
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

  testWidgets('loaded job shows slip, ledgers, privacy note and CTA',
      (tester) async {
    final repo = FakeCollectorRepository(openJobs: [_job]);
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    expect(repo.calls, contains('fetchOpenJob:j1'));
    expect(find.text('SK-261206-0001'), findsOneWidget);
    expect(find.text('REQUESTED'), findsOneWidget);
    expect(find.text('G-11'), findsOneWidget);
    expect(find.text('Islamabad'), findsOneWidget);
    expect(find.text('Sun 6 Dec · Morning'), findsOneWidget);
    expect(find.text('3 materials'), findsOneWidget);
    expect(find.text('17 kg'), findsOneWidget);
    expect(find.text('Rs 1,158'), findsOneWidget);
    expect(
      find.text(
          'Exact address and customer contact are shared after you accept.'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Next: accept, call the customer if needed, start your trip, then '
        'record the actual weights. Your estimate is Rs 1,158.',
      ),
      findsOneWidget,
    );
    expect(find.text('Accept pickup'), findsOneWidget);
  });

  testWidgets('null job shows no longer available with back to jobs',
      (tester) async {
    await tester.pumpWidget(_app(FakeCollectorRepository()));
    await tester.pumpAndSettle();

    expect(find.text('This pickup is no longer available'), findsOneWidget);
    expect(find.text('Accept pickup'), findsNothing);
    await tester.tap(find.text('Back to jobs'));
    await tester.pumpAndSettle();
    expect(find.text('Jobs list'), findsOneWidget);
  });

  testWidgets('cancelling the confirm dialog does nothing', (tester) async {
    final repo = FakeCollectorRepository(openJobs: [_job]);
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Accept pickup'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(repo.calls.where((c) => c.startsWith('acceptBooking')), isEmpty);
    expect(find.text('Accept pickup'), findsOneWidget);
    expect(find.textContaining('Weigh'), findsNothing);
  });

  testWidgets('accept success calls the RPC once and opens weigh',
      (tester) async {
    final repo = FakeCollectorRepository(openJobs: [_job]);
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    await _acceptAndConfirm(tester);
    await tester.pumpAndSettle();

    expect(repo.calls.where((c) => c == 'acceptBooking:j1'), hasLength(1));
    expect(find.text('Weigh j1'), findsOneWidget);
  });

  testWidgets('button is disabled and nothing navigates while accepting',
      (tester) async {
    final repo = _SlowAcceptRepository(openJobs: [_job]);
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    await _acceptAndConfirm(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Weigh j1'), findsNothing);
    expect(find.text('REQUESTED'), findsOneWidget);
    await tester.tap(find.text('Accept pickup'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Accept this pickup?'), findsNothing);
    expect(repo.calls.where((c) => c == 'acceptBooking:j1'), hasLength(1));

    repo.gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('Weigh j1'), findsOneWidget);
  });

  testWidgets('BOOKING_ALREADY_TAKEN shows the specific message',
      (tester) async {
    final repo = FakeCollectorRepository(openJobs: [_job]);
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();
    repo.failure = const AppFailure(
      code: 'BOOKING_ALREADY_TAKEN',
      message: 'Another kabariwala accepted this pickup first.',
      isRetryable: false,
    );

    await _acceptAndConfirm(tester);
    await tester.pumpAndSettle();

    expect(find.text('Another kabariwala took this one.'), findsOneWidget);
    expect(find.text('Accept pickup'), findsNothing);
    expect(find.text('Weigh j1'), findsNothing);

    await tester.tap(find.text('Back to jobs'));
    await tester.pumpAndSettle();
    expect(find.text('Jobs list'), findsOneWidget);
  });

  testWidgets('COLLECTOR_NOT_ACTIVE shows the account message', (tester) async {
    final repo = FakeCollectorRepository(openJobs: [_job]);
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();
    repo.failure = const AppFailure(
      code: 'COLLECTOR_NOT_ACTIVE',
      message: 'Your collector account is still pending approval.',
      isRetryable: false,
    );

    await _acceptAndConfirm(tester);
    await tester.pumpAndSettle();

    expect(find.text('Your account is not active yet.'), findsOneWidget);
    expect(find.text('Weigh j1'), findsNothing);
  });

  testWidgets('NOT_PARTICIPANT shows the access message', (tester) async {
    final repo = FakeCollectorRepository(openJobs: [_job]);
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();
    repo.failure = const AppFailure(
      code: 'NOT_PARTICIPANT',
      message: "You don't have access to this pickup.",
      isRetryable: false,
    );

    await _acceptAndConfirm(tester);
    await tester.pumpAndSettle();

    expect(find.text("You don't have access to this pickup."), findsOneWidget);
    expect(find.text('Weigh j1'), findsNothing);
  });

  testWidgets('network error offers retry, which succeeds', (tester) async {
    final repo = FakeCollectorRepository(openJobs: [_job]);
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();
    repo.failure = const AppFailure(
      code: 'NETWORK',
      message: 'Check your connection and try again.',
      isRetryable: true,
    );

    await _acceptAndConfirm(tester);
    await tester.pumpAndSettle();
    expect(find.text('Check your connection and try again.'), findsOneWidget);
    expect(find.text('Weigh j1'), findsNothing);

    repo.failure = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();
    expect(find.text('Weigh j1'), findsOneWidget);
  });
}
