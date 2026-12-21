abstract final class Weight {
  static String formatGrams(int grams) {
    final kg = grams ~/ 1000;
    final rest = grams % 1000;
    if (rest == 0) return '$kg kg';
    return '${grams / 1000} kg'
        .replaceFirst(RegExp(r'(\.\d*?)0+$'), r'$1')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  /// Parses a grams entry such as `250` (0-500000).
  static int? parseGrams(String raw) {
    final v = raw.trim();
    if (!RegExp(r'^\d{1,6}$').hasMatch(v)) return null;
    return int.parse(v);
  }

  /// Formats a grams value into an input-friendly number, e.g. `250`.
  static String formatGramsInput(int grams) =>
      '${grams ~/ 1000}.${(grams % 1000).toString().padLeft(3, '0')}'
          .replaceFirst(RegExp(r'\.?0+$'), '');

  static int? parseKg(String raw) {
    final v = raw.trim();
    if (!RegExp(r'^\d+(?:\.\d{1,3})?$').hasMatch(v)) return null;
    final p = v.split('.');
    final grams = int.parse(p[0]) * 1000 +
        (p.length == 1 ? 0 : int.parse(p[1].padRight(3, '0')));
    return grams;
  }
}
