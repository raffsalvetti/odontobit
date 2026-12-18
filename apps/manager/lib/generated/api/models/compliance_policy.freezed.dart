// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'compliance_policy.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CompliancePolicy {

/// Idade de maioridade civil na jurisdição.
@JsonKey(name: 'age_of_majority') int get ageOfMajority;/// Arcabouço regulatório de privacidade (ex.: LGPD, GENERIC).
@JsonKey(name: 'privacy_framework') String get privacyFramework;/// Indica se documentos clínicos exigem licença de conselho ativa.
@JsonKey(name: 'requires_license_on_clinical_docs') bool get requiresLicenseOnClinicalDocs;/// Prazo mínimo legal de guarda de prontuários em anos.
@JsonKey(name: 'retention_years') int get retentionYears;
/// Create a copy of CompliancePolicy
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CompliancePolicyCopyWith<CompliancePolicy> get copyWith => _$CompliancePolicyCopyWithImpl<CompliancePolicy>(this as CompliancePolicy, _$identity);

  /// Serializes this CompliancePolicy to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CompliancePolicy&&(identical(other.ageOfMajority, ageOfMajority) || other.ageOfMajority == ageOfMajority)&&(identical(other.privacyFramework, privacyFramework) || other.privacyFramework == privacyFramework)&&(identical(other.requiresLicenseOnClinicalDocs, requiresLicenseOnClinicalDocs) || other.requiresLicenseOnClinicalDocs == requiresLicenseOnClinicalDocs)&&(identical(other.retentionYears, retentionYears) || other.retentionYears == retentionYears));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,ageOfMajority,privacyFramework,requiresLicenseOnClinicalDocs,retentionYears);

@override
String toString() {
  return 'CompliancePolicy(ageOfMajority: $ageOfMajority, privacyFramework: $privacyFramework, requiresLicenseOnClinicalDocs: $requiresLicenseOnClinicalDocs, retentionYears: $retentionYears)';
}


}

