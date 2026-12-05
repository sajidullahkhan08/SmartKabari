class EarningsEntry {
  const EarningsEntry(
      {required this.slipNo, required this.amountPaisa, required this.paidAt});
  final String slipNo;
  final int amountPaisa;
  final DateTime paidAt;
}

class CollectorEarnings {
  const CollectorEarnings({required this.totalPaisa, required this.entries});
  final int totalPaisa;
  final List<EarningsEntry> entries;
  int get jobsCount => entries.length;
}
