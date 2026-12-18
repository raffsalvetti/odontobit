// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'update_clinic_localization_http_input_body.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$UpdateClinicLocalizationHttpInputBody {

/// Confirmação explícita de ciência do impacto da alternância regional (deve ser true).
@JsonKey(name: 'confirm_impact') bool get confirmImpact;/// Código de país ISO 3166-1 alpha-2 (ex.: BR, BO, US).
@JsonKey(name: 'country_code') String get countryCode;/// Código de moeda ISO 4217 (ex.: BRL, BOB, USD).
@JsonKey(name: 'currency_code') String get currencyCode;/// Tag de idioma/região BCP 47 (ex.: pt-BR, es-BO).
 String get locale;/// Fuso horário IANA (ex.: America/Sao_Paulo, America/La_Paz).
 String get timezone;/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@JsonKey(name: '\$schema') String? get schema;
/// Create a copy of UpdateClinicLocalizationHttpInputBody
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UpdateClinicLocalizationHttpInputBodyCopyWith<UpdateClinicLocalizationHttpInputBody> get copyWith => _$UpdateClinicLocalizationHttpInputBodyCopyWithImpl<UpdateClinicLocalizationHttpInputBody>(this as UpdateClinicLocalizationHttpInputBody, _$identity);

  /// Serializes this UpdateClinicLocalizationHttpInputBody to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UpdateClinicLocalizationHttpInputBody&&(identical(other.confirmImpact, confirmImpact) || other.confirmImpact == confirmImpact)&&(identical(other.countryCode, countryCode) || other.countryCode == countryCode)&&(identical(other.currencyCode, currencyCode) || other.currencyCode == currencyCode)&&(identical(other.locale, locale) || other.locale == locale)&&(identical(other.timezone, timezone) || other.timezone == timezone)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,confirmImpact,countryCode,currencyCode,locale,timezone,schema);

@override
String toString() {
  return 'UpdateClinicLocalizationHttpInputBody(confirmImpact: $confirmImpact, countryCode: $countryCode, currencyCode: $currencyCode, locale: $locale, timezone: $timezone, schema: $schema)';
}


}

