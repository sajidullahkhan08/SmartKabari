import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../domain/enums.dart';
import '../../../domain/models/booking.dart';
import '../../../domain/repositories/collector_repository.dart';

final activeJobsControllerProvider =
    AsyncNotifierProvider.autoDispose<ActiveJobsController, List<Booking>>(
        ActiveJobsController.new);

/// Statuses shown on the active list. `completed` and `cancelled` are history
/// and are not part of v1 collector navigation.
const activeJobStatuses = {
  BookingStatus.accepted,
  BookingStatus.inProgress,
  BookingStatus.weighed,
};

/// The signed-in collector's own pickups that still need work or a customer
/// confirmation. RLS returns only bookings assigned to this collector.
class ActiveJobsController extends AutoDisposeAsyncNotifier<List<Booking>> {
  @override
  Future<List<Booking>> build() =>
      _load(ref.watch(collectorRepositoryProvider));

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _load(ref.read(collectorRepositoryProvider)),
    );
  }

  /// Refreshes without clearing the visible list (background polling for a
  /// customer confirmation). Errors keep the last known list.
  Future<void> silentRefresh() async {
    try {
      final jobs = await _load(ref.read(collectorRepositoryProvider));
      state = AsyncData(jobs);
    } catch (_) {
      // Keep the last known list; pull-to-refresh surfaces errors.
    }
  }

  static Future<List<Booking>> _load(CollectorRepository repo) async {
    final jobs = await repo.fetchMyCollectorJobs();
    return [
      for (final job in jobs)
        if (activeJobStatuses.contains(job.status)) job,
    ];
  }
}
