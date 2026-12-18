// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'payment_method_spec.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_PaymentMethodSpec _$PaymentMethodSpecFromJson(Map<String, dynamic> json) =>
    _PaymentMethodSpec(
      code: json['code'] as String,
      fallbackLabel: json['fallback_label'] as String,
      labelKey: json['label_key'] as String,
    );

Map<String, dynamic> _$PaymentMethodSpecToJson(_PaymentMethodSpec instance) =>
    <String, dynamic>{
      'code': instance.code,
      'fallback_label': instance.fallbackLabel,
      'label_key': instance.labelKey,
    };
