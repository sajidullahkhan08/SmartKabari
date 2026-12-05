class Receipt {
  const Receipt(
      {required this.receiptNo,
      required this.bookingId,
      required this.amountPaisa,
      required this.paidAt});
  final String receiptNo, bookingId;
  final int amountPaisa;
  final DateTime paidAt;
  factory Receipt.fromMap(Map<String, dynamic> m) => Receipt(
      receiptNo: m['receipt_no'] as String,
      bookingId: m['booking_id'] as String,
      amountPaisa: (m['amount_paisa'] as num).toInt(),
      paidAt: DateTime.parse(m['paid_at'] as String));
}
