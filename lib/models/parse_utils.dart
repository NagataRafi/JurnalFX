/// Defensive parsing helpers for Myfxbook API responses.
///
/// Myfxbook sometimes returns numeric fields as JSON numbers and sometimes
/// as strings (e.g. `"daily": "0.02%"`), so every field is parsed leniently
/// instead of trusting a fixed type.
library;

double asDouble(dynamic value, [double fallback = 0]) {
  if (value == null) return fallback;
  if (value is num) return value.toDouble();
  if (value is String) {
    final cleaned = value.replaceAll('%', '').replaceAll(',', '').trim();
    return double.tryParse(cleaned) ?? fallback;
  }
  return fallback;
}

int asInt(dynamic value, [int fallback = 0]) {
  if (value == null) return fallback;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) {
    return int.tryParse(value.trim()) ?? asDouble(value, fallback.toDouble()).toInt();
  }
  return fallback;
}

bool asBool(dynamic value, [bool fallback = false]) {
  if (value == null) return fallback;
  if (value is bool) return value;
  if (value is String) return value.toLowerCase() == 'true';
  if (value is num) return value != 0;
  return fallback;
}

String asString(dynamic value, [String fallback = '']) {
  if (value == null) return fallback;
  return value.toString();
}

/// Myfxbook timestamps look like `2024-05-01 13:45:00` (broker local time).
DateTime? asDateTime(dynamic value) {
  final s = asString(value);
  if (s.isEmpty) return null;
  return DateTime.tryParse(s.contains('T') ? s : s.replaceFirst(' ', 'T'));
}
