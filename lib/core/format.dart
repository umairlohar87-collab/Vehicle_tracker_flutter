import 'package:intl/intl.dart';

import 'constants.dart';

final _money = NumberFormat('#,##0.00');
final _moneyShort = NumberFormat.compact();
final _number = NumberFormat('#,##0');
final _decimal = NumberFormat('#,##0.0#');

String money(num v) => '$kCurrency ${_money.format(v)}';
String moneyShort(num v) => '$kCurrency ${_moneyShort.format(v)}';
String km(num v) => '${_number.format(v)} km';
String liters(num v) => '${_decimal.format(v)} L';
String decimal(num v) => _decimal.format(v);
String integer(num v) => _number.format(v);

String dateLabel(DateTime d) => DateFormat('d MMM yyyy').format(d);
String dateTimeLabel(DateTime d) => DateFormat('d MMM yyyy, h:mm a').format(d);
String monthLabel(DateTime d) => DateFormat('MMMM yyyy').format(d);
String shortMonth(DateTime d) => DateFormat('MMM').format(d);

String relativeTime(DateTime d) {
  final diff = DateTime.now().difference(d);
  if (diff.inSeconds < 60) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return dateLabel(d);
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return (parts.first[0] + parts.last[0]).toUpperCase();
}

String greeting() {
  final h = DateTime.now().hour;
  if (h < 12) return 'Good morning';
  if (h < 17) return 'Good afternoon';
  return 'Good evening';
}
