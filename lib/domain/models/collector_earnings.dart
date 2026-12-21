class EarningsEntry {
  const EarningsEntry({
    required this.slipNo,
    required this.amountPaisa,
    required this.paidAt,
    this.bookingId,
  });
  final String slipNo;
  final int amountPaisa;
  final DateTime paidAt;

  /// Booking id used to open the receipt. Optional for older server rows and
  /// test fixtures that only carry the slip number.
  final String? bookingId;
}

class CollectorEarnings {
  const CollectorEarnings({required this.totalPaisa, required this.entries});
  final int totalPaisa;
  final List<EarningsEntry> entries;
  int get jobsCount => entries.length;
}
