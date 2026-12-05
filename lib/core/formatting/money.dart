abstract final class Money {
  static String format(int paisa) {
    final sign = paisa < 0 ? '-' : '';
    final value = paisa.abs();
    final rupees = value ~/ 100;
    final fraction = value % 100;
    final grouped = rupees
        .toString()
        .replaceAllMapped(RegExp(r'(?=(\d{3})+(?!\d))'), (_) => ',');
    return '${sign}Rs $grouped${fraction == 0 ? '' : '.${fraction.toString().padLeft(2, '0')}'}';
  }
}
