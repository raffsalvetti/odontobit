// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'select_option_spec.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SelectOptionSpec {

/// Rótulo padrão de fallback.
@JsonKey(name: 'fallback_label') String get fallbackLabel;/// Chave i18n (.arb) do rótulo localizado.
@JsonKey(name: 'label_key') String get labelKey;/// Valor canônico persistido no backend.
 String get value;
/// Create a copy of SelectOptionSpec
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SelectOptionSpecCopyWith<SelectOptionSpec> get copyWith => _$SelectOptionSpecCopyWithImpl<SelectOptionSpec>(this as SelectOptionSpec, _$identity);

  /// Serializes this SelectOptionSpec to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SelectOptionSpec&&(identical(other.fallbackLabel, fallbackLabel) || other.fallbackLabel == fallbackLabel)&&(identical(other.labelKey, labelKey) || other.labelKey == labelKey)&&(identical(other.value, value) || other.value == value));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,fallbackLabel,labelKey,value);

@override
String toString() {
  return 'SelectOptionSpec(fallbackLabel: $fallbackLabel, labelKey: $labelKey, value: $value)';
}


}

/// @nodoc
abstract mixin class $SelectOptionSpecCopyWith<$Res>  {
  factory $SelectOptionSpecCopyWith(SelectOptionSpec value, $Res Function(SelectOptionSpec) _then) = _$SelectOptionSpecCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'fallback_label') String fallbackLabel,@JsonKey(name: 'label_key') String labelKey, String value
});




}
/// @nodoc
class _$SelectOptionSpecCopyWithImpl<$Res>
    implements $SelectOptionSpecCopyWith<$Res> {
  _$SelectOptionSpecCopyWithImpl(this._self, this._then);

  final SelectOptionSpec _self;
  final $Res Function(SelectOptionSpec) _then;

/// Create a copy of SelectOptionSpec
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? fallbackLabel = null,Object? labelKey = null,Object? value = null,}) {
  return _then(_self.copyWith(
fallbackLabel: null == fallbackLabel ? _self.fallbackLabel : fallbackLabel // ignore: cast_nullable_to_non_nullable
as String,labelKey: null == labelKey ? _self.labelKey : labelKey // ignore: cast_nullable_to_non_nullable
as String,value: null == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [SelectOptionSpec].
extension SelectOptionSpecPatterns on SelectOptionSpec {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SelectOptionSpec value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SelectOptionSpec() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SelectOptionSpec value)  $default,){
final _that = this;
switch (_that) {
case _SelectOptionSpec():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SelectOptionSpec value)?  $default,){
final _that = this;
switch (_that) {
case _SelectOptionSpec() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'fallback_label')  String fallbackLabel, @JsonKey(name: 'label_key')  String labelKey,  String value)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SelectOptionSpec() when $default != null:
return $default(_that.fallbackLabel,_that.labelKey,_that.value);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'fallback_label')  String fallbackLabel, @JsonKey(name: 'label_key')  String labelKey,  String value)  $default,) {final _that = this;
switch (_that) {
case _SelectOptionSpec():
return $default(_that.fallbackLabel,_that.labelKey,_that.value);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'fallback_label')  String fallbackLabel, @JsonKey(name: 'label_key')  String labelKey,  String value)?  $default,) {final _that = this;
switch (_that) {
case _SelectOptionSpec() when $default != null:
return $default(_that.fallbackLabel,_that.labelKey,_that.value);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SelectOptionSpec implements SelectOptionSpec {
  const _SelectOptionSpec({@JsonKey(name: 'fallback_label') required this.fallbackLabel, @JsonKey(name: 'label_key') required this.labelKey, required this.value});
  factory _SelectOptionSpec.fromJson(Map<String, dynamic> json) => _$SelectOptionSpecFromJson(json);

/// Rótulo padrão de fallback.
@override@JsonKey(name: 'fallback_label') final  String fallbackLabel;
/// Chave i18n (.arb) do rótulo localizado.
@override@JsonKey(name: 'label_key') final  String labelKey;
/// Valor canônico persistido no backend.
@override final  String value;

/// Create a copy of SelectOptionSpec
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SelectOptionSpecCopyWith<_SelectOptionSpec> get copyWith => __$SelectOptionSpecCopyWithImpl<_SelectOptionSpec>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SelectOptionSpecToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SelectOptionSpec&&(identical(other.fallbackLabel, fallbackLabel) || other.fallbackLabel == fallbackLabel)&&(identical(other.labelKey, labelKey) || other.labelKey == labelKey)&&(identical(other.value, value) || other.value == value));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,fallbackLabel,labelKey,value);

@override
String toString() {
  return 'SelectOptionSpec(fallbackLabel: $fallbackLabel, labelKey: $labelKey, value: $value)';
}


}

/// @nodoc
abstract mixin class _$SelectOptionSpecCopyWith<$Res> implements $SelectOptionSpecCopyWith<$Res> {
  factory _$SelectOptionSpecCopyWith(_SelectOptionSpec value, $Res Function(_SelectOptionSpec) _then) = __$SelectOptionSpecCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'fallback_label') String fallbackLabel,@JsonKey(name: 'label_key') String labelKey, String value
});




}
/// @nodoc
class __$SelectOptionSpecCopyWithImpl<$Res>
    implements _$SelectOptionSpecCopyWith<$Res> {
  __$SelectOptionSpecCopyWithImpl(this._self, this._then);

  final _SelectOptionSpec _self;
  final $Res Function(_SelectOptionSpec) _then;

/// Create a copy of SelectOptionSpec
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? fallbackLabel = null,Object? labelKey = null,Object? value = null,}) {
  return _then(_SelectOptionSpec(
fallbackLabel: null == fallbackLabel ? _self.fallbackLabel : fallbackLabel // ignore: cast_nullable_to_non_nullable
as String,labelKey: null == labelKey ? _self.labelKey : labelKey // ignore: cast_nullable_to_non_nullable
as String,value: null == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
