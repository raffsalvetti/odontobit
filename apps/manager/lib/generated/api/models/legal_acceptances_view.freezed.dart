// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'legal_acceptances_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$LegalAcceptancesView {

/// Documentos legais vigentes exigidos pela plataforma.
@JsonKey(name: 'current_documents') List<LegalDocumentSpec> get currentDocuments;/// Histórico append-only de aceites legais registrados pelo tenant.
 List<LegalAcceptanceRecord> get history;/// Documentos vigentes ainda pendentes de aceite pelo tenant.
@JsonKey(name: 'pending_documents') List<LegalDocumentSpec> get pendingDocuments;/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@JsonKey(name: '\$schema') String? get schema;
/// Create a copy of LegalAcceptancesView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LegalAcceptancesViewCopyWith<LegalAcceptancesView> get copyWith => _$LegalAcceptancesViewCopyWithImpl<LegalAcceptancesView>(this as LegalAcceptancesView, _$identity);

  /// Serializes this LegalAcceptancesView to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LegalAcceptancesView&&const DeepCollectionEquality().equals(other.currentDocuments, currentDocuments)&&const DeepCollectionEquality().equals(other.history, history)&&const DeepCollectionEquality().equals(other.pendingDocuments, pendingDocuments)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(currentDocuments),const DeepCollectionEquality().hash(history),const DeepCollectionEquality().hash(pendingDocuments),schema);

@override
String toString() {
  return 'LegalAcceptancesView(currentDocuments: $currentDocuments, history: $history, pendingDocuments: $pendingDocuments, schema: $schema)';
}


}

/// @nodoc
abstract mixin class $LegalAcceptancesViewCopyWith<$Res>  {
  factory $LegalAcceptancesViewCopyWith(LegalAcceptancesView value, $Res Function(LegalAcceptancesView) _then) = _$LegalAcceptancesViewCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'current_documents') List<LegalDocumentSpec> currentDocuments, List<LegalAcceptanceRecord> history,@JsonKey(name: 'pending_documents') List<LegalDocumentSpec> pendingDocuments,@JsonKey(name: '\$schema') String? schema
});




}
/// @nodoc
class _$LegalAcceptancesViewCopyWithImpl<$Res>
    implements $LegalAcceptancesViewCopyWith<$Res> {
  _$LegalAcceptancesViewCopyWithImpl(this._self, this._then);

  final LegalAcceptancesView _self;
  final $Res Function(LegalAcceptancesView) _then;

/// Create a copy of LegalAcceptancesView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? currentDocuments = null,Object? history = null,Object? pendingDocuments = null,Object? schema = freezed,}) {
  return _then(_self.copyWith(
currentDocuments: null == currentDocuments ? _self.currentDocuments : currentDocuments // ignore: cast_nullable_to_non_nullable
as List<LegalDocumentSpec>,history: null == history ? _self.history : history // ignore: cast_nullable_to_non_nullable
as List<LegalAcceptanceRecord>,pendingDocuments: null == pendingDocuments ? _self.pendingDocuments : pendingDocuments // ignore: cast_nullable_to_non_nullable
as List<LegalDocumentSpec>,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [LegalAcceptancesView].
extension LegalAcceptancesViewPatterns on LegalAcceptancesView {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LegalAcceptancesView value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LegalAcceptancesView() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LegalAcceptancesView value)  $default,){
final _that = this;
switch (_that) {
case _LegalAcceptancesView():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LegalAcceptancesView value)?  $default,){
final _that = this;
switch (_that) {
case _LegalAcceptancesView() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'current_documents')  List<LegalDocumentSpec> currentDocuments,  List<LegalAcceptanceRecord> history, @JsonKey(name: 'pending_documents')  List<LegalDocumentSpec> pendingDocuments, @JsonKey(name: '\$schema')  String? schema)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LegalAcceptancesView() when $default != null:
return $default(_that.currentDocuments,_that.history,_that.pendingDocuments,_that.schema);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'current_documents')  List<LegalDocumentSpec> currentDocuments,  List<LegalAcceptanceRecord> history, @JsonKey(name: 'pending_documents')  List<LegalDocumentSpec> pendingDocuments, @JsonKey(name: '\$schema')  String? schema)  $default,) {final _that = this;
switch (_that) {
case _LegalAcceptancesView():
return $default(_that.currentDocuments,_that.history,_that.pendingDocuments,_that.schema);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'current_documents')  List<LegalDocumentSpec> currentDocuments,  List<LegalAcceptanceRecord> history, @JsonKey(name: 'pending_documents')  List<LegalDocumentSpec> pendingDocuments, @JsonKey(name: '\$schema')  String? schema)?  $default,) {final _that = this;
switch (_that) {
case _LegalAcceptancesView() when $default != null:
return $default(_that.currentDocuments,_that.history,_that.pendingDocuments,_that.schema);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _LegalAcceptancesView implements LegalAcceptancesView {
  const _LegalAcceptancesView({@JsonKey(name: 'current_documents') required final  List<LegalDocumentSpec> currentDocuments, required final  List<LegalAcceptanceRecord> history, @JsonKey(name: 'pending_documents') required final  List<LegalDocumentSpec> pendingDocuments, @JsonKey(name: '\$schema') this.schema}): _currentDocuments = currentDocuments,_history = history,_pendingDocuments = pendingDocuments;
  factory _LegalAcceptancesView.fromJson(Map<String, dynamic> json) => _$LegalAcceptancesViewFromJson(json);

/// Documentos legais vigentes exigidos pela plataforma.
 final  List<LegalDocumentSpec> _currentDocuments;
/// Documentos legais vigentes exigidos pela plataforma.
@override@JsonKey(name: 'current_documents') List<LegalDocumentSpec> get currentDocuments {
  if (_currentDocuments is EqualUnmodifiableListView) return _currentDocuments;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_currentDocuments);
}

/// Histórico append-only de aceites legais registrados pelo tenant.
 final  List<LegalAcceptanceRecord> _history;
/// Histórico append-only de aceites legais registrados pelo tenant.
@override List<LegalAcceptanceRecord> get history {
  if (_history is EqualUnmodifiableListView) return _history;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_history);
}

/// Documentos vigentes ainda pendentes de aceite pelo tenant.
 final  List<LegalDocumentSpec> _pendingDocuments;
/// Documentos vigentes ainda pendentes de aceite pelo tenant.
@override@JsonKey(name: 'pending_documents') List<LegalDocumentSpec> get pendingDocuments {
  if (_pendingDocuments is EqualUnmodifiableListView) return _pendingDocuments;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_pendingDocuments);
}

