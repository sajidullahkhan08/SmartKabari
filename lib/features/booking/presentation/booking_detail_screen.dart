import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_failure.dart';
import '../../../core/formatting/dates.dart';
import '../../../core/formatting/money.dart';
import '../../../core/formatting/status_steps.dart';
import '../../../core/platform/contact_launcher.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/enums.dart';
import '../../../domain/models/booking.dart';
import '../application/booking_detail_providers.dart';
import 'widgets/item_ledger.dart';

class BookingDetailScreen extends ConsumerWidget {
  const BookingDetailScreen({super.key, required this.bookingId});
  final String bookingId;

  Future<void> _runAction(
    BuildContext context,
    WidgetRef ref, {
    required Future<bool> Function() action,
    required String successMessage,
  }) async {
    final ok = await action();
    if (!context.mounted) return;
    if (ok) {
      showAppSnack(context, successMessage);
      return;
    }
    final error = ref.read(bookingActionControllerProvider(bookingId)).error;
    final failure = error is AppFailure
        ? error
        : const AppFailure(
            code: 'UNKNOWN',
            message: 'Something went wrong. Please retry.',
            isRetryable: true,
          );
    if (failure.code == 'INVALID_STATE') {
      ref.invalidate(bookingDetailProvider(bookingId));
    }
    showAppSnack(context, failure.message, isError: true);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final booking = ref.watch(bookingDetailProvider(bookingId));
    final action = ref.watch(bookingActionControllerProvider(bookingId));
    final justCreated =
        GoRouterState.of(context).uri.queryParameters['created'] == '1';

    Future<void> copySlip(String slipNo) async {
      await Clipboard.setData(ClipboardData(text: slipNo));
      if (context.mounted) {
        showAppSnack(context, 'Slip number copied.');
      }
    }

    Future<void> confirmCash(Booking value) async {
      final total = value.finalTotalPaisa ?? value.estimatedTotalPaisa;
      final recipient = value.collectorName ?? 'your kabariwala';
      final confirmed = await showConfirmDialog(
        context,
        title: 'Confirm cash payment',
        message:
            'Confirm that you received ${Money.format(total)} in cash from $recipient. '
            'This closes the pickup and unlocks your receipt.',
        confirmLabel: 'Confirm receipt',
      );
      if (!confirmed || !context.mounted) return;
      await _runAction(
        context,
        ref,
        successMessage: 'Pickup confirmed.',
        action: () => ref
            .read(bookingActionControllerProvider(bookingId).notifier)
            .confirm(),
      );
    }

    return PaperScaffold(
      appBar: AppBar(title: const Text('Pickup details')),
      child: booking.when(
        loading: () => const LoadingBlock(),
        error: (error, _) => ErrorState(
          failure: error is AppFailure
              ? error
              : const AppFailure(
                  code: 'BOOKING',
                  message: 'We could not load this pickup.',
                  isRetryable: true,
                ),
          onRetry: () => ref.invalidate(bookingDetailProvider(bookingId)),
        ),
        data: (value) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(bookingDetailProvider(bookingId));
            await ref.read(bookingDetailProvider(bookingId).future);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              if (justCreated) ...[
                const StatusBanner(
                  tone: BannerTone.success,
                  title: 'Pickup request sent',
                  message:
                      'Track your pickup below. We will update this page as the kabariwala accepts and weighs your scrap.',
                ),
                const SizedBox(height: 16),
              ],
              _SlipHeader(
                booking: value,
                onCopySlip: () => copySlip(value.slipNo),
              ),
              const SizedBox(height: 16),
              if (value.status != BookingStatus.completed &&
                  value.status != BookingStatus.cancelled) ...[
                StatusBanner(
                  tone: value.status == BookingStatus.weighed
                      ? BannerTone.warning
                      : BannerTone.info,
                  title: bookingStatusLabel(value.status),
                  message: customerNextStep(value.status),
                ),
                const SizedBox(height: 16),
              ],
              BookingTimeline(booking: value),
              const SizedBox(height: 16),
              WeighSlipCard(
                slipNo: value.slipNo,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ItemLedger(items: value.items),
                    const PerforatedDivider(),
                    LedgerRow(
                      label: 'Estimated total',
                      value: Money.format(value.estimatedTotalPaisa),
                    ),
                    if (value.finalTotalPaisa != null)
                      LedgerRow(
                        label: 'Final (server-calculated)',
                        value: Money.format(value.finalTotalPaisa!),
                        strong: true,
                      ),
                  ],
                ),
              ),
              if (value.notes != null && value.notes!.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                InfoNote(text: value.notes!),
              ],
              if (value.collectorId != null) ...[
                const SizedBox(height: 16),
                _CounterpartCard(booking: value),
              ],
              const SizedBox(height: 24),
              if (value.canCancel)
                SecondaryButton(
                  label: 'Cancel pickup',
                  danger: true,
                  onPressed: action.isLoading
                      ? null
                      : () async {
                          final confirmed = await showConfirmDialog(
                            context,
                            title: 'Cancel this pickup?',
                            message:
                                'The kabariwala will no longer see this request.',
                            confirmLabel: 'Cancel pickup',
                            danger: true,
                          );
                          if (!confirmed) return;
                          if (!context.mounted) return;
                          await _runAction(
                            context,
                            ref,
                            successMessage: 'Pickup cancelled.',
                            action: () => ref
                                .read(bookingActionControllerProvider(bookingId)
                                    .notifier)
                                .cancel(),
                          );
                        },
                ),
              if (value.canConfirm) ...[
                PrimaryButton(
                  label: 'Confirm & record cash payment',
                  loading: action.isLoading,
                  onPressed: action.isLoading
                      ? null
                      : () => value.finalTotalPaisa != null
                          ? confirmCash(value)
                          : _runAction(
                              context,
                              ref,
                              successMessage: 'Pickup confirmed.',
                              action: () => ref
                                  .read(
                                      bookingActionControllerProvider(bookingId)
                                          .notifier)
                                  .confirm(),
                            ),
                ),
              ],
              if (value.status == BookingStatus.completed)
                SecondaryButton(
                  label: 'View receipt',
                  onPressed: () => context.push(AppRoutes.receipt(bookingId)),
                ),
              TextButton.icon(
                onPressed: () => context.push(AppRoutes.support),
                icon: const Icon(Icons.support_agent_outlined, size: 20),
                label: const Text('Report an issue with this pickup'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlipHeader extends StatelessWidget {
  const _SlipHeader({required this.booking, this.onCopySlip});
  final Booking booking;
  final VoidCallback? onCopySlip;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                booking.slipNo,
                style: AppTypography.h2.copyWith(color: colors.ink),
              ),
            ),
            if (onCopySlip != null)
              IconButton(
                onPressed: onCopySlip,
                tooltip: 'Copy slip number',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Icon(Icons.copy_outlined, color: colors.inkSoft),
              ),
          ],
        ),
        const SizedBox(height: AppTokens.space8),
        Row(
          children: [
            StampChip(status: booking.status),
            const Spacer(),
            Flexible(
              child: Text(
                Dates.formatPickup(booking.pickupDate, booking.slot),
                textAlign: TextAlign.right,
                style: AppTypography.caption.copyWith(color: colors.inkSoft),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.space12),
        Text(
          booking.addressLine,
          style: AppTypography.bodyStrong.copyWith(color: colors.ink),
        ),
        Text(
          '${booking.area}, ${booking.city}',
          style: AppTypography.caption.copyWith(color: colors.inkSoft),
        ),
      ],
    );
  }
}

