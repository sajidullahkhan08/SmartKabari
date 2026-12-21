import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartkabari/core/di/providers.dart';
import 'package:smartkabari/core/error/app_failure.dart';
import 'package:smartkabari/core/widgets/widgets.dart';
import 'package:smartkabari/domain/enums.dart';
import 'package:smartkabari/domain/models/booking.dart';
import 'package:smartkabari/domain/models/booking_item.dart';
import 'package:smartkabari/domain/models/receipt.dart';
import 'package:smartkabari/features/pickups/presentation/receipt_screen.dart';

import '../../fakes/fake_repositories.dart';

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

Widget _app(FakeCustomerBookingRepository repository) => ProviderScope(
      overrides: [
        customerBookingRepositoryProvider.overrideWithValue(repository),
      ],
      child: const MaterialApp(
        home: ReceiptScreen(bookingId: 'b1'),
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
