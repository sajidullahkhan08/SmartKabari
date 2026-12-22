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

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.customerHome);
    }
  }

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

    Widget header() => PageHeader(
          kicker: 'PICKUP DETAILS',
          title: 'Pickup details',
          onBack: () => _back(context),
          bottomGap: AppTokens.space16,
        );

    return PaperScaffold(
      child: booking.when(
        loading: () => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header(),
            const Expanded(
              child: SingleChildScrollView(child: LoadingBlock(lines: 6)),
            ),
          ],
        ),
        error: (error, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header(),
            Expanded(
              child: ErrorState(
                failure: error is AppFailure
                    ? error
                    : const AppFailure(
                        code: 'BOOKING',
                        message: 'We could not load this pickup.',
                        isRetryable: true,
                      ),
                onRetry: () => ref.invalidate(bookingDetailProvider(bookingId)),
              ),
            ),
          ],
        ),
        data: (value) {
          final busy = action.isLoading;
          final status = value.status;
          final hasAction = value.canCancel ||
              value.canConfirm ||
              status == BookingStatus.completed;
          final notes = value.notes?.trim();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(bookingDetailProvider(bookingId));
                    await ref.read(bookingDetailProvider(bookingId).future);
                  },
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: AppTokens.space16),
                    children: [
                      header(),
                      if (justCreated) ...[
                        const StatusBanner(
                          tone: BannerTone.success,
                          title: 'Pickup request sent',
                          message:
                              'Track your pickup below. We will update this page as the kabariwala accepts and weighs your scrap.',
                        ),
                        const SizedBox(height: AppTokens.space16),
                      ],
                      _TimelineCard(
                        booking: value,
                        onCopySlip: () => copySlip(value.slipNo),
                      ),
                      const SizedBox(height: AppTokens.space16),
                      if (status != BookingStatus.completed &&
                          status != BookingStatus.cancelled) ...[
                        StatusBanner(
                          tone: status == BookingStatus.weighed
                              ? BannerTone.warning
                              : BannerTone.info,
                          title: bookingStatusLabel(status),
                          message: customerNextStep(status),
                        ),
                        const SizedBox(height: AppTokens.space16),
                      ],
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const _CardLabel('ADDRESS'),
                            const SizedBox(height: AppTokens.space8),
                            Text(
                              value.addressLine,
                              style: AppTypography.bodyStrong
                                  .copyWith(color: _ink(context)),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${value.area}, ${value.city}',
                              style: AppTypography.caption
                                  .copyWith(color: _inkSoft(context)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppTokens.space12),
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const _CardLabel('SCHEDULE'),
                            const SizedBox(height: AppTokens.space4),
                            LedgerRow(
                              label: 'Pickup',
                              value: Dates.formatPickup(
                                value.pickupDate,
                                value.slot,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppTokens.space12),
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const _CardLabel('ITEMS & TOTAL'),
                            const SizedBox(height: AppTokens.space8),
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
                      if (notes != null && notes.isNotEmpty) ...[
                        const SizedBox(height: AppTokens.space12),
                        InfoNote(text: notes),
                      ],
                      if (value.collectorId != null) ...[
                        const SizedBox(height: AppTokens.space16),
                        _CounterpartCard(booking: value),
                      ],
                      const SizedBox(height: AppTokens.space8),
                      Center(
                        child: TextButton.icon(
                          onPressed: () => context.push(AppRoutes.support),
                          icon: const Icon(
                            Icons.support_agent_outlined,
                            size: 20,
                          ),
                          label: const Text('Report an issue with this pickup'),
                          style: TextButton.styleFrom(
                            foregroundColor: _inkSoft(context),
                            minimumSize: const Size(48, 48),
                            textStyle: AppTypography.bodyStrong,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (hasAction)
                _ActionBar(
                  booking: value,
                  busy: busy,
                  onCancel: () async {
                    final confirmed = await showConfirmDialog(
                      context,
                      title: 'Cancel this pickup?',
                      message:
                          'The kabariwala will no longer see this request.',
                      confirmLabel: 'Cancel pickup',
                      danger: true,
                    );
                    if (!confirmed || !context.mounted) return;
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
                  onConfirm: () => value.finalTotalPaisa != null
                      ? confirmCash(value)
                      : _runAction(
                          context,
                          ref,
                          successMessage: 'Pickup confirmed.',
                          action: () => ref
                              .read(bookingActionControllerProvider(bookingId)
                                  .notifier)
                              .confirm(),
                        ),
                  onViewReceipt: () =>
                      context.push(AppRoutes.receipt(bookingId)),
                ),
            ],
          );
        },
      ),
    );
  }
}

