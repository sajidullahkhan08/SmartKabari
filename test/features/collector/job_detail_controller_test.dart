import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartkabari/core/di/providers.dart';
import 'package:smartkabari/domain/enums.dart';
import 'package:smartkabari/domain/models/open_job.dart';
import 'package:smartkabari/features/collector/application/active_jobs_controller.dart';
import 'package:smartkabari/features/collector/application/job_detail_controller.dart';
import 'package:smartkabari/features/collector/application/open_jobs_controller.dart';

import '../../fakes/fake_repositories.dart';

final _job = OpenJob(
  id: 'j1',
  slipNo: 'SK-0001',
  area: 'G-11',
  city: 'Islamabad',
  pickupDate: DateTime(2026, 12, 6),
  slot: PickupSlot.morning,
  itemCount: 2,
  totalGrams: 5000,
  estimatedTotalPaisa: 30000,
);

void main() {
  test('accept refreshes the open list and a mounted active list', () async {
    final repository = FakeCollectorRepository(openJobs: [_job]);
    final container = ProviderContainer(
      overrides: [collectorRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    final open = container.listen(openJobsControllerProvider, (_, __) {});
    addTearDown(open.close);
    final active = container.listen(activeJobsControllerProvider, (_, __) {});
    addTearDown(active.close);
    final detail =
        container.listen(jobDetailControllerProvider('j1'), (_, __) {});
    addTearDown(detail.close);

    await container.read(openJobsControllerProvider.future);
    await container.read(activeJobsControllerProvider.future);
    await container.read(jobDetailControllerProvider('j1').future);
    expect(repository.calls.where((call) => call == 'fetchOpenJobs').length, 1);
    expect(
      repository.calls.where((call) => call == 'fetchMyCollectorJobs').length,
      1,
    );

    await container.read(jobDetailControllerProvider('j1').notifier).accept();
    await container.read(openJobsControllerProvider.future);
    await container.read(activeJobsControllerProvider.future);

    expect(
        repository.calls.where((call) => call == 'acceptBooking:j1').length, 1);
    expect(repository.calls.where((call) => call == 'fetchOpenJobs').length, 2);
    expect(
      repository.calls.where((call) => call == 'fetchMyCollectorJobs').length,
      2,
    );
  });

  test('accept does not create an unmounted active list', () async {
    final repository = FakeCollectorRepository(openJobs: [_job]);
    final container = ProviderContainer(
      overrides: [collectorRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    final open = container.listen(openJobsControllerProvider, (_, __) {});
    addTearDown(open.close);
    final detail =
        container.listen(jobDetailControllerProvider('j1'), (_, __) {});
    addTearDown(detail.close);

    await container.read(jobDetailControllerProvider('j1').future);
    await container.read(jobDetailControllerProvider('j1').notifier).accept();

    expect(repository.calls, contains('acceptBooking:j1'));
    expect(container.exists(activeJobsControllerProvider), isFalse);
    expect(
      repository.calls.where((call) => call == 'fetchMyCollectorJobs'),
      isEmpty,
    );
  });
}
