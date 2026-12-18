// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

import 'client_localization_metadata.dart';

part 'public_localization_countries_response_body.freezed.dart';
part 'public_localization_countries_response_body.g.dart';

@Freezed()
abstract class PublicLocalizationCountriesResponseBody
    with _$PublicLocalizationCountriesResponseBody {
  const factory PublicLocalizationCountriesResponseBody({
    /// Lista tipada dos pacotes de localização disponíveis em memória.
    required List<ClientLocalizationMetadata> items,

    /// A URL to the JSON Schema for this object.
    /// Incorrect name has been replaced. Original name: `$schema`.
    @JsonKey(name: '\$schema') String? schema,
  }) = _PublicLocalizationCountriesResponseBody;

  factory PublicLocalizationCountriesResponseBody.fromJson(
    Map<String, Object?> json,
  ) => _$PublicLocalizationCountriesResponseBodyFromJson(json);
}
