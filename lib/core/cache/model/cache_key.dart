import 'package:equatable/equatable.dart';

final class CacheKey extends Equatable {
  const CacheKey(this.name);

  final String name;

  @override
  String toString() => name;

  @override
  List<Object?> get props => [name];
}
