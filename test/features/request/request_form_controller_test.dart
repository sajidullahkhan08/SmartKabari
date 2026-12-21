import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartkabari/core/di/providers.dart';
import 'package:smartkabari/domain/enums.dart';
import 'package:smartkabari/domain/models/booking.dart';
import 'package:smartkabari/domain/models/material.dart';
import 'package:smartkabari/features/home/application/home_controller.dart';
import 'package:smartkabari/features/pickups/application/pickups_controller.dart';
import 'package:smartkabari/features/request/application/request_form_controller.dart';

import '../../fakes/fake_repositories.dart';

final _newspaper = Material(
  id: 'm1',
  slug: 'newspaper',
  name: 'Newspaper',
  category: 'paper',
  pricePerKgPaisa: 3000,
  updatedAt: DateTime(2026, 12, 10),
);

Booking _booking() => Booking(
      id: 'b1',
      slipNo: 'SK-0001',
      status: BookingStatus.requested,
      addressLine: 'House 12, Street 4, G-11/3',
      area: 'G-11',
      city: 'Islamabad',
      pickupDate: DateTime(2026, 12, 11),
      slot: PickupSlot.morning,
      estimatedTotalPaisa: 3000,
      items: const [],
    );

Future<String?> _submit(RequestFormController form) async {
  form.setAddress('House 12, Street 4, G-11/3');
  form.setArea('G-11');
  form.setSchedule(DateTime.now(), PickupSlot.morning);
  expect(form.addMaterial(_newspaper), isTrue);
  return form.submit();
}

void main() {
  test('a successful request refreshes a mounted pickups list', () async {
    final bookings = FakeCustomerBookingRepository(bookings: [_booking()]);
    final container = ProviderContainer(
      overrides: [
        customerBookingRepositoryProvider.overrideWithValue(bookings),
      ],
    );
    addTearDown(container.dispose);

    final pickups = container.listen(pickupsControllerProvider, (_, __) {});
    addTearDown(pickups.close);
    await container.read(pickupsControllerProvider.future);
    expect(
      bookings.calls.where((call) => call == 'fetchMyBookings').length,
      1,
    );

    final formSub =
        container.listen(requestFormControllerProvider(null), (_, __) {});
    addTearDown(formSub.close);
    final form = container.read(requestFormControllerProvider(null).notifier);

    expect(await _submit(form), 'fake-booking');
    await container.read(pickupsControllerProvider.future);

    expect(
      bookings.calls.where((call) => call == 'createBooking').length,
      1,
    );
    expect(
      bookings.calls.where((call) => call == 'fetchMyBookings').length,
      2,
    );
  });

  test('a successful request refreshes mounted home bookings', () async {
    final bookings = FakeCustomerBookingRepository();
    final container = ProviderContainer(
      overrides: [
        customerBookingRepositoryProvider.overrideWithValue(bookings),
      ],
    );
    addTearDown(container.dispose);

    final home = container.listen(homeBookingsProvider, (_, __) {});
    addTearDown(home.close);
    await container.read(homeBookingsProvider.future);
    expect(
      bookings.calls.where((call) => call == 'fetchMyBookings').length,
      1,
    );

    final formSub =
        container.listen(requestFormControllerProvider(null), (_, __) {});
    addTearDown(formSub.close);
    final form = container.read(requestFormControllerProvider(null).notifier);

    expect(await _submit(form), 'fake-booking');
    await container.read(homeBookingsProvider.future);

    expect(
      bookings.calls.where((call) => call == 'fetchMyBookings').length,
      2,
    );
  });

  test('a successful request does not create unmounted caches', () async {
    final bookings = FakeCustomerBookingRepository();
    final container = ProviderContainer(
      overrides: [
        customerBookingRepositoryProvider.overrideWithValue(bookings),
      ],
    );
    addTearDown(container.dispose);

    final formSub =
        container.listen(requestFormControllerProvider(null), (_, __) {});
    addTearDown(formSub.close);
    final form = container.read(requestFormControllerProvider(null).notifier);

    expect(await _submit(form), 'fake-booking');
    expect(container.exists(pickupsControllerProvider), isFalse);
    expect(container.exists(homeBookingsProvider), isFalse);
    expect(
      bookings.calls.where((call) => call == 'fetchMyBookings'),
      isEmpty,
    );
  });
}
