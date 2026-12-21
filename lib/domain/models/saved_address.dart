class SavedAddress {
  const SavedAddress({
    required this.id,
    required this.label,
    required this.addressLine,
    required this.area,
    required this.city,
  });

  final String id;
  final String label;
  final String addressLine;
  final String area;
  final String city;

  factory SavedAddress.fromMap(Map<String, dynamic> m) => SavedAddress(
        id: m['id'] as String,
        label: m['label'] as String,
        addressLine: m['address_line'] as String,
        area: m['area'] as String,
        city: (m['city'] ?? 'Islamabad') as String,
      );
}
