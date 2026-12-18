// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'blocking_loader_cubit.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BlockingLoaderState {

 int get activeCount;
/// Create a copy of BlockingLoaderState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BlockingLoaderStateCopyWith<BlockingLoaderState> get copyWith => _$BlockingLoaderStateCopyWithImpl<BlockingLoaderState>(this as BlockingLoaderState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BlockingLoaderState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BlockingLoaderState&&(identical(other.activeCount, _this.activeCount) || other.activeCount == _this.activeCount));
}


@override
int get hashCode {
  final _this = this as BlockingLoaderState;
  return Object.hash(runtimeType,_this.activeCount);
}

@override
String toString() {
  final _this = this as BlockingLoaderState;
  return 'BlockingLoaderState(activeCount: ${_this.activeCount})';
}


}

/// @nodoc
abstract mixin class $BlockingLoaderStateCopyWith<$Res>  {
  factory $BlockingLoaderStateCopyWith(BlockingLoaderState value, $Res Function(BlockingLoaderState) _then) = _$BlockingLoaderStateCopyWithImpl;
@useResult
$Res call({
 int activeCount
});




}
/// @nodoc
class _$BlockingLoaderStateCopyWithImpl<$Res>
    implements $BlockingLoaderStateCopyWith<$Res> {
  _$BlockingLoaderStateCopyWithImpl(this._self, this._then);

  final BlockingLoaderState _self;
  final $Res Function(BlockingLoaderState) _then;

/// Create a copy of BlockingLoaderState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? activeCount = null,}) {
  return _then(BlockingLoaderState(
activeCount: null == activeCount ? _self.activeCount : activeCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [BlockingLoaderState].
extension BlockingLoaderStatePatterns on BlockingLoaderState {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BlockingLoaderState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BlockingLoaderState() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BlockingLoaderState value)  $default,){
final _that = this;
switch (_that) {
case _BlockingLoaderState():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BlockingLoaderState value)?  $default,){
final _that = this;
switch (_that) {
case _BlockingLoaderState() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int activeCount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BlockingLoaderState() when $default != null:
return $default(_that.activeCount);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int activeCount)  $default,) {final _that = this;
switch (_that) {
case _BlockingLoaderState():
return $default(_that.activeCount);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int activeCount)?  $default,) {final _that = this;
switch (_that) {
case _BlockingLoaderState() when $default != null:
return $default(_that.activeCount);case _:
  return null;

}
}

}

/// @nodoc


class _BlockingLoaderState extends BlockingLoaderState {
  const _BlockingLoaderState({this.activeCount = 0}): super._();
  

@override@JsonKey() final  int activeCount;

/// Create a copy of BlockingLoaderState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BlockingLoaderStateCopyWith<_BlockingLoaderState> get copyWith => __$BlockingLoaderStateCopyWithImpl<_BlockingLoaderState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BlockingLoaderState&&(identical(other.activeCount, activeCount) || other.activeCount == activeCount));
}


@override
int get hashCode {
    return Object.hash(runtimeType,activeCount);
}

@override
String toString() {
    return 'BlockingLoaderState(activeCount: $activeCount)';
}


}

/// @nodoc
abstract mixin class _$BlockingLoaderStateCopyWith<$Res> implements $BlockingLoaderStateCopyWith<$Res> {
  factory _$BlockingLoaderStateCopyWith(_BlockingLoaderState value, $Res Function(_BlockingLoaderState) _then) = __$BlockingLoaderStateCopyWithImpl;
@override @useResult
$Res call({
 int activeCount
});




}
/// @nodoc
class __$BlockingLoaderStateCopyWithImpl<$Res>
    implements _$BlockingLoaderStateCopyWith<$Res> {
  __$BlockingLoaderStateCopyWithImpl(this._self, this._then);

  final _BlockingLoaderState _self;
  final $Res Function(_BlockingLoaderState) _then;

/// Create a copy of BlockingLoaderState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? activeCount = null,}) {
  return _then(_BlockingLoaderState(
activeCount: null == activeCount ? _self.activeCount : activeCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
