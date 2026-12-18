// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'update_auth_me_http_input_body.freezed.dart';
part 'update_auth_me_http_input_body.g.dart';

@Freezed()
abstract class UpdateAuthMeHttpInputBody with _$UpdateAuthMeHttpInputBody {
  const factory UpdateAuthMeHttpInputBody({
    /// Tag BCP 47 de idioma pessoal da interface, ou null para herdar da unidade/clínica.
    @JsonKey(name: 'preferred_locale') required String? preferredLocale,

    /// A URL to the JSON Schema for this object.
    /// Incorrect name has been replaced. Original name: `$schema`.
    @JsonKey(name: '\$schema') String? schema,
  }) = _UpdateAuthMeHttpInputBody;

  factory UpdateAuthMeHttpInputBody.fromJson(Map<String, Object?> json) =>
      _$UpdateAuthMeHttpInputBodyFromJson(json);
}
