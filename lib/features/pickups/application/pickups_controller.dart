import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../domain/models/booking.dart';

/// Feature-local pickup history state. Not registered in `core/di/providers.dart`.
final pickupsControllerProvider =
    AsyncNotifierProvider.autoDispose<PickupsController, List<Booking>>(
  PickupsController.new,
);

class PickupsController extends AutoDisposeAsyncNotifier<List<Booking>> {
  @override
  Future<List<Booking>> build() =>
      ref.watch(customerBookingRepositoryProvider).fetchMyBookings();

  /// Reloads the customer's pickups without clearing the visible list first.
  Future<void> refresh() async {
    state = await AsyncValue.guard(
      () => ref.read(customerBookingRepositoryProvider).fetchMyBookings(),
    );
  }
}
