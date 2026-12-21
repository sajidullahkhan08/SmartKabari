import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:smartkabari/core/di/providers.dart';
import 'package:smartkabari/core/error/app_failure.dart';
import 'package:smartkabari/core/theme/app_theme.dart';
import 'package:smartkabari/domain/enums.dart';
import 'package:smartkabari/domain/models/booking.dart';
import 'package:smartkabari/domain/models/booking_item.dart';
import 'package:smartkabari/features/booking/presentation/booking_detail_screen.dart';

import '../../fakes/fake_repositories.dart';

/// Records clipboard writes through the platform channel.
List<String> _mockClipboard() {
  final copied = <String>[];
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'Clipboard.setData') {
      final arguments = call.arguments as Map;
      copied.add(arguments['text'] as String);
    }
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
  return copied;
}

Booking _booking(BookingStatus status, {int? finalTotalPaisa}) => Booking(
      id: 'b1',
      slipNo: 'SK-261206-0001',
      status: status,
      addressLine: 'House 12, Street 4, G-11/3',
      area: 'G-11',
      city: 'Islamabad',
      pickupDate: DateTime(2026, 12, 6),
      slot: PickupSlot.morning,
      estimatedTotalPaisa: 115800,
      finalTotalPaisa: finalTotalPaisa ??
          (status == BookingStatus.completed ? 115800 : null),
      collectorId: status == BookingStatus.requested ? null : 'collector-1',
      collectorName: 'Rashid Ali',
      collectorPhone: '03211234567',
      items: const [
        BookingItem(
          id: 'i1',
          materialId: 'newspaper',
          materialName: 'Newspaper',
          materialCategory: 'paper',
          estimatedGrams: 9600,
          actualGrams: 9600,
          pricePerKgPaisa: 3000,
          lineTotalPaisa: 28800,
        ),
      ],
    );

