// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'legal_acceptance_record.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$LegalAcceptanceRecord {

/// Instante UTC em que o aceite foi registrado.
@JsonKey(name: 'accepted_at') DateTime get acceptedAt;/// UUID do Administrador que registrou o aceite.
@JsonKey(name: 'accepted_by_user_id') String get acceptedByUserId;/// Hash SHA-256 do documento legal aceito.
@JsonKey(name: 'document_sha256') String get documentSha256;/// Tipo do documento legal aceito.
@JsonKey(name: 'document_type') String get documentType;/// Versão do documento legal aceito.
@JsonKey(name: 'document_version') String get documentVersion;/// UUID do registro de aceite legal.
 String get id;/// Endereço IP de origem registrado no aceite.
@JsonKey(name: 'ip_address') String? get ipAddress;/// User-Agent do cliente registrado no aceite.
@JsonKey(name: 'user_agent') String? get userAgent;
/// Create a copy of LegalAcceptanceRecord
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LegalAcceptanceRecordCopyWith<LegalAcceptanceRecord> get copyWith => _$LegalAcceptanceRecordCopyWithImpl<LegalAcceptanceRecord>(this as LegalAcceptanceRecord, _$identity);

  /// Serializes this LegalAcceptanceRecord to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LegalAcceptanceRecord&&(identical(other.acceptedAt, acceptedAt) || other.acceptedAt == acceptedAt)&&(identical(other.acceptedByUserId, acceptedByUserId) || other.acceptedByUserId == acceptedByUserId)&&(identical(other.documentSha256, documentSha256) || other.documentSha256 == documentSha256)&&(identical(other.documentType, documentType) || other.documentType == documentType)&&(identical(other.documentVersion, documentVersion) || other.documentVersion == documentVersion)&&(identical(other.id, id) || other.id == id)&&(identical(other.ipAddress, ipAddress) || other.ipAddress == ipAddress)&&(identical(other.userAgent, userAgent) || other.userAgent == userAgent));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,acceptedAt,acceptedByUserId,documentSha256,documentType,documentVersion,id,ipAddress,userAgent);

@override
String toString() {
  return 'LegalAcceptanceRecord(acceptedAt: $acceptedAt, acceptedByUserId: $acceptedByUserId, documentSha256: $documentSha256, documentType: $documentType, documentVersion: $documentVersion, id: $id, ipAddress: $ipAddress, userAgent: $userAgent)';
}


}

