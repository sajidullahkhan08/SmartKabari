import 'package:flutter/material.dart' hide Material;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:smartkabari/core/di/providers.dart';
import 'package:smartkabari/core/error/app_failure.dart';
import 'package:smartkabari/core/router/routes.dart';
import 'package:smartkabari/domain/enums.dart';
import 'package:smartkabari/domain/models/app_notification.dart';
import 'package:smartkabari/domain/models/booking.dart';
import 'package:smartkabari/domain/models/booking_item.dart';
import 'package:smartkabari/features/pickups/presentation/pickups_screen.dart';
import 'package:smartkabari/features/pickups/presentation/widgets/pickup_card.dart';

import '../../fakes/fake_repositories.dart';

Booking _booking({
  required String id,
  required String slipNo,
  required BookingStatus status,
  int? finalTotalPaisa,
  String materialName = 'Newspaper',
  DateTime? pickupDate,
}) =>
    Booking(
      id: id,
      slipNo: slipNo,
      status: status,
      addressLine: 'House 12, Street 4, G-11/3',
      area: 'G-11',
      city: 'Islamabad',
      pickupDate: pickupDate ?? DateTime(2026, 12, 11),
      slot: PickupSlot.morning,
      estimatedTotalPaisa: 115800,
      finalTotalPaisa: finalTotalPaisa,
      items: [
        BookingItem(
          id: 'i1',
          materialId: 'm1',
          materialName: materialName,
          materialCategory: 'paper',
          estimatedGrams: 9600,
          pricePerKgPaisa: 3000,
        ),
      ],
    );

