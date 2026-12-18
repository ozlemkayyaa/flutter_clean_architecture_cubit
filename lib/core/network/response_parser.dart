import 'api_value.dart';

/// Turns a response body into [R]. The result type comes from the parser, so a
/// call site cannot ask for a shape it does not parse. A parser that throws
/// makes the request a parse failure.
final class ResponseParser<R> {
  const ResponseParser._(this.parse);

  static ResponseParser<T> object<T>(
    T Function(Map<String, dynamic> map) fromMap,
  ) => ResponseParser._(
    (body) => switch (ApiValue.mapOf(body)) {
      final map? => fromMap(map),
      null => throw const FormatException('Expected a JSON object'),
    },
  );

  /// A malformed element is skipped and reported; the rest of the list is kept.
  static ResponseParser<List<T>> list<T>(
    T Function(Map<String, dynamic> map) fromMap,
  ) => ResponseParser._(
    (body) => body is List
        ? ApiValue.listOf(body, fromMap)
        : throw const FormatException('Expected a JSON array'),
  );

  /// Ignores the body (a delete, a 204).
  static const ResponseParser<void> none = ResponseParser._(_ignore);

  final R Function(Object? body) parse;

  static void _ignore(Object? _) {}
}
