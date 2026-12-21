import 'package:url_launcher/url_launcher.dart';

/// Formats a Pakistani mobile number for wa.me links (`923xxxxxxxxx`).
///
/// Returns null when the number does not look like a mobile number.
String? whatsAppNumber(String raw) {
  var digits = raw.replaceAll(RegExp(r'[^0-9+]'), '');
  if (digits.startsWith('+')) digits = digits.substring(1);
  if (digits.startsWith('0092')) digits = digits.substring(4);
  if (digits.startsWith('92')) {
    digits = digits.substring(2);
  } else if (digits.startsWith('0')) {
    digits = digits.substring(1);
  }
  if (digits.length != 10 || !digits.startsWith('3')) return null;
  return '92$digits';
}

/// Opens the dialer for [phone]. Returns false when it cannot be opened.
Future<bool> launchPhoneCall(String phone) async {
  final cleaned = phone.replaceAll(RegExp(r'[^0-9+]'), '');
  if (cleaned.isEmpty) return false;
  try {
    return await launchUrl(
      Uri(scheme: 'tel', path: cleaned),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    return false;
  }
}

/// Opens WhatsApp chat for [phone], optionally prefilled with [message].
Future<bool> launchWhatsApp(String phone, {String? message}) async {
  final number = whatsAppNumber(phone);
  if (number == null) return false;
  final uri = Uri.https(
    'wa.me',
    '/$number',
    message == null || message.trim().isEmpty ? null : {'text': message.trim()},
  );
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}
