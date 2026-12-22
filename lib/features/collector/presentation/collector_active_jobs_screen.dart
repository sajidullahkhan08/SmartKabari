import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_failure.dart';
import '../../../core/formatting/dates.dart';
import '../../../core/formatting/money.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/booking.dart';
import '../application/active_jobs_controller.dart';
import 'widgets/next_action_chip.dart';

class CollectorActiveJobsScreen extends ConsumerStatefulWidget {
  const CollectorActiveJobsScreen({super.key});

  @override
  ConsumerState<CollectorActiveJobsScreen> createState() =>
      _CollectorActiveJobsScreenState();
}

class _CollectorActiveJobsScreenState
    extends ConsumerState<CollectorActiveJobsScreen>
    with WidgetsBindingObserver {
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _poll = Timer.periodic(const Duration(seconds: 12), (_) {
      if (mounted) {
        unawaited(
            ref.read(activeJobsControllerProvider.notifier).silentRefresh());
      }
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Catches a customer confirmation that happened while the app was away.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() =>
      ref.read(activeJobsControllerProvider.notifier).refresh();

  @override
  Widget build(BuildContext context) {
    final jobs = ref.watch(activeJobsControllerProvider);

    return PaperScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PageHeader(
            kicker: 'ASSIGNED',
            title: 'Active pickups',
            bottomGap: AppTokens.space16,
          ),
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
                            message: 'We could not load your pickups.',
                            isRetryable: true,
                          ),
                    onRetry: _refresh,
                  ),
                ),
                data: (list) {
                  if (list.isEmpty) {
                    return const _FullHeight(
                      child: EmptyState(
                        icon: Icons.local_shipping_outlined,
                        title: 'No active pickups',
                        message: 'Accepted pickups will appear here.',
                      ),
                    );
                  }
                  return ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: AppTokens.space24),
                    itemCount: list.length,
                    itemBuilder: (context, index) {
                      final job = list[index];
                      return Padding(
                        padding:
                            const EdgeInsets.only(bottom: AppTokens.space12),
                        child: _ActiveJobCard(
                          job: job,
                          onTap: () =>
                              context.push(AppRoutes.collectorWeigh(job.id)),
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

class _ActiveJobCard extends StatelessWidget {
  const _ActiveJobCard({required this.job, required this.onTap});

  final Booking job;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final pickup = Dates.formatPickup(job.pickupDate, job.slot);
    final finalTotal = job.finalTotalPaisa;
    final amount = finalTotal ?? job.estimatedTotalPaisa;
    final amountLabel = finalTotal == null ? 'Estimate' : 'Final';
    final next = nextActionFor(job.status);

    return Semantics(
      button: true,
      label: 'Pickup ${job.slipNo} in ${job.area}. $pickup. '
          '${job.status.label}. $amountLabel ${Money.format(amount)}. '
          '${next == null ? '' : next.label}',
      excludeSemantics: true,
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.all(AppTokens.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        job.area,
                        style: AppTypography.title.copyWith(color: colors.ink),
                      ),
                      const SizedBox(height: AppTokens.space4),
                      Text(
                        job.slipNo,
                        style:
                            AppTypography.label.copyWith(color: colors.inkSoft),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppTokens.space8),
                StampChip(status: job.status, compact: true),
              ],
            ),
            const SizedBox(height: AppTokens.space8),
            Text(
              pickup,
              style: AppTypography.body.copyWith(color: colors.inkSoft),
            ),
            const SizedBox(height: AppTokens.space12),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppTokens.space8,
              runSpacing: AppTokens.space8,
              children: [
                NextActionChip(status: job.status),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          amountLabel,
                          style: AppTypography.caption
                              .copyWith(color: colors.inkMuted),
                        ),
                        MoneyText(paisa: amount),
                      ],
                    ),
                    const SizedBox(width: AppTokens.space4),
                    Icon(
                      Icons.chevron_right,
                      size: 22,
                      color: colors.inkSoft,
                    ),
                  ],
                ),
              ],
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
