import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/areas.dart';
import '../../../core/di/providers.dart';
import '../../../core/error/app_failure.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/open_job.dart';
import '../../notifications/presentation/notification_bell.dart';
import '../application/open_jobs_controller.dart';
import 'widgets/job_card.dart';

enum OpenJobSort {
  soonest('Soonest first'),
  weight('Heaviest first'),
  value('Highest value'),
  area('Area (A–Z)');

  const OpenJobSort(this.label);
  final String label;
}

class CollectorJobsScreen extends ConsumerStatefulWidget {
  const CollectorJobsScreen({super.key});

  @override
  ConsumerState<CollectorJobsScreen> createState() =>
      _CollectorJobsScreenState();
}

class _CollectorJobsScreenState extends ConsumerState<CollectorJobsScreen>
    with WidgetsBindingObserver {
  /// `null` means "All". Filtering is local against the loaded list.
  String? _area;
  OpenJobSort _sort = OpenJobSort.soonest;
  Timer? _poll;

  /// Ids already shown to the collector, and newly arrived ones to flag.
  Set<String>? _knownIds;
  final Set<String> _newIds = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _poll = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) {
        unawaited(
            ref.read(openJobsControllerProvider.notifier).silentRefresh());
      }
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(ref.read(openJobsControllerProvider.notifier).silentRefresh());
    }
  }

  Future<void> _refresh() async {
    await ref.read(openJobsControllerProvider.notifier).silentRefresh();
    final current = ref.read(openJobsControllerProvider).valueOrNull;
    if (current == null) {
      await ref.read(openJobsControllerProvider.notifier).refresh();
    }
  }

  void _trackNewJobs(List<OpenJob> jobs) {
    final ids = {for (final job in jobs) job.id};
    if (_knownIds == null) {
      _knownIds = ids;
      return;
    }
    final fresh = ids.difference(_knownIds!);
    _knownIds = ids;
    _newIds.removeWhere((id) => !ids.contains(id));
    if (fresh.isNotEmpty) {
      _newIds.addAll(fresh);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    }
  }

  List<OpenJob> _applyFilters(List<OpenJob> all) {
    final filtered = _area == null
        ? [...all]
        : all.where((job) => job.area == _area).toList();
    switch (_sort) {
      case OpenJobSort.soonest:
        filtered.sort((a, b) {
          final byDate = a.pickupDate.compareTo(b.pickupDate);
          if (byDate != 0) return byDate;
          return a.slot.index.compareTo(b.slot.index);
        });
      case OpenJobSort.weight:
        filtered.sort((a, b) => b.totalGrams.compareTo(a.totalGrams));
      case OpenJobSort.value:
        filtered.sort(
            (a, b) => b.estimatedTotalPaisa.compareTo(a.estimatedTotalPaisa));
      case OpenJobSort.area:
        filtered.sort((a, b) => a.area.compareTo(b.area));
    }
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final jobs = ref.watch(openJobsControllerProvider);
    ref.listen<AsyncValue<List<OpenJob>>>(openJobsControllerProvider,
        (previous, next) {
      final list = next.valueOrNull;
      if (list != null) _trackNewJobs(list);
    });
    ref.listen<ReconnectSignal>(reconnectSignalProvider, (_, __) {
      unawaited(ref.read(openJobsControllerProvider.notifier).silentRefresh());
    });
    final current = jobs.valueOrNull;
    if (current != null && _knownIds == null) _trackNewJobs(current);

    return PaperScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(
            kicker: 'MARKET',
            title: 'Open pickups',
            trailing: NotificationBell(),
          ),
          const SizedBox(height: AppTokens.space4),
          Text(
            'No names or addresses until you accept.',
            style: AppTypography.caption.copyWith(color: colors.inkSoft),
          ),
          const SizedBox(height: AppTokens.space12),
          SizedBox(
            height: MediaQuery.textScalerOf(context).scale(48),
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final area in <String?>[null, ...Areas.all])
                  Padding(
                    padding: const EdgeInsets.only(right: AppTokens.space8),
                    child: ChoiceChip(
                      label: Text(area ?? 'All'),
                      selected: _area == area,
                      onSelected: (_) => setState(() => _area = area),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space8),
          Row(
            children: [
              Text(
                'Sort',
                style: AppTypography.caption.copyWith(color: colors.inkSoft),
              ),
              const SizedBox(width: AppTokens.space8),
              Flexible(
                child: DropdownButton<OpenJobSort>(
                  value: _sort,
                  isDense: true,
                  underline: const SizedBox.shrink(),
                  style: AppTypography.body.copyWith(color: colors.ink),
                  items: [
                    for (final sort in OpenJobSort.values)
                      DropdownMenuItem(value: sort, child: Text(sort.label)),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _sort = value);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space8),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: jobs.when(
                loading: () => ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [LoadingBlock(lines: 6)],
                ),
                error: (error, _) => _FullHeight(
                  child: ErrorState(
                    failure: error is AppFailure
                        ? error
                        : const AppFailure(
                            code: 'UNKNOWN',
                            message: 'We could not load open pickups.',
                            isRetryable: true,
                          ),
                    onRetry: () =>
                        ref.read(openJobsControllerProvider.notifier).refresh(),
                  ),
                ),
                data: (all) {
                  final visible = _applyFilters(all);
                  if (visible.isEmpty) {
                    return const _FullHeight(
                      child: EmptyState(
                        icon: Icons.inbox_outlined,
                        title: 'No open pickups right now',
                        message:
                            'Pull to refresh or check again in a few minutes.',
                      ),
                    );
                  }
                  return ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: AppTokens.space24),
                    itemCount: visible.length,
                    itemBuilder: (context, index) {
                      final job = visible[index];
                      return Padding(
                        padding:
                            const EdgeInsets.only(bottom: AppTokens.space12),
                        child: JobCard(
                          job: job,
                          isNew: _newIds.contains(job.id),
                          onTap: () {
                            if (_newIds.remove(job.id)) setState(() {});
                            context.push(
                              AppRoutes.collectorJobDetail(job.id),
                            );
                          },
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Keeps empty and error states pull-to-refreshable.
class _FullHeight extends StatelessWidget {
  const _FullHeight({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(height: constraints.maxHeight, child: child),
          ],
        ),
      );
}
