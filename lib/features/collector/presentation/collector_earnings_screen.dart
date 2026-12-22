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
import '../../../domain/models/collector_earnings.dart';
import '../application/earnings_controller.dart';

enum EarningsPeriod {
  today('Today'),
  week('Week'),
  month('Month'),
  all('All');

  const EarningsPeriod(this.label);
  final String label;
}

class CollectorEarningsScreen extends ConsumerStatefulWidget {
  const CollectorEarningsScreen({super.key});

  @override
  ConsumerState<CollectorEarningsScreen> createState() =>
      _CollectorEarningsScreenState();
}

class _CollectorEarningsScreenState
    extends ConsumerState<CollectorEarningsScreen> {
  EarningsPeriod _period = EarningsPeriod.all;
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() =>
      ref.read(earningsControllerProvider.notifier).refresh();

  bool _inPeriod(DateTime paidAt, DateTime now) {
    final day = DateUtils.dateOnly(paidAt);
    final today = DateUtils.dateOnly(now);
    switch (_period) {
      case EarningsPeriod.today:
        return day == today;
      case EarningsPeriod.week:
        // Calendar week starting Monday.
        final start = today.subtract(Duration(days: today.weekday - 1));
        return !day.isBefore(start) && !day.isAfter(today);
      case EarningsPeriod.month:
        return day.year == today.year && day.month == today.month;
      case EarningsPeriod.all:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final earnings = ref.watch(earningsControllerProvider);

    return PaperScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PageHeader(
            kicker: 'EARNINGS',
            title: 'Your earnings',
            bottomGap: AppTokens.space16,
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: earnings.when(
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
                            message: 'We could not load your earnings.',
                            isRetryable: true,
                          ),
                    onRetry: _refresh,
                  ),
                ),
                data: (value) {
                  if (value.entries.isEmpty) {
                    return const _FullHeight(
                      child: EmptyState(
                        icon: Icons.account_balance_wallet_outlined,
                        title: 'No earnings yet',
                        message: 'Earnings appear here after a customer '
                            'confirms a pickup.',
                      ),
                    );
                  }
                  return _buildLedger(context, value);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLedger(BuildContext context, CollectorEarnings earnings) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final now = DateTime.now();
    final query = _query.trim().toLowerCase();
    final visible = [
      for (final entry in earnings.entries)
        if (_inPeriod(entry.paidAt, now) &&
            (query.isEmpty || entry.slipNo.toLowerCase().contains(query)))
          entry,
    ];
    final activeTotal = _period == EarningsPeriod.all && query.isEmpty
        ? earnings.totalPaisa
        : visible.fold<int>(0, (sum, entry) => sum + entry.amountPaisa);
    // The hero card already shows the all-time total; only repeat the amount
    // when the visible selection differs from it.
    final showPeriodAmount = _period != EarningsPeriod.all || query.isNotEmpty;
    final periodName =
        _period == EarningsPeriod.all ? 'All time' : _period.label;

    final groups = <DateTime, List<EarningsEntry>>{};
    for (final entry in visible) {
      groups.putIfAbsent(DateUtils.dateOnly(entry.paidAt), () => []).add(entry);
    }
    final groupKeys = groups.keys.toList()..sort((a, b) => b.compareTo(a));

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: AppTokens.space24),
      children: [
        _HeroCard(earnings: earnings, now: now),
        const SizedBox(height: AppTokens.space16),
        SegmentedControl<EarningsPeriod>(
          semanticLabel: 'Earnings period',
          value: _period,
          options: [
            for (final period in EarningsPeriod.values)
              (value: period, label: period.label),
          ],
          onChanged: (value) => setState(() => _period = value),
        ),
        const SizedBox(height: AppTokens.space12),
        Semantics(
          liveRegion: true,
          label: '$periodName earnings ${Money.format(activeTotal)}',
          excludeSemantics: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (showPeriodAmount) ...[
                Text(
                  periodName,
                  style: AppTypography.label.copyWith(color: colors.moss),
                ),
                const SizedBox(height: 2),
                MoneyText(paisa: activeTotal),
                const SizedBox(height: 2),
              ],
              Text(
                '${visible.length} completed pickups',
                style: AppTypography.caption.copyWith(color: colors.inkSoft),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space12),
        AppTextField(
          label: 'Search by slip number',
          controller: _searchController,
          textInputAction: TextInputAction.search,
          onChanged: (value) => setState(() => _query = value.trim()),
        ),
        const SizedBox(height: AppTokens.space4),
        if (visible.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppTokens.space12),
            child: EmptyState(
              icon: Icons.search,
              title: 'No earnings match this view',
              message: 'Try another period or clear the slip number search.',
              actionLabel: 'Show all earnings',
              onAction: () {
                _searchController.clear();
                setState(() {
                  _query = '';
                  _period = EarningsPeriod.all;
                });
              },
            ),
          )
        else
          for (final day in groupKeys) ...[
            Padding(
              padding: const EdgeInsets.only(
                top: AppTokens.space16,
                bottom: AppTokens.space8,
              ),
              child: Text(
                Dates.formatDate(day),
                style: AppTypography.label.copyWith(color: colors.moss),
              ),
            ),
            AppCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space16,
                vertical: AppTokens.space4,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < groups[day]!.length; i++) ...[
                    if (i > 0) const PerforatedDivider(),
                    _EntryRow(entry: groups[day]![i]),
                  ],
                ],
              ),
            ),
          ],
      ],
    );
  }
}

