import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_failure.dart';
import '../../../core/formatting/dates.dart';
import '../../../core/formatting/money.dart';
import '../../../core/formatting/weight.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/enums.dart';
import '../../../domain/models/open_job.dart';
import '../application/job_detail_controller.dart';
import '../application/open_jobs_controller.dart';

class CollectorJobDetailScreen extends ConsumerStatefulWidget {
  const CollectorJobDetailScreen({super.key, required this.bookingId});
  final String bookingId;

  @override
  ConsumerState<CollectorJobDetailScreen> createState() =>
      _CollectorJobDetailScreenState();
}

class _CollectorJobDetailScreenState
    extends ConsumerState<CollectorJobDetailScreen> {
  bool _accepting = false;
  AppFailure? _failure;

  void _backToJobs() {
    ref.invalidate(openJobsControllerProvider);
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.collectorJobs);
    }
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.collectorJobs);
    }
  }

  Future<void> _accept(OpenJob job) async {
    if (_accepting) return;
    final ok = await showConfirmDialog(
      context,
      title: 'Accept this pickup?',
      message: 'You are committing to collect '
          '${Weight.formatGrams(job.totalGrams)} in ${job.area}. '
          'After accepting you can call the customer and see the exact address.',
      confirmLabel: 'Accept',
    );
    if (!ok || !mounted) return;

    setState(() {
      _accepting = true;
      _failure = null;
    });
    try {
      await ref
          .read(jobDetailControllerProvider(widget.bookingId).notifier)
          .accept();
      if (!mounted) return;
      context.pushReplacement(AppRoutes.collectorWeigh(job.id));
    } on AppFailure catch (f) {
      if (mounted) setState(() => _failure = f);
    } catch (_) {
      if (mounted) {
        setState(() => _failure = const AppFailure(
              code: 'UNKNOWN',
              message: 'Something went wrong. Please retry.',
              isRetryable: true,
            ));
      }
    } finally {
      if (mounted) setState(() => _accepting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final job = ref.watch(jobDetailControllerProvider(widget.bookingId));

    return PaperScaffold(
      child: job.when(
        loading: () => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(
              kicker: 'OPEN PICKUP',
              title: 'Pickup details',
              onBack: _back,
              bottomGap: AppTokens.space16,
            ),
            const Expanded(child: LoadingBlock(lines: 6)),
          ],
        ),
        error: (error, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(
              kicker: 'OPEN PICKUP',
              title: 'Pickup details',
              onBack: _back,
              bottomGap: AppTokens.space16,
            ),
            Expanded(
              child: ErrorState(
                failure: error is AppFailure
                    ? error
                    : const AppFailure(
                        code: 'UNKNOWN',
                        message: 'We could not load this pickup.',
                        isRetryable: true,
                      ),
                onRetry: () => ref
                    .read(
                        jobDetailControllerProvider(widget.bookingId).notifier)
                    .refresh(),
              ),
            ),
          ],
        ),
        data: (value) {
          if (value == null) {
            return EmptyState(
              icon: Icons.inventory_2_outlined,
              title: 'This pickup is no longer available',
              message: 'Another kabariwala may have taken it.',
              actionLabel: 'Back to jobs',
              onAction: _backToJobs,
            );
          }
          if (_failure?.code == 'BOOKING_ALREADY_TAKEN') {
            return EmptyState(
              icon: Icons.how_to_reg_outlined,
              title: 'Another kabariwala took this one.',
              message: 'Pick another open pickup from the list.',
              actionLabel: 'Back to jobs',
              onAction: _backToJobs,
            );
          }
          return _JobDetail(
            job: value,
            accepting: _accepting,
            failure: _failure,
            onAccept: () => _accept(value),
            onBack: _back,
          );
        },
      ),
    );
  }
}

class _JobDetail extends StatelessWidget {
  const _JobDetail({
    required this.job,
    required this.accepting,
    required this.failure,
    required this.onAccept,
    required this.onBack,
  });

