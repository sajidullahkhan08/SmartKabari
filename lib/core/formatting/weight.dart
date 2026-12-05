abstract final class Weight {
  static String formatGrams(int grams) {
    final kg = grams ~/ 1000;
    final rest = grams % 1000;
    if (rest == 0) return '$kg kg';
    return '${grams / 1000} kg'
            .replaceFirst(RegExp(r'(\.\d*?)0+$'), r'$1')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  static int? parseKg(String raw) {
    final v = raw.trim();
    if (!RegExp(r'^\d+(?:\.\d{1,3})?$').hasMatch(v)) return null;
    final p = v.split('.');
    final grams = int.parse(p[0]) * 1000 +
        (p.length == 1 ? 0 : int.parse(p[1].padRight(3, '0')));
    return grams;
  }
}
