import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartkabari/core/di/providers.dart';
import 'package:smartkabari/core/error/app_failure.dart';
import 'package:smartkabari/features/booking/application/booking_detail_providers.dart';
import 'package:smartkabari/features/pickups/application/pickups_controller.dart';

import '../../fakes/fake_repositories.dart';

void main() {
  test('confirm calls the repository once and invalidates the detail',
      () async {
    final repository = FakeCustomerBookingRepository();
    final container = ProviderContainer(overrides: [
      customerBookingRepositoryProvider.overrideWithValue(repository),
    ]);
    addTearDown(container.dispose);
    container.listen(
      bookingActionControllerProvider('b1'),
      (_, __) {},
    );

    final ok = await container
        .read(bookingActionControllerProvider('b1').notifier)
        .confirm();

    expect(ok, isTrue);
    expect(repository.calls.where((call) => call == 'confirmBooking:b1'),
        hasLength(1));
  });

  test('double confirm only calls the repository once', () async {
    final repository = FakeCustomerBookingRepository();
    final container = ProviderContainer(overrides: [
      customerBookingRepositoryProvider.overrideWithValue(repository),
    ]);
    addTearDown(container.dispose);
    container.listen(
      bookingActionControllerProvider('b1'),
      (_, __) {},
    );
    final notifier =
        container.read(bookingActionControllerProvider('b1').notifier);

    final results = await Future.wait([
      notifier.confirm(),
      notifier.confirm(),
    ]);

    expect(results.where((result) => result), hasLength(1));
    expect(repository.calls.where((call) => call == 'confirmBooking:b1'),
        hasLength(1));
  });

  test('INVALID_STATE is surfaced as an AppFailure', () async {
    final repository = FakeCustomerBookingRepository()
      ..failure = const AppFailure(
        code: 'INVALID_STATE',
        message: 'This pickup already moved on.',
        isRetryable: false,
      );
    final container = ProviderContainer(overrides: [
      customerBookingRepositoryProvider.overrideWithValue(repository),
    ]);
    addTearDown(container.dispose);
    container.listen(
      bookingActionControllerProvider('b1'),
      (_, __) {},
    );

    final ok = await container
        .read(bookingActionControllerProvider('b1').notifier)
        .confirm();
    final state = container.read(bookingActionControllerProvider('b1'));

    expect(ok, isFalse);
    expect((state.error! as AppFailure).code, 'INVALID_STATE');
  });

  test('cancel calls cancelBooking', () async {
    final repository = FakeCustomerBookingRepository();
    final container = ProviderContainer(overrides: [
      customerBookingRepositoryProvider.overrideWithValue(repository),
    ]);
    addTearDown(container.dispose);
    container.listen(
      bookingActionControllerProvider('b1'),
      (_, __) {},
    );

    final ok = await container
        .read(bookingActionControllerProvider('b1').notifier)
        .cancel();

    expect(ok, isTrue);
    expect(repository.calls.where((call) => call == 'cancelBooking:b1'),
        hasLength(1));
  });

  test('confirm refreshes a mounted pickups list', () async {
    final repository = FakeCustomerBookingRepository();
    final container = ProviderContainer(overrides: [
      customerBookingRepositoryProvider.overrideWithValue(repository),
    ]);
    addTearDown(container.dispose);
    final pickups = container.listen(pickupsControllerProvider, (_, __) {});
    addTearDown(pickups.close);
    await container.read(pickupsControllerProvider.future);
    container.listen(
      bookingActionControllerProvider('b1'),
      (_, __) {},
    );

    final ok = await container
        .read(bookingActionControllerProvider('b1').notifier)
        .confirm();
    await container.read(pickupsControllerProvider.future);

    expect(ok, isTrue);
    expect(
      repository.calls.where((call) => call == 'fetchMyBookings').length,
      2,
    );
  });

  test('confirm does not create an unmounted pickups list', () async {
    final repository = FakeCustomerBookingRepository();
    final container = ProviderContainer(overrides: [
      customerBookingRepositoryProvider.overrideWithValue(repository),
    ]);
    addTearDown(container.dispose);
    container.listen(
      bookingActionControllerProvider('b1'),
      (_, __) {},
    );

    await container
        .read(bookingActionControllerProvider('b1').notifier)
        .confirm();

    expect(container.exists(pickupsControllerProvider), isFalse);
    expect(
        repository.calls.where((call) => call == 'fetchMyBookings'), isEmpty);
  });
}
