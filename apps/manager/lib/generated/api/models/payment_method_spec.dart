// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:freezed_annotation/freezed_annotation.dart';

part 'payment_method_spec.freezed.dart';
part 'payment_method_spec.g.dart';

@Freezed()
abstract class PaymentMethodSpec with _$PaymentMethodSpec {
  const factory PaymentMethodSpec({
    /// Código canônico do meio de pagamento.
    required String code,

    /// Rótulo padrão de fallback.
    @JsonKey(name: 'fallback_label') required String fallbackLabel,

    /// Chave i18n (.arb) do rótulo localizado.
    @JsonKey(name: 'label_key') required String labelKey,
  }) = _PaymentMethodSpec;

  factory PaymentMethodSpec.fromJson(Map<String, Object?> json) =>
      _$PaymentMethodSpecFromJson(json);
}