GoRouter _router() => GoRouter(
      initialLocation: AppRoutes.pickups,
      routes: [
        GoRoute(
          path: AppRoutes.pickups,
          builder: (_, __) => const PickupsScreen(),
        ),
        GoRoute(
          path: '${AppRoutes.pickups}/:bookingId',
          builder: (_, state) => Scaffold(
            body: Text('Detail ${state.pathParameters['bookingId']}'),
          ),
        ),
        GoRoute(
          path: '${AppRoutes.pickups}/:bookingId/receipt',
          builder: (_, state) => Scaffold(
            body: Text('Receipt ${state.pathParameters['bookingId']}'),
          ),
        ),
        GoRoute(
          path: AppRoutes.request,
          builder: (_, state) => Scaffold(
            body: Text(
              'Request ${(state.extra as List?)?.length ?? 0}',
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.estimate,
          builder: (_, __) => const Scaffold(body: Text('Estimate screen')),
        ),
      ],
    );

Widget _app(
  FakeCustomerBookingRepository repository, {
  FakeNotificationRepository? notifications,
}) =>
    ProviderScope(
      overrides: [
        customerBookingRepositoryProvider.overrideWithValue(repository),
        notificationRepositoryProvider
            .overrideWithValue(notifications ?? FakeNotificationRepository()),
      ],
      child: MaterialApp.router(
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

  testWidgets('active and completed statuses land in the right tab',
      (tester) async {
    final repository = FakeCustomerBookingRepository(bookings: [
      _booking(
        id: 'b1',
        slipNo: 'SK-0001',
        status: BookingStatus.requested,
      ),
      _booking(
        id: 'b2',
        slipNo: 'SK-0002',
        status: BookingStatus.accepted,
      ),
      _booking(
        id: 'b3',
        slipNo: 'SK-0003',
        status: BookingStatus.inProgress,
      ),
      _booking(
        id: 'b4',
        slipNo: 'SK-0004',
        status: BookingStatus.weighed,
      ),
      _booking(
        id: 'b5',
        slipNo: 'SK-0005',
        status: BookingStatus.completed,
        finalTotalPaisa: 150000,
      ),
      _booking(
        id: 'b6',
        slipNo: 'SK-0006',
        status: BookingStatus.cancelled,
      ),
    ]);
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.byType(PickupCard), findsNWidgets(4));
    expect(find.text('SK-0001'), findsOneWidget);
    expect(find.text('SK-0002'), findsOneWidget);
    expect(find.text('SK-0003'), findsOneWidget);
    expect(find.text('SK-0004'), findsOneWidget);
    expect(find.text('SK-0005'), findsNothing);
    expect(find.text('SK-0006'), findsNothing);
    expect(find.text('est.'), findsNWidgets(4));
    expect(find.text('View receipt'), findsNothing);

    await tester.tap(find.text('Completed'));
    await tester.pumpAndSettle();

    expect(find.byType(PickupCard), findsNWidgets(2));
    expect(find.text('SK-0005'), findsOneWidget);
    expect(find.text('SK-0006'), findsOneWidget);
    expect(find.text('SK-0001'), findsNothing);
    expect(find.text('Rs 1,500'), findsOneWidget);
    expect(find.text('Final total'), findsOneWidget);
    expect(find.text('View receipt'), findsOneWidget);
  });

  testWidgets('empty tabs show the exact copy', (tester) async {
    await tester.pumpWidget(_app(FakeCustomerBookingRepository()));
    await tester.pumpAndSettle();

    expect(find.text('No pickups yet'), findsOneWidget);
    expect(find.text('Estimate your scrap to get started.'), findsOneWidget);
    expect(find.text('Estimate value'), findsOneWidget);

    await tester.tap(find.text('Completed'));
    await tester.pumpAndSettle();

    expect(find.text('Nothing completed yet'), findsOneWidget);
    expect(
      find.text('Confirmed pickups and receipts will appear here.'),
      findsOneWidget,
    );
  });

  testWidgets('tapping a card navigates to pickup detail', (tester) async {
    await tester.pumpWidget(_app(FakeCustomerBookingRepository(bookings: [
      _booking(
        id: 'b1',
        slipNo: 'SK-0001',
        status: BookingStatus.requested,
      ),
    ])));
    await tester.pumpAndSettle();

    await tester.tap(find.text('SK-0001'));
    await tester.pumpAndSettle();

    expect(find.text('Detail b1'), findsOneWidget);
  });

  testWidgets('completed card view receipt navigates to the receipt',
      (tester) async {
    await tester.pumpWidget(_app(FakeCustomerBookingRepository(bookings: [
      _booking(
        id: 'b5',
        slipNo: 'SK-0005',
        status: BookingStatus.completed,
        finalTotalPaisa: 150000,
      ),
    ])));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Completed'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View receipt'));
    await tester.pumpAndSettle();

    expect(find.text('Receipt b5'), findsOneWidget);
  });

  testWidgets('header shows the activity bell and unread count',
      (tester) async {
    await tester.pumpWidget(_app(
      FakeCustomerBookingRepository(),
      notifications: FakeNotificationRepository(notifications: [
        AppNotification(
          id: 1,
          kind: 'booking_accepted',
          title: 'Kabariwala assigned',
          body: 'Rashid accepted your pickup.',
          createdAt: DateTime.now(),
        ),
      ]),
    ));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Activity, 1 unread'), findsOneWidget);
    expect(find.byIcon(Icons.notifications_none), findsOneWidget);
  });

  testWidgets('search filters by slip number and material, and can clear',
      (tester) async {
    await tester.pumpWidget(_app(FakeCustomerBookingRepository(bookings: [
      _booking(
        id: 'b1',
        slipNo: 'SK-0001',
        status: BookingStatus.requested,
        materialName: 'Newspaper',
      ),
      _booking(
        id: 'b2',
        slipNo: 'SK-0002',
        status: BookingStatus.accepted,
        materialName: 'E-waste',
      ),
    ])));
    await tester.pumpAndSettle();

    Finder inCards(String text) => find.descendant(
          of: find.byType(PickupCard),
          matching: find.text(text),
        );

    await tester.enterText(find.byType(TextField), 'SK-0002');
    await tester.pumpAndSettle();
    expect(find.byType(PickupCard), findsOneWidget);
    expect(inCards('SK-0002'), findsOneWidget);
    expect(inCards('SK-0001'), findsNothing);

    await tester.enterText(find.byType(TextField), 'newspaper');
    await tester.pumpAndSettle();
    expect(find.byType(PickupCard), findsOneWidget);
    expect(inCards('SK-0001'), findsOneWidget);
    expect(inCards('SK-0002'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('No pickups match "zzz"'), findsOneWidget);
    expect(
      find.text('Check the slip number and try again.'),
      findsOneWidget,
    );
    expect(find.byType(PickupCard), findsNothing);

    await tester.tap(find.text('Clear search'));
    await tester.pumpAndSettle();
    expect(find.byType(PickupCard), findsNWidgets(2));
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      isEmpty,
    );
  });

  testWidgets('upcoming banner names the earliest active pickup',
      (tester) async {
    await tester.pumpWidget(_app(FakeCustomerBookingRepository(bookings: [
      _booking(
        id: 'b1',
        slipNo: 'SK-0001',
        status: BookingStatus.requested,
        pickupDate: DateTime(2026, 12, 12),
      ),
      _booking(
        id: 'b2',
        slipNo: 'SK-0002',
        status: BookingStatus.accepted,
        pickupDate: DateTime(2026, 12, 9),
      ),
      _booking(
        id: 'b3',
        slipNo: 'SK-0003',
        status: BookingStatus.completed,
        finalTotalPaisa: 150000,
        pickupDate: DateTime(2026, 12, 1),
      ),
    ])));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Next pickup: Wed 9 Dec · Morning · Kabariwala assigned. A '
        'kabariwala is assigned. Keep your scrap ready for the pickup window.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('completed and cancelled pickups offer Book again with items',
      (tester) async {
    await tester.pumpWidget(_app(FakeCustomerBookingRepository(bookings: [
      _booking(
        id: 'b1',
        slipNo: 'SK-0001',
        status: BookingStatus.requested,
      ),
      _booking(
        id: 'b5',
        slipNo: 'SK-0005',
        status: BookingStatus.completed,
        finalTotalPaisa: 150000,
      ),
      _booking(
        id: 'b6',
        slipNo: 'SK-0006',
        status: BookingStatus.cancelled,
      ),
    ])));
    await tester.pumpAndSettle();

    expect(find.text('Book again'), findsNothing);

    await tester.tap(find.text('Completed'));
    await tester.pumpAndSettle();

    expect(find.text('Book again'), findsNWidgets(2));
    await tester.ensureVisible(find.text('Book again').first);
    await tester.tap(find.text('Book again').first);
    await tester.pumpAndSettle();

    expect(find.text('Request 1'), findsOneWidget);
  });

  testWidgets('empty active tab action opens the estimate', (tester) async {
    await tester.pumpWidget(_app(FakeCustomerBookingRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Estimate value'));
    await tester.pumpAndSettle();
    expect(find.text('Estimate screen'), findsOneWidget);
  });

  testWidgets('pickups fit at 200% text scale', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(_app(FakeCustomerBookingRepository(bookings: [
      _booking(
        id: 'b1',
        slipNo: 'SK-0001',
        status: BookingStatus.requested,
      ),
      _booking(
        id: 'b5',
        slipNo: 'SK-0005',
        status: BookingStatus.completed,
        finalTotalPaisa: 150000,
      ),
    ])));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('SK-0001'), findsOneWidget);

    await tester.tap(find.text('Completed'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('SK-0005'), findsOneWidget);
  });

  testWidgets('error state retries and loads pickups', (tester) async {
    final repository = FakeCustomerBookingRepository(bookings: [
      _booking(
        id: 'b1',
        slipNo: 'SK-0001',
        status: BookingStatus.requested,
      ),
    ])
      ..failure = const AppFailure(
        code: 'NETWORK',
        message: 'Check your connection and try again.',
        isRetryable: true,
      );
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text('Check your connection and try again.'), findsOneWidget);

    repository.failure = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(
      repository.calls.where((call) => call == 'fetchMyBookings').length,
      2,
    );
    expect(find.text('SK-0001'), findsOneWidget);
  });
}
