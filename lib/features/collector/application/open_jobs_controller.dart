import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../domain/models/open_job.dart';

final openJobsControllerProvider =
    AsyncNotifierProvider.autoDispose<OpenJobsController, List<OpenJob>>(
        OpenJobsController.new);

/// Open `requested` pickups. [OpenJob] carries no customer identity or
/// address, so nothing private can reach this list.
class OpenJobsController extends AutoDisposeAsyncNotifier<List<OpenJob>> {
  @override
  Future<List<OpenJob>> build() =>
      ref.watch(collectorRepositoryProvider).fetchOpenJobs();

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(collectorRepositoryProvider).fetchOpenJobs(),
    );
  }

  /// Refreshes without clearing the visible list (used by background polling).
  Future<void> silentRefresh() async {
    try {
      final jobs = await ref.read(collectorRepositoryProvider).fetchOpenJobs();
      state = AsyncData(jobs);
    } catch (_) {
      // Keep showing the last successful list; pull-to-refresh surfaces errors.
    }
  }
}
