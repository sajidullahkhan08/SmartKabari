class BookingItemInput {
  const BookingItemInput({required this.materialId, required this.grams});
  final String materialId;
  final int grams;
  Map<String, dynamic> toMap() => {'material_id': materialId, 'grams': grams};
}