/// @nodoc
abstract mixin class $LegalAcceptanceRecordCopyWith<$Res>  {
  factory $LegalAcceptanceRecordCopyWith(LegalAcceptanceRecord value, $Res Function(LegalAcceptanceRecord) _then) = _$LegalAcceptanceRecordCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'accepted_at') DateTime acceptedAt,@JsonKey(name: 'accepted_by_user_id') String acceptedByUserId,@JsonKey(name: 'document_sha256') String documentSha256,@JsonKey(name: 'document_type') String documentType,@JsonKey(name: 'document_version') String documentVersion, String id,@JsonKey(name: 'ip_address') String? ipAddress,@JsonKey(name: 'user_agent') String? userAgent
});




}
/// @nodoc
class _$LegalAcceptanceRecordCopyWithImpl<$Res>
    implements $LegalAcceptanceRecordCopyWith<$Res> {
  _$LegalAcceptanceRecordCopyWithImpl(this._self, this._then);

  final LegalAcceptanceRecord _self;
  final $Res Function(LegalAcceptanceRecord) _then;

/// Create a copy of LegalAcceptanceRecord
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? acceptedAt = null,Object? acceptedByUserId = null,Object? documentSha256 = null,Object? documentType = null,Object? documentVersion = null,Object? id = null,Object? ipAddress = freezed,Object? userAgent = freezed,}) {
  return _then(_self.copyWith(
acceptedAt: null == acceptedAt ? _self.acceptedAt : acceptedAt // ignore: cast_nullable_to_non_nullable
as DateTime,acceptedByUserId: null == acceptedByUserId ? _self.acceptedByUserId : acceptedByUserId // ignore: cast_nullable_to_non_nullable
as String,documentSha256: null == documentSha256 ? _self.documentSha256 : documentSha256 // ignore: cast_nullable_to_non_nullable
as String,documentType: null == documentType ? _self.documentType : documentType // ignore: cast_nullable_to_non_nullable
as String,documentVersion: null == documentVersion ? _self.documentVersion : documentVersion // ignore: cast_nullable_to_non_nullable
as String,id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,ipAddress: freezed == ipAddress ? _self.ipAddress : ipAddress // ignore: cast_nullable_to_non_nullable
as String?,userAgent: freezed == userAgent ? _self.userAgent : userAgent // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [LegalAcceptanceRecord].
extension LegalAcceptanceRecordPatterns on LegalAcceptanceRecord {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LegalAcceptanceRecord value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LegalAcceptanceRecord() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LegalAcceptanceRecord value)  $default,){
final _that = this;
switch (_that) {
case _LegalAcceptanceRecord():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LegalAcceptanceRecord value)?  $default,){
final _that = this;
switch (_that) {
case _LegalAcceptanceRecord() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'accepted_at')  DateTime acceptedAt, @JsonKey(name: 'accepted_by_user_id')  String acceptedByUserId, @JsonKey(name: 'document_sha256')  String documentSha256, @JsonKey(name: 'document_type')  String documentType, @JsonKey(name: 'document_version')  String documentVersion,  String id, @JsonKey(name: 'ip_address')  String? ipAddress, @JsonKey(name: 'user_agent')  String? userAgent)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LegalAcceptanceRecord() when $default != null:
return $default(_that.acceptedAt,_that.acceptedByUserId,_that.documentSha256,_that.documentType,_that.documentVersion,_that.id,_that.ipAddress,_that.userAgent);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'accepted_at')  DateTime acceptedAt, @JsonKey(name: 'accepted_by_user_id')  String acceptedByUserId, @JsonKey(name: 'document_sha256')  String documentSha256, @JsonKey(name: 'document_type')  String documentType, @JsonKey(name: 'document_version')  String documentVersion,  String id, @JsonKey(name: 'ip_address')  String? ipAddress, @JsonKey(name: 'user_agent')  String? userAgent)  $default,) {final _that = this;
switch (_that) {
case _LegalAcceptanceRecord():
return $default(_that.acceptedAt,_that.acceptedByUserId,_that.documentSha256,_that.documentType,_that.documentVersion,_that.id,_that.ipAddress,_that.userAgent);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'accepted_at')  DateTime acceptedAt, @JsonKey(name: 'accepted_by_user_id')  String acceptedByUserId, @JsonKey(name: 'document_sha256')  String documentSha256, @JsonKey(name: 'document_type')  String documentType, @JsonKey(name: 'document_version')  String documentVersion,  String id, @JsonKey(name: 'ip_address')  String? ipAddress, @JsonKey(name: 'user_agent')  String? userAgent)?  $default,) {final _that = this;
switch (_that) {
case _LegalAcceptanceRecord() when $default != null:
return $default(_that.acceptedAt,_that.acceptedByUserId,_that.documentSha256,_that.documentType,_that.documentVersion,_that.id,_that.ipAddress,_that.userAgent);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _LegalAcceptanceRecord implements LegalAcceptanceRecord {
  const _LegalAcceptanceRecord({@JsonKey(name: 'accepted_at') required this.acceptedAt, @JsonKey(name: 'accepted_by_user_id') required this.acceptedByUserId, @JsonKey(name: 'document_sha256') required this.documentSha256, @JsonKey(name: 'document_type') required this.documentType, @JsonKey(name: 'document_version') required this.documentVersion, required this.id, @JsonKey(name: 'ip_address') this.ipAddress, @JsonKey(name: 'user_agent') this.userAgent});
  factory _LegalAcceptanceRecord.fromJson(Map<String, dynamic> json) => _$LegalAcceptanceRecordFromJson(json);

/// Instante UTC em que o aceite foi registrado.
@override@JsonKey(name: 'accepted_at') final  DateTime acceptedAt;
/// UUID do Administrador que registrou o aceite.
@override@JsonKey(name: 'accepted_by_user_id') final  String acceptedByUserId;
/// Hash SHA-256 do documento legal aceito.
@override@JsonKey(name: 'document_sha256') final  String documentSha256;
/// Tipo do documento legal aceito.
@override@JsonKey(name: 'document_type') final  String documentType;
/// Versão do documento legal aceito.
@override@JsonKey(name: 'document_version') final  String documentVersion;
/// UUID do registro de aceite legal.
@override final  String id;
/// Endereço IP de origem registrado no aceite.
@override@JsonKey(name: 'ip_address') final  String? ipAddress;
/// User-Agent do cliente registrado no aceite.
@override@JsonKey(name: 'user_agent') final  String? userAgent;

/// Create a copy of LegalAcceptanceRecord
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LegalAcceptanceRecordCopyWith<_LegalAcceptanceRecord> get copyWith => __$LegalAcceptanceRecordCopyWithImpl<_LegalAcceptanceRecord>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$LegalAcceptanceRecordToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _LegalAcceptanceRecord&&(identical(other.acceptedAt, acceptedAt) || other.acceptedAt == acceptedAt)&&(identical(other.acceptedByUserId, acceptedByUserId) || other.acceptedByUserId == acceptedByUserId)&&(identical(other.documentSha256, documentSha256) || other.documentSha256 == documentSha256)&&(identical(other.documentType, documentType) || other.documentType == documentType)&&(identical(other.documentVersion, documentVersion) || other.documentVersion == documentVersion)&&(identical(other.id, id) || other.id == id)&&(identical(other.ipAddress, ipAddress) || other.ipAddress == ipAddress)&&(identical(other.userAgent, userAgent) || other.userAgent == userAgent));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,acceptedAt,acceptedByUserId,documentSha256,documentType,documentVersion,id,ipAddress,userAgent);

@override
String toString() {
  return 'LegalAcceptanceRecord(acceptedAt: $acceptedAt, acceptedByUserId: $acceptedByUserId, documentSha256: $documentSha256, documentType: $documentType, documentVersion: $documentVersion, id: $id, ipAddress: $ipAddress, userAgent: $userAgent)';
}


}

