// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'public_localization_countries_response_body.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$PublicLocalizationCountriesResponseBody {

/// Lista tipada dos pacotes de localização disponíveis em memória.
 List<ClientLocalizationMetadata> get items;/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@JsonKey(name: '\$schema') String? get schema;
/// Create a copy of PublicLocalizationCountriesResponseBody
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PublicLocalizationCountriesResponseBodyCopyWith<PublicLocalizationCountriesResponseBody> get copyWith => _$PublicLocalizationCountriesResponseBodyCopyWithImpl<PublicLocalizationCountriesResponseBody>(this as PublicLocalizationCountriesResponseBody, _$identity);

  /// Serializes this PublicLocalizationCountriesResponseBody to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PublicLocalizationCountriesResponseBody&&const DeepCollectionEquality().equals(other.items, items)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(items),schema);

@override
String toString() {
  return 'PublicLocalizationCountriesResponseBody(items: $items, schema: $schema)';
}


}

/// @nodoc
abstract mixin class $PublicLocalizationCountriesResponseBodyCopyWith<$Res>  {
  factory $PublicLocalizationCountriesResponseBodyCopyWith(PublicLocalizationCountriesResponseBody value, $Res Function(PublicLocalizationCountriesResponseBody) _then) = _$PublicLocalizationCountriesResponseBodyCopyWithImpl;
@useResult
$Res call({
 List<ClientLocalizationMetadata> items,@JsonKey(name: '\$schema') String? schema
});




}
/// @nodoc
class _$PublicLocalizationCountriesResponseBodyCopyWithImpl<$Res>
    implements $PublicLocalizationCountriesResponseBodyCopyWith<$Res> {
  _$PublicLocalizationCountriesResponseBodyCopyWithImpl(this._self, this._then);

  final PublicLocalizationCountriesResponseBody _self;
  final $Res Function(PublicLocalizationCountriesResponseBody) _then;

/// Create a copy of PublicLocalizationCountriesResponseBody
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? items = null,Object? schema = freezed,}) {
  return _then(_self.copyWith(
items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<ClientLocalizationMetadata>,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [PublicLocalizationCountriesResponseBody].
extension PublicLocalizationCountriesResponseBodyPatterns on PublicLocalizationCountriesResponseBody {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PublicLocalizationCountriesResponseBody value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PublicLocalizationCountriesResponseBody() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PublicLocalizationCountriesResponseBody value)  $default,){
final _that = this;
switch (_that) {
case _PublicLocalizationCountriesResponseBody():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PublicLocalizationCountriesResponseBody value)?  $default,){
final _that = this;
switch (_that) {
case _PublicLocalizationCountriesResponseBody() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<ClientLocalizationMetadata> items, @JsonKey(name: '\$schema')  String? schema)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PublicLocalizationCountriesResponseBody() when $default != null:
return $default(_that.items,_that.schema);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<ClientLocalizationMetadata> items, @JsonKey(name: '\$schema')  String? schema)  $default,) {final _that = this;
switch (_that) {
case _PublicLocalizationCountriesResponseBody():
return $default(_that.items,_that.schema);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<ClientLocalizationMetadata> items, @JsonKey(name: '\$schema')  String? schema)?  $default,) {final _that = this;
switch (_that) {
case _PublicLocalizationCountriesResponseBody() when $default != null:
return $default(_that.items,_that.schema);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PublicLocalizationCountriesResponseBody implements PublicLocalizationCountriesResponseBody {
  const _PublicLocalizationCountriesResponseBody({required final  List<ClientLocalizationMetadata> items, @JsonKey(name: '\$schema') this.schema}): _items = items;
  factory _PublicLocalizationCountriesResponseBody.fromJson(Map<String, dynamic> json) => _$PublicLocalizationCountriesResponseBodyFromJson(json);

/// Lista tipada dos pacotes de localização disponíveis em memória.
 final  List<ClientLocalizationMetadata> _items;
/// Lista tipada dos pacotes de localização disponíveis em memória.
@override List<ClientLocalizationMetadata> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}

/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@override@JsonKey(name: '\$schema') final  String? schema;

/// Create a copy of PublicLocalizationCountriesResponseBody
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PublicLocalizationCountriesResponseBodyCopyWith<_PublicLocalizationCountriesResponseBody> get copyWith => __$PublicLocalizationCountriesResponseBodyCopyWithImpl<_PublicLocalizationCountriesResponseBody>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PublicLocalizationCountriesResponseBodyToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PublicLocalizationCountriesResponseBody&&const DeepCollectionEquality().equals(other._items, _items)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_items),schema);

@override
String toString() {
  return 'PublicLocalizationCountriesResponseBody(items: $items, schema: $schema)';
}


}

/// @nodoc
abstract mixin class _$PublicLocalizationCountriesResponseBodyCopyWith<$Res> implements $PublicLocalizationCountriesResponseBodyCopyWith<$Res> {
  factory _$PublicLocalizationCountriesResponseBodyCopyWith(_PublicLocalizationCountriesResponseBody value, $Res Function(_PublicLocalizationCountriesResponseBody) _then) = __$PublicLocalizationCountriesResponseBodyCopyWithImpl;
@override @useResult
$Res call({
 List<ClientLocalizationMetadata> items,@JsonKey(name: '\$schema') String? schema
});




}
/// @nodoc
class __$PublicLocalizationCountriesResponseBodyCopyWithImpl<$Res>
    implements _$PublicLocalizationCountriesResponseBodyCopyWith<$Res> {
  __$PublicLocalizationCountriesResponseBodyCopyWithImpl(this._self, this._then);

  final _PublicLocalizationCountriesResponseBody _self;
  final $Res Function(_PublicLocalizationCountriesResponseBody) _then;

/// Create a copy of PublicLocalizationCountriesResponseBody
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? items = null,Object? schema = freezed,}) {
  return _then(_PublicLocalizationCountriesResponseBody(
items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<ClientLocalizationMetadata>,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
