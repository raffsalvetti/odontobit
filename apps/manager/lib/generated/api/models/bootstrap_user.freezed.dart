// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'bootstrap_user.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$BootstrapUser {

/// Indica se o perfil possui permissão de sigilo clínico (RF-PER-005).
@JsonKey(name: 'can_view_clinical_data') bool get canViewClinicalData;/// Escopo de visibilidade RBAC (OWN, UNIT ou TENANT).
@JsonKey(name: 'data_scope') String get dataScope;/// Nome de exibição do usuário.
@JsonKey(name: 'display_name') String get displayName;/// E-mail do usuário.
 String get email;/// Nome completo do usuário.
@JsonKey(name: 'full_name') String get fullName;/// UUID interno do usuário.
 String get id;/// Indica se o usuário é cirurgião-dentista.
@JsonKey(name: 'is_dentist') bool get isDentist;/// Código do perfil RBAC efetivo lido do PostgreSQL.
@JsonKey(name: 'role_code') String get roleCode;/// Nome legível do perfil RBAC efetivo.
@JsonKey(name: 'role_name') String get roleName;/// Status atual da conta do usuário.
 String get status;
/// Create a copy of BootstrapUser
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BootstrapUserCopyWith<BootstrapUser> get copyWith => _$BootstrapUserCopyWithImpl<BootstrapUser>(this as BootstrapUser, _$identity);

  /// Serializes this BootstrapUser to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BootstrapUser&&(identical(other.canViewClinicalData, canViewClinicalData) || other.canViewClinicalData == canViewClinicalData)&&(identical(other.dataScope, dataScope) || other.dataScope == dataScope)&&(identical(other.displayName, displayName) || other.displayName == displayName)&&(identical(other.email, email) || other.email == email)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.id, id) || other.id == id)&&(identical(other.isDentist, isDentist) || other.isDentist == isDentist)&&(identical(other.roleCode, roleCode) || other.roleCode == roleCode)&&(identical(other.roleName, roleName) || other.roleName == roleName)&&(identical(other.status, status) || other.status == status));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,canViewClinicalData,dataScope,displayName,email,fullName,id,isDentist,roleCode,roleName,status);

@override
String toString() {
  return 'BootstrapUser(canViewClinicalData: $canViewClinicalData, dataScope: $dataScope, displayName: $displayName, email: $email, fullName: $fullName, id: $id, isDentist: $isDentist, roleCode: $roleCode, roleName: $roleName, status: $status)';
}


}

