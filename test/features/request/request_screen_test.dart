import 'dart:async';

import 'package:flutter/material.dart' hide Material;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:smartkabari/core/di/providers.dart';
import 'package:smartkabari/core/error/app_failure.dart';
import 'package:smartkabari/core/router/routes.dart';
import 'package:smartkabari/core/widgets/widgets.dart';
import 'package:smartkabari/domain/inputs/booking_item_input.dart';
import 'package:smartkabari/domain/inputs/create_booking_input.dart';
import 'package:smartkabari/domain/models/material.dart';
import 'package:smartkabari/features/request/presentation/request_screen.dart';

import '../../fakes/fake_repositories.dart';

Material _material(String id, String name, int pricePaisa) => Material(
      id: id,
      slug: id,
      name: name,
      category: 'paper',
      pricePerKgPaisa: pricePaisa,
      updatedAt: DateTime(2026, 12, 10),
    );

final _materials = [
  _material('m1', 'Newspaper', 3000),
  _material('m2', 'Cardboard', 2200),
];

const _item = BookingItemInput(materialId: 'm1', grams: 1000);

class _GatedBookingRepository extends FakeCustomerBookingRepository {
  final gate = Completer<void>();
  CreateBookingInput? captured;

  @override
  Future<String> createBooking(CreateBookingInput input) async {
    calls.add('createBooking');
    captured = input;
    await gate.future;
    return 'fake-booking';
  }
}

GoRouter _router({List<BookingItemInput>? initialItems}) => GoRouter(
      initialLocation: AppRoutes.request,
      routes: [
        GoRoute(
          path: AppRoutes.request,
          builder: (_, __) => RequestPickupScreen(initialItems: initialItems),
        ),
        GoRoute(
          path: '${AppRoutes.pickups}/:bookingId',
          builder: (_, state) => Scaffold(
            body: Text('Detail ${state.pathParameters['bookingId']}'),
          ),
        ),
      ],
    );

Widget _app({
  required FakeCatalogRepository catalog,
  required FakeCustomerBookingRepository bookings,
  List<BookingItemInput>? initialItems,
}) =>
    ProviderScope(
      overrides: [
        catalogRepositoryProvider.overrideWithValue(catalog),
        customerBookingRepositoryProvider.overrideWithValue(bookings),
      ],
      child:
          MaterialApp.router(routerConfig: _router(initialItems: initialItems)),
    );

Future<void> _fillValidForm(WidgetTester tester) async {
  await tester.enterText(
    find.byType(TextField).first,
    'House 12, Street 4, G-11/3',
  );
  await tester.pump();

  await tester.ensureVisible(find.byType(AppDropdownField));
  await tester.pumpAndSettle();
  await tester.tap(find.byType(AppDropdownField));
  await tester.pumpAndSettle();
  final sheet = find.byType(AreaPickerSheet);
  await tester.enterText(
    find.descendant(of: sheet, matching: find.byType(TextField)),
    'G-11',
  );
  await tester.pumpAndSettle();
  await tester.tap(
    find
        .descendant(of: sheet, matching: find.widgetWithText(ListTile, 'G-11'))
        .first,
  );
  await tester.pumpAndSettle();

  await tester.tap(find.text('Today'));
  await tester.pumpAndSettle();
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

  testWidgets('empty address shows the inline error and does not submit',
      (tester) async {
    final bookings = FakeCustomerBookingRepository();
    await tester.pumpWidget(_app(
      catalog: FakeCatalogRepository(materials: _materials),
      bookings: bookings,
      initialItems: const [_item],
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Confirm request'));
    await tester.pumpAndSettle();

    expect(
      find.text('Enter the street address and house or shop number.'),
      findsOneWidget,
    );
    expect(bookings.calls, isNot(contains('createBooking')));
  });

  testWidgets('a missing area shows the inline area error', (tester) async {
    final bookings = FakeCustomerBookingRepository();
    await tester.pumpWidget(_app(
      catalog: FakeCatalogRepository(materials: _materials),
      bookings: bookings,
      initialItems: const [_item],
    ));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField).first,
      'House 12, Street 4, G-11/3',
    );
    await tester.pump();

    await tester.tap(find.text('Confirm request'));
    await tester.pumpAndSettle();

    expect(find.text('Choose your area.'), findsOneWidget);
    expect(
      find.text('Enter the street address and house or shop number.'),
      findsNothing,
    );
    expect(bookings.calls, isNot(contains('createBooking')));
  });

  testWidgets('double tap submits exactly one booking and replaces the screen',
      (tester) async {
    final bookings = _GatedBookingRepository();
    await tester.pumpWidget(_app(
      catalog: FakeCatalogRepository(materials: _materials),
      bookings: bookings,
      initialItems: const [_item],
    ));
    await tester.pumpAndSettle();
    await _fillValidForm(tester);

    await tester.tap(find.text('Confirm request'));
    await tester.pump();
    await tester.tap(find.text('Confirm request'), warnIfMissed: false);
    await tester.pump();

    expect(
      bookings.calls.where((call) => call == 'createBooking').length,
      1,
    );

    bookings.gate.complete();
    await tester.pumpAndSettle();

    expect(
      bookings.calls.where((call) => call == 'createBooking').length,
      1,
    );
    expect(find.text('Detail fake-booking'), findsOneWidget);
    expect(bookings.captured?.city, 'Islamabad');
    expect(bookings.captured?.addressLine, 'House 12, Street 4, G-11/3');
    expect(bookings.captured?.notes, isNull);
  });

  testWidgets('a successful create navigates to the pickup detail',
      (tester) async {
    final bookings = FakeCustomerBookingRepository();
    await tester.pumpWidget(_app(
      catalog: FakeCatalogRepository(materials: _materials),
      bookings: bookings,
      initialItems: const [_item],
    ));
    await tester.pumpAndSettle();
    await _fillValidForm(tester);

    await tester.tap(find.text('Confirm request'));
    await tester.pumpAndSettle();

    expect(bookings.calls, contains('createBooking'));
    expect(find.text('Detail fake-booking'), findsOneWidget);
  });

  testWidgets('PRICE_MISSING renders the banner and refresh action',
      (tester) async {
    final catalog = FakeCatalogRepository(materials: _materials);
    final bookings = FakeCustomerBookingRepository()
      ..failure = const AppFailure(
        code: 'PRICE_MISSING',
        message: 'A reference price is missing for one material.',
        isRetryable: true,
      );
    await tester.pumpWidget(_app(
      catalog: catalog,
      bookings: bookings,
      initialItems: const [_item],
    ));
    await tester.pumpAndSettle();
    await _fillValidForm(tester);

    await tester.tap(find.text('Confirm request'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'One or more materials have no current rate. Refresh rates and try again.',
      ),
      findsOneWidget,
    );
    expect(find.text('Refresh rates and try again'), findsOneWidget);
    expect(find.text('Detail fake-booking'), findsNothing);

    await tester.tap(find.text('Refresh rates and try again'));
    await tester.pumpAndSettle();

    expect(
      catalog.calls.where((call) => call == 'fetchMaterials').length,
      2,
    );
    expect(
      find.text(
        'One or more materials have no current rate. Refresh rates and try again.',
      ),
      findsNothing,
    );
  });
}