/// @nodoc
abstract mixin class $CompliancePolicyCopyWith<$Res>  {
  factory $CompliancePolicyCopyWith(CompliancePolicy value, $Res Function(CompliancePolicy) _then) = _$CompliancePolicyCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'age_of_majority') int ageOfMajority,@JsonKey(name: 'privacy_framework') String privacyFramework,@JsonKey(name: 'requires_license_on_clinical_docs') bool requiresLicenseOnClinicalDocs,@JsonKey(name: 'retention_years') int retentionYears
});




}
/// @nodoc
class _$CompliancePolicyCopyWithImpl<$Res>
    implements $CompliancePolicyCopyWith<$Res> {
  _$CompliancePolicyCopyWithImpl(this._self, this._then);

  final CompliancePolicy _self;
  final $Res Function(CompliancePolicy) _then;

/// Create a copy of CompliancePolicy
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? ageOfMajority = null,Object? privacyFramework = null,Object? requiresLicenseOnClinicalDocs = null,Object? retentionYears = null,}) {
  return _then(_self.copyWith(
ageOfMajority: null == ageOfMajority ? _self.ageOfMajority : ageOfMajority // ignore: cast_nullable_to_non_nullable
as int,privacyFramework: null == privacyFramework ? _self.privacyFramework : privacyFramework // ignore: cast_nullable_to_non_nullable
as String,requiresLicenseOnClinicalDocs: null == requiresLicenseOnClinicalDocs ? _self.requiresLicenseOnClinicalDocs : requiresLicenseOnClinicalDocs // ignore: cast_nullable_to_non_nullable
as bool,retentionYears: null == retentionYears ? _self.retentionYears : retentionYears // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [CompliancePolicy].
extension CompliancePolicyPatterns on CompliancePolicy {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CompliancePolicy value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CompliancePolicy() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CompliancePolicy value)  $default,){
final _that = this;
switch (_that) {
case _CompliancePolicy():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CompliancePolicy value)?  $default,){
final _that = this;
switch (_that) {
case _CompliancePolicy() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'age_of_majority')  int ageOfMajority, @JsonKey(name: 'privacy_framework')  String privacyFramework, @JsonKey(name: 'requires_license_on_clinical_docs')  bool requiresLicenseOnClinicalDocs, @JsonKey(name: 'retention_years')  int retentionYears)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CompliancePolicy() when $default != null:
return $default(_that.ageOfMajority,_that.privacyFramework,_that.requiresLicenseOnClinicalDocs,_that.retentionYears);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'age_of_majority')  int ageOfMajority, @JsonKey(name: 'privacy_framework')  String privacyFramework, @JsonKey(name: 'requires_license_on_clinical_docs')  bool requiresLicenseOnClinicalDocs, @JsonKey(name: 'retention_years')  int retentionYears)  $default,) {final _that = this;
switch (_that) {
case _CompliancePolicy():
return $default(_that.ageOfMajority,_that.privacyFramework,_that.requiresLicenseOnClinicalDocs,_that.retentionYears);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'age_of_majority')  int ageOfMajority, @JsonKey(name: 'privacy_framework')  String privacyFramework, @JsonKey(name: 'requires_license_on_clinical_docs')  bool requiresLicenseOnClinicalDocs, @JsonKey(name: 'retention_years')  int retentionYears)?  $default,) {final _that = this;
switch (_that) {
case _CompliancePolicy() when $default != null:
return $default(_that.ageOfMajority,_that.privacyFramework,_that.requiresLicenseOnClinicalDocs,_that.retentionYears);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CompliancePolicy implements CompliancePolicy {
  const _CompliancePolicy({@JsonKey(name: 'age_of_majority') required this.ageOfMajority, @JsonKey(name: 'privacy_framework') required this.privacyFramework, @JsonKey(name: 'requires_license_on_clinical_docs') required this.requiresLicenseOnClinicalDocs, @JsonKey(name: 'retention_years') required this.retentionYears});
  factory _CompliancePolicy.fromJson(Map<String, dynamic> json) => _$CompliancePolicyFromJson(json);

/// Idade de maioridade civil na jurisdição.
@override@JsonKey(name: 'age_of_majority') final  int ageOfMajority;
/// Arcabouço regulatório de privacidade (ex.: LGPD, GENERIC).
@override@JsonKey(name: 'privacy_framework') final  String privacyFramework;
/// Indica se documentos clínicos exigem licença de conselho ativa.
@override@JsonKey(name: 'requires_license_on_clinical_docs') final  bool requiresLicenseOnClinicalDocs;
/// Prazo mínimo legal de guarda de prontuários em anos.
@override@JsonKey(name: 'retention_years') final  int retentionYears;

/// Create a copy of CompliancePolicy
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CompliancePolicyCopyWith<_CompliancePolicy> get copyWith => __$CompliancePolicyCopyWithImpl<_CompliancePolicy>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CompliancePolicyToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CompliancePolicy&&(identical(other.ageOfMajority, ageOfMajority) || other.ageOfMajority == ageOfMajority)&&(identical(other.privacyFramework, privacyFramework) || other.privacyFramework == privacyFramework)&&(identical(other.requiresLicenseOnClinicalDocs, requiresLicenseOnClinicalDocs) || other.requiresLicenseOnClinicalDocs == requiresLicenseOnClinicalDocs)&&(identical(other.retentionYears, retentionYears) || other.retentionYears == retentionYears));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,ageOfMajority,privacyFramework,requiresLicenseOnClinicalDocs,retentionYears);

@override
String toString() {
  return 'CompliancePolicy(ageOfMajority: $ageOfMajority, privacyFramework: $privacyFramework, requiresLicenseOnClinicalDocs: $requiresLicenseOnClinicalDocs, retentionYears: $retentionYears)';
}


}

/// @nodoc
abstract mixin class _$CompliancePolicyCopyWith<$Res> implements $CompliancePolicyCopyWith<$Res> {
  factory _$CompliancePolicyCopyWith(_CompliancePolicy value, $Res Function(_CompliancePolicy) _then) = __$CompliancePolicyCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'age_of_majority') int ageOfMajority,@JsonKey(name: 'privacy_framework') String privacyFramework,@JsonKey(name: 'requires_license_on_clinical_docs') bool requiresLicenseOnClinicalDocs,@JsonKey(name: 'retention_years') int retentionYears
});




}
/// @nodoc
class __$CompliancePolicyCopyWithImpl<$Res>
    implements _$CompliancePolicyCopyWith<$Res> {
  __$CompliancePolicyCopyWithImpl(this._self, this._then);

  final _CompliancePolicy _self;
  final $Res Function(_CompliancePolicy) _then;

/// Create a copy of CompliancePolicy
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? ageOfMajority = null,Object? privacyFramework = null,Object? requiresLicenseOnClinicalDocs = null,Object? retentionYears = null,}) {
  return _then(_CompliancePolicy(
ageOfMajority: null == ageOfMajority ? _self.ageOfMajority : ageOfMajority // ignore: cast_nullable_to_non_nullable
as int,privacyFramework: null == privacyFramework ? _self.privacyFramework : privacyFramework // ignore: cast_nullable_to_non_nullable
as String,requiresLicenseOnClinicalDocs: null == requiresLicenseOnClinicalDocs ? _self.requiresLicenseOnClinicalDocs : requiresLicenseOnClinicalDocs // ignore: cast_nullable_to_non_nullable
as bool,retentionYears: null == retentionYears ? _self.retentionYears : retentionYears // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
