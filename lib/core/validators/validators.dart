abstract final class Validators {
  static bool phone(String value) =>
      RegExp(r'^(?:\+92|0)3\d{9}$').hasMatch(value);
  static String? requiredText(String? value, {String label = 'This field'}) =>
      value == null || value.trim().isEmpty ? '$label is required.' : null;
  static String? email(String? value) =>
      value == null || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)
          ? 'Enter a valid email.'
          : null;
}
