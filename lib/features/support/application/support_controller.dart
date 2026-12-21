import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../domain/models/support_request.dart';

final supportControllerProvider =
    AsyncNotifierProvider.autoDispose<SupportController, List<SupportRequest>>(
        SupportController.new);

class SupportController extends AutoDisposeAsyncNotifier<List<SupportRequest>> {
  @override
  Future<List<SupportRequest>> build() =>
      ref.watch(supportRepositoryProvider).fetchMyRequests();

  Future<void> refresh() async {
    state = await AsyncValue.guard(
      () => ref.read(supportRepositoryProvider).fetchMyRequests(),
    );
  }

  Future<String> create({
    required String category,
    required String subject,
    required String message,
  }) async {
    final id = await ref.read(supportRepositoryProvider).createRequest(
          category: category,
          subject: subject,
          message: message,
        );
    ref.invalidateSelf();
    return id;
  }

  Future<void> requestDeletion(String reason) async {
    await ref.read(supportRepositoryProvider).requestAccountDeletion(reason);
    await ref.read(authControllerProvider.notifier).refresh();
    ref.invalidateSelf();
  }

  Future<void> cancelDeletion() async {
    await ref.read(supportRepositoryProvider).cancelAccountDeletion();
    await ref.read(authControllerProvider.notifier).refresh();
    ref.invalidateSelf();
  }
}