/// @nodoc
abstract mixin class $BootstrapUserCopyWith<$Res>  {
  factory $BootstrapUserCopyWith(BootstrapUser value, $Res Function(BootstrapUser) _then) = _$BootstrapUserCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'can_view_clinical_data') bool canViewClinicalData,@JsonKey(name: 'data_scope') String dataScope,@JsonKey(name: 'display_name') String displayName, String email,@JsonKey(name: 'full_name') String fullName, String id,@JsonKey(name: 'is_dentist') bool isDentist,@JsonKey(name: 'role_code') String roleCode,@JsonKey(name: 'role_name') String roleName, String status
});




}
/// @nodoc
class _$BootstrapUserCopyWithImpl<$Res>
    implements $BootstrapUserCopyWith<$Res> {
  _$BootstrapUserCopyWithImpl(this._self, this._then);

  final BootstrapUser _self;
  final $Res Function(BootstrapUser) _then;

/// Create a copy of BootstrapUser
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? canViewClinicalData = null,Object? dataScope = null,Object? displayName = null,Object? email = null,Object? fullName = null,Object? id = null,Object? isDentist = null,Object? roleCode = null,Object? roleName = null,Object? status = null,}) {
  return _then(_self.copyWith(
canViewClinicalData: null == canViewClinicalData ? _self.canViewClinicalData : canViewClinicalData // ignore: cast_nullable_to_non_nullable
as bool,dataScope: null == dataScope ? _self.dataScope : dataScope // ignore: cast_nullable_to_non_nullable
as String,displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,isDentist: null == isDentist ? _self.isDentist : isDentist // ignore: cast_nullable_to_non_nullable
as bool,roleCode: null == roleCode ? _self.roleCode : roleCode // ignore: cast_nullable_to_non_nullable
as String,roleName: null == roleName ? _self.roleName : roleName // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [BootstrapUser].
extension BootstrapUserPatterns on BootstrapUser {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BootstrapUser value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BootstrapUser() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BootstrapUser value)  $default,){
final _that = this;
switch (_that) {
case _BootstrapUser():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BootstrapUser value)?  $default,){
final _that = this;
switch (_that) {
case _BootstrapUser() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'can_view_clinical_data')  bool canViewClinicalData, @JsonKey(name: 'data_scope')  String dataScope, @JsonKey(name: 'display_name')  String displayName,  String email, @JsonKey(name: 'full_name')  String fullName,  String id, @JsonKey(name: 'is_dentist')  bool isDentist, @JsonKey(name: 'role_code')  String roleCode, @JsonKey(name: 'role_name')  String roleName,  String status)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BootstrapUser() when $default != null:
return $default(_that.canViewClinicalData,_that.dataScope,_that.displayName,_that.email,_that.fullName,_that.id,_that.isDentist,_that.roleCode,_that.roleName,_that.status);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'can_view_clinical_data')  bool canViewClinicalData, @JsonKey(name: 'data_scope')  String dataScope, @JsonKey(name: 'display_name')  String displayName,  String email, @JsonKey(name: 'full_name')  String fullName,  String id, @JsonKey(name: 'is_dentist')  bool isDentist, @JsonKey(name: 'role_code')  String roleCode, @JsonKey(name: 'role_name')  String roleName,  String status)  $default,) {final _that = this;
switch (_that) {
case _BootstrapUser():
return $default(_that.canViewClinicalData,_that.dataScope,_that.displayName,_that.email,_that.fullName,_that.id,_that.isDentist,_that.roleCode,_that.roleName,_that.status);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'can_view_clinical_data')  bool canViewClinicalData, @JsonKey(name: 'data_scope')  String dataScope, @JsonKey(name: 'display_name')  String displayName,  String email, @JsonKey(name: 'full_name')  String fullName,  String id, @JsonKey(name: 'is_dentist')  bool isDentist, @JsonKey(name: 'role_code')  String roleCode, @JsonKey(name: 'role_name')  String roleName,  String status)?  $default,) {final _that = this;
switch (_that) {
case _BootstrapUser() when $default != null:
return $default(_that.canViewClinicalData,_that.dataScope,_that.displayName,_that.email,_that.fullName,_that.id,_that.isDentist,_that.roleCode,_that.roleName,_that.status);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _BootstrapUser implements BootstrapUser {
  const _BootstrapUser({@JsonKey(name: 'can_view_clinical_data') required this.canViewClinicalData, @JsonKey(name: 'data_scope') required this.dataScope, @JsonKey(name: 'display_name') required this.displayName, required this.email, @JsonKey(name: 'full_name') required this.fullName, required this.id, @JsonKey(name: 'is_dentist') required this.isDentist, @JsonKey(name: 'role_code') required this.roleCode, @JsonKey(name: 'role_name') required this.roleName, required this.status});
  factory _BootstrapUser.fromJson(Map<String, dynamic> json) => _$BootstrapUserFromJson(json);

/// Indica se o perfil possui permissão de sigilo clínico (RF-PER-005).
@override@JsonKey(name: 'can_view_clinical_data') final  bool canViewClinicalData;
/// Escopo de visibilidade RBAC (OWN, UNIT ou TENANT).
@override@JsonKey(name: 'data_scope') final  String dataScope;
/// Nome de exibição do usuário.
@override@JsonKey(name: 'display_name') final  String displayName;
/// E-mail do usuário.
@override final  String email;
/// Nome completo do usuário.
@override@JsonKey(name: 'full_name') final  String fullName;
/// UUID interno do usuário.
@override final  String id;
/// Indica se o usuário é cirurgião-dentista.
@override@JsonKey(name: 'is_dentist') final  bool isDentist;
/// Código do perfil RBAC efetivo lido do PostgreSQL.
@override@JsonKey(name: 'role_code') final  String roleCode;
/// Nome legível do perfil RBAC efetivo.
@override@JsonKey(name: 'role_name') final  String roleName;
/// Status atual da conta do usuário.
@override final  String status;

/// Create a copy of BootstrapUser
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BootstrapUserCopyWith<_BootstrapUser> get copyWith => __$BootstrapUserCopyWithImpl<_BootstrapUser>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BootstrapUserToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _BootstrapUser&&(identical(other.canViewClinicalData, canViewClinicalData) || other.canViewClinicalData == canViewClinicalData)&&(identical(other.dataScope, dataScope) || other.dataScope == dataScope)&&(identical(other.displayName, displayName) || other.displayName == displayName)&&(identical(other.email, email) || other.email == email)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.id, id) || other.id == id)&&(identical(other.isDentist, isDentist) || other.isDentist == isDentist)&&(identical(other.roleCode, roleCode) || other.roleCode == roleCode)&&(identical(other.roleName, roleName) || other.roleName == roleName)&&(identical(other.status, status) || other.status == status));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,canViewClinicalData,dataScope,displayName,email,fullName,id,isDentist,roleCode,roleName,status);

