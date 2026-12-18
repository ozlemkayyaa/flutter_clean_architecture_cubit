import 'package:app_architecture/core/network/api_value.dart';
import 'package:flutter_test/flutter_test.dart';

final class _Item {
  const _Item(this.id);

  factory _Item.fromMap(Map<String, dynamic> map) =>
      _Item(ApiValue.requiredInt(map, 'id', _Item));

  final int id;
}

void main() {
  group('ApiValue', () {
    test('reads numbers sent as text and rejects garbage', () {
      expect(ApiValue.intOf('12'), 12);
      expect(ApiValue.intOf(12.0), 12);
      expect(ApiValue.intOf('twelve'), isNull);
      expect(ApiValue.doubleOf('1.5'), 1.5);
    });

    test('reads booleans from common wire shapes', () {
      expect(ApiValue.boolOf(true), true);
      expect(ApiValue.boolOf(1), true);
      expect(ApiValue.boolOf('false'), false);
      expect(ApiValue.boolOf('yes'), isNull);
    });

    test('normalizes dynamic maps', () {
      expect(ApiValue.mapOf(<dynamic, dynamic>{1: 'a'}), {'1': 'a'});
      expect(ApiValue.mapOf(const ['not a map']), isNull);
    });

    test('listOf skips broken items instead of failing the list', () {
      final items = ApiValue.listOf(const [
        {'id': 1},
        {'id': 'oops'},
        'not an object',
        {'id': '3'},
      ], _Item.fromMap);

      expect(items.map((item) => item.id), [1, 3]);
    });

    test('requiredString reads a text id and rejects a missing one', () {
      expect(ApiValue.requiredString(const {'id': 'a1'}, 'id', _Item), 'a1');
      expect(ApiValue.requiredString(const {'id': 7}, 'id', _Item), '7');
      expect(
        () => ApiValue.requiredString(const {'id': ''}, 'id', _Item),
        throwsFormatException,
      );
      expect(
        () => ApiValue.requiredString(const {}, 'id', _Item),
        throwsFormatException,
      );
    });

    test('listOf returns an empty list for a non-list value', () {
      expect(ApiValue.listOf(null, _Item.fromMap), isEmpty);
    });
  });
}
