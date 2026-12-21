import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../domain/models/collector_earnings.dart';

final earningsControllerProvider =
    AsyncNotifierProvider.autoDispose<EarningsController, CollectorEarnings>(
        EarningsController.new);

/// Server-recorded transactions for the signed-in collector. Nothing is
/// computed here; the total comes from the repository.
class EarningsController extends AutoDisposeAsyncNotifier<CollectorEarnings> {
  @override
  Future<CollectorEarnings> build() =>
      ref.watch(collectorRepositoryProvider).fetchMyEarnings();

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(collectorRepositoryProvider).fetchMyEarnings(),
    );
  }
}
