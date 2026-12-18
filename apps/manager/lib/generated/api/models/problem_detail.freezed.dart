// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'problem_detail.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ProblemDetail {

/// Código de erro de domínio do OdontoBit.
 String get code;/// Descrição legível e segura para o cliente.
 String get detail;/// Identificador de correlação da requisição.
@JsonKey(name: 'request_id') String get requestId;/// Código de status HTTP.
 int get status;/// Resumo curto do erro HTTP.
 String get title;/// URI de tipo do problema conforme RFC 9457.
 String get type;/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@JsonKey(name: '\$schema') String? get schema;/// Módulos dependentes ainda ativos quando o erro for MODULE_DEPENDENCY_CONFLICT.
@JsonKey(name: 'active_dependents') List<String>? get activeDependents;/// Uso atual contabilizado quando o erro for PLAN_LIMIT_EXCEEDED.
@JsonKey(name: 'current_usage') int? get currentUsage;/// Detalhes por campo em erros de validação.
 List<ErrorDetail>? get errors;/// Campo afetado em erros de validação de domínio/localização.
 String? get field;/// Chave da cota comercial excedida quando o erro for PLAN_LIMIT_EXCEEDED.
@JsonKey(name: 'limit_key') String? get limitKey;/// Teto máximo permitido pelo plano quando o erro for PLAN_LIMIT_EXCEEDED.
@JsonKey(name: 'max_allowed') int? get maxAllowed;/// Dependências obrigatórias ausentes quando o erro for MODULE_DEPENDENCY_CONFLICT.
@JsonKey(name: 'missing_dependencies') List<String>? get missingDependencies;/// Código do módulo desativado quando o erro for MODULE_DISABLED.
 String? get module;/// Parâmetros estruturados auxiliares para tradução no cliente.
 Map<String, String>? get params;/// Código estruturado traduzível do motivo da falha.
@JsonKey(name: 'reason_code') String? get reasonCode;
/// Create a copy of ProblemDetail
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProblemDetailCopyWith<ProblemDetail> get copyWith => _$ProblemDetailCopyWithImpl<ProblemDetail>(this as ProblemDetail, _$identity);

  /// Serializes this ProblemDetail to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProblemDetail&&(identical(other.code, code) || other.code == code)&&(identical(other.detail, detail) || other.detail == detail)&&(identical(other.requestId, requestId) || other.requestId == requestId)&&(identical(other.status, status) || other.status == status)&&(identical(other.title, title) || other.title == title)&&(identical(other.type, type) || other.type == type)&&(identical(other.schema, schema) || other.schema == schema)&&const DeepCollectionEquality().equals(other.activeDependents, activeDependents)&&(identical(other.currentUsage, currentUsage) || other.currentUsage == currentUsage)&&const DeepCollectionEquality().equals(other.errors, errors)&&(identical(other.field, field) || other.field == field)&&(identical(other.limitKey, limitKey) || other.limitKey == limitKey)&&(identical(other.maxAllowed, maxAllowed) || other.maxAllowed == maxAllowed)&&const DeepCollectionEquality().equals(other.missingDependencies, missingDependencies)&&(identical(other.module, module) || other.module == module)&&const DeepCollectionEquality().equals(other.params, params)&&(identical(other.reasonCode, reasonCode) || other.reasonCode == reasonCode));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,code,detail,requestId,status,title,type,schema,const DeepCollectionEquality().hash(activeDependents),currentUsage,const DeepCollectionEquality().hash(errors),field,limitKey,maxAllowed,const DeepCollectionEquality().hash(missingDependencies),module,const DeepCollectionEquality().hash(params),reasonCode);

@override
String toString() {
  return 'ProblemDetail(code: $code, detail: $detail, requestId: $requestId, status: $status, title: $title, type: $type, schema: $schema, activeDependents: $activeDependents, currentUsage: $currentUsage, errors: $errors, field: $field, limitKey: $limitKey, maxAllowed: $maxAllowed, missingDependencies: $missingDependencies, module: $module, params: $params, reasonCode: $reasonCode)';
}


}