/// @nodoc
abstract mixin class $UpdateClinicLocalizationHttpInputBodyCopyWith<$Res>  {
  factory $UpdateClinicLocalizationHttpInputBodyCopyWith(UpdateClinicLocalizationHttpInputBody value, $Res Function(UpdateClinicLocalizationHttpInputBody) _then) = _$UpdateClinicLocalizationHttpInputBodyCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'confirm_impact') bool confirmImpact,@JsonKey(name: 'country_code') String countryCode,@JsonKey(name: 'currency_code') String currencyCode, String locale, String timezone,@JsonKey(name: '\$schema') String? schema
});




}
/// @nodoc
class _$UpdateClinicLocalizationHttpInputBodyCopyWithImpl<$Res>
    implements $UpdateClinicLocalizationHttpInputBodyCopyWith<$Res> {
  _$UpdateClinicLocalizationHttpInputBodyCopyWithImpl(this._self, this._then);

  final UpdateClinicLocalizationHttpInputBody _self;
  final $Res Function(UpdateClinicLocalizationHttpInputBody) _then;

/// Create a copy of UpdateClinicLocalizationHttpInputBody
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? confirmImpact = null,Object? countryCode = null,Object? currencyCode = null,Object? locale = null,Object? timezone = null,Object? schema = freezed,}) {
  return _then(_self.copyWith(
confirmImpact: null == confirmImpact ? _self.confirmImpact : confirmImpact // ignore: cast_nullable_to_non_nullable
as bool,countryCode: null == countryCode ? _self.countryCode : countryCode // ignore: cast_nullable_to_non_nullable
as String,currencyCode: null == currencyCode ? _self.currencyCode : currencyCode // ignore: cast_nullable_to_non_nullable
as String,locale: null == locale ? _self.locale : locale // ignore: cast_nullable_to_non_nullable
as String,timezone: null == timezone ? _self.timezone : timezone // ignore: cast_nullable_to_non_nullable
as String,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [UpdateClinicLocalizationHttpInputBody].
extension UpdateClinicLocalizationHttpInputBodyPatterns on UpdateClinicLocalizationHttpInputBody {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UpdateClinicLocalizationHttpInputBody value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UpdateClinicLocalizationHttpInputBody() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UpdateClinicLocalizationHttpInputBody value)  $default,){
final _that = this;
switch (_that) {
case _UpdateClinicLocalizationHttpInputBody():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UpdateClinicLocalizationHttpInputBody value)?  $default,){
final _that = this;
switch (_that) {
case _UpdateClinicLocalizationHttpInputBody() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'confirm_impact')  bool confirmImpact, @JsonKey(name: 'country_code')  String countryCode, @JsonKey(name: 'currency_code')  String currencyCode,  String locale,  String timezone, @JsonKey(name: '\$schema')  String? schema)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UpdateClinicLocalizationHttpInputBody() when $default != null:
return $default(_that.confirmImpact,_that.countryCode,_that.currencyCode,_that.locale,_that.timezone,_that.schema);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'confirm_impact')  bool confirmImpact, @JsonKey(name: 'country_code')  String countryCode, @JsonKey(name: 'currency_code')  String currencyCode,  String locale,  String timezone, @JsonKey(name: '\$schema')  String? schema)  $default,) {final _that = this;
switch (_that) {
case _UpdateClinicLocalizationHttpInputBody():
return $default(_that.confirmImpact,_that.countryCode,_that.currencyCode,_that.locale,_that.timezone,_that.schema);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'confirm_impact')  bool confirmImpact, @JsonKey(name: 'country_code')  String countryCode, @JsonKey(name: 'currency_code')  String currencyCode,  String locale,  String timezone, @JsonKey(name: '\$schema')  String? schema)?  $default,) {final _that = this;
switch (_that) {
case _UpdateClinicLocalizationHttpInputBody() when $default != null:
return $default(_that.confirmImpact,_that.countryCode,_that.currencyCode,_that.locale,_that.timezone,_that.schema);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _UpdateClinicLocalizationHttpInputBody implements UpdateClinicLocalizationHttpInputBody {
  const _UpdateClinicLocalizationHttpInputBody({@JsonKey(name: 'confirm_impact') required this.confirmImpact, @JsonKey(name: 'country_code') required this.countryCode, @JsonKey(name: 'currency_code') required this.currencyCode, required this.locale, required this.timezone, @JsonKey(name: '\$schema') this.schema});
  factory _UpdateClinicLocalizationHttpInputBody.fromJson(Map<String, dynamic> json) => _$UpdateClinicLocalizationHttpInputBodyFromJson(json);

/// Confirmação explícita de ciência do impacto da alternância regional (deve ser true).
@override@JsonKey(name: 'confirm_impact') final  bool confirmImpact;
/// Código de país ISO 3166-1 alpha-2 (ex.: BR, BO, US).
@override@JsonKey(name: 'country_code') final  String countryCode;
/// Código de moeda ISO 4217 (ex.: BRL, BOB, USD).
@override@JsonKey(name: 'currency_code') final  String currencyCode;
/// Tag de idioma/região BCP 47 (ex.: pt-BR, es-BO).
@override final  String locale;
/// Fuso horário IANA (ex.: America/Sao_Paulo, America/La_Paz).
@override final  String timezone;
/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@override@JsonKey(name: '\$schema') final  String? schema;

/// Create a copy of UpdateClinicLocalizationHttpInputBody
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UpdateClinicLocalizationHttpInputBodyCopyWith<_UpdateClinicLocalizationHttpInputBody> get copyWith => __$UpdateClinicLocalizationHttpInputBodyCopyWithImpl<_UpdateClinicLocalizationHttpInputBody>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$UpdateClinicLocalizationHttpInputBodyToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _UpdateClinicLocalizationHttpInputBody&&(identical(other.confirmImpact, confirmImpact) || other.confirmImpact == confirmImpact)&&(identical(other.countryCode, countryCode) || other.countryCode == countryCode)&&(identical(other.currencyCode, currencyCode) || other.currencyCode == currencyCode)&&(identical(other.locale, locale) || other.locale == locale)&&(identical(other.timezone, timezone) || other.timezone == timezone)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,confirmImpact,countryCode,currencyCode,locale,timezone,schema);

@override
String toString() {
  return 'UpdateClinicLocalizationHttpInputBody(confirmImpact: $confirmImpact, countryCode: $countryCode, currencyCode: $currencyCode, locale: $locale, timezone: $timezone, schema: $schema)';
}


}

/// @nodoc
abstract mixin class _$UpdateClinicLocalizationHttpInputBodyCopyWith<$Res> implements $UpdateClinicLocalizationHttpInputBodyCopyWith<$Res> {
  factory _$UpdateClinicLocalizationHttpInputBodyCopyWith(_UpdateClinicLocalizationHttpInputBody value, $Res Function(_UpdateClinicLocalizationHttpInputBody) _then) = __$UpdateClinicLocalizationHttpInputBodyCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'confirm_impact') bool confirmImpact,@JsonKey(name: 'country_code') String countryCode,@JsonKey(name: 'currency_code') String currencyCode, String locale, String timezone,@JsonKey(name: '\$schema') String? schema
});




}
/// @nodoc
class __$UpdateClinicLocalizationHttpInputBodyCopyWithImpl<$Res>
    implements _$UpdateClinicLocalizationHttpInputBodyCopyWith<$Res> {
  __$UpdateClinicLocalizationHttpInputBodyCopyWithImpl(this._self, this._then);

  final _UpdateClinicLocalizationHttpInputBody _self;
  final $Res Function(_UpdateClinicLocalizationHttpInputBody) _then;

/// Create a copy of UpdateClinicLocalizationHttpInputBody
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? confirmImpact = null,Object? countryCode = null,Object? currencyCode = null,Object? locale = null,Object? timezone = null,Object? schema = freezed,}) {
  return _then(_UpdateClinicLocalizationHttpInputBody(
confirmImpact: null == confirmImpact ? _self.confirmImpact : confirmImpact // ignore: cast_nullable_to_non_nullable
as bool,countryCode: null == countryCode ? _self.countryCode : countryCode // ignore: cast_nullable_to_non_nullable
as String,currencyCode: null == currencyCode ? _self.currencyCode : currencyCode // ignore: cast_nullable_to_non_nullable
as String,locale: null == locale ? _self.locale : locale // ignore: cast_nullable_to_non_nullable
as String,timezone: null == timezone ? _self.timezone : timezone // ignore: cast_nullable_to_non_nullable
as String,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
