import 'package:app_architecture/app/features/data/models/example_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const model = ExampleModel(id: 1, title: 'Example');

  group('ExampleModel', () {
    test('toMap / fromMap round trip preserves equality', () {
      expect(ExampleModel.fromMap(model.toMap()), model);
    });

    test('fromMap tolerates a number sent as text', () {
      expect(
        ExampleModel.fromMap(const {'id': '1', 'title': 'Example'}),
        model,
      );
    });

    test('fromMap leaves an unreadable optional field null', () {
      final result = ExampleModel.fromMap(const {'id': 1, 'title': <int>[]});
      expect(result.title, isNull);
    });

    test('fromMap throws without a readable id, so lists skip the item', () {
      expect(
        () => ExampleModel.fromMap(const {'id': 'x', 'title': 'Example'}),
        throwsFormatException,
      );
    });

    test('copyWith can clear a nullable field', () {
      final result = model.copyWith(title: null);
      expect(result.title, isNull);
      expect(result.id, model.id);
    });
  });
}