class _CounterpartCard extends StatelessWidget {
  const _CounterpartCard({required this.booking});
  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return Container(
      padding: const EdgeInsets.all(AppTokens.space12),
      decoration: BoxDecoration(
        color: colors.paperRaised,
        border: Border.all(color: colors.rule),
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your kabariwala',
            style: AppTypography.title.copyWith(color: colors.ink),
          ),
          const SizedBox(height: AppTokens.space8),
          LedgerRow(
            label: 'Name',
            value: booking.collectorName ?? 'Assigned',
          ),
          if (booking.collectorPhone != null)
            LedgerRow(label: 'Phone', value: booking.collectorPhone!),
          if (booking.collectorPhone != null) ...[
            const SizedBox(height: AppTokens.space8),
            Wrap(
              spacing: AppTokens.space8,
              runSpacing: AppTokens.space8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => launchPhoneCall(booking.collectorPhone!),
                  icon: const Icon(Icons.call_outlined, size: 18),
                  label: const Text('Call'),
                ),
                OutlinedButton.icon(
                  onPressed: () => launchWhatsApp(
                    booking.collectorPhone!,
                    message:
                        'Assalam-o-Alaikum, regarding my pickup ${booking.slipNo}.',
                  ),
                  icon: const Icon(Icons.chat_outlined, size: 18),
                  label: const Text('WhatsApp'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
