// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'payment_method_spec.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$PaymentMethodSpec {

/// Código canônico do meio de pagamento.
 String get code;/// Rótulo padrão de fallback.
@JsonKey(name: 'fallback_label') String get fallbackLabel;/// Chave i18n (.arb) do rótulo localizado.
@JsonKey(name: 'label_key') String get labelKey;
/// Create a copy of PaymentMethodSpec
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PaymentMethodSpecCopyWith<PaymentMethodSpec> get copyWith => _$PaymentMethodSpecCopyWithImpl<PaymentMethodSpec>(this as PaymentMethodSpec, _$identity);

  /// Serializes this PaymentMethodSpec to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PaymentMethodSpec&&(identical(other.code, code) || other.code == code)&&(identical(other.fallbackLabel, fallbackLabel) || other.fallbackLabel == fallbackLabel)&&(identical(other.labelKey, labelKey) || other.labelKey == labelKey));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,code,fallbackLabel,labelKey);

@override
String toString() {
  return 'PaymentMethodSpec(code: $code, fallbackLabel: $fallbackLabel, labelKey: $labelKey)';
}


}

/// @nodoc
abstract mixin class $PaymentMethodSpecCopyWith<$Res>  {
  factory $PaymentMethodSpecCopyWith(PaymentMethodSpec value, $Res Function(PaymentMethodSpec) _then) = _$PaymentMethodSpecCopyWithImpl;
@useResult
$Res call({
 String code,@JsonKey(name: 'fallback_label') String fallbackLabel,@JsonKey(name: 'label_key') String labelKey
});




}
/// @nodoc
class _$PaymentMethodSpecCopyWithImpl<$Res>
    implements $PaymentMethodSpecCopyWith<$Res> {
  _$PaymentMethodSpecCopyWithImpl(this._self, this._then);

  final PaymentMethodSpec _self;
  final $Res Function(PaymentMethodSpec) _then;

/// Create a copy of PaymentMethodSpec
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? code = null,Object? fallbackLabel = null,Object? labelKey = null,}) {
  return _then(_self.copyWith(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,fallbackLabel: null == fallbackLabel ? _self.fallbackLabel : fallbackLabel // ignore: cast_nullable_to_non_nullable
as String,labelKey: null == labelKey ? _self.labelKey : labelKey // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [PaymentMethodSpec].
extension PaymentMethodSpecPatterns on PaymentMethodSpec {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PaymentMethodSpec value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PaymentMethodSpec() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PaymentMethodSpec value)  $default,){
final _that = this;
switch (_that) {
case _PaymentMethodSpec():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PaymentMethodSpec value)?  $default,){
final _that = this;
switch (_that) {
case _PaymentMethodSpec() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String code, @JsonKey(name: 'fallback_label')  String fallbackLabel, @JsonKey(name: 'label_key')  String labelKey)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PaymentMethodSpec() when $default != null:
return $default(_that.code,_that.fallbackLabel,_that.labelKey);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String code, @JsonKey(name: 'fallback_label')  String fallbackLabel, @JsonKey(name: 'label_key')  String labelKey)  $default,) {final _that = this;
switch (_that) {
case _PaymentMethodSpec():
return $default(_that.code,_that.fallbackLabel,_that.labelKey);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String code, @JsonKey(name: 'fallback_label')  String fallbackLabel, @JsonKey(name: 'label_key')  String labelKey)?  $default,) {final _that = this;
switch (_that) {
case _PaymentMethodSpec() when $default != null:
return $default(_that.code,_that.fallbackLabel,_that.labelKey);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PaymentMethodSpec implements PaymentMethodSpec {
  const _PaymentMethodSpec({required this.code, @JsonKey(name: 'fallback_label') required this.fallbackLabel, @JsonKey(name: 'label_key') required this.labelKey});
  factory _PaymentMethodSpec.fromJson(Map<String, dynamic> json) => _$PaymentMethodSpecFromJson(json);

/// Código canônico do meio de pagamento.
@override final  String code;
/// Rótulo padrão de fallback.
@override@JsonKey(name: 'fallback_label') final  String fallbackLabel;
/// Chave i18n (.arb) do rótulo localizado.
@override@JsonKey(name: 'label_key') final  String labelKey;

/// Create a copy of PaymentMethodSpec
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PaymentMethodSpecCopyWith<_PaymentMethodSpec> get copyWith => __$PaymentMethodSpecCopyWithImpl<_PaymentMethodSpec>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PaymentMethodSpecToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PaymentMethodSpec&&(identical(other.code, code) || other.code == code)&&(identical(other.fallbackLabel, fallbackLabel) || other.fallbackLabel == fallbackLabel)&&(identical(other.labelKey, labelKey) || other.labelKey == labelKey));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,code,fallbackLabel,labelKey);

@override
String toString() {
  return 'PaymentMethodSpec(code: $code, fallbackLabel: $fallbackLabel, labelKey: $labelKey)';
}


}

/// @nodoc
abstract mixin class _$PaymentMethodSpecCopyWith<$Res> implements $PaymentMethodSpecCopyWith<$Res> {
  factory _$PaymentMethodSpecCopyWith(_PaymentMethodSpec value, $Res Function(_PaymentMethodSpec) _then) = __$PaymentMethodSpecCopyWithImpl;
@override @useResult
$Res call({
 String code,@JsonKey(name: 'fallback_label') String fallbackLabel,@JsonKey(name: 'label_key') String labelKey
});




}
/// @nodoc
class __$PaymentMethodSpecCopyWithImpl<$Res>
    implements _$PaymentMethodSpecCopyWith<$Res> {
  __$PaymentMethodSpecCopyWithImpl(this._self, this._then);

  final _PaymentMethodSpec _self;
  final $Res Function(_PaymentMethodSpec) _then;

/// Create a copy of PaymentMethodSpec
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? code = null,Object? fallbackLabel = null,Object? labelKey = null,}) {
  return _then(_PaymentMethodSpec(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,fallbackLabel: null == fallbackLabel ? _self.fallbackLabel : fallbackLabel // ignore: cast_nullable_to_non_nullable
as String,labelKey: null == labelKey ? _self.labelKey : labelKey // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
