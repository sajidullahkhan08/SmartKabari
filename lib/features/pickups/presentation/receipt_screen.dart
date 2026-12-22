import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/error/app_failure.dart';
import '../../../core/formatting/dates.dart';
import '../../../core/formatting/money.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/inputs/booking_item_input.dart';
import '../../../domain/models/booking.dart';
import '../../../domain/models/receipt.dart';
import '../../../domain/repositories/customer_booking_repository.dart';

class ReceiptBundle {
  const ReceiptBundle({required this.booking, required this.receipt});

  final Booking booking;
  final Receipt receipt;
}

/// Thrown when the booking has no stored receipt yet.
class ReceiptNotAvailable implements Exception {
  const ReceiptNotAvailable();
}

Future<Receipt> _fetchReceipt(
  CustomerBookingRepository repository,
  String bookingId,
) async {
  try {
    return await repository.fetchReceipt(bookingId);
  } on ReceiptNotAvailable {
    rethrow;
  } on AppFailure catch (failure) {
    if (!failure.isRetryable &&
        (failure.code == 'JSON' ||
            failure.code == 'Cannot' ||
            failure.code == 'PGRST116' ||
            failure.code == 'NO_ROWS' ||
            failure.code == 'RECEIPT_NOT_FOUND')) {
      throw const ReceiptNotAvailable();
    }
    rethrow;
  } on StateError {
    throw const ReceiptNotAvailable();
  } on TypeError {
    throw const ReceiptNotAvailable();
  }
}

final receiptBundleProvider =
    FutureProvider.autoDispose.family<ReceiptBundle, String>((ref, id) async {
  final repository = ref.watch(customerBookingRepositoryProvider);
  try {
    final results = await Future.wait<Object>([
      repository.fetchBooking(id),
      _fetchReceipt(repository, id),
    ]);
    return ReceiptBundle(
      booking: results[0] as Booking,
      receipt: results[1] as Receipt,
    );
  } on ReceiptNotAvailable {
    throw const ReceiptNotAvailable();
  } on StateError {
    throw const ReceiptNotAvailable();
  } on TypeError {
    throw const ReceiptNotAvailable();
  }
});

/// Keeps the shared [ReceiptCard] readable at large text scales.
///
/// The shared card uses fixed `LedgerRow` rows that cannot wrap, so at 200%
/// text scale it overflows a phone width. Widening the card and allowing
/// horizontal scrolling avoids clipping without changing the shared widget.
class _AdaptiveReceiptCard extends StatelessWidget {
  const _AdaptiveReceiptCard({required this.receipt, required this.booking});

  final Receipt receipt;
  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    if (scale <= 1) {
      return ReceiptCard(receipt: receipt, booking: booking);
    }
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: constraints.maxWidth * scale,
          child: ReceiptCard(receipt: receipt, booking: booking),
        ),
      ),
    );
  }
}

class ReceiptScreen extends ConsumerWidget {
  const ReceiptScreen({super.key, required this.bookingId});
  final String bookingId;

  void _done(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.pickups);
    }
  }

  String _receiptText(ReceiptBundle bundle) {
    final receipt = bundle.receipt;
    final booking = bundle.booking;
    final buffer = StringBuffer()
      ..writeln('SmartKabari cash payment receipt')
      ..writeln('Receipt: ${receipt.receiptNo}')
      ..writeln('Slip: ${booking.slipNo}')
      ..writeln('Amount: ${Money.format(receipt.amountPaisa)}')
      ..writeln('Method: ${receipt.method.toUpperCase()}')
      ..writeln('Paid on: ${Dates.formatDate(receipt.paidAt)}')
      ..writeln(
          'Pickup: ${Dates.formatPickup(booking.pickupDate, booking.slot)}')
      ..writeln(
          'Address: ${booking.addressLine}, ${booking.area}, ${booking.city}')
      ..writeln('Items:');
    for (final item in booking.items) {
      final grams = item.actualGrams ?? item.estimatedGrams;
      final total =
          item.lineTotalPaisa ?? ((grams * item.pricePerKgPaisa + 500) ~/ 1000);
      buffer.writeln(
        '- ${item.materialName}: ${(grams / 1000).toStringAsFixed(2)} kg · ${Money.format(total)}',
      );
    }
    buffer.write('Final amount was calculated by the server after weighing.');
    return buffer.toString();
  }

  Future<void> _copy(
    BuildContext context,
    String text,
    String message,
  ) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) showAppSnack(context, message);
  }

  void _bookAgain(BuildContext context, Booking booking) {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final receipt = ref.watch(receiptBundleProvider(bookingId));

    return PaperScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            kicker: 'RECEIPT',
            title: 'Receipt',
            center: true,
            onBack: () => _done(context),
            bottomGap: AppTokens.space16,
          ),
          Expanded(
            child: receipt.when(
              loading: () => const SingleChildScrollView(
                child: LoadingBlock(lines: 6),
              ),
              error: (error, _) {
                if (error is ReceiptNotAvailable) {
                  return const EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'Receipt not available yet',
                    message:
                        'This receipt appears here after the pickup is completed and cash payment is confirmed.',
                  );
                }
                return ErrorState(
                  failure: error is AppFailure
                      ? error
                      : const AppFailure(
                          code: 'RECEIPT',
                          message: 'We could not load this receipt.',
                          isRetryable: true,
                        ),
                  onRetry: () =>
                      ref.invalidate(receiptBundleProvider(bookingId)),
                );
              },
              data: (bundle) => ListView(
                padding: const EdgeInsets.only(bottom: AppTokens.space24),
                children: [
                  _AdaptiveReceiptCard(
                    receipt: bundle.receipt,
                    booking: bundle.booking,
                  ),
                  const SizedBox(height: AppTokens.space16),
                  const InfoNote(
                    text:
                        'Price locked at booking. Payment was cash on pickup.',
                  ),
                  const SizedBox(height: AppTokens.space16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: SecondaryButton(
                          label: 'Done',
                          onPressed: () => _done(context),
                        ),
                      ),
                      const SizedBox(width: AppTokens.space12),
                      Expanded(
                        child: PrimaryButton(
                          label: 'Share or save as text',
                          icon: Icons.ios_share_outlined,
                          onPressed: () => _copy(
                            context,
                            _receiptText(bundle),
                            'Receipt copied as text. Paste it to save or share.',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.space12),
                  SecondaryButton(
                    label: 'Copy receipt number',
                    icon: Icons.copy_outlined,
                    onPressed: () => _copy(
                      context,
                      bundle.receipt.receiptNo,
                      'Receipt number copied.',
                    ),
                  ),
                  const SizedBox(height: AppTokens.space8),
                  SecondaryButton(
                    label: 'Book again',
                    icon: Icons.replay,
                    onPressed: () => _bookAgain(context, bundle.booking),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