/// @nodoc
abstract mixin class _$LegalAcceptanceRecordCopyWith<$Res> implements $LegalAcceptanceRecordCopyWith<$Res> {
  factory _$LegalAcceptanceRecordCopyWith(_LegalAcceptanceRecord value, $Res Function(_LegalAcceptanceRecord) _then) = __$LegalAcceptanceRecordCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'accepted_at') DateTime acceptedAt,@JsonKey(name: 'accepted_by_user_id') String acceptedByUserId,@JsonKey(name: 'document_sha256') String documentSha256,@JsonKey(name: 'document_type') String documentType,@JsonKey(name: 'document_version') String documentVersion, String id,@JsonKey(name: 'ip_address') String? ipAddress,@JsonKey(name: 'user_agent') String? userAgent
});




}
/// @nodoc
class __$LegalAcceptanceRecordCopyWithImpl<$Res>
    implements _$LegalAcceptanceRecordCopyWith<$Res> {
  __$LegalAcceptanceRecordCopyWithImpl(this._self, this._then);

  final _LegalAcceptanceRecord _self;
  final $Res Function(_LegalAcceptanceRecord) _then;

/// Create a copy of LegalAcceptanceRecord
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? acceptedAt = null,Object? acceptedByUserId = null,Object? documentSha256 = null,Object? documentType = null,Object? documentVersion = null,Object? id = null,Object? ipAddress = freezed,Object? userAgent = freezed,}) {
  return _then(_LegalAcceptanceRecord(
acceptedAt: null == acceptedAt ? _self.acceptedAt : acceptedAt // ignore: cast_nullable_to_non_nullable
as DateTime,acceptedByUserId: null == acceptedByUserId ? _self.acceptedByUserId : acceptedByUserId // ignore: cast_nullable_to_non_nullable
as String,documentSha256: null == documentSha256 ? _self.documentSha256 : documentSha256 // ignore: cast_nullable_to_non_nullable
as String,documentType: null == documentType ? _self.documentType : documentType // ignore: cast_nullable_to_non_nullable
as String,documentVersion: null == documentVersion ? _self.documentVersion : documentVersion // ignore: cast_nullable_to_non_nullable
as String,id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,ipAddress: freezed == ipAddress ? _self.ipAddress : ipAddress // ignore: cast_nullable_to_non_nullable
as String?,userAgent: freezed == userAgent ? _self.userAgent : userAgent // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