/// @nodoc
abstract mixin class $ProblemDetailCopyWith<$Res>  {
  factory $ProblemDetailCopyWith(ProblemDetail value, $Res Function(ProblemDetail) _then) = _$ProblemDetailCopyWithImpl;
@useResult
$Res call({
 String code, String detail,@JsonKey(name: 'request_id') String requestId, int status, String title, String type,@JsonKey(name: '\$schema') String? schema,@JsonKey(name: 'active_dependents') List<String>? activeDependents,@JsonKey(name: 'current_usage') int? currentUsage, List<ErrorDetail>? errors, String? field,@JsonKey(name: 'limit_key') String? limitKey,@JsonKey(name: 'max_allowed') int? maxAllowed,@JsonKey(name: 'missing_dependencies') List<String>? missingDependencies, String? module, Map<String, String>? params,@JsonKey(name: 'reason_code') String? reasonCode
});




}
/// @nodoc
class _$ProblemDetailCopyWithImpl<$Res>
    implements $ProblemDetailCopyWith<$Res> {
  _$ProblemDetailCopyWithImpl(this._self, this._then);

  final ProblemDetail _self;
  final $Res Function(ProblemDetail) _then;

/// Create a copy of ProblemDetail
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? code = null,Object? detail = null,Object? requestId = null,Object? status = null,Object? title = null,Object? type = null,Object? schema = freezed,Object? activeDependents = freezed,Object? currentUsage = freezed,Object? errors = freezed,Object? field = freezed,Object? limitKey = freezed,Object? maxAllowed = freezed,Object? missingDependencies = freezed,Object? module = freezed,Object? params = freezed,Object? reasonCode = freezed,}) {
  return _then(_self.copyWith(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,detail: null == detail ? _self.detail : detail // ignore: cast_nullable_to_non_nullable
as String,requestId: null == requestId ? _self.requestId : requestId // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as int,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,activeDependents: freezed == activeDependents ? _self.activeDependents : activeDependents // ignore: cast_nullable_to_non_nullable
as List<String>?,currentUsage: freezed == currentUsage ? _self.currentUsage : currentUsage // ignore: cast_nullable_to_non_nullable
as int?,errors: freezed == errors ? _self.errors : errors // ignore: cast_nullable_to_non_nullable
as List<ErrorDetail>?,field: freezed == field ? _self.field : field // ignore: cast_nullable_to_non_nullable
as String?,limitKey: freezed == limitKey ? _self.limitKey : limitKey // ignore: cast_nullable_to_non_nullable
as String?,maxAllowed: freezed == maxAllowed ? _self.maxAllowed : maxAllowed // ignore: cast_nullable_to_non_nullable
as int?,missingDependencies: freezed == missingDependencies ? _self.missingDependencies : missingDependencies // ignore: cast_nullable_to_non_nullable
as List<String>?,module: freezed == module ? _self.module : module // ignore: cast_nullable_to_non_nullable
as String?,params: freezed == params ? _self.params : params // ignore: cast_nullable_to_non_nullable
as Map<String, String>?,reasonCode: freezed == reasonCode ? _self.reasonCode : reasonCode // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ProblemDetail].
extension ProblemDetailPatterns on ProblemDetail {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ProblemDetail value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ProblemDetail() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ProblemDetail value)  $default,){
final _that = this;
switch (_that) {
case _ProblemDetail():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ProblemDetail value)?  $default,){
final _that = this;
switch (_that) {
case _ProblemDetail() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String code,  String detail, @JsonKey(name: 'request_id')  String requestId,  int status,  String title,  String type, @JsonKey(name: '\$schema')  String? schema, @JsonKey(name: 'active_dependents')  List<String>? activeDependents, @JsonKey(name: 'current_usage')  int? currentUsage,  List<ErrorDetail>? errors,  String? field, @JsonKey(name: 'limit_key')  String? limitKey, @JsonKey(name: 'max_allowed')  int? maxAllowed, @JsonKey(name: 'missing_dependencies')  List<String>? missingDependencies,  String? module,  Map<String, String>? params, @JsonKey(name: 'reason_code')  String? reasonCode)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ProblemDetail() when $default != null:
return $default(_that.code,_that.detail,_that.requestId,_that.status,_that.title,_that.type,_that.schema,_that.activeDependents,_that.currentUsage,_that.errors,_that.field,_that.limitKey,_that.maxAllowed,_that.missingDependencies,_that.module,_that.params,_that.reasonCode);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String code,  String detail, @JsonKey(name: 'request_id')  String requestId,  int status,  String title,  String type, @JsonKey(name: '\$schema')  String? schema, @JsonKey(name: 'active_dependents')  List<String>? activeDependents, @JsonKey(name: 'current_usage')  int? currentUsage,  List<ErrorDetail>? errors,  String? field, @JsonKey(name: 'limit_key')  String? limitKey, @JsonKey(name: 'max_allowed')  int? maxAllowed, @JsonKey(name: 'missing_dependencies')  List<String>? missingDependencies,  String? module,  Map<String, String>? params, @JsonKey(name: 'reason_code')  String? reasonCode)  $default,) {final _that = this;
switch (_that) {
case _ProblemDetail():
return $default(_that.code,_that.detail,_that.requestId,_that.status,_that.title,_that.type,_that.schema,_that.activeDependents,_that.currentUsage,_that.errors,_that.field,_that.limitKey,_that.maxAllowed,_that.missingDependencies,_that.module,_that.params,_that.reasonCode);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String code,  String detail, @JsonKey(name: 'request_id')  String requestId,  int status,  String title,  String type, @JsonKey(name: '\$schema')  String? schema, @JsonKey(name: 'active_dependents')  List<String>? activeDependents, @JsonKey(name: 'current_usage')  int? currentUsage,  List<ErrorDetail>? errors,  String? field, @JsonKey(name: 'limit_key')  String? limitKey, @JsonKey(name: 'max_allowed')  int? maxAllowed, @JsonKey(name: 'missing_dependencies')  List<String>? missingDependencies,  String? module,  Map<String, String>? params, @JsonKey(name: 'reason_code')  String? reasonCode)?  $default,) {final _that = this;
switch (_that) {
case _ProblemDetail() when $default != null:
return $default(_that.code,_that.detail,_that.requestId,_that.status,_that.title,_that.type,_that.schema,_that.activeDependents,_that.currentUsage,_that.errors,_that.field,_that.limitKey,_that.maxAllowed,_that.missingDependencies,_that.module,_that.params,_that.reasonCode);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ProblemDetail implements ProblemDetail {
  const _ProblemDetail({required this.code, required this.detail, @JsonKey(name: 'request_id') required this.requestId, required this.status, required this.title, required this.type, @JsonKey(name: '\$schema') this.schema, @JsonKey(name: 'active_dependents') final  List<String>? activeDependents, @JsonKey(name: 'current_usage') this.currentUsage, final  List<ErrorDetail>? errors, this.field, @JsonKey(name: 'limit_key') this.limitKey, @JsonKey(name: 'max_allowed') this.maxAllowed, @JsonKey(name: 'missing_dependencies') final  List<String>? missingDependencies, this.module, final  Map<String, String>? params, @JsonKey(name: 'reason_code') this.reasonCode}): _activeDependents = activeDependents,_errors = errors,_missingDependencies = missingDependencies,_params = params;
  factory _ProblemDetail.fromJson(Map<String, dynamic> json) => _$ProblemDetailFromJson(json);

/// Código de erro de domínio do OdontoBit.
@override final  String code;
/// Descrição legível e segura para o cliente.
@override final  String detail;
/// Identificador de correlação da requisição.
@override@JsonKey(name: 'request_id') final  String requestId;
/// Código de status HTTP.
@override final  int status;
/// Resumo curto do erro HTTP.
@override final  String title;
/// URI de tipo do problema conforme RFC 9457.
@override final  String type;
/// A URL to the JSON Schema for this object.
/// Incorrect name has been replaced. Original name: `$schema`.
@override@JsonKey(name: '\$schema') final  String? schema;
/// Módulos dependentes ainda ativos quando o erro for MODULE_DEPENDENCY_CONFLICT.
 final  List<String>? _activeDependents;
/// Módulos dependentes ainda ativos quando o erro for MODULE_DEPENDENCY_CONFLICT.
@override@JsonKey(name: 'active_dependents') List<String>? get activeDependents {
  final value = _activeDependents;
  if (value == null) return null;
  if (_activeDependents is EqualUnmodifiableListView) return _activeDependents;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

/// Uso atual contabilizado quando o erro for PLAN_LIMIT_EXCEEDED.
@override@JsonKey(name: 'current_usage') final  int? currentUsage;
/// Detalhes por campo em erros de validação.
 final  List<ErrorDetail>? _errors;
/// Detalhes por campo em erros de validação.
@override List<ErrorDetail>? get errors {
  final value = _errors;
  if (value == null) return null;
  if (_errors is EqualUnmodifiableListView) return _errors;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

/// Campo afetado em erros de validação de domínio/localização.
@override final  String? field;
/// Chave da cota comercial excedida quando o erro for PLAN_LIMIT_EXCEEDED.
@override@JsonKey(name: 'limit_key') final  String? limitKey;
/// Teto máximo permitido pelo plano quando o erro for PLAN_LIMIT_EXCEEDED.
@override@JsonKey(name: 'max_allowed') final  int? maxAllowed;
/// Dependências obrigatórias ausentes quando o erro for MODULE_DEPENDENCY_CONFLICT.
 final  List<String>? _missingDependencies;
/// Dependências obrigatórias ausentes quando o erro for MODULE_DEPENDENCY_CONFLICT.
@override@JsonKey(name: 'missing_dependencies') List<String>? get missingDependencies {
  final value = _missingDependencies;
  if (value == null) return null;
  if (_missingDependencies is EqualUnmodifiableListView) return _missingDependencies;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

/// Código do módulo desativado quando o erro for MODULE_DISABLED.
@override final  String? module;
/// Parâmetros estruturados auxiliares para tradução no cliente.
 final  Map<String, String>? _params;
/// Parâmetros estruturados auxiliares para tradução no cliente.
@override Map<String, String>? get params {
  final value = _params;
  if (value == null) return null;
  if (_params is EqualUnmodifiableMapView) return _params;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}

/// Código estruturado traduzível do motivo da falha.
@override@JsonKey(name: 'reason_code') final  String? reasonCode;

/// Create a copy of ProblemDetail
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ProblemDetailCopyWith<_ProblemDetail> get copyWith => __$ProblemDetailCopyWithImpl<_ProblemDetail>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ProblemDetailToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ProblemDetail&&(identical(other.code, code) || other.code == code)&&(identical(other.detail, detail) || other.detail == detail)&&(identical(other.requestId, requestId) || other.requestId == requestId)&&(identical(other.status, status) || other.status == status)&&(identical(other.title, title) || other.title == title)&&(identical(other.type, type) || other.type == type)&&(identical(other.schema, schema) || other.schema == schema)&&const DeepCollectionEquality().equals(other._activeDependents, _activeDependents)&&(identical(other.currentUsage, currentUsage) || other.currentUsage == currentUsage)&&const DeepCollectionEquality().equals(other._errors, _errors)&&(identical(other.field, field) || other.field == field)&&(identical(other.limitKey, limitKey) || other.limitKey == limitKey)&&(identical(other.maxAllowed, maxAllowed) || other.maxAllowed == maxAllowed)&&const DeepCollectionEquality().equals(other._missingDependencies, _missingDependencies)&&(identical(other.module, module) || other.module == module)&&const DeepCollectionEquality().equals(other._params, _params)&&(identical(other.reasonCode, reasonCode) || other.reasonCode == reasonCode));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,code,detail,requestId,status,title,type,schema,const DeepCollectionEquality().hash(_activeDependents),currentUsage,const DeepCollectionEquality().hash(_errors),field,limitKey,maxAllowed,const DeepCollectionEquality().hash(_missingDependencies),module,const DeepCollectionEquality().hash(_params),reasonCode);

@override
String toString() {
  return 'ProblemDetail(code: $code, detail: $detail, requestId: $requestId, status: $status, title: $title, type: $type, schema: $schema, activeDependents: $activeDependents, currentUsage: $currentUsage, errors: $errors, field: $field, limitKey: $limitKey, maxAllowed: $maxAllowed, missingDependencies: $missingDependencies, module: $module, params: $params, reasonCode: $reasonCode)';
}


}

/// @nodoc
abstract mixin class _$ProblemDetailCopyWith<$Res> implements $ProblemDetailCopyWith<$Res> {
  factory _$ProblemDetailCopyWith(_ProblemDetail value, $Res Function(_ProblemDetail) _then) = __$ProblemDetailCopyWithImpl;
@override @useResult
$Res call({
 String code, String detail,@JsonKey(name: 'request_id') String requestId, int status, String title, String type,@JsonKey(name: '\$schema') String? schema,@JsonKey(name: 'active_dependents') List<String>? activeDependents,@JsonKey(name: 'current_usage') int? currentUsage, List<ErrorDetail>? errors, String? field,@JsonKey(name: 'limit_key') String? limitKey,@JsonKey(name: 'max_allowed') int? maxAllowed,@JsonKey(name: 'missing_dependencies') List<String>? missingDependencies, String? module, Map<String, String>? params,@JsonKey(name: 'reason_code') String? reasonCode
});




}
/// @nodoc
class __$ProblemDetailCopyWithImpl<$Res>
    implements _$ProblemDetailCopyWith<$Res> {
  __$ProblemDetailCopyWithImpl(this._self, this._then);

  final _ProblemDetail _self;
  final $Res Function(_ProblemDetail) _then;

/// Create a copy of ProblemDetail
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? code = null,Object? detail = null,Object? requestId = null,Object? status = null,Object? title = null,Object? type = null,Object? schema = freezed,Object? activeDependents = freezed,Object? currentUsage = freezed,Object? errors = freezed,Object? field = freezed,Object? limitKey = freezed,Object? maxAllowed = freezed,Object? missingDependencies = freezed,Object? module = freezed,Object? params = freezed,Object? reasonCode = freezed,}) {
  return _then(_ProblemDetail(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,detail: null == detail ? _self.detail : detail // ignore: cast_nullable_to_non_nullable
as String,requestId: null == requestId ? _self.requestId : requestId // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as int,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String,schema: freezed == schema ? _self.schema : schema // ignore: cast_nullable_to_non_nullable
as String?,activeDependents: freezed == activeDependents ? _self._activeDependents : activeDependents // ignore: cast_nullable_to_non_nullable
as List<String>?,currentUsage: freezed == currentUsage ? _self.currentUsage : currentUsage // ignore: cast_nullable_to_non_nullable
as int?,errors: freezed == errors ? _self._errors : errors // ignore: cast_nullable_to_non_nullable
as List<ErrorDetail>?,field: freezed == field ? _self.field : field // ignore: cast_nullable_to_non_nullable
as String?,limitKey: freezed == limitKey ? _self.limitKey : limitKey // ignore: cast_nullable_to_non_nullable
as String?,maxAllowed: freezed == maxAllowed ? _self.maxAllowed : maxAllowed // ignore: cast_nullable_to_non_nullable
as int?,missingDependencies: freezed == missingDependencies ? _self._missingDependencies : missingDependencies // ignore: cast_nullable_to_non_nullable
as List<String>?,module: freezed == module ? _self.module : module // ignore: cast_nullable_to_non_nullable
as String?,params: freezed == params ? _self._params : params // ignore: cast_nullable_to_non_nullable
as Map<String, String>?,reasonCode: freezed == reasonCode ? _self.reasonCode : reasonCode // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