/// One hero card: the all-time total plus the Today / This week / This month
/// stat strip.
class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.earnings, required this.now});
  final CollectorEarnings earnings;
  final DateTime now;

  int _sumWhere(bool Function(DateTime paidAt) test) => earnings.entries
      .where((entry) => test(entry.paidAt))
      .fold(0, (sum, entry) => sum + entry.amountPaisa);

  int _countWhere(bool Function(DateTime paidAt) test) =>
      earnings.entries.where((entry) => test(entry.paidAt)).length;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final today = DateUtils.dateOnly(now);
    final monday = today.subtract(Duration(days: today.weekday - 1));
    bool isToday(DateTime d) => DateUtils.dateOnly(d) == today;
    bool isWeek(DateTime d) {
      final day = DateUtils.dateOnly(d);
      return !day.isBefore(monday) && !day.isAfter(today);
    }

    bool isMonth(DateTime d) => d.year == today.year && d.month == today.month;

    final stats = [
      (
        label: 'Today',
        amount: _sumWhere(isToday),
        count: _countWhere(isToday),
      ),
      (
        label: 'This week',
        amount: _sumWhere(isWeek),
        count: _countWhere(isWeek),
      ),
      (
        label: 'This month',
        amount: _sumWhere(isMonth),
        count: _countWhere(isMonth),
      ),
    ];
    final count = earnings.entries.length;

    return AppCard(
      padding: const EdgeInsets.all(AppTokens.space20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'TOTAL EARNED',
            style: AppTypography.label.copyWith(color: colors.moss),
          ),
          const SizedBox(height: AppTokens.space4),
          Semantics(
            label: 'Total earned ${Money.format(earnings.totalPaisa)}',
            excludeSemantics: true,
            child: MoneyText(
              paisa: earnings.totalPaisa,
              style: MoneyStyle.hero,
            ),
          ),
          const SizedBox(height: AppTokens.space4),
          Text(
            'From $count completed ${count == 1 ? 'pickup' : 'pickups'}',
            style: AppTypography.caption.copyWith(color: colors.inkMuted),
          ),
          const SizedBox(height: AppTokens.space16),
          const PerforatedDivider(),
          const SizedBox(height: AppTokens.space12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < stats.length; i++) ...[
                if (i > 0) const SizedBox(width: AppTokens.space8),
                Expanded(
                  child: Semantics(
                    label: '${stats[i].label} total '
                        '${Money.format(stats[i].amount)} from '
                        '${stats[i].count} '
                        '${stats[i].count == 1 ? 'pickup' : 'pickups'}',
                    excludeSemantics: true,
                    child: Column(
                      children: [
                        Text(
                          stats[i].label,
                          textAlign: TextAlign.center,
                          style: AppTypography.caption.copyWith(
                            color: colors.inkSoft,
                          ),
                        ),
                        const SizedBox(height: AppTokens.space4),
                        Text(
                          Money.format(stats[i].amount),
                          textAlign: TextAlign.center,
                          style: AppTypography.money.copyWith(
                            color: colors.ink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({required this.entry});
  final EarningsEntry entry;

  @override
  Widget build(BuildContext context) {
    final row = LedgerRow(
      label: '${entry.slipNo} · ${Dates.formatDate(entry.paidAt)}',
      value: Money.format(entry.amountPaisa),
      strong: true,
    );
    final bookingId = entry.bookingId;
    if (bookingId == null) return row;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row,
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () => context.push(AppRoutes.receipt(bookingId)),
            icon: const Icon(Icons.receipt_long_outlined, size: 20),
            label: const Text('View receipt'),
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space8,
              ),
              textStyle: AppTypography.bodyStrong,
            ),
          ),
        ),
      ],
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
