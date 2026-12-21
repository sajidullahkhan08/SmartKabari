import 'package:flutter/material.dart' hide Material;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartkabari/core/di/providers.dart';
import 'package:smartkabari/core/router/app_router.dart';
import 'package:smartkabari/core/router/routes.dart';
import 'package:smartkabari/core/theme/app_theme.dart';
import 'package:smartkabari/domain/enums.dart';
import 'package:smartkabari/domain/models/booking.dart';
import 'package:smartkabari/domain/models/material.dart';
import 'package:smartkabari/domain/models/profile.dart';
import 'package:smartkabari/features/pickups/application/pickups_controller.dart';

import '../../fakes/fake_repositories.dart';

const _customer = Profile(
  id: 'user-1',
  fullName: 'Ayesha Khan',
  phone: '03001234567',
  city: 'Islamabad',
  area: 'G-11',
  role: UserRole.customer,
  accountStatus: AccountStatus.active,
);

Booking _booking(String id, String slipNo) => Booking(
      id: id,
      slipNo: slipNo,
      status: BookingStatus.requested,
      addressLine: 'House 12, Street 4, G-11/3',
      area: 'G-11',
      city: 'Islamabad',
      pickupDate: DateTime(2026, 12, 11),
      slot: PickupSlot.morning,
      estimatedTotalPaisa: 30000,
      items: const [],
    );

void main() {
  testWidgets('signing out drops cached pickups before the next account',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1080, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final auth = FakeAuthRepository(userId: 'user-1');
    final profiles = FakeProfileRepository(_customer);
    final bookings = FakeCustomerBookingRepository(
      bookings: [_booking('b1', 'SK-ACCOUNT-1')],
    );
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        adminRepositoryProvider.overrideWithValue(FakeAdminRepository()),
        profileRepositoryProvider.overrideWithValue(profiles),
        catalogRepositoryProvider.overrideWithValue(
          FakeCatalogRepository(
            materials: [
              Material(
                id: 'm1',
                slug: 'newspaper',
                name: 'Newspaper',
                category: 'paper',
                pricePerKgPaisa: 3000,
                updatedAt: DateTime(2026, 12, 10),
              ),
            ],
          ),
        ),
        customerBookingRepositoryProvider.overrideWithValue(bookings),
      ],
    );
    addTearDown(container.dispose);
    final router = container.read(appRouterProvider);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          theme: AppTheme.light,
        ),
      ),
    );
    await tester.pumpAndSettle();

    router.go(AppRoutes.pickups);
    await tester.pumpAndSettle();
    expect(find.text('SK-ACCOUNT-1'), findsOneWidget);
    final firstAccountFetches =
        bookings.calls.where((call) => call == 'fetchMyBookings').length;
    expect(firstAccountFetches, greaterThanOrEqualTo(1));

    bookings.bookings = [_booking('b2', 'SK-ACCOUNT-2')];
    await container.read(authControllerProvider.notifier).signOut();
    await tester.pumpAndSettle();

    expect(find.text('Create an account'), findsOneWidget);
    expect(container.exists(pickupsControllerProvider), isFalse);

    await container
        .read(authControllerProvider.notifier)
        .signIn('next@example.com', 'password123');
    await tester.pumpAndSettle();
    expect(container.read(authControllerProvider).valueOrNull, isNotNull);

    router.go(AppRoutes.pickups);
    await tester.pumpAndSettle();

    expect(find.text('SK-ACCOUNT-2'), findsOneWidget);
    expect(find.text('SK-ACCOUNT-1'), findsNothing);
    expect(
      bookings.calls.where((call) => call == 'fetchMyBookings').length,
      greaterThan(firstAccountFetches),
    );
  });
}
