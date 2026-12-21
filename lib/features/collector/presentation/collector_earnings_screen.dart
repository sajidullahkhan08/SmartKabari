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
          const SectionHeader(kicker: 'LEDGER', title: 'Earnings'),
          const SizedBox(height: AppTokens.space12),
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

    final groups = <DateTime, List<EarningsEntry>>{};
    for (final entry in visible) {
      groups.putIfAbsent(DateUtils.dateOnly(entry.paidAt), () => []).add(entry);
    }
    final groupKeys = groups.keys.toList()..sort((a, b) => b.compareTo(a));

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: AppTokens.space24),
      children: [
        _SummaryCards(entries: earnings.entries, now: now),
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
          label:
              '${_period == EarningsPeriod.all ? 'All time' : _period.label} '
              'earnings ${Money.format(activeTotal)}',
          excludeSemantics: true,
          child: MoneyText(paisa: activeTotal, style: MoneyStyle.hero),
        ),
        const SizedBox(height: AppTokens.space4),
        Text(
          '${visible.length} completed pickups',
          style: AppTypography.caption.copyWith(color: colors.inkSoft),
        ),
        const SizedBox(height: AppTokens.space12),
        AppTextField(
          label: 'Search by slip number',
          controller: _searchController,
          textInputAction: TextInputAction.search,
          onChanged: (value) => setState(() => _query = value.trim()),
        ),
        const SizedBox(height: AppTokens.space12),
        const PerforatedDivider(),
        const SizedBox(height: AppTokens.space8),
        if (visible.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppTokens.space16),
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
                top: AppTokens.space8,
                bottom: AppTokens.space4,
              ),
              child: Text(
                Dates.formatDate(day),
                style: AppTypography.label.copyWith(color: colors.ochreInk),
              ),
            ),
            for (final entry in groups[day]!) _EntryRow(entry: entry),
          ],
      ],
    );
  }
}

class _SummaryCards extends StatelessWidget {
  const _SummaryCards({required this.entries, required this.now});
  final List<EarningsEntry> entries;
  final DateTime now;

  int _sumWhere(bool Function(DateTime paidAt) test) => entries
      .where((entry) => test(entry.paidAt))
      .fold(0, (sum, entry) => sum + entry.amountPaisa);

  int _countWhere(bool Function(DateTime paidAt) test) =>
      entries.where((entry) => test(entry.paidAt)).length;

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(now);
    final monday = today.subtract(Duration(days: today.weekday - 1));
    bool isToday(DateTime d) => DateUtils.dateOnly(d) == today;
    bool isWeek(DateTime d) {
      final day = DateUtils.dateOnly(d);
      return !day.isBefore(monday) && !day.isAfter(today);
    }

    bool isMonth(DateTime d) => d.year == today.year && d.month == today.month;
    final cards = [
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
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth >= 520
            ? (constraints.maxWidth - AppTokens.space16) / 3
            : constraints.maxWidth;
        return Wrap(
          spacing: AppTokens.space8,
          runSpacing: AppTokens.space8,
          children: [
            for (final card in cards)
              SizedBox(
                width: width,
                child: _SummaryCard(
                  label: card.label,
                  amount: card.amount,
                  count: card.count,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.amount,
    required this.count,
  });

  final String label;
  final int amount;
  final int count;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return Container(
      padding: const EdgeInsets.all(AppTokens.space12),
      decoration: BoxDecoration(
        color: colors.paperRaised,
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        border: Border.all(color: colors.rule),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.label.copyWith(color: colors.inkSoft),
          ),
          const SizedBox(height: AppTokens.space4),
          Text(
            '${Money.format(amount)} · $count ${count == 1 ? 'pickup' : 'pickups'}',
            style: AppTypography.bodyStrong.copyWith(color: colors.ink),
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
