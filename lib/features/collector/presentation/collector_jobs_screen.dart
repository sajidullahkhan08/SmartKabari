import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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

  Future<void> _pickArea() async {
    final picked = await showAreaPicker(
      context,
      initial: _area,
      allowAll: true,
    );
    if (picked == null || !mounted) return;
    setState(() => _area = picked.isEmpty ? null : picked);
  }

  Future<void> _openSortSheet() async {
    final picked = await showLedgerSheet<OpenJobSort>(
      context: context,
      builder: (_) => _SortSheet(selected: _sort),
    );
    if (picked != null && mounted) {
      setState(() => _sort = picked);
    }
  }

  List<OpenJob> _applyFilters(List<OpenJob> all) {
    final filtered = _area == null
        ? [...all]
        : all
            .where((job) =>
                job.area.trim().toLowerCase() == _area!.trim().toLowerCase())
            .toList();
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
          const PageHeader(
            kicker: 'OPEN PICKUPS',
            title: 'Jobs near you',
            subtitle: 'No names or addresses until you accept.',
            action: NotificationBell(),
            bottomGap: AppTokens.space16,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: AppDropdownField(
                  label: 'Area',
                  value: _area ?? 'All areas',
                  hint: 'All areas',
                  icon: Icons.tune,
                  onTap: _pickArea,
                ),
              ),
              const SizedBox(width: AppTokens.space8),
              Tooltip(
                message: 'Sort by',
                child: InkWell(
                  onTap: _openSortSheet,
                  borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  child: Container(
                    width: AppTokens.controlMd,
                    height: AppTokens.controlMd,
                    decoration: BoxDecoration(
                      color: colors.paperRaised,
                      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      border: Border.all(color: colors.ruleStrong),
                    ),
                    child: Icon(Icons.swap_vert, color: colors.ink),
                  ),
                ),
              ),
            ],
          ),
          if (_area != null) ...[
            const SizedBox(height: AppTokens.space8),
            Row(
              children: [
                Flexible(
                  child: InputChip(
                    avatar: Icon(
                      Icons.location_on_outlined,
                      size: 18,
                      color: colors.moss,
                    ),
                    label: Text(
                      _area!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onPressed: _pickArea,
                    onDeleted: () => setState(() => _area = null),
                    deleteButtonTooltipMessage: 'Clear area filter',
                    deleteIconColor: colors.inkSoft,
                    backgroundColor: colors.mossSoft,
                    side: BorderSide(color: colors.moss),
                  ),
                ),
                const SizedBox(width: AppTokens.space8),
                Expanded(
                  child: TextButton(
                    onPressed: _openSortSheet,
                    style: TextButton.styleFrom(
                      foregroundColor: colors.inkSoft,
                      minimumSize: const Size(48, 40),
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.space4,
                      ),
                    ),
                    child: Text(
                      _sort.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: AppTokens.space4),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _openSortSheet,
                icon: const Icon(Icons.swap_vert, size: 18),
                label: Text(_sort.label),
                style: TextButton.styleFrom(
                  foregroundColor: colors.inkSoft,
                  minimumSize: const Size(48, 40),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.space4,
                  ),
                  textStyle: AppTypography.caption.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: AppTokens.space8),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: jobs.when(
                loading: () => ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [
                    Padding(
                      padding: EdgeInsets.only(top: AppTokens.space12),
                      child: LoadingBlock(lines: 6),
                    ),
                  ],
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
                    return _FullHeight(
                      child: EmptyState(
                        icon: Icons.inbox_outlined,
                        title: 'No open pickups right now',
                        message: _area == null
                            ? 'Pull to refresh or check again in a few minutes.'
                            : 'No open pickups in $_area. Clear the filter or check again soon.',
                        actionLabel: _area == null ? null : 'Show all areas',
                        onAction: _area == null
                            ? null
                            : () => setState(() => _area = null),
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

class _SortSheet extends StatelessWidget {
  const _SortSheet({required this.selected});

  final OpenJobSort selected;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppTokens.gutter,
          AppTokens.space12,
          AppTokens.gutter,
          AppTokens.space16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'SORT BY',
              style: AppTypography.label.copyWith(color: colors.moss),
            ),
            const SizedBox(height: AppTokens.space8),
            for (final sort in OpenJobSort.values)
              Semantics(
                button: true,
                selected: sort == selected,
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    sort.label,
                    style: AppTypography.bodyStrong.copyWith(
                      color: sort == selected ? colors.moss : colors.ink,
                    ),
                  ),
                  trailing: sort == selected
                      ? Icon(Icons.check_circle, color: colors.moss, size: 20)
                      : null,
                  onTap: () {
                    AppHaptics.tap();
                    Navigator.of(context).pop(sort);
                  },
                ),
              ),
          ],
        ),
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
