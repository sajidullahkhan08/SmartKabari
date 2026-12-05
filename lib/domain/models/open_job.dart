class OpenJob {
  const OpenJob(
      {required this.id,
      required this.slipNo,
      required this.area,
      required this.city,
      required this.pickupDate,
      required this.slot,
      required this.itemCount,
      required this.totalGrams,
      required this.estimatedTotalPaisa});
  final String id, slipNo, area, city, slot;
  final DateTime pickupDate;
  final int itemCount, totalGrams, estimatedTotalPaisa;
  factory OpenJob.fromMap(Map<String, dynamic> m) => OpenJob(
      id: m['id'] as String,
      slipNo: m['slip_no'] as String,
      area: m['area'] as String,
      city: m['city'] as String,
      pickupDate: DateTime.parse(m['pickup_date'] as String),
      slot: m['slot'] as String,
      itemCount: (m['item_count'] as num).toInt(),
      totalGrams: (m['total_grams'] as num).toInt(),
      estimatedTotalPaisa: (m['estimated_total_paisa'] as num).toInt());
}
