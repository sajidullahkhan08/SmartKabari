import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartkabari/core/di/providers.dart';
import 'package:smartkabari/core/error/app_failure.dart';
import 'package:smartkabari/domain/models/material.dart';
import 'package:smartkabari/features/catalog/application/catalog_controller.dart';

import '../../fakes/fake_repositories.dart';

Material _material(String id, String name, int pricePaisa) => Material(
      id: id,
      slug: id,
      name: name,
      category: 'paper',
      pricePerKgPaisa: pricePaisa,
      updatedAt: DateTime(2026, 12, 10),
    );

ProviderContainer _container(FakeCatalogRepository repository) {
  final container = ProviderContainer(
    overrides: [catalogRepositoryProvider.overrideWithValue(repository)],
  );
  addTearDown(container.dispose);
  final subscription = container.listen(catalogControllerProvider, (_, __) {});
  addTearDown(subscription.close);
  return container;
}

void main() {
  test('build fetches materials through the repository', () async {
    final materials = [_material('m1', 'Newspaper', 3000)];
    final repository = FakeCatalogRepository(materials: materials);
    final container = _container(repository);

    final result = await container.read(catalogControllerProvider.future);

    expect(result.map((material) => material.id), ['m1']);
    expect(repository.calls, ['fetchMaterials']);
  });

  test('build surfaces a mapped failure', () async {
    const failure = AppFailure(
      code: 'NETWORK',
      message: 'Check your connection and try again.',
      isRetryable: true,
    );
    final repository = FakeCatalogRepository(
      materials: [_material('m1', 'Newspaper', 3000)],
    )..failure = failure;
    final container = _container(repository);

    await expectLater(
      container.read(catalogControllerProvider.future),
      throwsA(same(failure)),
    );
    expect(container.read(catalogControllerProvider).hasError, isTrue);
    expect(container.read(catalogControllerProvider).error, same(failure));
  });

  test('refresh replaces the loaded list', () async {
    final first = _material('m1', 'Newspaper', 3000);
    final repository = FakeCatalogRepository(materials: [first]);
    final container = _container(repository);

    await container.read(catalogControllerProvider.future);
    expect(container.read(catalogControllerProvider).requireValue, [first]);

    final second = _material('m2', 'Cardboard', 2200);
    repository.materials = [second];
    await container.read(catalogControllerProvider.notifier).refresh();

    expect(container.read(catalogControllerProvider).requireValue, [second]);
    expect(
      repository.calls.where((call) => call == 'fetchMaterials').length,
      2,
    );
  });
}
