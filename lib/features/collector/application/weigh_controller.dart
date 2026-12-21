import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../domain/models/booking.dart';
import 'active_jobs_controller.dart';

final weighControllerProvider = AsyncNotifierProvider.autoDispose
    .family<WeighController, Booking?, String>(WeighController.new);

/// One of the collector's own bookings, found by id in
/// `fetchMyCollectorJobs()` (there is no single-booking fetch for collectors).
/// `null` means the pickup is not assigned to this collector.
///
/// Status is never changed locally: every action re-reads from the server.
class WeighController extends AutoDisposeFamilyAsyncNotifier<Booking?, String> {
  @override
  Future<Booking?> build(String arg) => _find();

  Future<Booking?> _find() async {
    final jobs =
        await ref.read(collectorRepositoryProvider).fetchMyCollectorJobs();
    for (final job in jobs) {
      if (job.id == arg) return job;
    }
    return null;
  }

  /// Refreshes the active list if it is mounted, without creating it.
  void _invalidateActiveJobs() {
    if (ref.exists(activeJobsControllerProvider)) {
      ref.invalidate(activeJobsControllerProvider);
    }
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_find);
  }

  /// Refreshes the booking without clearing the screen (background polling).
  Future<void> silentRefresh() async {
    try {
      final booking = await _find();
      state = AsyncData(booking);
    } catch (_) {
      // Keep the last known state; manual refresh surfaces errors.
    }
  }

  /// `accepted → in_progress` on the server, then re-reads the booking.
  /// Throws the mapped `AppFailure` on error.
  Future<void> startTrip() async {
    await ref.read(collectorRepositoryProvider).startBooking(arg);
    _invalidateActiveJobs();
    state = await AsyncValue.guard(_find);
  }

  /// Sends grams for every booked material and returns the final total in
  /// paisa exactly as the server computed it. Re-reads the booking so the
  /// recorded line totals come from the database. Throws the mapped
  /// `AppFailure` on error.
  Future<int> submitWeights(Map<String, int> gramsByMaterialId) async {
    final total = await ref
        .read(collectorRepositoryProvider)
        .submitWeights(arg, gramsByMaterialId);
    _invalidateActiveJobs();
    state = await AsyncValue.guard(_find);
    return total;
  }
}
