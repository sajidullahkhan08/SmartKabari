import 'package:flutter/material.dart' hide Material;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/error/app_failure.dart';
import '../../../core/formatting/dates.dart';
import '../../../core/formatting/status_steps.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/enums.dart';
import '../../../domain/models/booking.dart';
import '../../../domain/models/material.dart';
import '../../catalog/presentation/widgets/material_row.dart'
    show relativePriceAge;
import '../../notifications/presentation/notification_bell.dart';
import '../application/home_controller.dart';

class CustomerHomeScreen extends ConsumerWidget {
  const CustomerHomeScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(homeMaterialsProvider);
    ref.invalidate(homeBookingsProvider);
    await Future.wait([
      ref.read(homeMaterialsProvider.future),
      ref.read(homeBookingsProvider.future),
    ]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider);
    final materials = ref.watch(homeMaterialsProvider);
    final bookings = ref.watch(homeBookingsProvider);

    return PaperScaffold(
      child: RefreshIndicator(
        onRefresh: () => _refresh(ref),
        child: profile.when(
          loading: () => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: const [
              SizedBox(height: 240),
              LoadingBlock(),
            ],
          ),
          error: (error, _) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              SizedBox(
                height: 320,
                child: ErrorState(
                  failure: error is AppFailure
                      ? error
                      : const AppFailure(
                          code: 'PROFILE',
                          message: 'We could not load your account.',
                          isRetryable: true,
                        ),
                  onRetry: () =>
                      ref.read(authControllerProvider.notifier).refresh(),
                ),
              ),
            ],
          ),
          data: (user) {
            if (user == null) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(
                    height: 320,
                    child: EmptyState(
                      icon: Icons.receipt_long_outlined,
                      title: 'Please sign in',
                      message: 'Your pickup ledger appears after signing in.',
                    ),
                  ),
                ],
              );
            }
            final firstName = user.fullName.trim().split(RegExp(r'\s+')).first;
            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: AppTokens.space4),
                  SectionHeader(
                    kicker: 'SMARTKABARI',
                    title: 'Assalam-o-Alaikum, $firstName',
                    trailing: const NotificationBell(),
                  ),
                  const SizedBox(height: AppTokens.space8),
                  Text(
                    'Sell your scrap at today\u2019s rates, weighed honestly.',
                    style: AppTypography.caption.copyWith(
                      color: (Theme.of(context).extension<KraftColors>() ??
                              KraftColors.light)
                          .inkSoft,
                    ),
                  ),
                  const SizedBox(height: AppTokens.space24),
                  SectionHeader(
                    kicker: 'ACTIVE PICKUP',
                    title: bookings.valueOrNull
                                ?.any((booking) => booking.isActive) ==
                            true
                        ? 'In progress'
                        : 'Nothing scheduled',
                  ),
                  const SizedBox(height: AppTokens.space8),
                  _ActivePickup(bookings: bookings, ref: ref),
                  const SizedBox(height: AppTokens.space24),
                  const SectionHeader(
                      kicker: 'SHORTCUTS', title: 'Quick actions'),
                  const SizedBox(height: AppTokens.space8),
                  Row(
                    children: [
                      Expanded(
                        child: PrimaryButton(
                          label: 'Estimate value',
                          icon: Icons.calculate_outlined,
                          onPressed: () => context.push(AppRoutes.estimate),
                        ),
                      ),
                      const SizedBox(width: AppTokens.space8),
                      Expanded(
                        child: SecondaryButton(
                          label: 'Book a pickup',
                          icon: Icons.edit_calendar_outlined,
                          onPressed: () => context.push(AppRoutes.request),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.space8),
                  Wrap(
                    spacing: AppTokens.space8,
                    runSpacing: AppTokens.space8,
                    children: [
                      _QuickChip(
                        icon: Icons.bookmark_border,
                        label: 'Saved addresses',
                        onTap: () => context.push(AppRoutes.customerAddresses),
                      ),
                      _QuickChip(
                        icon: Icons.receipt_long_outlined,
                        label: 'Pickups',
                        onTap: () => context.go(AppRoutes.pickups),
                      ),
                      _QuickChip(
                        icon: Icons.support_agent_outlined,
                        label: 'Support',
                        onTap: () => context.push(AppRoutes.support),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.space24),
                  SectionHeader(
                    kicker: "TODAY'S RATES",
                    title: 'What your scrap is worth',
                    actionLabel: 'See all',
                    onAction: () => context.go(AppRoutes.catalog),
                  ),
                  const SizedBox(height: AppTokens.space8),
                  _PriceStrip(materials: materials, ref: ref),
                  const SizedBox(height: AppTokens.space24),
                  _RecentReceipt(bookings: bookings),
                  const SizedBox(height: AppTokens.space24),
                  const _TrustStrip(),
                  const SizedBox(height: AppTokens.space32),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: colors.ink,
        backgroundColor: colors.paperRaised,
        minimumSize: const Size(48, 48),
        side: BorderSide(color: colors.rule),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        ),
        textStyle: AppTypography.caption.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _TrustStrip extends StatelessWidget {
  const _TrustStrip();

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    const items = [
      (Icons.calculate_outlined, 'Server-calculated totals'),
      (Icons.payments_outlined, 'Cash on pickup'),
      (Icons.verified_user_outlined, 'Admin-approved kabariwalas'),
    ];
    return Container(
      padding: const EdgeInsets.all(AppTokens.space12),
      decoration: BoxDecoration(
        color: colors.mossSoft,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: colors.rule),
      ),
      child: Wrap(
        spacing: AppTokens.space12,
        runSpacing: AppTokens.space8,
        children: [
          for (final (icon, text) in items)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: colors.moss),
                const SizedBox(width: AppTokens.space4),
                Text(
                  text,
                  style: AppTypography.caption.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _PriceStrip extends StatelessWidget {
  const _PriceStrip({required this.materials, required this.ref});
  final AsyncValue<List<Material>> materials;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return materials.when(
      loading: () => const Row(
        children: [
          Expanded(child: SkeletonCard(lines: 2)),
          SizedBox(width: AppTokens.space8),
          Expanded(child: SkeletonCard(lines: 2)),
        ],
      ),
      error: (error, _) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Expanded(
            child: InfoNote(
              text: "We couldn't load today's rates.",
              icon: Icons.cloud_off,
            ),
          ),
          TextButton(
            onPressed: () => ref.invalidate(homeMaterialsProvider),
            child: const Text('Retry'),
          ),
        ],
      ),
      data: (items) {
        final shown = items.take(4).toList();
        if (shown.isEmpty) {
          return const InfoNote(
            text: 'No reference prices are available yet.',
            icon: Icons.sell_outlined,
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 96,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: shown.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(width: AppTokens.space8),
                itemBuilder: (context, index) {
                  final material = shown[index];
                  return InkWell(
                    onTap: () =>
                        context.push(AppRoutes.materialDetail(material.id)),
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    child: Container(
                      width: 148,
                      padding: const EdgeInsets.all(AppTokens.space12),
                      decoration: BoxDecoration(
                        color: colors.paperRaised,
                        border: Border.all(color: colors.rule),
                        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              material.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.body
                                  .copyWith(color: colors.ink),
                            ),
                          ),
                          PriceTag(
                            pricePerKgPaisa: material.pricePerKgPaisa,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: AppTokens.space8),
            Text(
              'Reference rates \u00b7 updated '
              '${relativePriceAge(shown.first.updatedAt)}',
              style: AppTypography.caption.copyWith(color: colors.inkMuted),
            ),
          ],
        );
      },
    );
  }
}

class _ActivePickup extends StatelessWidget {
  const _ActivePickup({required this.bookings, required this.ref});
  final AsyncValue<List<Booking>> bookings;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) => bookings.when(
        loading: () => const SkeletonCard(lines: 3),
        error: (error, _) => const InfoNote(
          text: 'We could not load your pickups. Pull down to retry.',
          icon: Icons.cloud_off,
        ),
        data: (items) {
          final colors =
              Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
          final active = items.where((booking) => booking.isActive).toList();
          if (active.isEmpty) {
            return const InfoNote(
              text: 'No active pickup. Estimate your scrap to get started.',
            );
          }
          final booking = active.first;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                onTap: () => context.push(AppRoutes.pickupDetail(booking.id)),
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                child: WeighSlipCard(
                  slipNo: booking.slipNo,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          StampChip(status: booking.status, compact: true),
                          const Spacer(),
                          Flexible(
                            child: Text(
                              Dates.formatPickup(
                                booking.pickupDate,
                                booking.slot,
                              ),
                              textAlign: TextAlign.right,
                              style: AppTypography.caption
                                  .copyWith(color: colors.inkSoft),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTokens.space8),
                      Text(
                        '${booking.items.length} materials \u00b7 ${booking.area}',
                        style:
                            AppTypography.body.copyWith(color: colors.inkSoft),
                      ),
                      const SizedBox(height: AppTokens.space8),
                      Row(
                        children: [
                          Text('Estimated',
                              style: AppTypography.body
                                  .copyWith(color: colors.inkSoft)),
                          const Spacer(),
                          MoneyText(
                            paisa: booking.estimatedTotalPaisa,
                            style: MoneyStyle.mono,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.space8),
              StatusBanner(
                tone: booking.status == BookingStatus.weighed
                    ? BannerTone.warning
                    : BannerTone.info,
                message: customerNextStep(booking.status),
                actionLabel: 'Track pickup',
                onAction: () =>
                    context.push(AppRoutes.pickupDetail(booking.id)),
              ),
            ],
          );
        },
      );
}

class _RecentReceipt extends StatelessWidget {
  const _RecentReceipt({required this.bookings});
  final AsyncValue<List<Booking>> bookings;

  @override
  Widget build(BuildContext context) {
    final completed = bookings.valueOrNull
            ?.where((booking) => booking.status == BookingStatus.completed)
            .toList() ??
        const <Booking>[];
    if (completed.isEmpty) return const SizedBox.shrink();
    final latest = completed.first;
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(kicker: 'RECENT RECEIPT', title: 'Last payout'),
        const SizedBox(height: AppTokens.space8),
        Container(
          padding: const EdgeInsets.all(AppTokens.space12),
          decoration: BoxDecoration(
            color: colors.paperRaised,
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            border: Border.all(color: colors.rule),
          ),
          child: Row(
            children: [
              Icon(Icons.receipt_long_outlined, color: colors.moss),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      latest.slipNo,
                      style:
                          AppTypography.bodyStrong.copyWith(color: colors.ink),
                    ),
                    Text(
                      Dates.formatPickup(latest.pickupDate, latest.slot),
                      style:
                          AppTypography.caption.copyWith(color: colors.inkSoft),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppTokens.space8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  MoneyText(
                    paisa: latest.finalTotalPaisa ?? latest.estimatedTotalPaisa,
                    style: MoneyStyle.mono,
                  ),
                  TextButton(
                    onPressed: () => context.push(AppRoutes.receipt(latest.id)),
                    style: TextButton.styleFrom(
                      foregroundColor: colors.moss,
                      minimumSize: const Size(48, 40),
                      padding: EdgeInsets.zero,
                    ),
                    child: const Text('View receipt'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
