// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'select_option_spec.freezed.dart';
part 'select_option_spec.g.dart';

@Freezed()
abstract class SelectOptionSpec with _$SelectOptionSpec {
  const factory SelectOptionSpec({
    /// Rótulo padrão de fallback.
    @JsonKey(name: 'fallback_label') required String fallbackLabel,

    /// Chave i18n (.arb) do rótulo localizado.
    @JsonKey(name: 'label_key') required String labelKey,

    /// Valor canônico persistido no backend.
    required String value,
  }) = _SelectOptionSpec;

  factory SelectOptionSpec.fromJson(Map<String, Object?> json) =>
      _$SelectOptionSpecFromJson(json);
}
