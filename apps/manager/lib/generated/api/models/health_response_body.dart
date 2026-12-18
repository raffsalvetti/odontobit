// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'health_response_body.freezed.dart';
part 'health_response_body.g.dart';

@Freezed()
abstract class HealthResponseBody with _$HealthResponseBody {
  const factory HealthResponseBody({
    /// Estado atual do serviço.
    required String status,

    /// A URL to the JSON Schema for this object.
    /// Incorrect name has been replaced. Original name: `$schema`.
    @JsonKey(name: '\$schema') String? schema,
  }) = _HealthResponseBody;

  factory HealthResponseBody.fromJson(Map<String, Object?> json) =>
      _$HealthResponseBodyFromJson(json);
}
