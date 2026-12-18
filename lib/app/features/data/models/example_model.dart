import 'package:app_architecture/core/cache/cache.dart';
import 'package:app_architecture/core/network/network.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'example_model.freezed.dart';

/// One item of the example list. An item without a readable `id` is skipped
/// by the list parser; the other fields are nullable because a backend may
/// leave them out, and a value of the wrong type becomes `null`.
@freezed
abstract class ExampleModel with _$ExampleModel implements CacheModel {
  const factory ExampleModel({required int id, String? title}) = _ExampleModel;

  const ExampleModel._();

  factory ExampleModel.fromMap(Map<String, dynamic> map) => ExampleModel(
    id: ApiValue.requiredInt(map, 'id', ExampleModel),
    title: ApiValue.stringOf(map['title']),
  );

  @override
  Map<String, dynamic> toMap() => {'id': id, 'title': title};
}
