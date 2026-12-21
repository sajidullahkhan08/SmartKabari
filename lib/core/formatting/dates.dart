import 'package:intl/intl.dart';

import '../../domain/enums.dart';

abstract final class Dates {
  static String formatDate(DateTime date) => DateFormat('d MMM y').format(date);

  /// e.g. `6 Dec 2026, 2:45 PM`.
  static String formatDateTime(DateTime date) =>
      DateFormat('d MMM y, h:mm a').format(date.toLocal());

  /// e.g. `2:45 PM`.
  static String formatTime(DateTime date) =>
      DateFormat('h:mm a').format(date.toLocal());

  /// e.g. `Fri 6 Dec · Morning`.
  static String formatPickup(DateTime date, PickupSlot slot) =>
      '${DateFormat('EEE d MMM').format(date)} · ${slot.shortLabel}';
}