/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@override@JsonKey(name: '\$schema') final  String? schema;

/// Create a copy of LegalAcceptancesView
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LegalAcceptancesViewCopyWith<_LegalAcceptancesView> get copyWith => __$LegalAcceptancesViewCopyWithImpl<_LegalAcceptancesView>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$LegalAcceptancesViewToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _LegalAcceptancesView&&const DeepCollectionEquality().equals(other._currentDocuments, _currentDocuments)&&const DeepCollectionEquality().equals(other._history, _history)&&const DeepCollectionEquality().equals(other._pendingDocuments, _pendingDocuments)&&(identical(other.schema, schema) || other.schema == schema));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_currentDocuments),const DeepCollectionEquality().hash(_history),const DeepCollectionEquality().hash(_pendingDocuments),schema);

@override
String toString() {
  return 'LegalAcceptancesView(currentDocuments: $currentDocuments, history: $history, pendingDocuments: $pendingDocuments, schema: $schema)';
}


}

/// @nodoc
abstract mixin class _$LegalAcceptancesViewCopyWith<$Res> implements $LegalAcceptancesViewCopyWith<$Res> {
  factory _$LegalAcceptancesViewCopyWith(_LegalAcceptancesView value, $Res Function(_LegalAcceptancesView) _then) = __$LegalAcceptancesViewCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'current_documents') List<LegalDocumentSpec> currentDocuments, List<LegalAcceptanceRecord> history,@JsonKey(name: 'pending_documents') List<LegalDocumentSpec> pendingDocuments,@JsonKey(name: '\$schema') String? schema
});




}
/// @nodoc
class __$LegalAcceptancesViewCopyWithImpl<$Res>
    implements _$LegalAcceptancesViewCopyWith<$Res> {
  __$LegalAcceptancesViewCopyWithImpl(this._self, this._then);

  final _LegalAcceptancesView _self;
  final $Res Function(_LegalAcceptancesView) _then;

/// Create a copy of LegalAcceptancesView
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? currentDocuments = null,Object? history = null,Object? pendingDocuments = null,Object? schema = freezed,}) {
  return _then(_LegalAcceptancesView(
currentDocuments: null == currentDocuments ? _self._currentDocuments : currentDocuments // ignore: cast_nullable_to_non_nullable
as List<LegalDocumentSpec>,history: null == history ? _self._history : history // ignore: cast_nullable_to_non_nullable
as List<LegalAcceptanceRecord>,pendingDocuments: null == pendingDocuments ? _self._pendingDocuments : pendingDocuments // ignore: cast_nullable_to_non_nullable
as List<LegalDocumentSpec>,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
