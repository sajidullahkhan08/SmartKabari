import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../domain/models/material.dart';

/// Feature-local catalogue state. It is intentionally not registered in
/// `core/di/providers.dart`.
final catalogControllerProvider =
    AsyncNotifierProvider.autoDispose<CatalogController, List<Material>>(
        CatalogController.new);

class CatalogController extends AutoDisposeAsyncNotifier<List<Material>> {
  @override
  Future<List<Material>> build() =>
      ref.watch(catalogRepositoryProvider).fetchMaterials();

  /// Reloads every reference price from the repository, keeping the error
  /// mapped as an [AsyncValue] so the screen can offer a retry.
  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(catalogRepositoryProvider).fetchMaterials(),
    );
  }
}
