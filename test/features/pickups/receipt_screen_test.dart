import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:smartkabari/core/di/providers.dart';
import 'package:smartkabari/core/error/app_failure.dart';
import 'package:smartkabari/core/router/routes.dart';
import 'package:smartkabari/core/theme/app_theme.dart';
import 'package:smartkabari/core/widgets/widgets.dart';
import 'package:smartkabari/domain/enums.dart';
import 'package:smartkabari/domain/models/booking.dart';
import 'package:smartkabari/domain/models/booking_item.dart';
import 'package:smartkabari/domain/models/receipt.dart';
import 'package:smartkabari/features/pickups/presentation/receipt_screen.dart';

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

Booking _booking() => Booking(
      id: 'b1',
      slipNo: 'SK-261211-0001',
      status: BookingStatus.completed,
      addressLine: 'House 12, Street 4, G-11/3',
      area: 'G-11',
      city: 'Islamabad',
      pickupDate: DateTime(2026, 12, 11),
      slot: PickupSlot.morning,
      estimatedTotalPaisa: 115800,
      finalTotalPaisa: 115800,
      items: const [
        BookingItem(
          id: 'i1',
          materialId: 'm1',
          materialName: 'Newspaper',
          materialCategory: 'paper',
          estimatedGrams: 9600,
          actualGrams: 9600,
          pricePerKgPaisa: 3000,
          lineTotalPaisa: 28800,
        ),
      ],
    );

class _NoReceiptRepository extends FakeCustomerBookingRepository {
  _NoReceiptRepository({super.bookings});

  @override
  Future<Receipt> fetchReceipt(String id) async {
    calls.add('fetchReceipt:$id');
    throw const AppFailure(
      code: 'JSON',
      message: 'Something went wrong.',
      isRetryable: false,
    );
  }
}

final _receipt = Receipt(
  receiptNo: 'RCPT-261211-0001',
  bookingId: 'b1',
  slipNo: 'SK-261211-0001',
  amountPaisa: 115800,
  paidAt: DateTime(2026, 12, 11),
  method: 'cash',
);

Widget _app(FakeCustomerBookingRepository repository) {
  final router = GoRouter(
    initialLocation: '/receipt/b1',
    routes: [
      GoRoute(
        path: '/receipt/:bookingId',
        builder: (_, state) =>
            ReceiptScreen(bookingId: state.pathParameters['bookingId']!),
      ),
      GoRoute(
        path: AppRoutes.request,
        builder: (_, state) => Scaffold(
          body: Text('Request ${(state.extra as List?)?.length ?? 0}'),
        ),
      ),
      GoRoute(
        path: AppRoutes.pickups,
        builder: (_, __) => Scaffold(
          appBar: AppBar(title: const Text('Pickups')),
          body: const Text('Pickups list'),
        ),
      ),
    ],
  );
  return ProviderScope(
    overrides: [
      customerBookingRepositoryProvider.overrideWithValue(repository),
    ],
    child: MaterialApp.router(
      theme: AppTheme.light,
      routerConfig: router,
    ),
  );
}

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

  testWidgets('receipt renders the values from the booking and receipt',
      (tester) async {
    final repository = FakeCustomerBookingRepository(
      bookings: [_booking()],
      receipts: {'b1': _receipt},
    );
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.byType(ReceiptCard), findsOneWidget);
    expect(find.text('RCPT-261211-0001'), findsOneWidget);
    expect(find.text('SK-261211-0001'), findsOneWidget);
    expect(find.text('CASH PAYMENT RECEIPT'), findsOneWidget);
    expect(find.text('Rs 1,158'), findsOneWidget);
    expect(find.text('CASH'), findsOneWidget);
    expect(find.text('11 Dec 2026'), findsOneWidget);
    expect(
      find.text('Price locked at booking. Payment was cash on pickup.'),
      findsOneWidget,
    );
    expect(find.text('Done'), findsOneWidget);
    expect(
        repository.calls, containsAll(['fetchBooking:b1', 'fetchReceipt:b1']));
  });

  testWidgets('missing receipt shows the empty state', (tester) async {
    final repository = FakeCustomerBookingRepository(
      bookings: [_booking()],
    );
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text('Receipt not available yet'), findsOneWidget);
    expect(
      find.text(
        'This receipt appears here after the pickup is completed and cash payment is confirmed.',
      ),
      findsOneWidget,
    );
    expect(find.byType(ReceiptCard), findsNothing);
    expect(
        repository.calls, containsAll(['fetchBooking:b1', 'fetchReceipt:b1']));
  });

  testWidgets(
      'missing receipt maps a no-row Postgrest error to the empty state',
      (tester) async {
    final repository = _NoReceiptRepository(bookings: [_booking()]);
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text('Receipt not available yet'), findsOneWidget);
    expect(find.byType(ReceiptCard), findsNothing);
  });

  testWidgets('Share or save as text copies the receipt summary',
      (tester) async {
    final copied = _mockClipboard();
    final repository = FakeCustomerBookingRepository(
      bookings: [_booking()],
      receipts: {'b1': _receipt},
    );
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Share or save as text'));
    await tester.tap(find.text('Share or save as text'));
    await tester.pumpAndSettle();

    expect(copied, hasLength(1));
    expect(copied.single, contains('SmartKabari cash payment receipt'));
    expect(copied.single, contains('Receipt: RCPT-261211-0001'));
    expect(copied.single, contains('Amount: Rs 1,158'));
    expect(copied.single, contains('- Newspaper: 9.60 kg · Rs 288'));
    expect(
      find.text('Receipt copied as text. Paste it to save or share.'),
      findsOneWidget,
    );
  });

  testWidgets('Copy receipt number copies just the receipt number',
      (tester) async {
    final copied = _mockClipboard();
    final repository = FakeCustomerBookingRepository(
      bookings: [_booking()],
      receipts: {'b1': _receipt},
    );
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Copy receipt number'));
    await tester.tap(find.text('Copy receipt number'));
    await tester.pumpAndSettle();

    expect(copied, ['RCPT-261211-0001']);
    expect(find.text('Receipt number copied.'), findsOneWidget);
  });

  testWidgets('Book again pushes the request screen with the items',
      (tester) async {
    final repository = FakeCustomerBookingRepository(
      bookings: [_booking()],
      receipts: {'b1': _receipt},
    );
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Book again'));
    await tester.tap(find.text('Book again'));
    await tester.pumpAndSettle();

    expect(find.text('Request 1'), findsOneWidget);
  });

  testWidgets('Done without a screen to pop to opens the pickups list',
      (tester) async {
    final repository = FakeCustomerBookingRepository(
      bookings: [_booking()],
      receipts: {'b1': _receipt},
    );
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Done'));
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.text('Pickups list'), findsOneWidget);
  });

  testWidgets('receipt fits at 200% text scale', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final repository = FakeCustomerBookingRepository(
      bookings: [_booking()],
      receipts: {'b1': _receipt},
    );
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(ReceiptCard), findsOneWidget);
  });

  testWidgets('error state retries and renders the receipt', (tester) async {
    final repository = FakeCustomerBookingRepository(
      bookings: [_booking()],
      receipts: {'b1': _receipt},
    )..failure = const AppFailure(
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

    expect(find.byType(ReceiptCard), findsOneWidget);
    expect(
      repository.calls.where((call) => call == 'fetchBooking:b1').length,
      2,
    );
    expect(
      repository.calls.where((call) => call == 'fetchReceipt:b1').length,
      2,
    );
  });
}