@override
String toString() {
  return 'BootstrapUser(canViewClinicalData: $canViewClinicalData, dataScope: $dataScope, displayName: $displayName, email: $email, fullName: $fullName, id: $id, isDentist: $isDentist, roleCode: $roleCode, roleName: $roleName, status: $status)';
}


}

/// @nodoc
abstract mixin class _$BootstrapUserCopyWith<$Res> implements $BootstrapUserCopyWith<$Res> {
  factory _$BootstrapUserCopyWith(_BootstrapUser value, $Res Function(_BootstrapUser) _then) = __$BootstrapUserCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'can_view_clinical_data') bool canViewClinicalData,@JsonKey(name: 'data_scope') String dataScope,@JsonKey(name: 'display_name') String displayName, String email,@JsonKey(name: 'full_name') String fullName, String id,@JsonKey(name: 'is_dentist') bool isDentist,@JsonKey(name: 'role_code') String roleCode,@JsonKey(name: 'role_name') String roleName, String status
});




}
/// @nodoc
class __$BootstrapUserCopyWithImpl<$Res>
    implements _$BootstrapUserCopyWith<$Res> {
  __$BootstrapUserCopyWithImpl(this._self, this._then);

  final _BootstrapUser _self;
  final $Res Function(_BootstrapUser) _then;

/// Create a copy of BootstrapUser
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? canViewClinicalData = null,Object? dataScope = null,Object? displayName = null,Object? email = null,Object? fullName = null,Object? id = null,Object? isDentist = null,Object? roleCode = null,Object? roleName = null,Object? status = null,}) {
  return _then(_BootstrapUser(
canViewClinicalData: null == canViewClinicalData ? _self.canViewClinicalData : canViewClinicalData // ignore: cast_nullable_to_non_nullable
as bool,dataScope: null == dataScope ? _self.dataScope : dataScope // ignore: cast_nullable_to_non_nullable
as String,displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,isDentist: null == isDentist ? _self.isDentist : isDentist // ignore: cast_nullable_to_non_nullable
as bool,roleCode: null == roleCode ? _self.roleCode : roleCode // ignore: cast_nullable_to_non_nullable
as String,roleName: null == roleName ? _self.roleName : roleName // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
