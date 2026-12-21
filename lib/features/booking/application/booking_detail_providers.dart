import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../domain/models/booking.dart';
import '../../home/application/home_controller.dart';
import '../../pickups/application/pickups_controller.dart';

final bookingDetailProvider =
    StreamProvider.autoDispose.family<Booking, String>((ref, id) {
  return ref.watch(customerBookingRepositoryProvider).watchBooking(id);
});

class BookingActionController
    extends AutoDisposeFamilyAsyncNotifier<void, String> {
  bool _busy = false;

  @override
  Future<void> build(String arg) async {}

  Future<bool> _run(Future<void> Function() action) async {
    if (_busy) return false;
    _busy = true;
    state = const AsyncLoading();
    try {
      await action();
      ref.invalidate(bookingDetailProvider(arg));
      if (ref.exists(pickupsControllerProvider)) {
        ref.invalidate(pickupsControllerProvider);
      }
      if (ref.exists(homeBookingsProvider)) {
        ref.invalidate(homeBookingsProvider);
      }
      state = const AsyncData(null);
      return true;
    } catch (error, stack) {
      state = AsyncError(error, stack);
      return false;
    } finally {
      _busy = false;
    }
  }

  Future<bool> cancel() => _run(
      () => ref.read(customerBookingRepositoryProvider).cancelBooking(arg));

  Future<bool> confirm() => _run(
      () => ref.read(customerBookingRepositoryProvider).confirmBooking(arg));
}

final bookingActionControllerProvider = AsyncNotifierProvider.autoDispose
    .family<BookingActionController, void, String>(BookingActionController.new);
