/// Pakistani phone numbers, stored and sent as E.164: +92XXXXXXXXXX.
///
/// Accepts +923001234567, 923001234567, 03001234567 and 3001234567 (spaces
/// and dashes ignored). Returns null when the number is not valid.
String? normalizePkPhone(String raw) {
  final digits = raw.replaceAll(RegExp(r'\D'), '');
  String? national;
  if (digits.length == 12 && digits.startsWith('92')) {
    national = digits.substring(2);
  } else if (digits.length == 11 && digits.startsWith('0')) {
    national = digits.substring(1);
  } else if (digits.length == 10) {
    national = digits;
  }
  if (national == null || !RegExp(r'^3\d{9}$').hasMatch(national)) return null;
  return '+92$national';
}

/// Validator for a field showing the "+92" prefix and taking the 10 digits.
String? validatePkPhoneDigits(String? v) =>
    normalizePkPhone(v ?? '') == null ? 'Enter 10 digits, e.g. 3001234567' : null;
