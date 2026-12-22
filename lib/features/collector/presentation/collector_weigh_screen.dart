import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/error/app_failure.dart';
import '../../../core/formatting/dates.dart';
import '../../../core/formatting/status_steps.dart';
import '../../../core/formatting/weight.dart';
import '../../../core/platform/contact_launcher.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/enums.dart';
import '../../../domain/models/booking.dart';
import '../application/weigh_controller.dart';
import 'widgets/weight_line.dart';

/// Start the trip, record the actual weight of every booked material, and
/// show the final total exactly as the server returns it.
///
/// No total is ever computed here, no amount is ever sent, and the status is
/// never changed locally: every action re-reads the booking.
class CollectorWeighScreen extends ConsumerStatefulWidget {
  const CollectorWeighScreen({super.key, required this.bookingId});
  final String bookingId;

  @override
  ConsumerState<CollectorWeighScreen> createState() =>
      _CollectorWeighScreenState();
}

class _CollectorWeighScreenState extends ConsumerState<CollectorWeighScreen>
    with WidgetsBindingObserver {
  /// Grams per material id for the form. Filled from the booking the first
  /// time it is shown in `inProgress`.
  final _grams = <String, int>{};
  final _invalidFields = <String>{};
  bool _starting = false;
  bool _submitting = false;
  AppFailure? _failure;

  /// True once this screen has shown the weighed state, so a later transition
  /// to `completed` (customer confirmed) can show a completion summary.
  bool _sawWeighed = false;
  Timer? _poll;

  /// The integer `submitWeights` returned. Displayed as is.
  int? _serverTotalPaisa;

  WeighController get _controller =>
      ref.read(weighControllerProvider(widget.bookingId).notifier);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _poll = Timer.periodic(const Duration(seconds: 8), (_) {
      if (!mounted) return;
      final current =
          ref.read(weighControllerProvider(widget.bookingId)).valueOrNull;
      if (current?.status == BookingStatus.weighed) {
        unawaited(_controller.silentRefresh());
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
    if (state == AppLifecycleState.resumed && mounted) {
      unawaited(_controller.silentRefresh());
    }
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.collectorActive);
    }
  }

  Future<void> _refresh() async {
    setState(() => _failure = null);
    await _controller.refresh();
  }

  Future<void> _startTrip() async {
    setState(() {
      _starting = true;
      _failure = null;
    });
    try {
      await _controller.startTrip();
    } on AppFailure catch (f) {
      if (mounted) setState(() => _failure = f);
    } catch (_) {
      if (mounted) setState(() => _failure = _unknown);
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  Future<void> _submitWeights(Booking booking) async {
    if (_invalidFields.isNotEmpty) {
      setState(() => _failure = const AppFailure(
            code: 'INVALID_QUANTITY',
            message: 'Weights must be between 0 and 500 kg.',
            isRetryable: false,
          ));
      return;
    }
    final map = <String, int>{
      for (final item in booking.items)
        item.materialId: _grams[item.materialId]!,
    };
    if (map.length != booking.items.length) return; // programmer guard

    setState(() {
      _submitting = true;
      _failure = null;
    });
    try {
      final total = await _controller.submitWeights(map);
      if (mounted) setState(() => _serverTotalPaisa = total);
    } on AppFailure catch (f) {
      if (mounted) setState(() => _failure = f);
    } catch (_) {
      if (mounted) setState(() => _failure = _unknown);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  static const _unknown = AppFailure(
    code: 'UNKNOWN',
    message: 'Something went wrong. Please retry.',
    isRetryable: true,
  );

  @override
  Widget build(BuildContext context) {
    final booking = ref.watch(weighControllerProvider(widget.bookingId));
    ref.listen<ReconnectSignal>(reconnectSignalProvider, (_, __) {
      if (mounted) {
        unawaited(ref
            .read(weighControllerProvider(widget.bookingId).notifier)
            .silentRefresh());
      }
    });

    return PaperScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            kicker: 'ACTIVE PICKUP',
            title: 'Weigh pickup',
            onBack: _back,
            bottomGap: AppTokens.space12,
          ),
          Expanded(
            child: booking.when(
              loading: () => const LoadingBlock(lines: 6),
              error: (error, _) => ErrorState(
                failure: error is AppFailure
                    ? error
                    : const AppFailure(
                        code: 'UNKNOWN',
                        message: 'We could not load this pickup.',
                        isRetryable: true,
                      ),
                onRetry: _refresh,
              ),
              data: (value) {
                if (value == null) {
                  return EmptyState(
                    icon: Icons.lock_outline,
                    title: 'This pickup is not assigned to you.',
                    message: 'Only the kabariwala who accepted it can record '
                        'weights.',
                    actionLabel: 'Back',
                    onAction: _back,
                  );
                }
                if (value.status == BookingStatus.completed && _sawWeighed) {
                  return _CompletedBody(
                    booking: value,
                    total: _serverTotalPaisa ?? value.finalTotalPaisa,
                    onBack: _back,
                  );
                }
                return switch (value.status) {
                  BookingStatus.accepted ||
                  BookingStatus.inProgress ||
                  BookingStatus.weighed =>
                    _buildBody(value),
                  _ => EmptyState(
                      icon: Icons.scale_outlined,
                      title: 'This pickup is not ready for weighing',
                      message: value.status.label,
                      actionLabel: 'Back',
                      onAction: _back,
                    ),
                };
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(Booking booking) {
    final status = booking.status;
    if (status == BookingStatus.weighed) _sawWeighed = true;
    if (status == BookingStatus.inProgress) {
      for (final item in booking.items) {
        _grams.putIfAbsent(
          item.materialId,
          () => item.actualGrams ?? item.estimatedGrams,
        );
      }
    }
    final total = _serverTotalPaisa ?? booking.finalTotalPaisa;
    final failure = _failure;

    return ListView(
      children: [
        _Header(booking: booking),
        const SizedBox(height: AppTokens.space12),
        _WeighSteps(status: status),
        const SizedBox(height: AppTokens.space12),
        StatusBanner(
          tone: switch (status) {
            BookingStatus.accepted => BannerTone.info,
            BookingStatus.inProgress => BannerTone.info,
            BookingStatus.weighed => BannerTone.warning,
            _ => BannerTone.info,
          },
          message: collectorNextStep(status),
        ),
        const SizedBox(height: AppTokens.space16),
        if (status == BookingStatus.inProgress) ...[
          const StatusBanner(
            tone: BannerTone.warning,
            title: 'Estimated — adjust to actual weight',
            message: 'The customer estimate is a guide only. Enter what the '
                'scale shows; SmartKabari recalculates the final total.',
          ),
          const SizedBox(height: AppTokens.space12),
        ],
        if (status == BookingStatus.weighed)
          const InfoNote(text: 'Waiting for the customer to confirm.')
        else
          const InfoNote(
            text: 'Record the weight for every material, including items the '
                'customer did not hand over. Enter 0 for those.',
          ),
        const SizedBox(height: AppTokens.space16),
        Text(
          'ITEMS',
          style: AppTypography.label.copyWith(color: _colors(context).moss),
        ),
        const SizedBox(height: AppTokens.space4),
        for (final item in booking.items)
          switch (status) {
            BookingStatus.inProgress => WeightLine(
                key: ValueKey('weight-${item.materialId}'),
                item: item,
                grams: _grams[item.materialId]!,
                onChanged: (grams) => _grams[item.materialId] = grams,
                onValidityChanged: (valid) {
                  final changed = valid
                      ? _invalidFields.remove(item.materialId)
                      : _invalidFields.add(item.materialId);
                  if (changed && mounted) setState(() {});
                },
              ),
            BookingStatus.weighed => WeightLine.recorded(item: item),
            _ => LedgerRow(
                label: item.materialName,
                value: 'Est. ${Weight.formatGrams(item.estimatedGrams)}',
              ),
          },
        const SizedBox(height: AppTokens.space16),
        if (status == BookingStatus.weighed && total != null)
          _FinalTotal(paisa: total)
        else if (status == BookingStatus.inProgress) ...[
          Text(
            'Final amount is calculated after you record weights.',
            style: AppTypography.caption.copyWith(
              color: _colors(context).inkSoft,
            ),
          ),
          const SizedBox(height: AppTokens.space12),
          const InfoNote(
            icon: Icons.lightbulb_outline,
            text: 'Tip: Double-check the scale for every material before '
                'recording. The customer will see the same server-calculated '
                'total and confirm the cash payment.',
          ),
        ],
        if (failure != null) ...[
          const SizedBox(height: AppTokens.space16),
          Semantics(
            liveRegion: true,
            child: Text(
              _messageFor(failure),
              style: AppTypography.bodyStrong.copyWith(
                color: _colors(context).rust,
              ),
            ),
          ),
          if (failure.code == 'INVALID_STATE') ...[
            const SizedBox(height: AppTokens.space12),
            SecondaryButton(
              label: 'Refresh',
              icon: Icons.refresh,
              onPressed: _refresh,
            ),
          ],
        ],
        const SizedBox(height: AppTokens.space24),
        if (status == BookingStatus.accepted)
          PrimaryButton(
            label: 'Start trip',
            icon: Icons.local_shipping_outlined,
            loading: _starting,
            onPressed: _starting ? null : _startTrip,
          )
        else if (status == BookingStatus.inProgress)
          PrimaryButton(
            label: 'Record weights',
            icon: Icons.scale_outlined,
            loading: _submitting,
            onPressed: _submitting || _invalidFields.isNotEmpty
                ? null
                : () => _submitWeights(booking),
          ),
        const SizedBox(height: AppTokens.space16),
      ],
    );
  }

  static String _messageFor(AppFailure f) => switch (f.code) {
        'INVALID_QUANTITY' => 'Weights must be between 0 and 500 kg.',
        'INVALID_STATE' => 'This pickup already moved on.',
        'NOT_PARTICIPANT' => "You don't have access to this pickup.",
        'COLLECTOR_NOT_ACTIVE' => 'Your account is not active yet.',
        _ => f.message,
      };
}

KraftColors _colors(BuildContext context) =>
    Theme.of(context).extension<KraftColors>() ?? KraftColors.light;

/// Slip, status and — now that the booking links both parties — the
/// customer's first name, phone and full address.
class _Header extends StatelessWidget {
  const _Header({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    final firstName = booking.customerName?.trim().split(RegExp(r'\s+')).first;
    final phone = booking.customerPhone;

    return WeighSlipCard(
      slipNo: booking.slipNo,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StampChip(status: booking.status),
          const SizedBox(height: AppTokens.space16),
          if (firstName != null && firstName.isNotEmpty)
            Text(
              firstName,
              style: AppTypography.title.copyWith(color: colors.ink),
            ),
          if (phone != null)
            Semantics(
              label: 'Customer phone $phone',
              excludeSemantics: true,
              child: Text(
                phone,
                style: AppTypography.money.copyWith(color: colors.ink),
              ),
            ),
          const SizedBox(height: AppTokens.space8),
          Text(
            booking.addressLine,
            style: AppTypography.body.copyWith(color: colors.ink),
          ),
          Text(
            '${booking.area} · ${booking.city}',
            style: AppTypography.body.copyWith(color: colors.inkSoft),
          ),
          if (phone != null) ...[
            const SizedBox(height: AppTokens.space8),
            Wrap(
              spacing: AppTokens.space8,
              runSpacing: AppTokens.space8,
              children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    final ok = await launchPhoneCall(phone);
                    if (!ok && context.mounted) {
                      showAppSnack(context, 'Could not open the dialer.',
                          isError: true);
                    }
                  },
                  icon: const Icon(Icons.call_outlined, size: 18),
                  label: const Text('Call'),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    final ok = await launchWhatsApp(
                      phone,
                      message:
                          'Assalam-o-Alaikum, regarding your pickup ${booking.slipNo}.',
                    );
                    if (!ok && context.mounted) {
                      showAppSnack(context, 'Could not open WhatsApp.',
                          isError: true);
                    }
                  },
                  icon: const Icon(Icons.chat_outlined, size: 18),
                  label: const Text('WhatsApp'),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppTokens.space8),
          Text(
            Dates.formatPickup(booking.pickupDate, booking.slot),
            style: AppTypography.body.copyWith(color: colors.inkSoft),
          ),
        ],
      ),
    );
  }
}

/// Three-step strip: trip started, weights recorded, customer confirmation.
class _WeighSteps extends StatelessWidget {
  const _WeighSteps({required this.status});
  final BookingStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    final current = switch (status) {
      BookingStatus.accepted => 0,
      BookingStatus.inProgress => 1,
      BookingStatus.weighed => 2,
      BookingStatus.completed => 3,
      _ => 0,
    };
    const labels = ['Trip', 'Weigh', 'Confirm'];
    return Semantics(
      label:
          'Step ${(current + 1).clamp(1, 3)} of 3: ${labels[current.clamp(0, 2)]}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: AppTokens.space4),
                Expanded(
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: i <= current.clamp(0, 2) &&
                              status != BookingStatus.requested
                          ? colors.moss
                          : colors.rule,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppTokens.space4),
          Wrap(
            spacing: AppTokens.space12,
            runSpacing: AppTokens.space4,
            children: [
              for (var i = 0; i < labels.length; i++)
                Text(
                  labels[i],
                  style: AppTypography.caption.copyWith(
                    color:
                        i <= current.clamp(0, 2) ? colors.ink : colors.inkMuted,
                    fontWeight: i == current.clamp(0, 2)
                        ? FontWeight.w700
                        : FontWeight.w400,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Shown when the customer confirms payment while this screen is open.
class _CompletedBody extends StatelessWidget {
  const _CompletedBody({
    required this.booking,
    required this.total,
    required this.onBack,
  });
  final Booking booking;
  final int? total;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        _Header(booking: booking),
        const SizedBox(height: AppTokens.space16),
        const StatusBanner(
          tone: BannerTone.success,
          title: 'Pickup completed',
          message:
              'The customer confirmed the cash payment. This pickup is now in '
              'your earnings ledger.',
        ),
        const SizedBox(height: AppTokens.space16),
        if (total != null) _FinalTotal(paisa: total!),
        const SizedBox(height: AppTokens.space24),
        PrimaryButton(
          label: 'Back to active pickups',
          icon: Icons.arrow_back,
          onPressed: onBack,
        ),
      ],
    );
  }
}

class _FinalTotal extends StatelessWidget {
  const _FinalTotal({required this.paisa});

  final int paisa;

  @override
  Widget build(BuildContext context) {
    final colors = _colors(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppTokens.space16),
      decoration: BoxDecoration(
        color: colors.paperRaised,
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        border: Border.all(color: colors.rule),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PerforatedDivider(),
          const SizedBox(height: AppTokens.space12),
          Text(
            'SERVER-CALCULATED TOTAL',
            style: AppTypography.label.copyWith(color: colors.ochreInk),
          ),
          const SizedBox(height: AppTokens.space4),
          Text(
            'Final total',
            style: AppTypography.label.copyWith(color: colors.inkSoft),
          ),
          const SizedBox(height: AppTokens.space4),
          MoneyText(paisa: paisa, style: MoneyStyle.hero),
          const SizedBox(height: AppTokens.space4),
          Text(
            'Final total is calculated by SmartKabari from the booking price.',
            style: AppTypography.caption.copyWith(color: colors.inkSoft),
          ),
        ],
      ),
    );
  }
}