  final OpenJob job;
  final bool accepting;
  final AppFailure? failure;
  final VoidCallback onAccept;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final failure = this.failure;
    final retryable = failure != null && _isRetryable(failure);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: AppTokens.space24),
            children: [
              PageHeader(
                kicker: 'OPEN PICKUP',
                title: 'Pickup details',
                onBack: onBack,
                bottomGap: AppTokens.space16,
              ),
              WeighSlipCard(
                slipNo: job.slipNo,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const StampChip(status: BookingStatus.requested),
                    const SizedBox(height: AppTokens.space16),
                    Text(
                      'ESTIMATE',
                      style: AppTypography.label.copyWith(
                        color: colors.inkSoft,
                      ),
                    ),
                    const SizedBox(height: AppTokens.space4),
                    MoneyText(
                      paisa: job.estimatedTotalPaisa,
                      style: MoneyStyle.hero,
                    ),
                    const SizedBox(height: AppTokens.space4),
                    Text(
                      'Final amount is set after you record the actual weights.',
                      style: AppTypography.caption.copyWith(
                        color: colors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.space16),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'AREA & SCHEDULE',
                      style: AppTypography.label.copyWith(color: colors.moss),
                    ),
                    const SizedBox(height: AppTokens.space4),
                    LedgerRow(label: 'Area', value: job.area),
                    LedgerRow(label: 'City', value: job.city),
                    LedgerRow(
                      label: 'Pickup',
                      value: Dates.formatPickup(job.pickupDate, job.slot),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.space16),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'ITEMS',
                      style: AppTypography.label.copyWith(color: colors.moss),
                    ),
                    const SizedBox(height: AppTokens.space4),
                    LedgerRow(
                      label: 'Materials',
                      value: '${job.itemCount} materials',
                    ),
                    LedgerRow(
                      label: 'Total weight',
                      value: Weight.formatGrams(job.totalGrams),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.space16),
              const InfoNote(
                icon: Icons.lock_outline,
                text: 'Exact address and customer contact are shared after you '
                    'accept.',
              ),
              const SizedBox(height: AppTokens.space8),
              InfoNote(
                icon: Icons.info_outline,
                text: 'Next: accept, call the customer if needed, start your '
                    'trip, then record the actual weights. Your estimate is '
                    '${Money.format(job.estimatedTotalPaisa)}.',
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.only(top: AppTokens.space12),
          decoration: BoxDecoration(
            color: colors.paperRaised,
            border: Border(top: BorderSide(color: colors.rule)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (failure != null) ...[
                StatusBanner(
                  tone: BannerTone.error,
                  message: _messageFor(failure),
                  actionLabel: retryable ? 'Try again' : null,
                  onAction: retryable && !accepting ? onAccept : null,
                ),
                const SizedBox(height: AppTokens.space12),
              ],
              LayoutBuilder(
                builder: (context, constraints) {
                  final stacked = constraints.maxWidth < 420 ||
                      MediaQuery.textScalerOf(context).scale(1) > 1.3;
                  final back = SecondaryButton(
                    label: 'Back',
                    onPressed: accepting ? null : onBack,
                  );
                  final accept = PrimaryButton(
                    label: 'Accept pickup',
                    loading: accepting,
                    onPressed: accepting ? null : onAccept,
                  );
                  if (stacked) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        accept,
                        const SizedBox(height: AppTokens.space8),
                        back,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: back),
                      const SizedBox(width: AppTokens.space12),
                      Expanded(child: accept),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  static bool _isRetryable(AppFailure f) => switch (f.code) {
        'COLLECTOR_NOT_ACTIVE' || 'NOT_PARTICIPANT' => false,
        _ => true,
      };

  static String _messageFor(AppFailure f) => switch (f.code) {
        'COLLECTOR_NOT_ACTIVE' => 'Your account is not active yet.',
        'NOT_PARTICIPANT' => "You don't have access to this pickup.",
        _ => f.message,
      };
}
