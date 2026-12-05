import 'package:intl/intl.dart';

abstract final class Dates {
  static String formatDate(DateTime date) => DateFormat('d MMM y').format(date);
  static String formatPickup(DateTime date, String slot) =>
      '${formatDate(date)} · $slot';
}
