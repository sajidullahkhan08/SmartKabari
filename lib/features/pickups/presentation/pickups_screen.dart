import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_failure.dart';
import '../../../core/formatting/status_steps.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/formatting/dates.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/enums.dart';
import '../../../domain/inputs/booking_item_input.dart';
import '../../../domain/models/booking.dart';
import '../../notifications/presentation/notification_bell.dart';
import '../application/pickups_controller.dart';
import 'widgets/pickup_card.dart';

const _activeStatuses = {
  BookingStatus.requested,
  BookingStatus.accepted,
  BookingStatus.inProgress,
  BookingStatus.weighed,
};

const _completedStatuses = {
  BookingStatus.completed,
  BookingStatus.cancelled,
};

class PickupsScreen extends ConsumerStatefulWidget {
  const PickupsScreen({super.key});

  @override
  ConsumerState<PickupsScreen> createState() => _PickupsScreenState();
}

class _PickupsScreenState extends ConsumerState<PickupsScreen>
    with WidgetsBindingObserver {
  int _tab = 0;
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    super.dispose();
  }

  void _bookAgain(Booking booking) {
    final items = [
      for (final item in booking.items)
        BookingItemInput(
          materialId: item.materialId,
          grams: item.actualGrams ?? item.estimatedGrams,
        ),
    ];
    context.push(AppRoutes.request, extra: items);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refresh());
    }
  }

  Future<void> _refresh() async {
    try {
      await ref.read(pickupsControllerProvider.notifier).refresh();
    } catch (_) {
      // The controller keeps mapped errors in state for the ErrorState.
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookings = ref.watch(pickupsControllerProvider);

    return PaperScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(
            kicker: 'PICKUP LEDGER',
            title: 'Pickups',
            trailing: NotificationBell(),
          ),
          const SizedBox(height: AppTokens.space8),
          AppTextField(
            label: 'Search by slip number',
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value.trim()),
            textInputAction: TextInputAction.search,
          ),
          if (bookings.valueOrNull?.any((b) => b.isActive) == true) ...[
            const SizedBox(height: AppTokens.space8),
            _UpcomingBanner(
              booking: (bookings.valueOrNull!.where((b) => b.isActive).toList()
                    ..sort((a, b) => a.pickupDate.compareTo(b.pickupDate)))
                  .first,
            ),
          ],
          const SizedBox(height: AppTokens.space8),
          _PickupsTabs(
            index: _tab,
            onSelected: (index) => setState(() => _tab = index),
          ),
          const SizedBox(height: AppTokens.space12),
          Expanded(
            child: bookings.when(
              loading: () => const _PickupsSkeleton(),
              error: (error, _) => ErrorState(
                failure: error is AppFailure
                    ? error
                    : const AppFailure(
                        code: 'PICKUPS',
                        message: 'We could not load your pickups.',
                        isRetryable: true,
                      ),
                onRetry: () => ref.invalidate(pickupsControllerProvider),
              ),
              data: (all) {
                final active = all
                    .where((b) => _activeStatuses.contains(b.status))
                    .toList();
                final completed = all
                    .where((b) => _completedStatuses.contains(b.status))
                    .toList();
                final query = _query.toLowerCase();
                bool matches(Booking b) =>
                    query.isEmpty ||
                    b.slipNo.toLowerCase().contains(query) ||
                    b.items.any(
                      (item) => item.materialName.toLowerCase().contains(query),
                    );
                final shown =
                    (_tab == 0 ? active : completed).where(matches).toList();

                if (shown.isEmpty) {
                  if (_query.isNotEmpty) {
                    return EmptyState(
                      icon: Icons.search,
                      title: 'No pickups match "$_query"',
                      message: 'Check the slip number and try again.',
                      actionLabel: 'Clear search',
                      onAction: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    );
                  }
                  return RefreshIndicator(
                    onRefresh: _refresh,
                    child: LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: _tab == 0
                              ? EmptyState(
                                  icon: Icons.local_shipping_outlined,
                                  title: 'No pickups yet',
                                  message:
                                      'Estimate your scrap to get started.',
                                  actionLabel: 'Estimate value',
                                  onAction: () =>
                                      context.push(AppRoutes.estimate),
                                )
                              : const EmptyState(
                                  icon: Icons.receipt_long_outlined,
                                  title: 'Nothing completed yet',
                                  message:
                                      'Confirmed pickups and receipts will appear here.',
                                ),
                        ),
                      ),
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: AppTokens.space24),
                    itemCount: shown.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppTokens.space12),
                    itemBuilder: (context, index) {
                      final booking = shown[index];
                      return PickupCard(
                        booking: booking,
                        onTap: () =>
                            context.push(AppRoutes.pickupDetail(booking.id)),
                        onViewReceipt: booking.status == BookingStatus.completed
                            ? () => context.push(AppRoutes.receipt(booking.id))
                            : null,
                        onBookAgain:
                            booking.status == BookingStatus.completed ||
                                    booking.status == BookingStatus.cancelled
                                ? () => _bookAgain(booking)
                                : null,
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _UpcomingBanner extends StatelessWidget {
  const _UpcomingBanner({required this.booking});
  final Booking booking;

  @override
  Widget build(BuildContext context) {
    return StatusBanner(
      tone: BannerTone.info,
      message:
          'Next pickup: ${Dates.formatPickup(booking.pickupDate, booking.slot)} '
          '· ${bookingStatusLabel(booking.status)}. ${customerNextStep(booking.status)}',
    );
  }
}

class _PickupsTabs extends StatelessWidget {
  const _PickupsTabs({required this.index, required this.onSelected});

  final int index;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    const labels = ['Active', 'Completed'];

    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.rule)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == index,
                label: labels[i],
                child: InkWell(
                  onTap: () => onSelected(i),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppTokens.space12,
                          ),
                          child: Text(
                            labels[i],
                            style: AppTypography.bodyStrong.copyWith(
                              color: i == index ? colors.ink : colors.inkSoft,
                            ),
                          ),
                        ),
                        SizedBox(
                          height: 2,
                          width: double.infinity,
                          child: i == index
                              ? ColoredBox(color: colors.moss)
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PickupsSkeleton extends StatelessWidget {
  const _PickupsSkeleton();

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 3,
      separatorBuilder: (_, __) => const SizedBox(height: AppTokens.space12),
      itemBuilder: (_, __) => Container(
        padding: const EdgeInsets.all(AppTokens.space16),
        decoration: BoxDecoration(
          color: colors.paperRaised,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          border: Border.all(color: colors.rule),
        ),
        child: const LoadingBlock(lines: 3),
      ),
    );
  }
}
