// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'no_network_cubit.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$NoNetworkState {

 ConnectionStatus get status;
/// Create a copy of NoNetworkState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NoNetworkStateCopyWith<NoNetworkState> get copyWith => _$NoNetworkStateCopyWithImpl<NoNetworkState>(this as NoNetworkState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as NoNetworkState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is NoNetworkState&&(identical(other.status, _this.status) || other.status == _this.status));
}


@override
int get hashCode {
  final _this = this as NoNetworkState;
  return Object.hash(runtimeType,_this.status);
}

@override
String toString() {
  final _this = this as NoNetworkState;
  return 'NoNetworkState(status: ${_this.status})';
}


}

/// @nodoc
abstract mixin class $NoNetworkStateCopyWith<$Res>  {
  factory $NoNetworkStateCopyWith(NoNetworkState value, $Res Function(NoNetworkState) _then) = _$NoNetworkStateCopyWithImpl;
@useResult
$Res call({
 ConnectionStatus status
});




}
/// @nodoc
class _$NoNetworkStateCopyWithImpl<$Res>
    implements $NoNetworkStateCopyWith<$Res> {
  _$NoNetworkStateCopyWithImpl(this._self, this._then);

  final NoNetworkState _self;
  final $Res Function(NoNetworkState) _then;

/// Create a copy of NoNetworkState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,}) {
  return _then(NoNetworkState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ConnectionStatus,
  ));
}

}


/// Adds pattern-matching-related methods to [NoNetworkState].
extension NoNetworkStatePatterns on NoNetworkState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _NoNetworkState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _NoNetworkState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _NoNetworkState value)  $default,){
final _that = this;
switch (_that) {
case _NoNetworkState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _NoNetworkState value)?  $default,){
final _that = this;
switch (_that) {
case _NoNetworkState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ConnectionStatus status)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _NoNetworkState() when $default != null:
return $default(_that.status);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ConnectionStatus status)  $default,) {final _that = this;
switch (_that) {
case _NoNetworkState():
return $default(_that.status);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ConnectionStatus status)?  $default,) {final _that = this;
switch (_that) {
case _NoNetworkState() when $default != null:
return $default(_that.status);case _:
  return null;

}
}

}

/// @nodoc


class _NoNetworkState extends NoNetworkState {
  const _NoNetworkState({this.status = ConnectionStatus.online}): super._();
  

@override@JsonKey() final  ConnectionStatus status;

/// Create a copy of NoNetworkState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$NoNetworkStateCopyWith<_NoNetworkState> get copyWith => __$NoNetworkStateCopyWithImpl<_NoNetworkState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _NoNetworkState&&(identical(other.status, status) || other.status == status));
}


@override
int get hashCode {
    return Object.hash(runtimeType,status);
}

@override
String toString() {
    return 'NoNetworkState(status: $status)';
}


}

/// @nodoc
abstract mixin class _$NoNetworkStateCopyWith<$Res> implements $NoNetworkStateCopyWith<$Res> {
  factory _$NoNetworkStateCopyWith(_NoNetworkState value, $Res Function(_NoNetworkState) _then) = __$NoNetworkStateCopyWithImpl;
@override @useResult
$Res call({
 ConnectionStatus status
});




}
/// @nodoc
class __$NoNetworkStateCopyWithImpl<$Res>
    implements _$NoNetworkStateCopyWith<$Res> {
  __$NoNetworkStateCopyWithImpl(this._self, this._then);

  final _NoNetworkState _self;
  final $Res Function(_NoNetworkState) _then;

/// Create a copy of NoNetworkState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,}) {
  return _then(_NoNetworkState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ConnectionStatus,
  ));
}


}

// dart format on
