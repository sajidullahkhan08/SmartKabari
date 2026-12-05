class Material {
  const Material(
      {required this.id,
      required this.slug,
      required this.name,
      required this.category,
      required this.pricePerKgPaisa,
      required this.updatedAt,
      this.description});
  final String id, slug, name, category;
  final String? description;
  final int pricePerKgPaisa;
  final DateTime updatedAt;
  factory Material.fromMap(Map<String, dynamic> m) => Material(
      id: m['id'] as String,
      slug: m['slug'] as String,
      name: m['name'] as String,
      category: m['category'] as String,
      description: m['description'] as String?,
      pricePerKgPaisa: (m['price_per_kg_paisa'] as num).toInt(),
      updatedAt: DateTime.parse(m['effective_from'] as String));
}
