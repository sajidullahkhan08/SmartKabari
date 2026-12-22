import 'package:flutter/material.dart' hide Material;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:smartkabari/core/di/providers.dart';
import 'package:smartkabari/core/error/app_failure.dart';
import 'package:smartkabari/core/router/routes.dart';
import 'package:smartkabari/core/widgets/widgets.dart';
import 'package:smartkabari/domain/enums.dart';
import 'package:smartkabari/domain/models/booking.dart';
import 'package:smartkabari/domain/models/booking_item.dart';
import 'package:smartkabari/domain/models/material.dart';
import 'package:smartkabari/domain/models/profile.dart';
import 'package:smartkabari/features/home/presentation/customer_home_screen.dart';

import '../../fakes/fake_repositories.dart';

const _profile = Profile(
  id: 'customer-1',
  fullName: 'Ayesha Khan',
  phone: '03001234567',
  city: 'Islamabad',
  role: UserRole.customer,
  accountStatus: AccountStatus.active,
);

final _materials = [
  Material(
    id: 'm1',
    slug: 'newspaper',
    name: 'Newspaper',
    category: 'paper',
    pricePerKgPaisa: 3000,
    updatedAt: DateTime(2026, 12, 10),
  ),
  Material(
    id: 'm2',
    slug: 'plastic-bottles',
    name: 'Plastic bottles',
    category: 'plastic',
    pricePerKgPaisa: 6000,
    updatedAt: DateTime(2026, 12, 10),
  ),
];

Booking _booking({BookingStatus status = BookingStatus.requested}) => Booking(
      id: 'b1',
      slipNo: 'SK-261210-0001',
      status: status,
      addressLine: 'House 1, Street 1, G-11',
      area: 'G-11',
      city: 'Islamabad',
      pickupDate: DateTime(2026, 12, 11),
      slot: PickupSlot.morning,
      estimatedTotalPaisa: 115800,
      items: const [
        BookingItem(
          id: 'i1',
          materialId: 'm1',
          materialName: 'Newspaper',
          materialCategory: 'paper',
          estimatedGrams: 9600,
          pricePerKgPaisa: 3000,
        ),
      ],
    );

GoRouter _router() => GoRouter(
      initialLocation: AppRoutes.customerHome,
      routes: [
        GoRoute(
          path: AppRoutes.customerHome,
          builder: (_, __) => const CustomerHomeScreen(),
        ),
        GoRoute(
          path: AppRoutes.catalog,
          builder: (_, __) => const Scaffold(body: Text('Catalogue screen')),
        ),
        GoRoute(
          path: '${AppRoutes.catalog}/:materialId',
          builder: (_, __) => const Scaffold(body: Text('Material detail')),
        ),
        GoRoute(
          path: AppRoutes.estimate,
          builder: (_, __) => const Scaffold(body: Text('Estimate screen')),
        ),
        GoRoute(
          path: AppRoutes.request,
          builder: (_, __) => const Scaffold(body: Text('Request screen')),
        ),
        GoRoute(
          path: '${AppRoutes.pickups}/:bookingId',
          builder: (_, __) => const Scaffold(body: Text('Pickup details')),
        ),
      ],
    );

Widget _app({
  AsyncValue<Profile?> profile = const AsyncData(_profile),
  required FakeCatalogRepository catalog,
  required FakeCustomerBookingRepository bookings,
}) =>
    ProviderScope(
      overrides: [
        currentProfileProvider.overrideWithValue(profile),
        catalogRepositoryProvider.overrideWithValue(catalog),
        customerBookingRepositoryProvider.overrideWithValue(bookings),
      ],
      child: MaterialApp.router(routerConfig: _router()),
    );

void main() {
  testWidgets('shows greeting, rates and the active pickup', (tester) async {
    await tester.pumpWidget(_app(
      catalog: FakeCatalogRepository(materials: _materials),
      bookings: FakeCustomerBookingRepository(bookings: [_booking()]),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Assalam-o-Alaikum, Ayesha'), findsOneWidget);
    expect(find.text('Newspaper'), findsOneWidget);
    expect(find.text('SK-261210-0001'), findsOneWidget);
    expect(find.text('Estimate value'), findsOneWidget);
  });

  testWidgets('shows a quiet empty state when there is no active pickup',
      (tester) async {
    await tester.pumpWidget(_app(
      catalog: FakeCatalogRepository(materials: _materials),
      bookings: FakeCustomerBookingRepository(),
    ));
    await tester.pumpAndSettle();

    expect(
      find.text('No active pickup. Estimate your scrap to get started.'),
      findsOneWidget,
    );
  });

  testWidgets('price failure is non-blocking and retry reloads rates',
      (tester) async {
    final catalog = FakeCatalogRepository(materials: _materials)
      ..failure = const AppFailure(
        code: 'NETWORK',
        message: 'Check your connection and try again.',
        isRetryable: true,
      );
    await tester.pumpWidget(_app(
      catalog: catalog,
      bookings: FakeCustomerBookingRepository(),
    ));
    await tester.pumpAndSettle();

    expect(find.text("We couldn't load today's rates."), findsOneWidget);
    expect(find.text('Assalam-o-Alaikum, Ayesha'), findsOneWidget);

    catalog.failure = null;
    await tester.ensureVisible(find.text('Retry'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Newspaper'), findsOneWidget);
  });

  testWidgets('tapping the active slip opens pickup detail', (tester) async {
    await tester.pumpWidget(_app(
      catalog: FakeCatalogRepository(materials: _materials),
      bookings: FakeCustomerBookingRepository(bookings: [_booking()]),
    ));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('SK-261210-0001'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SK-261210-0001'));
    await tester.pumpAndSettle();
    expect(find.text('Pickup details'), findsOneWidget);
  });

  testWidgets('estimate action opens the estimate route', (tester) async {
    await tester.pumpWidget(_app(
      catalog: FakeCatalogRepository(materials: _materials),
      bookings: FakeCustomerBookingRepository(),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Estimate value'));
    await tester.pumpAndSettle();
    expect(find.text('Estimate screen'), findsOneWidget);
  });

  testWidgets('loading profile shows a loading block', (tester) async {
    await tester.pumpWidget(_app(
      profile: const AsyncLoading(),
      catalog: FakeCatalogRepository(materials: _materials),
      bookings: FakeCustomerBookingRepository(),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(LoadingBlock), findsOneWidget);
  });
}
