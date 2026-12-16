/// Small helpers for reading backend JSON.
DateTime parseDate(Object? v) =>
    v == null ? DateTime.now() : DateTime.parse(v as String).toLocal();

DateTime? parseDateOrNull(Object? v) => v == null ? null : DateTime.parse(v as String).toLocal();

double toDouble(Object? v, [double fallback = 0]) => v == null ? fallback : (v as num).toDouble();

double? toDoubleOrNull(Object? v) => v == null ? null : (v as num).toDouble();

/// ISO-8601 in UTC, the format the backend expects.
String isoUtc(DateTime d) => d.toUtc().toIso8601String();
