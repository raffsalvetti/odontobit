// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'record_legal_acceptances_result.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$RecordLegalAcceptancesResult {

/// Registros append-only gravados nesta solicitação.
 List<LegalAcceptanceRecord> get accepted;/// Documentos legais ainda pendentes após esta operação.
@JsonKey(name: 'pending_documents') List<LegalDocumentSpec> get pendingDocuments;/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@JsonKey(name: '\$schema') String? get schema;
/// Create a copy of RecordLegalAcceptancesResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RecordLegalAcceptancesResultCopyWith<RecordLegalAcceptancesResult> get copyWith => _$RecordLegalAcceptancesResultCopyWithImpl<RecordLegalAcceptancesResult>(this as RecordLegalAcceptancesResult, _$identity);

  /// Serializes this RecordLegalAcceptancesResult to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RecordLegalAcceptancesResult&&const DeepCollectionEquality().equals(other.accepted, accepted)&&const DeepCollectionEquality().equals(other.pendingDocuments, pendingDocuments)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(accepted),const DeepCollectionEquality().hash(pendingDocuments),schema);

@override
String toString() {
  return 'RecordLegalAcceptancesResult(accepted: $accepted, pendingDocuments: $pendingDocuments, schema: $schema)';
}


}

/// @nodoc
abstract mixin class $RecordLegalAcceptancesResultCopyWith<$Res>  {
  factory $RecordLegalAcceptancesResultCopyWith(RecordLegalAcceptancesResult value, $Res Function(RecordLegalAcceptancesResult) _then) = _$RecordLegalAcceptancesResultCopyWithImpl;
@useResult
$Res call({
 List<LegalAcceptanceRecord> accepted,@JsonKey(name: 'pending_documents') List<LegalDocumentSpec> pendingDocuments,@JsonKey(name: '\$schema') String? schema
});




}
/// @nodoc
class _$RecordLegalAcceptancesResultCopyWithImpl<$Res>
    implements $RecordLegalAcceptancesResultCopyWith<$Res> {
  _$RecordLegalAcceptancesResultCopyWithImpl(this._self, this._then);

  final RecordLegalAcceptancesResult _self;
  final $Res Function(RecordLegalAcceptancesResult) _then;

/// Create a copy of RecordLegalAcceptancesResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? accepted = null,Object? pendingDocuments = null,Object? schema = freezed,}) {
  return _then(_self.copyWith(
accepted: null == accepted ? _self.accepted : accepted // ignore: cast_nullable_to_non_nullable
as List<LegalAcceptanceRecord>,pendingDocuments: null == pendingDocuments ? _self.pendingDocuments : pendingDocuments // ignore: cast_nullable_to_non_nullable
as List<LegalDocumentSpec>,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [RecordLegalAcceptancesResult].
extension RecordLegalAcceptancesResultPatterns on RecordLegalAcceptancesResult {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RecordLegalAcceptancesResult value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RecordLegalAcceptancesResult() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RecordLegalAcceptancesResult value)  $default,){
final _that = this;
switch (_that) {
case _RecordLegalAcceptancesResult():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RecordLegalAcceptancesResult value)?  $default,){
final _that = this;
switch (_that) {
case _RecordLegalAcceptancesResult() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<LegalAcceptanceRecord> accepted, @JsonKey(name: 'pending_documents')  List<LegalDocumentSpec> pendingDocuments, @JsonKey(name: '\$schema')  String? schema)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RecordLegalAcceptancesResult() when $default != null:
return $default(_that.accepted,_that.pendingDocuments,_that.schema);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<LegalAcceptanceRecord> accepted, @JsonKey(name: 'pending_documents')  List<LegalDocumentSpec> pendingDocuments, @JsonKey(name: '\$schema')  String? schema)  $default,) {final _that = this;
switch (_that) {
case _RecordLegalAcceptancesResult():
return $default(_that.accepted,_that.pendingDocuments,_that.schema);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<LegalAcceptanceRecord> accepted, @JsonKey(name: 'pending_documents')  List<LegalDocumentSpec> pendingDocuments, @JsonKey(name: '\$schema')  String? schema)?  $default,) {final _that = this;
switch (_that) {
case _RecordLegalAcceptancesResult() when $default != null:
return $default(_that.accepted,_that.pendingDocuments,_that.schema);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RecordLegalAcceptancesResult implements RecordLegalAcceptancesResult {
  const _RecordLegalAcceptancesResult({required final  List<LegalAcceptanceRecord> accepted, @JsonKey(name: 'pending_documents') required final  List<LegalDocumentSpec> pendingDocuments, @JsonKey(name: '\$schema') this.schema}): _accepted = accepted,_pendingDocuments = pendingDocuments;
  factory _RecordLegalAcceptancesResult.fromJson(Map<String, dynamic> json) => _$RecordLegalAcceptancesResultFromJson(json);

/// Registros append-only gravados nesta solicitação.
 final  List<LegalAcceptanceRecord> _accepted;
/// Registros append-only gravados nesta solicitação.
@override List<LegalAcceptanceRecord> get accepted {
  if (_accepted is EqualUnmodifiableListView) return _accepted;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_accepted);
}

/// Documentos legais ainda pendentes após esta operação.
 final  List<LegalDocumentSpec> _pendingDocuments;
/// Documentos legais ainda pendentes após esta operação.
@override@JsonKey(name: 'pending_documents') List<LegalDocumentSpec> get pendingDocuments {
  if (_pendingDocuments is EqualUnmodifiableListView) return _pendingDocuments;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_pendingDocuments);
}

/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@override@JsonKey(name: '\$schema') final  String? schema;

/// Create a copy of RecordLegalAcceptancesResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RecordLegalAcceptancesResultCopyWith<_RecordLegalAcceptancesResult> get copyWith => __$RecordLegalAcceptancesResultCopyWithImpl<_RecordLegalAcceptancesResult>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RecordLegalAcceptancesResultToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _RecordLegalAcceptancesResult&&const DeepCollectionEquality().equals(other._accepted, _accepted)&&const DeepCollectionEquality().equals(other._pendingDocuments, _pendingDocuments)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_accepted),const DeepCollectionEquality().hash(_pendingDocuments),schema);

@override
String toString() {
  return 'RecordLegalAcceptancesResult(accepted: $accepted, pendingDocuments: $pendingDocuments, schema: $schema)';
}


}

/// @nodoc
abstract mixin class _$RecordLegalAcceptancesResultCopyWith<$Res> implements $RecordLegalAcceptancesResultCopyWith<$Res> {
  factory _$RecordLegalAcceptancesResultCopyWith(_RecordLegalAcceptancesResult value, $Res Function(_RecordLegalAcceptancesResult) _then) = __$RecordLegalAcceptancesResultCopyWithImpl;
@override @useResult
$Res call({
 List<LegalAcceptanceRecord> accepted,@JsonKey(name: 'pending_documents') List<LegalDocumentSpec> pendingDocuments,@JsonKey(name: '\$schema') String? schema
});




}
/// @nodoc
class __$RecordLegalAcceptancesResultCopyWithImpl<$Res>
    implements _$RecordLegalAcceptancesResultCopyWith<$Res> {
  __$RecordLegalAcceptancesResultCopyWithImpl(this._self, this._then);

  final _RecordLegalAcceptancesResult _self;
  final $Res Function(_RecordLegalAcceptancesResult) _then;

/// Create a copy of RecordLegalAcceptancesResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? accepted = null,Object? pendingDocuments = null,Object? schema = freezed,}) {
  return _then(_RecordLegalAcceptancesResult(
accepted: null == accepted ? _self._accepted : accepted // ignore: cast_nullable_to_non_nullable
as List<LegalAcceptanceRecord>,pendingDocuments: null == pendingDocuments ? _self._pendingDocuments : pendingDocuments // ignore: cast_nullable_to_non_nullable
as List<LegalDocumentSpec>,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
