import '../logger/app_logger.dart';

/// Tolerant readers for wire data. A backend that sends `"12"` instead of `12`,
/// drops an optional field or puts one broken item in a list must not blank a
/// whole screen, so `fromMap` reads through these instead of bare casts.
final class ApiValue {
  const ApiValue._();

  static final Set<String> _reported = {};

  static int? intOf(Object? value) => switch (value) {
    final int number => number,
    final num number => number.toInt(),
    final String text => int.tryParse(text.trim()),
    _ => null,
  };

  static double? doubleOf(Object? value) => switch (value) {
    final num number => number.toDouble(),
    final String text => double.tryParse(text.trim()),
    _ => null,
  };

  static String? stringOf(Object? value) => switch (value) {
    final String text => text,
    final num number => number.toString(),
    _ => null,
  };

  static bool? boolOf(Object? value) => switch (value) {
    final bool flag => flag,
    final num number => number != 0,
    'true' || '1' => true,
    'false' || '0' => false,
    _ => null,
  };

  static DateTime? dateTimeOf(Object? value) =>
      value is String ? DateTime.tryParse(value) : null;

  static Map<String, dynamic>? mapOf(Object? value) => switch (value) {
    final Map<String, dynamic> map => map,
    final Map<dynamic, dynamic> map => map.map(
      (key, item) => MapEntry(key.toString(), item),
    ),
    _ => null,
  };

  /// Reads an identifier the model cannot live without. A missing or
  /// unreadable value is reported once per [owner] and key, then throws a
  /// [FormatException] so [listOf] skips just this item.
  static int requiredInt(Map<String, dynamic> map, String key, Type owner) =>
      intOf(map[key]) ?? _missing(map, key, owner);

  /// [requiredInt] for a text identifier (a UUID, a slug). An empty string
  /// counts as missing.
  static String requiredString(
    Map<String, dynamic> map,
    String key,
    Type owner,
  ) {
    final value = stringOf(map[key]);
    return value == null || value.isEmpty ? _missing(map, key, owner) : value;
  }

  static Never _missing(Map<String, dynamic> map, String key, Type owner) {
    _reportOnce('$owner.$key', 'missing or unreadable: ${map[key]}');
    throw FormatException('$owner.$key is required');
  }

  /// Parses each element on its own; a malformed element is skipped and
  /// reported once per type instead of failing the whole list.
  static List<T> listOf<T>(
    Object? value,
    T Function(Map<String, dynamic> map) fromMap,
  ) {
    if (value is! List) return const [];
    final items = <T>[];
    for (final raw in value) {
      final map = mapOf(raw);
      if (map == null) {
        _reportOnce('$T', 'list item is not an object: $raw');
        continue;
      }
      try {
        items.add(fromMap(map));
      } on Object catch (error) {
        _reportOnce('$T', 'list item skipped: $error');
      }
    }
    return items;
  }

  static void _reportOnce(String key, String message) {
    if (!_reported.add(key)) return;
    AppLogger.instance.warning('ApiValue[$key] $message');
  }
}
