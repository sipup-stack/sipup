import 'package:sipup_app/core/network/api_config.dart';

/// Null-safe readers for API JSON. A missing or wrongly typed field never
/// crashes the app – it falls back to a sensible default.
class Json {
  Json._();

  static Map<String, dynamic> map(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

  static Map<String, dynamic>? mapOrNull(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : null;

  static List<T> list<T>(dynamic value, T Function(dynamic item) parse) =>
      value is List ? value.map(parse).toList() : <T>[];

  static List<String> strings(dynamic value) =>
      value is List ? value.map((e) => e?.toString() ?? '').where((e) => e.isNotEmpty).toList() : const [];

  /// A file link from the API, made loadable on this device (see ApiConfig.fileUrl).
  static String? url(dynamic value) {
    final t = stringOrNull(value);
    return t == null ? null : ApiConfig.fileUrl(t);
  }

  static List<String> urls(dynamic value) => strings(value).map(ApiConfig.fileUrl).toList();

  static String string(dynamic value, [String fallback = '']) =>
      value == null ? fallback : value.toString();

  static String? stringOrNull(dynamic value) {
    if (value == null) return null;
    final text = value.toString();
    return text.isEmpty ? null : text;
  }

  static int integer(dynamic value, [int fallback = 0]) {
    if (value is int) return value;
    if (value is num) return value.round();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  static int? integerOrNull(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.round();
    return int.tryParse(value.toString());
  }

  static double decimal(dynamic value, [double fallback = 0]) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? fallback;
  }

  static double? decimalOrNull(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  static bool boolean(dynamic value, [bool fallback = false]) {
    if (value is bool) return value;
    if (value == 'true' || value == 1) return true;
    if (value == 'false' || value == 0) return false;
    return fallback;
  }

  /// ISO date from the API → local time.
  static DateTime? dateOrNull(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString())?.toLocal();
  }

  static DateTime date(dynamic value) => dateOrNull(value) ?? DateTime.now();

  /// Enum by its Dart name (the API returns app enum names such as "onTheWay").
  static T enumByName<T extends Enum>(List<T> values, dynamic name, T fallback) {
    final text = name?.toString();
    for (final value in values) {
      if (value.name == text) return value;
    }
    return fallback;
  }

  /// "YYYY-MM-DD" for request bodies (local date, no time zone shift).
  static String day(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}
