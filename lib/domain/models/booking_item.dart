class BookingItem {
  const BookingItem(
      {required this.id,
      required this.materialId,
      required this.materialName,
      required this.estimatedGrams,
      required this.pricePerKgPaisa,
      this.actualGrams,
      this.lineTotalPaisa});
  final String id, materialId, materialName;
  final int estimatedGrams, pricePerKgPaisa;
  final int? actualGrams, lineTotalPaisa;
  factory BookingItem.fromMap(Map<String, dynamic> m) {
    final material = m['material'] as Map<String, dynamic>?;
    return BookingItem(
        id: m['id'] as String,
        materialId: m['material_id'] as String,
        materialName:
            (material?['name'] ?? m['material_name'] ?? 'Material') as String,
        estimatedGrams: (m['estimated_grams'] as num).toInt(),
        actualGrams: (m['actual_grams'] as num?)?.toInt(),
        pricePerKgPaisa: (m['price_per_kg_paisa'] as num).toInt(),
        lineTotalPaisa: (m['line_total_paisa'] as num?)?.toInt());
  }
}
