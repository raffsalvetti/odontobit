// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'eligible_technical_director.freezed.dart';
part 'eligible_technical_director.g.dart';

@Freezed()
abstract class EligibleTechnicalDirector with _$EligibleTechnicalDirector {
  const factory EligibleTechnicalDirector({
    /// Nome completo do cirurgião-dentista.
    @JsonKey(name: 'full_name') required String fullName,

    /// Registro de conselho formatado (ex.: CRO-SP 12345).
    @JsonKey(name: 'license_formatted') required String licenseFormatted,

    /// UUID do usuário cirurgião-dentista ativo no tenant.
    @JsonKey(name: 'user_id') required String userId,
  }) = _EligibleTechnicalDirector;

  factory EligibleTechnicalDirector.fromJson(Map<String, Object?> json) =>
      _$EligibleTechnicalDirectorFromJson(json);
}
