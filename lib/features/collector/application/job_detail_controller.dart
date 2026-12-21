import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../domain/models/open_job.dart';
import 'active_jobs_controller.dart';
import 'open_jobs_controller.dart';

final jobDetailControllerProvider = AsyncNotifierProvider.autoDispose
    .family<JobDetailController, OpenJob?, String>(JobDetailController.new);

/// One open pickup by id. `null` means it is gone or no longer available.
class JobDetailController
    extends AutoDisposeFamilyAsyncNotifier<OpenJob?, String> {
  @override
  Future<OpenJob?> build(String arg) =>
      ref.watch(collectorRepositoryProvider).fetchOpenJob(arg);

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(collectorRepositoryProvider).fetchOpenJob(arg),
    );
  }

  /// Accepts the pickup on the server. Throws the mapped [AppFailure] on
  /// error. The status is never changed locally; callers navigate only after
  /// this returns.
  Future<void> accept() async {
    await ref.read(collectorRepositoryProvider).acceptBooking(arg);
    ref.invalidate(openJobsControllerProvider);
    if (ref.exists(activeJobsControllerProvider)) {
      ref.invalidate(activeJobsControllerProvider);
    }
  }
}