Widget _app(
  FakeCustomerBookingRepository repo, {
  String location = '/customer/pickups/b1',
}) {
  final router = GoRouter(
    initialLocation: location,
    routes: [
      GoRoute(
        path: '/customer/pickups/:bookingId',
        builder: (_, state) => BookingDetailScreen(
          bookingId: state.pathParameters['bookingId']!,
        ),
      ),
      GoRoute(
        path: '/customer/pickups/:bookingId/receipt',
        builder: (_, __) => const Scaffold(body: Text('Receipt screen')),
      ),
      GoRoute(
        path: '/support',
        builder: (_, __) => Scaffold(
          appBar: AppBar(title: const Text('Support')),
          body: const Text('Support screen'),
        ),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      customerBookingRepositoryProvider.overrideWithValue(repo),
    ],
    child: MaterialApp.router(
      theme: AppTheme.light,
      routerConfig: router,
    ),
  );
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

  testWidgets('requested pickup shows cancel but not confirm', (tester) async {
    final repo = FakeCustomerBookingRepository(
      bookings: [_booking(BookingStatus.requested)],
    );
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    expect(find.text('SK-261206-0001'), findsWidgets);
    expect(find.text('Newspaper'), findsOneWidget);
    expect(find.text('Rs 1,158'), findsWidgets);
    expect(find.text('Cancel pickup'), findsOneWidget);
    expect(find.text('Confirm & record cash payment'), findsNothing);
    expect(find.text('View receipt'), findsNothing);
  });

  testWidgets('cancel asks for confirmation and calls the repository once',
      (tester) async {
    final repo = FakeCustomerBookingRepository(
      bookings: [_booking(BookingStatus.requested)],
    );
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cancel pickup'));
    await tester.pumpAndSettle();
    expect(find.text('Cancel this pickup?'), findsOneWidget);

    await tester.tap(find.text('Cancel pickup').last);
    await tester.pumpAndSettle();

    expect(repo.calls.where((c) => c == 'cancelBooking:b1'), hasLength(1));
    expect(find.text('Pickup cancelled.'), findsOneWidget);
  });

  testWidgets('weighed pickup confirms cash payment once', (tester) async {
    final repo = FakeCustomerBookingRepository(
      bookings: [_booking(BookingStatus.weighed)],
    );
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    expect(find.text('Confirm & record cash payment'), findsOneWidget);
    await tester.tap(find.text('Confirm & record cash payment'));
    await tester.pumpAndSettle();

    expect(repo.calls.where((c) => c == 'confirmBooking:b1'), hasLength(1));
    expect(find.text('Pickup confirmed.'), findsOneWidget);
  });

  testWidgets('INVALID_STATE surfaces the spec message and refreshes',
      (tester) async {
    final repo = FakeCustomerBookingRepository(
      bookings: [_booking(BookingStatus.weighed)],
    )..failure = const AppFailure(
        code: 'INVALID_STATE',
        message: 'This pickup has already moved to another state.',
        isRetryable: false,
      );
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Confirm & record cash payment'));
    await tester.pumpAndSettle();

    expect(
      find.text('This pickup has already moved to another state.'),
      findsOneWidget,
    );
    expect(repo.calls, contains('watchBooking:b1'));
  });

  testWidgets('just-created pickup shows the sent banner and next step',
      (tester) async {
    final repo = FakeCustomerBookingRepository(
      bookings: [_booking(BookingStatus.requested)],
    );
    await tester.pumpWidget(
      _app(repo, location: '/customer/pickups/b1?created=1'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pickup request sent'), findsOneWidget);
    expect(
      find.text(
        'Track your pickup below. We will update this page as the kabariwala '
        'accepts and weighs your scrap.',
      ),
      findsOneWidget,
    );
    // Once in the sent banner and once as the status stamp.
    expect(find.text('Looking for a kabariwala'), findsNWidgets(2));
    expect(
      find.text('Waiting for a kabariwala to accept. We will notify you.'),
      findsOneWidget,
    );
  });

  testWidgets('without created=1 the sent banner is hidden', (tester) async {
    final repo = FakeCustomerBookingRepository(
      bookings: [_booking(BookingStatus.requested)],
    );
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    expect(find.text('Pickup request sent'), findsNothing);
  });

  testWidgets('copy slip tooltip copies the slip number', (tester) async {
    final copied = _mockClipboard();
    final repo = FakeCustomerBookingRepository(
      bookings: [_booking(BookingStatus.requested)],
    );
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Copy slip number'));
    await tester.pumpAndSettle();

    expect(copied, ['SK-261206-0001']);
    expect(find.text('Slip number copied.'), findsOneWidget);
  });

  testWidgets('assigned collector details appear only once assigned',
      (tester) async {
    final repo = FakeCustomerBookingRepository(
      bookings: [_booking(BookingStatus.accepted)],
    );
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    expect(find.text('Your kabariwala'), findsOneWidget);
    expect(find.text('Rashid Ali'), findsOneWidget);
    expect(find.text('03211234567'), findsOneWidget);
    expect(find.text('Call'), findsOneWidget);
    expect(find.text('WhatsApp'), findsOneWidget);

    await tester.pumpWidget(_app(FakeCustomerBookingRepository(
      bookings: [_booking(BookingStatus.requested)],
    )));
    await tester.pumpAndSettle();
    expect(find.text('Your kabariwala'), findsNothing);
  });

  testWidgets('report an issue opens support', (tester) async {
    final repo = FakeCustomerBookingRepository(
      bookings: [_booking(BookingStatus.accepted)],
    );
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Report an issue with this pickup'));
    await tester.tap(find.text('Report an issue with this pickup'));
    await tester.pumpAndSettle();

    expect(find.text('Support screen'), findsOneWidget);
  });

  testWidgets('weighed pickup with a final total confirms the cash dialog',
      (tester) async {
    final repo = FakeCustomerBookingRepository(
      bookings: [
        _booking(BookingStatus.weighed, finalTotalPaisa: 115800),
      ],
    );
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Confirm & record cash payment'));
    await tester.tap(find.text('Confirm & record cash payment'));
    await tester.pumpAndSettle();

    expect(find.text('Confirm cash payment'), findsOneWidget);
    expect(
      find.textContaining('Rs 1,158 in cash from Rashid Ali'),
      findsOneWidget,
    );

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(repo.calls, isNot(contains('confirmBooking:b1')));

    await tester.tap(find.text('Confirm & record cash payment'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm receipt'));
    await tester.pumpAndSettle();

    expect(repo.calls.where((c) => c == 'confirmBooking:b1'), hasLength(1));
    expect(find.text('Pickup confirmed.'), findsOneWidget);
  });

  testWidgets('completed pickup offers the receipt', (tester) async {
    final repo = FakeCustomerBookingRepository(
      bookings: [_booking(BookingStatus.completed)],
    );
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    expect(find.text('View receipt'), findsOneWidget);
    expect(find.text('Final (server-calculated)'), findsOneWidget);

    await tester.tap(find.text('View receipt'));
    await tester.pumpAndSettle();
    expect(find.text('Receipt screen'), findsOneWidget);
  });
}
