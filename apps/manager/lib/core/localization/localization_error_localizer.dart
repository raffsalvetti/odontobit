import 'package:odontobit/generated/api/export.dart';
import 'package:odontobit/generated/l10n/app_localizations.dart';

/// Resolve rótulos localizados a partir de `labelKey` e `fallbackLabel` de
/// `ClientLocalizationMetadata` sem hardcode de país (`ADR-0008`).
String resolveLocalizationLabel(
  AppLocalizations l10n,
  String labelKey,
  String fallbackLabel,
) {
  switch (labelKey) {
    case 'loc.generic.doc.tax_id':
      return l10n.locGenericDocTaxId;
    case 'loc.generic.address.postal_code':
      return l10n.locGenericAddressPostalCode;
    case 'loc.generic.address.state':
      return l10n.locGenericAddressState;
  }
  final trimmed = fallbackLabel.trim();
  return trimmed.isNotEmpty ? trimmed : labelKey;
}

/// Traduz erros estruturados `422 INVALID_COUNTRY_DOCUMENT` (`field` + `reason_code` + `params`)
/// emitidos pelo `CountryPack` no backend para uma mensagem amigável localizada via `.arb`.
String localizeCountryValidationError({
  required AppLocalizations l10n,
  required ClientLocalizationMetadata? metadata,
  String? entityTypeApi,
  String? field,
  String? reasonCode,
  Map<String, String>? params,
  String? fallbackDetail,
}) {
  final normalizedReason = reasonCode?.trim().toUpperCase() ?? '';
  if (normalizedReason.isEmpty) {
    return fallbackDetail ?? l10n.errorGeneric;
  }

  final fieldLabel = resolveFieldDisplayLabel(
    l10n: l10n,
    metadata: metadata,
    entityTypeApi: entityTypeApi,
    field: field,
    params: params,
  );

  final expectedLength = params?['expected_length']?.trim();

  return switch (normalizedReason) {
    'INVALID_CHECK_DIGIT' => l10n.locErrInvalidCheckDigit(fieldLabel),
    'INVALID_LENGTH' =>
      (expectedLength != null && expectedLength.isNotEmpty)
          ? l10n.locErrInvalidLengthExpected(fieldLabel, expectedLength)
          : l10n.locErrInvalidLength(fieldLabel),
    'UNSUPPORTED_DOC_TYPE' => l10n.locErrUnsupportedDocType(fieldLabel),
    'INVALID_POSTAL_CODE' => l10n.locErrInvalidPostalCode(fieldLabel),
    'INVALID_REGION' => l10n.locErrInvalidRegion(fieldLabel),
    'REQUIRED_METADATA' => l10n.locErrRequiredMetadata(fieldLabel),
    'UNKNOWN_METADATA_KEY' => l10n.locErrUnknownMetadataKey(fieldLabel),
    'INVALID_FORMAT' =>
      (expectedLength != null && expectedLength.isNotEmpty)
          ? l10n.locErrInvalidFormatExpectedLength(fieldLabel, expectedLength)
          : l10n.locErrInvalidFormat(fieldLabel),
    _ => l10n.locErrGenericField(fieldLabel),
  };
}

/// Resolve o nome legível de um campo retornado no `ProblemDetail.field` usando
/// `ClientLocalizationMetadata` e `AppLocalizations` (zero hardcode de país).
String resolveFieldDisplayLabel({
  required AppLocalizations l10n,
  required ClientLocalizationMetadata? metadata,
  String? entityTypeApi,
  String? field,
  Map<String, String>? params,
}) {
  final cleanField = field?.trim() ?? '';

  if (cleanField == 'tax_id' || cleanField == 'tax_id_type') {
    final docTypes =
        metadata?.clinicTaxIdTypes ?? const <ClinicTaxIdTypeSpec>[];
    final targetEntity = entityTypeApi?.trim().toUpperCase();
    for (final spec in docTypes) {
      if (targetEntity != null &&
          targetEntity.isNotEmpty &&
          spec.entityType.toUpperCase() == targetEntity) {
        return resolveLocalizationLabel(
          l10n,
          spec.labelKey,
          spec.fallbackLabel,
        );
      }
    }
    final paramDocType = params?['doc_type']?.trim().toUpperCase();
    if (paramDocType != null && paramDocType.isNotEmpty) {
      for (final spec in docTypes) {
        if (spec.code.toUpperCase() == paramDocType) {
          return resolveLocalizationLabel(
            l10n,
            spec.labelKey,
            spec.fallbackLabel,
          );
        }
      }
      return paramDocType;
    }
    if (docTypes.isNotEmpty) {
      final first = docTypes.first;
      return resolveLocalizationLabel(
        l10n,
        first.labelKey,
        first.fallbackLabel,
      );
    }
    return l10n.locGenericDocTaxId;
  }

  if (cleanField == 'address.postal_code') {
    final schema = metadata?.addressSchema;
    if (schema != null) {
      return resolveLocalizationLabel(
        l10n,
        schema.postalCodeLabelKey,
        schema.fallbackPostalCodeLabel,
      );
    }
    return l10n.locGenericAddressPostalCode;
  }

  if (cleanField == 'address.state') {
    final schema = metadata?.addressSchema;
    if (schema != null) {
      return resolveLocalizationLabel(
        l10n,
        schema.stateLabelKey,
        schema.fallbackStateLabel,
      );
    }
    return l10n.locGenericAddressState;
  }

  if (cleanField == 'address.country') {
    return l10n.clinicProfileAddressCountryLabel;
  }

  if (cleanField.startsWith('country_metadata.')) {
    final metaKey = cleanField.substring('country_metadata.'.length);
    final extraFields =
        metadata?.extraClinicFields ?? const <ExtraClinicFieldSpec>[];
    for (final spec in extraFields) {
      if (spec.key == metaKey) {
        return resolveLocalizationLabel(
          l10n,
          spec.labelKey,
          spec.fallbackLabel,
        );
      }
    }
    final keyParam = params?['key']?.trim();
    if (keyParam != null && keyParam.isNotEmpty) {
      return keyParam;
    }
    return metaKey;
  }

  return switch (cleanField) {
    'legal_name' => l10n.clinicProfileLegalNameLabel,
    'trade_name' => l10n.clinicProfileTradeNameLabel,
    'entity_type' => l10n.clinicProfileEntityTypeLabel,
    'primary_color' => l10n.clinicProfilePrimaryColorLabel,
    'sanitary_license_expires_at' =>
      l10n.clinicProfileSanitaryLicenseExpiresLabel,
    'technical_director_user_id' => l10n.clinicProfileTechnicalDirectorLabel,
    'contacts.phone' => l10n.clinicProfileContactPhoneLabel,
    'contacts.whatsapp' => l10n.clinicProfileContactWhatsappLabel,
    'contacts.email' => l10n.clinicProfileContactEmailLabel,
    'contacts.website' => l10n.clinicProfileContactWebsiteLabel,
    _ => cleanField.isNotEmpty ? cleanField : l10n.locGenericDocTaxId,
  };
}
