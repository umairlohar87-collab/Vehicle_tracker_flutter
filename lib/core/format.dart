/// Formatting helpers matching `VehicleTrackerApp/src/lib/format.ts`.
class Formatters {
  Formatters._();

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String distance(num? metres) {
    if (metres == null) return '—';
    if (metres < 1000) return '${metres.round()} m';
    return '${(metres / 1000).toStringAsFixed(1)} km';
  }

  static String duration(num? seconds) {
    if (seconds == null) return '—';
    final total = seconds.round().clamp(0, 1 << 30);
    final h = total ~/ 3600;
    final m = (total % 3600) ~/ 60;
    final s = total % 60;
    if (h > 0) return '${h}h ${m}m';
    if (m > 0) return '${m}m ${s}s';
    return '${s}s';
  }

  static String speed(num? kph) {
    if (kph == null) return '—';
    return '${kph.round()} km/h';
  }

  static String odometer(num? metres) {
    if (metres == null) return '—';
    return '${(metres / 1000).round()} km';
  }

  static String moneyCents(num? cents) {
    if (cents == null) return '—';
    return '\$${(cents / 100).toStringAsFixed(2)}';
  }

  static String date(String? iso) {
    if (iso == null || iso.isEmpty) return '—';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '—';
    return '${dt.day} ${_months[dt.month - 1]} ${dt.year}';
  }

  static String time(String? iso) {
    if (iso == null || iso.isEmpty) return '—';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '—';
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  static String dateTime(String? iso) {
    if (iso == null || iso.isEmpty) return '—';
    return '${date(iso)}, ${time(iso)}';
  }

  static String relative(String? iso) {
    if (iso == null || iso.isEmpty) return 'never';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return 'never';
    final diff = dt.difference(DateTime.now()).inSeconds;
    final abs = diff.abs();
    if (abs < 45) return 'just now';
    const units = [
      ('y', 31536000),
      ('mo', 2592000),
      ('d', 86400),
      ('h', 3600),
      ('min', 60),
      ('s', 1),
    ];
    for (final (label, size) in units) {
      if (abs >= size) {
        final n = (abs / size).round();
        return diff < 0 ? '$n $label ago' : 'in $n $label';
      }
    }
    return 'just now';
  }

  static String humanize(String? value) {
    if (value == null || value.isEmpty) return '—';
    final spaced = value.replaceAll('_', ' ').toLowerCase();
    return '${spaced[0].toUpperCase()}${spaced.substring(1)}';
  }
}