Color _ink(BuildContext context) =>
    (Theme.of(context).extension<KraftColors>() ?? KraftColors.light).ink;

Color _inkSoft(BuildContext context) =>
    (Theme.of(context).extension<KraftColors>() ?? KraftColors.light).inkSoft;

class _CardLabel extends StatelessWidget {
  const _CardLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return Text(
      text,
      style: AppTypography.label.copyWith(color: colors.moss),
    );
  }
}

/// Top slip card: slip number with copy, status stamp, pickup window and the
/// progress timeline.
class _TimelineCard extends StatelessWidget {
  const _TimelineCard({required this.booking, this.onCopySlip});
  final Booking booking;
  final VoidCallback? onCopySlip;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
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
                  constraints:
                      const BoxConstraints(minWidth: 48, minHeight: 48),
                  icon: Icon(Icons.copy_outlined, color: colors.inkSoft),
                ),
            ],
          ),
          const SizedBox(height: AppTokens.space8),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppTokens.space8,
            runSpacing: AppTokens.space8,
            children: [
              StampChip(status: booking.status),
              Text(
                Dates.formatPickup(booking.pickupDate, booking.slot),
                style: AppTypography.caption.copyWith(color: colors.inkSoft),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space16),
          BookingTimeline(booking: booking),
        ],
      ),
    );
  }
}

class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.booking,
    required this.busy,
    required this.onCancel,
    required this.onConfirm,
    required this.onViewReceipt,
  });

  final Booking booking;
  final bool busy;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;
  final VoidCallback onViewReceipt;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final Widget action;
    if (booking.canCancel) {
      action = SecondaryButton(
        label: 'Cancel pickup',
        icon: Icons.close,
        danger: true,
        onPressed: busy ? null : onCancel,
      );
    } else if (booking.canConfirm) {
      action = PrimaryButton(
        label: 'Confirm & record cash payment',
        loading: busy,
        onPressed: busy ? null : onConfirm,
      );
    } else {
      action = PrimaryButton(
        label: 'View receipt',
        icon: Icons.receipt_long_outlined,
        onPressed: busy ? null : onViewReceipt,
      );
    }
    return Container(
      padding: const EdgeInsets.only(top: AppTokens.space12),
      decoration: BoxDecoration(
        color: colors.paperRaised,
        border: Border(top: BorderSide(color: colors.rule)),
      ),
      child: action,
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
    final phone = booking.collectorPhone;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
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
          if (phone != null) LedgerRow(label: 'Phone', value: phone),
          if (phone != null) ...[
            const SizedBox(height: AppTokens.space12),
            Wrap(
              spacing: AppTokens.space8,
              runSpacing: AppTokens.space8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => launchPhoneCall(phone),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    foregroundColor: colors.moss,
                    side: BorderSide(color: colors.ruleStrong),
                  ),
                  icon: const Icon(Icons.call_outlined, size: 18),
                  label: const Text('Call'),
                ),
                OutlinedButton.icon(
                  onPressed: () => launchWhatsApp(
                    phone,
                    message:
                        'Assalam-o-Alaikum, regarding my pickup ${booking.slipNo}.',
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    foregroundColor: colors.moss,
                    side: BorderSide(color: colors.ruleStrong),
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
