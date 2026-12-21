export 'picked_image.dart';
export 'web_actions_stub.dart'
    if (dart.library.js_interop) 'web_actions_web.dart';

/// Official WhatsApp number for Chat ke WA feature.
const String kOfficialWhatsAppNumber = '083877737631';

/// Builds a normalized WhatsApp click-to-chat URL for Indonesian phone numbers.
String buildWhatsAppUrl(String rawPhone, String message) {
  var digits = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.startsWith('0')) {
    digits = '62${digits.substring(1)}';
  } else if (!digits.startsWith('62') && digits.isNotEmpty) {
    digits = '62$digits';
  }
  final encodedMsg = Uri.encodeComponent(message);
  return 'https://wa.me/$digits?text=$encodedMsg';
}
