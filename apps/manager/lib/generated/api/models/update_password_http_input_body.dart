// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'update_password_http_input_body.freezed.dart';
part 'update_password_http_input_body.g.dart';

@Freezed()
abstract class UpdatePasswordHttpInputBody with _$UpdatePasswordHttpInputBody {
  const factory UpdatePasswordHttpInputBody({
    /// Nova senha validada contra NIST SP 800-63B e tenants.password_policy_json.
    @JsonKey(name: 'new_password') required String newPassword,

    /// A URL to the JSON Schema for this object.
    /// Incorrect name has been replaced. Original name: `$schema`.
    @JsonKey(name: '\$schema') String? schema,
  }) = _UpdatePasswordHttpInputBody;

  factory UpdatePasswordHttpInputBody.fromJson(Map<String, Object?> json) =>
      _$UpdatePasswordHttpInputBodyFromJson(json);
}
