// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'record_legal_acceptances_http_input_body.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$RecordLegalAcceptancesHttpInputBody {

/// Lista de documentos legais vigentes aceitos pelo Administrador da Clínica.
 List<AcceptLegalDocumentInput>? get documents;/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@JsonKey(name: '\$schema') String? get schema;
/// Create a copy of RecordLegalAcceptancesHttpInputBody
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RecordLegalAcceptancesHttpInputBodyCopyWith<RecordLegalAcceptancesHttpInputBody> get copyWith => _$RecordLegalAcceptancesHttpInputBodyCopyWithImpl<RecordLegalAcceptancesHttpInputBody>(this as RecordLegalAcceptancesHttpInputBody, _$identity);

  /// Serializes this RecordLegalAcceptancesHttpInputBody to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RecordLegalAcceptancesHttpInputBody&&const DeepCollectionEquality().equals(other.documents, documents)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(documents),schema);

@override
String toString() {
  return 'RecordLegalAcceptancesHttpInputBody(documents: $documents, schema: $schema)';
}


}

/// @nodoc
abstract mixin class $RecordLegalAcceptancesHttpInputBodyCopyWith<$Res>  {
  factory $RecordLegalAcceptancesHttpInputBodyCopyWith(RecordLegalAcceptancesHttpInputBody value, $Res Function(RecordLegalAcceptancesHttpInputBody) _then) = _$RecordLegalAcceptancesHttpInputBodyCopyWithImpl;
@useResult
$Res call({
 List<AcceptLegalDocumentInput>? documents,@JsonKey(name: '\$schema') String? schema
});




}
/// @nodoc
class _$RecordLegalAcceptancesHttpInputBodyCopyWithImpl<$Res>
    implements $RecordLegalAcceptancesHttpInputBodyCopyWith<$Res> {
  _$RecordLegalAcceptancesHttpInputBodyCopyWithImpl(this._self, this._then);

  final RecordLegalAcceptancesHttpInputBody _self;
  final $Res Function(RecordLegalAcceptancesHttpInputBody) _then;

/// Create a copy of RecordLegalAcceptancesHttpInputBody
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? documents = freezed,Object? schema = freezed,}) {
  return _then(_self.copyWith(
documents: freezed == documents ? _self.documents : documents // ignore: cast_nullable_to_non_nullable
as List<AcceptLegalDocumentInput>?,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [RecordLegalAcceptancesHttpInputBody].
extension RecordLegalAcceptancesHttpInputBodyPatterns on RecordLegalAcceptancesHttpInputBody {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RecordLegalAcceptancesHttpInputBody value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RecordLegalAcceptancesHttpInputBody() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RecordLegalAcceptancesHttpInputBody value)  $default,){
final _that = this;
switch (_that) {
case _RecordLegalAcceptancesHttpInputBody():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RecordLegalAcceptancesHttpInputBody value)?  $default,){
final _that = this;
switch (_that) {
case _RecordLegalAcceptancesHttpInputBody() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<AcceptLegalDocumentInput>? documents, @JsonKey(name: '\$schema')  String? schema)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RecordLegalAcceptancesHttpInputBody() when $default != null:
return $default(_that.documents,_that.schema);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<AcceptLegalDocumentInput>? documents, @JsonKey(name: '\$schema')  String? schema)  $default,) {final _that = this;
switch (_that) {
case _RecordLegalAcceptancesHttpInputBody():
return $default(_that.documents,_that.schema);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<AcceptLegalDocumentInput>? documents, @JsonKey(name: '\$schema')  String? schema)?  $default,) {final _that = this;
switch (_that) {
case _RecordLegalAcceptancesHttpInputBody() when $default != null:
return $default(_that.documents,_that.schema);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RecordLegalAcceptancesHttpInputBody implements RecordLegalAcceptancesHttpInputBody {
  const _RecordLegalAcceptancesHttpInputBody({required final  List<AcceptLegalDocumentInput>? documents, @JsonKey(name: '\$schema') this.schema}): _documents = documents;
  factory _RecordLegalAcceptancesHttpInputBody.fromJson(Map<String, dynamic> json) => _$RecordLegalAcceptancesHttpInputBodyFromJson(json);

/// Lista de documentos legais vigentes aceitos pelo Administrador da Clínica.
 final  List<AcceptLegalDocumentInput>? _documents;
/// Lista de documentos legais vigentes aceitos pelo Administrador da Clínica.
@override List<AcceptLegalDocumentInput>? get documents {
  final value = _documents;
  if (value == null) return null;
  if (_documents is EqualUnmodifiableListView) return _documents;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@override@JsonKey(name: '\$schema') final  String? schema;

/// Create a copy of RecordLegalAcceptancesHttpInputBody
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RecordLegalAcceptancesHttpInputBodyCopyWith<_RecordLegalAcceptancesHttpInputBody> get copyWith => __$RecordLegalAcceptancesHttpInputBodyCopyWithImpl<_RecordLegalAcceptancesHttpInputBody>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RecordLegalAcceptancesHttpInputBodyToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _RecordLegalAcceptancesHttpInputBody&&const DeepCollectionEquality().equals(other._documents, _documents)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_documents),schema);

@override
String toString() {
  return 'RecordLegalAcceptancesHttpInputBody(documents: $documents, schema: $schema)';
}


}

/// @nodoc
abstract mixin class _$RecordLegalAcceptancesHttpInputBodyCopyWith<$Res> implements $RecordLegalAcceptancesHttpInputBodyCopyWith<$Res> {
  factory _$RecordLegalAcceptancesHttpInputBodyCopyWith(_RecordLegalAcceptancesHttpInputBody value, $Res Function(_RecordLegalAcceptancesHttpInputBody) _then) = __$RecordLegalAcceptancesHttpInputBodyCopyWithImpl;
@override @useResult
$Res call({
 List<AcceptLegalDocumentInput>? documents,@JsonKey(name: '\$schema') String? schema
});




}
/// @nodoc
class __$RecordLegalAcceptancesHttpInputBodyCopyWithImpl<$Res>
    implements _$RecordLegalAcceptancesHttpInputBodyCopyWith<$Res> {
  __$RecordLegalAcceptancesHttpInputBodyCopyWithImpl(this._self, this._then);

  final _RecordLegalAcceptancesHttpInputBody _self;
  final $Res Function(_RecordLegalAcceptancesHttpInputBody) _then;

/// Create a copy of RecordLegalAcceptancesHttpInputBody
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? documents = freezed,Object? schema = freezed,}) {
  return _then(_RecordLegalAcceptancesHttpInputBody(
documents: freezed == documents ? _self._documents : documents // ignore: cast_nullable_to_non_nullable
as List<AcceptLegalDocumentInput>?,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
