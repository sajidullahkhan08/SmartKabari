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
import '../../catalog/presentation/widgets/category_meta.dart'
    show categoryLabel, curatedPriceStrip;
import '../../catalog/presentation/widgets/material_row.dart'
    show relativePriceAge;
import '../../notifications/presentation/notification_bell.dart';
import '../../profile/application/avatar_controller.dart';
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
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final profile = ref.watch(currentProfileProvider);
    final materials = ref.watch(homeMaterialsProvider);
    final bookings = ref.watch(homeBookingsProvider);
    final activeCount =
        bookings.valueOrNull?.where((booking) => booking.isActive).length ?? 0;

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
            final updatedAt = materials.valueOrNull?.isNotEmpty == true
                ? materials.valueOrNull!.first.updatedAt
                : null;
            final avatarPath = user.avatarPath;
            final avatarUrl = avatarPath == null
                ? null
                : ref.watch(avatarUrlProvider(avatarPath)).valueOrNull;
            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: AppTokens.space8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ISLAMABAD \u00b7 SCRAP LEDGER',
                              style: AppTypography.label
                                  .copyWith(color: colors.moss),
                            ),
                            const SizedBox(height: AppTokens.space4),
                            Text(
                              'Assalam-o-Alaikum, $firstName',
                              style:
                                  AppTypography.h2.copyWith(color: colors.ink),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppTokens.space8),
                      const NotificationBell(),
                      const SizedBox(width: AppTokens.space4),
                      ProfileAvatar(
                        initials: initialsFor(user.fullName),
                        url: avatarUrl,
                        size: 48,
                        semanticLabel: 'Open profile',
                        onTap: () => context.go(AppRoutes.customerProfile),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.space20),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'What\u2019s your scrap worth?',
                          style: AppTypography.h2.copyWith(color: colors.ink),
                        ),
                        const SizedBox(height: AppTokens.space4),
                        Row(
                          children: [
                            Icon(
                              Icons.schedule,
                              size: 14,
                              color: colors.inkMuted,
                            ),
                            const SizedBox(width: AppTokens.space4),
                            Expanded(
                              child: Text(
                                updatedAt == null
                                    ? 'Live rates for Islamabad'
                                    : 'Rates updated ${relativePriceAge(updatedAt)}',
                                style: AppTypography.caption
                                    .copyWith(color: colors.inkMuted),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppTokens.space16),
                        PrimaryButton(
                          label: 'Estimate value',
                          icon: Icons.calculate_outlined,
                          expand: true,
                          onPressed: () => context.push(AppRoutes.estimate),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppTokens.sectionGap),
                  const SectionHeader(
                    kicker: 'QUICK ACTIONS',
                    title: 'What do you need?',
                  ),
                  const SizedBox(height: AppTokens.space12),
                  ActionGrid(
                    columns: 2,
                    children: [
                      ActionTile(
                        icon: Icons.edit_calendar_outlined,
                        label: 'Book a pickup',
                        primary: true,
                        onTap: () => context.push(AppRoutes.request),
                      ),
                      ActionTile(
                        icon: Icons.sell_outlined,
                        label: 'Rates',
                        onTap: () => context.go(AppRoutes.catalog),
                      ),
                      ActionTile(
                        icon: Icons.receipt_long_outlined,
                        label: 'Pickups',
                        badge: activeCount > 0 ? '$activeCount' : null,
                        onTap: () => context.go(AppRoutes.pickups),
                      ),
                      ActionTile(
                        icon: Icons.bookmark_border,
                        label: 'Saved addresses',
                        onTap: () => context.push(AppRoutes.customerAddresses),
                      ),
                      ActionTile(
                        icon: Icons.history,
                        label: 'Activity',
                        onTap: () => context.push(AppRoutes.activity),
                      ),
                      ActionTile(
                        icon: Icons.support_agent_outlined,
                        label: 'Support',
                        onTap: () => context.push(AppRoutes.support),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.sectionGap),
                  SectionHeader(
                    kicker: "TODAY'S RATES",
                    title: 'Live scrap rates',
                    actionLabel: 'See all',
                    onAction: () => context.go(AppRoutes.catalog),
                  ),
                  const SizedBox(height: AppTokens.space12),
                  _PriceStrip(materials: materials, ref: ref),
                  const SizedBox(height: AppTokens.sectionGap),
                  const _TrustStrip(),
                  const SizedBox(height: AppTokens.sectionGap),
                  SectionHeader(
                    kicker: 'ACTIVE PICKUP',
                    title:
                        activeCount > 0 ? 'In progress' : 'Nothing scheduled',
                  ),
                  const SizedBox(height: AppTokens.space12),
                  _ActivePickup(bookings: bookings, ref: ref),
                  const SizedBox(height: AppTokens.sectionGap),
                  SectionHeader(
                    kicker: 'RECENT',
                    title: 'Latest pickups',
                    actionLabel: 'See all',
                    onAction: () => context.go(AppRoutes.pickups),
                  ),
                  const SizedBox(height: AppTokens.space12),
                  _RecentReceipt(bookings: bookings),
                  const SizedBox(height: AppTokens.sectionGap),
                ],
              ),
            );
          },
        ),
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
      (Icons.calculate_outlined, 'Server totals', 'Never typed by hand'),
      (Icons.payments_outlined, 'Cash on pickup', 'Paid on the spot'),
      (
        Icons.verified_user_outlined,
        'Approved kabariwalas',
        'Checked by admin'
      ),
    ];
    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.space8,
        vertical: AppTokens.space16,
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0)
                VerticalDivider(width: 1, color: colors.rule, thickness: 1),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.space4,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Icon(items[i].$1, size: 22, color: colors.moss),
                      const SizedBox(height: AppTokens.space8),
                      Text(
                        items[i].$2,
                        textAlign: TextAlign.center,
                        style: AppTypography.caption.copyWith(
                          color: colors.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        items[i].$3,
                        textAlign: TextAlign.center,
                        style: AppTypography.caption.copyWith(
                          color: colors.inkMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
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
          Expanded(child: SkeletonCard(lines: 3)),
          SizedBox(width: AppTokens.space12),
          Expanded(child: SkeletonCard(lines: 3)),
        ],
      ),
      error: (error, _) => AppCard(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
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
      ),
      data: (items) {
        final shown = curatedPriceStrip(items);
        if (shown.isEmpty) {
          return const InfoNote(
            text: 'No reference prices are available yet.',
            icon: Icons.sell_outlined,
          );
        }
        return SizedBox(
          height: 124,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: shown.length,
            separatorBuilder: (_, __) =>
                const SizedBox(width: AppTokens.space12),
            itemBuilder: (context, index) {
              final material = shown[index];
              return SizedBox(
                width: 152,
                child: AppCard(
                  padding: const EdgeInsets.all(AppTokens.cardPadCompact),
                  onTap: () =>
                      context.push(AppRoutes.materialDetail(material.id)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PriceTag(pricePerKgPaisa: material.pricePerKgPaisa),
                      const Spacer(),
                      Text(
                        material.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodyStrong
                            .copyWith(color: colors.ink, fontSize: 14),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        categoryLabel(material.category).toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.label.copyWith(
                          color: colors.inkMuted,
                          fontSize: 10,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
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
              AppCard(
                onTap: () => context.push(AppRoutes.pickupDetail(booking.id)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          booking.slipNo,
                          style:
                              AppTypography.money.copyWith(color: colors.ink),
                        ),
                        const SizedBox(width: AppTokens.space8),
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
                    const SizedBox(height: AppTokens.space12),
                    Text(
                      '${booking.items.length} materials \u00b7 ${booking.area}',
                      style: AppTypography.body.copyWith(color: colors.inkSoft),
                    ),
                    const SizedBox(height: AppTokens.space8),
                    Row(
                      children: [
                        Text('Estimated',
                            style: AppTypography.label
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
              const SizedBox(height: AppTokens.space12),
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
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    if (completed.isEmpty) {
      return AppCard(
        child: Row(
          children: [
            Icon(Icons.receipt_long_outlined, color: colors.inkMuted),
            const SizedBox(width: AppTokens.space12),
            Expanded(
              child: Text(
                'Your completed pickups and receipts will show up here.',
                style: AppTypography.body.copyWith(color: colors.inkSoft),
              ),
            ),
          ],
        ),
      );
    }
    final latest = completed.first;
    return AppCard(
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colors.mossSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.receipt_long_outlined,
              size: 20,
              color: colors.moss,
            ),
          ),
          const SizedBox(width: AppTokens.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  latest.slipNo,
                  style: AppTypography.bodyStrong.copyWith(color: colors.ink),
                ),
                Text(
                  Dates.formatPickup(latest.pickupDate, latest.slot),
                  style: AppTypography.caption.copyWith(color: colors.inkSoft),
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
                  minimumSize: const Size(48, 36),
                  padding: EdgeInsets.zero,
                  textStyle: AppTypography.caption
                      .copyWith(fontWeight: FontWeight.w600),
                ),
                child: const Text('View receipt'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
