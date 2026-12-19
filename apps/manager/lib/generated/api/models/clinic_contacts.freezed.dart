// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'clinic_contacts.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ClinicContacts {

/// E-mail institucional de contato da clínica.
 String? get email;/// Telefone institucional em formato E.164 (ex.: +5511999998888).
 String? get phone;/// Links ou perfis em redes sociais da clínica.
@JsonKey(name: 'social_links') Map<String, String>? get socialLinks;/// Website institucional da clínica.
 String? get website;/// WhatsApp institucional em formato E.164 (ex.: +5511999998888).
 String? get whatsapp;
/// Create a copy of ClinicContacts
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ClinicContactsCopyWith<ClinicContacts> get copyWith => _$ClinicContactsCopyWithImpl<ClinicContacts>(this as ClinicContacts, _$identity);

  /// Serializes this ClinicContacts to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ClinicContacts&&(identical(other.email, email) || other.email == email)&&(identical(other.phone, phone) || other.phone == phone)&&const DeepCollectionEquality().equals(other.socialLinks, socialLinks)&&(identical(other.website, website) || other.website == website)&&(identical(other.whatsapp, whatsapp) || other.whatsapp == whatsapp));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,email,phone,const DeepCollectionEquality().hash(socialLinks),website,whatsapp);

@override
String toString() {
  return 'ClinicContacts(email: $email, phone: $phone, socialLinks: $socialLinks, website: $website, whatsapp: $whatsapp)';
}


}

/// @nodoc
abstract mixin class $ClinicContactsCopyWith<$Res>  {
  factory $ClinicContactsCopyWith(ClinicContacts value, $Res Function(ClinicContacts) _then) = _$ClinicContactsCopyWithImpl;
@useResult
$Res call({
 String? email, String? phone,@JsonKey(name: 'social_links') Map<String, String>? socialLinks, String? website, String? whatsapp
});




}
/// @nodoc
class _$ClinicContactsCopyWithImpl<$Res>
    implements $ClinicContactsCopyWith<$Res> {
  _$ClinicContactsCopyWithImpl(this._self, this._then);

  final ClinicContacts _self;
  final $Res Function(ClinicContacts) _then;

/// Create a copy of ClinicContacts
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? email = freezed,Object? phone = freezed,Object? socialLinks = freezed,Object? website = freezed,Object? whatsapp = freezed,}) {
  return _then(_self.copyWith(
email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,socialLinks: freezed == socialLinks ? _self.socialLinks : socialLinks // ignore: cast_nullable_to_non_nullable
as Map<String, String>?,website: freezed == website ? _self.website : website // ignore: cast_nullable_to_non_nullable
as String?,whatsapp: freezed == whatsapp ? _self.whatsapp : whatsapp // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ClinicContacts].
extension ClinicContactsPatterns on ClinicContacts {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ClinicContacts value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ClinicContacts() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ClinicContacts value)  $default,){
final _that = this;
switch (_that) {
case _ClinicContacts():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ClinicContacts value)?  $default,){
final _that = this;
switch (_that) {
case _ClinicContacts() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? email,  String? phone, @JsonKey(name: 'social_links')  Map<String, String>? socialLinks,  String? website,  String? whatsapp)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ClinicContacts() when $default != null:
return $default(_that.email,_that.phone,_that.socialLinks,_that.website,_that.whatsapp);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? email,  String? phone, @JsonKey(name: 'social_links')  Map<String, String>? socialLinks,  String? website,  String? whatsapp)  $default,) {final _that = this;
switch (_that) {
case _ClinicContacts():
return $default(_that.email,_that.phone,_that.socialLinks,_that.website,_that.whatsapp);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? email,  String? phone, @JsonKey(name: 'social_links')  Map<String, String>? socialLinks,  String? website,  String? whatsapp)?  $default,) {final _that = this;
switch (_that) {
case _ClinicContacts() when $default != null:
return $default(_that.email,_that.phone,_that.socialLinks,_that.website,_that.whatsapp);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ClinicContacts implements ClinicContacts {
  const _ClinicContacts({this.email, this.phone, @JsonKey(name: 'social_links') final  Map<String, String>? socialLinks, this.website, this.whatsapp}): _socialLinks = socialLinks;
  factory _ClinicContacts.fromJson(Map<String, dynamic> json) => _$ClinicContactsFromJson(json);

/// E-mail institucional de contato da clínica.
@override final  String? email;
/// Telefone institucional em formato E.164 (ex.: +5511999998888).
@override final  String? phone;
/// Links ou perfis em redes sociais da clínica.
 final  Map<String, String>? _socialLinks;
/// Links ou perfis em redes sociais da clínica.
@override@JsonKey(name: 'social_links') Map<String, String>? get socialLinks {
  final value = _socialLinks;
  if (value == null) return null;
  if (_socialLinks is EqualUnmodifiableMapView) return _socialLinks;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}

/// Website institucional da clínica.
@override final  String? website;
/// WhatsApp institucional em formato E.164 (ex.: +5511999998888).
@override final  String? whatsapp;

/// Create a copy of ClinicContacts
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ClinicContactsCopyWith<_ClinicContacts> get copyWith => __$ClinicContactsCopyWithImpl<_ClinicContacts>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ClinicContactsToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ClinicContacts&&(identical(other.email, email) || other.email == email)&&(identical(other.phone, phone) || other.phone == phone)&&const DeepCollectionEquality().equals(other._socialLinks, _socialLinks)&&(identical(other.website, website) || other.website == website)&&(identical(other.whatsapp, whatsapp) || other.whatsapp == whatsapp));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,email,phone,const DeepCollectionEquality().hash(_socialLinks),website,whatsapp);

@override
String toString() {
  return 'ClinicContacts(email: $email, phone: $phone, socialLinks: $socialLinks, website: $website, whatsapp: $whatsapp)';
}


}

/// @nodoc
abstract mixin class _$ClinicContactsCopyWith<$Res> implements $ClinicContactsCopyWith<$Res> {
  factory _$ClinicContactsCopyWith(_ClinicContacts value, $Res Function(_ClinicContacts) _then) = __$ClinicContactsCopyWithImpl;
@override @useResult
$Res call({
 String? email, String? phone,@JsonKey(name: 'social_links') Map<String, String>? socialLinks, String? website, String? whatsapp
});




}
/// @nodoc
class __$ClinicContactsCopyWithImpl<$Res>
    implements _$ClinicContactsCopyWith<$Res> {
  __$ClinicContactsCopyWithImpl(this._self, this._then);

  final _ClinicContacts _self;
  final $Res Function(_ClinicContacts) _then;

/// Create a copy of ClinicContacts
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? email = freezed,Object? phone = freezed,Object? socialLinks = freezed,Object? website = freezed,Object? whatsapp = freezed,}) {
  return _then(_ClinicContacts(
email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,socialLinks: freezed == socialLinks ? _self._socialLinks : socialLinks // ignore: cast_nullable_to_non_nullable
as Map<String, String>?,website: freezed == website ? _self.website : website // ignore: cast_nullable_to_non_nullable
as String?,whatsapp: freezed == whatsapp ? _self.whatsapp : whatsapp // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
