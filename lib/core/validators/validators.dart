abstract final class Validators {
  static final _phone = RegExp(r'^(?:\+92|0)3\d{9}$');
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static bool phone(String value) => _phone.hasMatch(value.trim());

  static bool name(String? value) {
    final length = value?.trim().length ?? 0;
    return length >= 2 && length <= 80;
  }

  static bool address(String? value) {
    final length = value?.trim().length ?? 0;
    return length >= 10 && length <= 160;
  }

  /// Longest accepted area name. Must match the 2..64 checks in
  /// create_booking, save_saved_address, update_my_profile and the area
  /// picker's manual entry (migration 0016).
  static const maxAreaLength = 64;

  static bool area(String? value) {
    final length = value?.trim().length ?? 0;
    return length >= 2 && length <= maxAreaLength;
  }

  /// Error copy for an invalid area name, or null when [value] is valid.
  static String? areaError(String? value) =>
      area(value) ? null : 'Enter an area name (2\u201364 characters).';

  static bool notes(String? value) =>
      value == null || value.trim().length <= 300;

  static bool grams(int value) => value >= 100 && value <= 500000;

  static String? requiredText(String? value, {String label = 'This field'}) =>
      value == null || value.trim().isEmpty ? '$label is required.' : null;

  static String? email(String? value) =>
      value == null || !_email.hasMatch(value.trim())
          ? 'Enter a valid email.'
          : null;

  static String? password(String? value) =>
      value == null || value.length < 8 ? 'Use at least 8 characters.' : null;
}
