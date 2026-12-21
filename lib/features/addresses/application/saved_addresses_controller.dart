import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../domain/models/saved_address.dart';

final savedAddressesProvider = AsyncNotifierProvider.autoDispose<
    SavedAddressesController, List<SavedAddress>>(SavedAddressesController.new);

class SavedAddressesController
    extends AutoDisposeAsyncNotifier<List<SavedAddress>> {
  @override
  Future<List<SavedAddress>> build() {
    ref.watch(reconnectSignalProvider);
    return ref.watch(savedAddressRepositoryProvider).fetchMyAddresses();
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(
      () => ref.read(savedAddressRepositoryProvider).fetchMyAddresses(),
    );
  }

  Future<String> save({
    String? id,
    required String label,
    required String addressLine,
    required String area,
  }) async {
    final savedId = await ref.read(savedAddressRepositoryProvider).saveAddress(
          id: id,
          label: label,
          addressLine: addressLine,
          area: area,
        );
    ref.invalidateSelf();
    return savedId;
  }

  Future<void> delete(String id) async {
    await ref.read(savedAddressRepositoryProvider).deleteAddress(id);
    final current = state.valueOrNull;
    if (current != null) {
      state = AsyncData([
        for (final address in current)
          if (address.id != id) address,
      ]);
    }
  }
}
