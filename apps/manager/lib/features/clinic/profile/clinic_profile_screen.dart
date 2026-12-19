import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:odontobit/app/keys/widget_keys.dart';
import 'package:odontobit/app/theme/app_semantic_colors.dart';
import 'package:odontobit/app/theme/app_tokens.dart';
import 'package:odontobit/core/auth/permission_codes.dart';
import 'package:odontobit/core/formatting/declarative_mask_formatter.dart';
import 'package:odontobit/core/localization/localization_error_localizer.dart';
import 'package:odontobit/core/session/session_bootstrap_provider.dart';
import 'package:odontobit/core/session/session_state.dart';
import 'package:odontobit/features/clinic/profile/branding_file_picker.dart';
import 'package:odontobit/features/clinic/profile/clinic_profile_controller.dart';
import 'package:odontobit/generated/api/export.dart';
import 'package:odontobit/generated/l10n/app_localizations.dart';

/// Tela Configurações -> Dados da Clínica e Identidade Visual (`US-02-01a`).
class ClinicProfileScreen extends ConsumerStatefulWidget {
  const ClinicProfileScreen({super.key});

  @override
  ConsumerState<ClinicProfileScreen> createState() =>
      _ClinicProfileScreenState();
}

class _ClinicProfileScreenState extends ConsumerState<ClinicProfileScreen> {
  final TextEditingController _legalNameController = TextEditingController();
  final TextEditingController _tradeNameController = TextEditingController();
  final TextEditingController _taxIdController = TextEditingController();
  final TextEditingController _healthFacilityRegController =
      TextEditingController();
  final TextEditingController _sanitaryLicenseNumController =
      TextEditingController();
  final TextEditingController _sanitaryLicenseExpiresController =
      TextEditingController();
  final TextEditingController _streetController = TextEditingController();
  final TextEditingController _numberController = TextEditingController();
  final TextEditingController _complementController = TextEditingController();
  final TextEditingController _districtController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _stateController = TextEditingController();
  final TextEditingController _postalCodeController = TextEditingController();
  final TextEditingController _countryController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _whatsappController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _websiteController = TextEditingController();
  final TextEditingController _primaryColorController = TextEditingController();
  final TextEditingController _footerTextController = TextEditingController();

  final Map<String, TextEditingController> _extraTextControllers =
      <String, TextEditingController>{};
  final Map<String, String?> _extraEnumValues = <String, String?>{};

  ClinicProfileDtoEntityType _entityType =
      ClinicProfileDtoEntityType.organization;
  String? _selectedTechnicalDirectorId;
  String? _syncedSignature;
  String? _syncedUnitId;
  int? _syncedVersion;
  String _initialTaxIdText = '';
  String _initialPostalCodeText = '';
  String _initialCountryText = '';
  final Map<String, String> _initialExtraValues = <String, String>{};
  final Map<String, String> _clientFieldErrors = <String, String>{};
  final Set<String> _clearedServerErrorFields = <String>{};

  @override
  void initState() {
    super.initState();
    _primaryColorController.addListener(_onColorChanged);
  }

  void _onColorChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _primaryColorController.removeListener(_onColorChanged);
    _legalNameController.dispose();
    _tradeNameController.dispose();
    _taxIdController.dispose();
    _healthFacilityRegController.dispose();
    _sanitaryLicenseNumController.dispose();
    _sanitaryLicenseExpiresController.dispose();
    _streetController.dispose();
    _numberController.dispose();
    _complementController.dispose();
    _districtController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _postalCodeController.dispose();
    _countryController.dispose();
    _phoneController.dispose();
    _whatsappController.dispose();
    _emailController.dispose();
    _websiteController.dispose();
    _primaryColorController.dispose();
    _footerTextController.dispose();
    for (final ctrl in _extraTextControllers.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  TextEditingController _extraControllerFor(String key) {
    return _extraTextControllers.putIfAbsent(key, TextEditingController.new);
  }

  void _syncFromProfileIfChanged(ClinicProfileUiState uiState) {
    final profile = uiState.profile;
    if (profile == null) {
      return;
    }
    final signature =
        '${profile.unitId}|${profile.version}|${profile.entityType.json}|'
        '${profile.legalName}|${profile.tradeName}|${profile.taxIdFormatted ?? profile.taxIdNormalized ?? ''}';
    if (_syncedSignature == signature) {
      return;
    }

    // Após upload de logomarca, apenas version e URLs de branding mudam; preserva edições locais não salvas.
    if (uiState.feedbackKind == ClinicProfileFeedbackKind.logoUpdated &&
        _syncedUnitId == profile.unitId &&
        _syncedVersion != null) {
      _syncedSignature = signature;
      _syncedVersion = profile.version;
      return;
    }

    _syncedSignature = signature;
    _syncedUnitId = profile.unitId;
    _syncedVersion = profile.version;

    _entityType = profile.entityType;
    _selectedTechnicalDirectorId = profile.technicalDirectorUserId;
    _legalNameController.text = profile.legalName;
    _tradeNameController.text = profile.tradeName;
    final initialTaxId =
        (profile.taxIdFormatted ?? profile.taxIdNormalized ?? '').trim();
    _initialTaxIdText = initialTaxId;
    _taxIdController.text = initialTaxId;
    _healthFacilityRegController.text = profile.healthFacilityReg ?? '';
    _sanitaryLicenseNumController.text = profile.sanitaryLicenseNum ?? '';
    _sanitaryLicenseExpiresController.text =
        profile.sanitaryLicenseExpiresAt ?? '';
    _streetController.text = profile.address.street ?? '';
    _numberController.text = profile.address.number ?? '';
    _complementController.text = profile.address.complement ?? '';
    _districtController.text = profile.address.district ?? '';
    _cityController.text = profile.address.city ?? '';
    _stateController.text = profile.address.state ?? '';
    _initialPostalCodeText = (profile.address.postalCode ?? '').trim();
    _postalCodeController.text = _initialPostalCodeText;
    _initialCountryText = (profile.address.country ?? '').trim();
    _countryController.text = _initialCountryText;
    _phoneController.text = profile.contacts.phone ?? '';
    _whatsappController.text = profile.contacts.whatsapp ?? '';
    _emailController.text = profile.contacts.email ?? '';
    _websiteController.text = profile.contacts.website ?? '';
    _primaryColorController.text = profile.primaryColor ?? '';
    _footerTextController.text = profile.footerText ?? '';

    _extraEnumValues.clear();
    _initialExtraValues.clear();
    _clientFieldErrors.clear();
    _clearedServerErrorFields.clear();
    for (final ctrl in _extraTextControllers.values) {
      ctrl.clear();
    }
    for (final entry in profile.countryMetadata.entries) {
      final valueStr = entry.value?.toString() ?? '';
      _extraControllerFor(entry.key).text = valueStr;
      _extraEnumValues[entry.key] = valueStr.isEmpty ? null : valueStr;
      _initialExtraValues[entry.key] = valueStr.trim();
    }
  }

  void _clearFieldError(String fieldKey) {
    if (_clientFieldErrors.containsKey(fieldKey) ||
        !_clearedServerErrorFields.contains(fieldKey)) {
      setState(() {
        _clientFieldErrors.remove(fieldKey);
        _clearedServerErrorFields.add(fieldKey);
      });
    }
  }

  Map<String, String> _buildEffectiveFieldErrors({
    required AppLocalizations l10n,
    required ClientLocalizationMetadata? metadata,
    required String entityTypeApi,
    required ClinicProfileUiState uiState,
  }) {
    final combined = <String, String>{};
    if (uiState.feedbackKind ==
            ClinicProfileFeedbackKind.countryDocumentError &&
        uiState.errorField != null &&
        uiState.errorField!.trim().isNotEmpty) {
      final key = uiState.errorField!.trim();
      if (!_clearedServerErrorFields.contains(key)) {
        combined[key] = localizeCountryValidationError(
          l10n: l10n,
          metadata: metadata,
          entityTypeApi: entityTypeApi,
          field: uiState.errorField,
          reasonCode: uiState.errorReasonCode,
          params: uiState.errorParams,
          fallbackDetail: uiState.errorDetail,
        );
      }
    }
    for (final entry in uiState.serverFieldErrors.entries) {
      if (!_clearedServerErrorFields.contains(entry.key)) {
        combined[entry.key] = entry.value;
      }
    }
    combined.addAll(_clientFieldErrors);
    return combined;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final permissions = ref.watch(permissionsProvider);
    final tenantStatus = ref.watch(tenantStatusProvider);
    final metadata = ref.watch(localizationProvider);
    final uiAsync = ref.watch(clinicProfileControllerProvider);
    final uiState = uiAsync.valueOrNull ?? const ClinicProfileUiState();

    final hasClinicEdit = hasRbacPermission(
      permissions,
      PermissionCodes.clinicEdit,
    );
    final isReadOnlyTenant = tenantStatus == TenantStatus.readOnly;
    final canEdit =
        hasClinicEdit &&
        !isReadOnlyTenant &&
        !uiState.isSaving &&
        !uiState.isUploadingLogo;

    _syncFromProfileIfChanged(uiState);

    final entityTypeApi = _entityType == ClinicProfileDtoEntityType.individual
        ? 'INDIVIDUAL'
        : 'ORGANIZATION';
    final taxIdSpec = _resolveTaxIdSpec(metadata, entityTypeApi);
    final extraFields = _resolveVisibleExtraFields(metadata, entityTypeApi);
    final fieldErrors = _buildEffectiveFieldErrors(
      l10n: l10n,
      metadata: metadata,
      entityTypeApi: entityTypeApi,
      uiState: uiState,
    );
    final hasClientValidationErrors = _clientFieldErrors.isNotEmpty;
    final showActionFeedbackBanner =
        hasClientValidationErrors ||
        (uiState.feedbackKind != ClinicProfileFeedbackKind.none &&
            uiState.feedbackKind != ClinicProfileFeedbackKind.saved &&
            uiState.feedbackKind != ClinicProfileFeedbackKind.logoUpdated);

    return Scaffold(
      key: AppWidgetKeys.clinicProfileScreen,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppLayout.formMaxWidth,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    l10n.clinicProfileTitle,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (!hasClinicEdit && !isReadOnlyTenant)
                    _ReadOnlyPermissionNotice(
                      message: l10n.clinicProfileReadOnlyPermissionNotice,
                    ),
                  if (uiAsync.isLoading && uiState.profile == null)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else ...<Widget>[
                    _buildInstitutionalCard(
                      context: context,
                      l10n: l10n,
                      profile: uiState.profile,
                      taxIdSpec: taxIdSpec,
                      fieldErrors: fieldErrors,
                      canEdit: canEdit,
                    ),
                    if (extraFields.isNotEmpty) ...<Widget>[
                      const SizedBox(height: AppSpacing.lg),
                      _buildRegionalExtrasCard(
                        context: context,
                        l10n: l10n,
                        extraFields: extraFields,
                        fieldErrors: fieldErrors,
                        canEdit: canEdit,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    _buildAddressCard(
                      context: context,
                      l10n: l10n,
                      addressSchema: metadata?.addressSchema,
                      fieldErrors: fieldErrors,
                      canEdit: canEdit,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _buildContactsCard(
                      context: context,
                      l10n: l10n,
                      fieldErrors: fieldErrors,
                      canEdit: canEdit,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _buildBrandingCard(
                      context: context,
                      l10n: l10n,
                      uiState: uiState,
                      fieldErrors: fieldErrors,
                      canEdit: canEdit,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (showActionFeedbackBanner)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: _FeedbackBanner(
                          key: AppWidgetKeys.clinicProfileFeedbackBanner,
                          uiState: uiState,
                          l10n: l10n,
                          metadata: metadata,
                          entityTypeApi: entityTypeApi,
                          clientValidationErrorCount: _clientFieldErrors.length,
                          onReload: () {
                            unawaited(
                              ref
                                  .read(
                                    clinicProfileControllerProvider.notifier,
                                  )
                                  .reload(),
                            );
                          },
                        ),
                      ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.icon(
                        key: AppWidgetKeys.clinicProfileSaveButton,
                        onPressed: canEdit && uiState.profile != null
                            ? () => unawaited(_saveProfile(taxIdSpec))
                            : null,
                        icon: uiState.isSaving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.save_outlined),
                        label: Text(l10n.clinicProfileSaveButton),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInstitutionalCard({
    required BuildContext context,
    required AppLocalizations l10n,
    required ClinicProfileDto? profile,
    required ClinicTaxIdTypeSpec? taxIdSpec,
    required Map<String, String> fieldErrors,
    required bool canEdit,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final semantic = AppSemanticColors.maybeOf(context);

    final taxLabel = taxIdSpec != null
        ? resolveLocalizationLabel(
            l10n,
            taxIdSpec.labelKey,
            taxIdSpec.fallbackLabel,
          )
        : l10n.locGenericDocTaxId;
    final taxMask = taxIdSpec?.mask?.trim();
    final taxFormatters = (taxMask != null && taxMask.isNotEmpty)
        ? <TextInputFormatter>[DeclarativeMaskFormatter(taxMask)]
        : const <TextInputFormatter>[];

    final directors =
        profile?.eligibleTechnicalDirectors ??
        const <EligibleTechnicalDirector>[];
    final validDirectorIds = directors.map((d) => d.userId).toSet();
    final effectiveDirectorValue =
        _selectedTechnicalDirectorId != null &&
            validDirectorIds.contains(_selectedTechnicalDirectorId)
        ? _selectedTechnicalDirectorId
        : null;

    final showClinicalDocsWarning =
        profile != null &&
        (!profile.clinicalDocsReady || effectiveDirectorValue == null);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              l10n.clinicProfileInstitutionSectionTitle,
              style: textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.clinicProfileEntityTypeLabel,
              style: textTheme.labelMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            SegmentedButton<ClinicProfileDtoEntityType>(
              key: AppWidgetKeys.clinicProfileEntityTypeSelector,
              selected: <ClinicProfileDtoEntityType>{_entityType},
              segments: <ButtonSegment<ClinicProfileDtoEntityType>>[
                ButtonSegment<ClinicProfileDtoEntityType>(
                  value: ClinicProfileDtoEntityType.individual,
                  label: Text(l10n.clinicProfileEntityTypeIndividual),
                  icon: const Icon(Icons.person_outline),
                ),
                ButtonSegment<ClinicProfileDtoEntityType>(
                  value: ClinicProfileDtoEntityType.organization,
                  label: Text(l10n.clinicProfileEntityTypeOrganization),
                  icon: const Icon(Icons.business_outlined),
                ),
              ],
              onSelectionChanged: canEdit
                  ? (selection) {
                      if (selection.isNotEmpty) {
                        setState(() {
                          _entityType = selection.first;
                          _clientFieldErrors.remove('tax_id');
                          _clearedServerErrorFields.add('tax_id');
                        });
                      }
                    }
                  : null,
            ),
            const SizedBox(height: AppSpacing.md),
            _ResponsiveFieldPair(
              first: TextField(
                key: AppWidgetKeys.clinicProfileLegalNameField,
                controller: _legalNameController,
                enabled: canEdit,
                readOnly: !canEdit,
                onChanged: (_) => _clearFieldError('legal_name'),
                decoration: InputDecoration(
                  labelText: l10n.clinicProfileLegalNameLabel,
                  errorText: fieldErrors['legal_name'],
                ),
              ),
              second: TextField(
                key: AppWidgetKeys.clinicProfileTradeNameField,
                controller: _tradeNameController,
                enabled: canEdit,
                readOnly: !canEdit,
                onChanged: (_) => _clearFieldError('trade_name'),
                decoration: InputDecoration(
                  labelText: l10n.clinicProfileTradeNameLabel,
                  errorText: fieldErrors['trade_name'],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _ResponsiveFieldPair(
              first: TextField(
                key: AppWidgetKeys.clinicProfileTaxIdField,
                controller: _taxIdController,
                enabled: canEdit,
                readOnly: !canEdit,
                inputFormatters: taxFormatters,
                onChanged: (_) => _clearFieldError('tax_id'),
                decoration: InputDecoration(
                  labelText: taxLabel,
                  hintText: taxIdSpec?.mask,
                  errorText:
                      fieldErrors['tax_id'] ?? fieldErrors['tax_id_type'],
                ),
              ),
              second: TextField(
                controller: _healthFacilityRegController,
                enabled: canEdit,
                readOnly: !canEdit,
                decoration: InputDecoration(
                  labelText: l10n.clinicProfileHealthFacilityRegLabel,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _ResponsiveFieldPair(
              first: TextField(
                controller: _sanitaryLicenseNumController,
                enabled: canEdit,
                readOnly: !canEdit,
                decoration: InputDecoration(
                  labelText: l10n.clinicProfileSanitaryLicenseNumLabel,
                ),
              ),
              second: TextField(
                key: AppWidgetKeys.clinicProfileSanitaryLicenseExpiresField,
                controller: _sanitaryLicenseExpiresController,
                enabled: canEdit,
                readOnly: true,
                onTap: canEdit ? () => unawaited(_pickExpiryDate()) : null,
                decoration: InputDecoration(
                  labelText: l10n.clinicProfileSanitaryLicenseExpiresLabel,
                  errorText: fieldErrors['sanitary_license_expires_at'],
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      if (canEdit &&
                          _sanitaryLicenseExpiresController.text.isNotEmpty)
                        IconButton(
                          tooltip: l10n.clinicProfileClearDateTooltip,
                          onPressed: () {
                            setState(_sanitaryLicenseExpiresController.clear);
                          },
                          icon: const Icon(Icons.clear),
                        ),
                      const Padding(
                        padding: EdgeInsets.only(right: AppSpacing.sm),
                        child: Icon(Icons.calendar_today_outlined),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            InputDecorator(
              decoration: InputDecoration(
                labelText: l10n.clinicProfileTechnicalDirectorLabel,
                errorText: fieldErrors['technical_director_user_id'],
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String?>(
                  key: AppWidgetKeys.clinicProfileTechnicalDirectorDropdown,
                  isExpanded: true,
                  value: effectiveDirectorValue,
                  items: <DropdownMenuItem<String?>>[
                    DropdownMenuItem<String?>(
                      child: Text(
                        l10n.clinicProfileTechnicalDirectorNoneOption,
                      ),
                    ),
                    for (final director in directors)
                      DropdownMenuItem<String?>(
                        value: director.userId,
                        child: Text(
                          '${director.fullName} (${director.licenseFormatted})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: canEdit
                      ? (value) {
                          setState(() {
                            _selectedTechnicalDirectorId = value;
                          });
                        }
                      : null,
                ),
              ),
            ),
            if (showClinicalDocsWarning) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              Container(
                key: AppWidgetKeys.clinicProfileClinicalDocsWarning,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color:
                      semantic?.warning.container ??
                      colorScheme.secondaryContainer,
                  borderRadius: AppRadius.borderMd,
                  border: Border.all(
                    color:
                        semantic?.warning.effectiveBorder ??
                        colorScheme.outline,
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.warning_amber_outlined,
                      color:
                          semantic?.warning.onContainer ??
                          colorScheme.onSecondaryContainer,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        l10n.clinicProfileClinicalDocsWarningMessage,
                        style: textTheme.bodySmall?.copyWith(
                          color:
                              semantic?.warning.onContainer ??
                              colorScheme.onSecondaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRegionalExtrasCard({
    required BuildContext context,
    required AppLocalizations l10n,
    required List<ExtraClinicFieldSpec> extraFields,
    required Map<String, String> fieldErrors,
    required bool canEdit,
  }) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              l10n.clinicProfileRegionalSectionTitle,
              style: textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            for (var i = 0; i < extraFields.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(height: AppSpacing.md),
              _buildExtraField(
                l10n: l10n,
                spec: extraFields[i],
                errorText:
                    fieldErrors['country_metadata.${extraFields[i].key}'],
                canEdit: canEdit,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildExtraField({
    required AppLocalizations l10n,
    required ExtraClinicFieldSpec spec,
    required String? errorText,
    required bool canEdit,
  }) {
    final label = resolveLocalizationLabel(
      l10n,
      spec.labelKey,
      spec.fallbackLabel,
    );
    final fieldKey = 'country_metadata.${spec.key}';
    if (spec.type.toLowerCase() == 'enum') {
      final optionEntries = _resolveExtraFieldOptions(l10n, spec);
      final currentVal = _extraEnumValues[spec.key];
      final validValues = optionEntries.map((e) => e.value).toSet();
      final effectiveValue =
          currentVal != null && validValues.contains(currentVal)
          ? currentVal
          : null;

      return KeyedSubtree(
        key: AppWidgetKeys.clinicProfileExtraField(spec.key),
        child: InputDecorator(
          decoration: InputDecoration(labelText: label, errorText: errorText),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String?>(
              isExpanded: true,
              value: effectiveValue,
              items: <DropdownMenuItem<String?>>[
                const DropdownMenuItem<String?>(child: Text('-')),
                for (final opt in optionEntries)
                  DropdownMenuItem<String?>(
                    value: opt.value,
                    child: Text(opt.label, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: canEdit
                  ? (value) {
                      setState(() {
                        _extraEnumValues[spec.key] = value;
                        _extraControllerFor(spec.key).text = value ?? '';
                        _clientFieldErrors.remove(fieldKey);
                        _clearedServerErrorFields.add(fieldKey);
                      });
                    }
                  : null,
            ),
          ),
        ),
      );
    }

    final extraMask = spec.mask?.trim();
    final extraFormatters = (extraMask != null && extraMask.isNotEmpty)
        ? <TextInputFormatter>[DeclarativeMaskFormatter(extraMask)]
        : const <TextInputFormatter>[];

    return TextField(
      key: AppWidgetKeys.clinicProfileExtraField(spec.key),
      controller: _extraControllerFor(spec.key),
      enabled: canEdit,
      readOnly: !canEdit,
      inputFormatters: extraFormatters,
      onChanged: (_) => _clearFieldError(fieldKey),
      maxLength: (spec.maxLength != null && spec.maxLength! > 0)
          ? spec.maxLength
          : null,
      decoration: InputDecoration(
        labelText: label,
        hintText: spec.mask,
        errorText: errorText,
      ),
    );
  }

  Widget _buildAddressCard({
    required BuildContext context,
    required AppLocalizations l10n,
    required AddressSchemaMetadata? addressSchema,
    required Map<String, String> fieldErrors,
    required bool canEdit,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final postalCodeLabel = addressSchema != null
        ? resolveLocalizationLabel(
            l10n,
            addressSchema.postalCodeLabelKey,
            addressSchema.fallbackPostalCodeLabel,
          )
        : l10n.locGenericAddressPostalCode;
    final stateLabel = addressSchema != null
        ? resolveLocalizationLabel(
            l10n,
            addressSchema.stateLabelKey,
            addressSchema.fallbackStateLabel,
          )
        : l10n.locGenericAddressState;
    final showDistrict = addressSchema?.districtVisible ?? true;
    final postalMask = addressSchema?.postalCodeMask?.trim();
    final postalFormatters = (postalMask != null && postalMask.isNotEmpty)
        ? <TextInputFormatter>[DeclarativeMaskFormatter(postalMask)]
        : const <TextInputFormatter>[];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              l10n.clinicProfileAddressSectionTitle,
              style: textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            _ResponsiveFieldPair(
              first: TextField(
                key: AppWidgetKeys.clinicProfilePostalCodeField,
                controller: _postalCodeController,
                enabled: canEdit,
                readOnly: !canEdit,
                inputFormatters: postalFormatters,
                onChanged: (_) => _clearFieldError('address.postal_code'),
                decoration: InputDecoration(
                  labelText: postalCodeLabel,
                  hintText: addressSchema?.postalCodeMask,
                  errorText: fieldErrors['address.postal_code'],
                ),
              ),
              second: TextField(
                controller: _countryController,
                enabled: canEdit,
                readOnly: !canEdit,
                onChanged: (_) => _clearFieldError('address.country'),
                decoration: InputDecoration(
                  labelText: l10n.clinicProfileAddressCountryLabel,
                  errorText: fieldErrors['address.country'],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _ResponsiveFieldPair(
              first: TextField(
                controller: _streetController,
                enabled: canEdit,
                readOnly: !canEdit,
                decoration: InputDecoration(
                  labelText: l10n.clinicProfileAddressStreetLabel,
                ),
              ),
              second: TextField(
                controller: _numberController,
                enabled: canEdit,
                readOnly: !canEdit,
                decoration: InputDecoration(
                  labelText: l10n.clinicProfileAddressNumberLabel,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _ResponsiveFieldPair(
              first: TextField(
                controller: _complementController,
                enabled: canEdit,
                readOnly: !canEdit,
                decoration: InputDecoration(
                  labelText: l10n.clinicProfileAddressComplementLabel,
                ),
              ),
              second: showDistrict
                  ? TextField(
                      controller: _districtController,
                      enabled: canEdit,
                      readOnly: !canEdit,
                      decoration: InputDecoration(
                        labelText: l10n.clinicProfileAddressDistrictLabel,
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            const SizedBox(height: AppSpacing.md),
            _ResponsiveFieldPair(
              first: TextField(
                controller: _cityController,
                enabled: canEdit,
                readOnly: !canEdit,
                decoration: InputDecoration(
                  labelText: l10n.clinicProfileAddressCityLabel,
                ),
              ),
              second: TextField(
                controller: _stateController,
                enabled: canEdit,
                readOnly: !canEdit,
                onChanged: (_) => _clearFieldError('address.state'),
                decoration: InputDecoration(
                  labelText: stateLabel,
                  errorText: fieldErrors['address.state'],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContactsCard({
    required BuildContext context,
    required AppLocalizations l10n,
    required Map<String, String> fieldErrors,
    required bool canEdit,
  }) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              l10n.clinicProfileContactsSectionTitle,
              style: textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            _ResponsiveFieldPair(
              first: TextField(
                controller: _phoneController,
                enabled: canEdit,
                readOnly: !canEdit,
                onChanged: (_) => _clearFieldError('contacts.phone'),
                decoration: InputDecoration(
                  labelText: l10n.clinicProfileContactPhoneLabel,
                  errorText: fieldErrors['contacts.phone'],
                ),
              ),
              second: TextField(
                controller: _whatsappController,
                enabled: canEdit,
                readOnly: !canEdit,
                onChanged: (_) => _clearFieldError('contacts.whatsapp'),
                decoration: InputDecoration(
                  labelText: l10n.clinicProfileContactWhatsappLabel,
                  errorText: fieldErrors['contacts.whatsapp'],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _ResponsiveFieldPair(
              first: TextField(
                controller: _emailController,
                enabled: canEdit,
                readOnly: !canEdit,
                onChanged: (_) => _clearFieldError('contacts.email'),
                decoration: InputDecoration(
                  labelText: l10n.clinicProfileContactEmailLabel,
                  errorText: fieldErrors['contacts.email'],
                ),
              ),
              second: TextField(
                controller: _websiteController,
                enabled: canEdit,
                readOnly: !canEdit,
                onChanged: (_) => _clearFieldError('contacts.website'),
                decoration: InputDecoration(
                  labelText: l10n.clinicProfileContactWebsiteLabel,
                  errorText: fieldErrors['contacts.website'],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBrandingCard({
    required BuildContext context,
    required AppLocalizations l10n,
    required ClinicProfileUiState uiState,
    required Map<String, String> fieldErrors,
    required bool canEdit,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final swatchColor = _parseHexColor(_primaryColorController.text);
    final profile = uiState.profile;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              l10n.clinicProfileBrandingSectionTitle,
              style: textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: <Widget>[
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: swatchColor ?? colorScheme.primary,
                    borderRadius: AppRadius.borderSm,
                    border: Border.all(color: colorScheme.outlineVariant),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: TextField(
                    key: AppWidgetKeys.clinicProfilePrimaryColorField,
                    controller: _primaryColorController,
                    enabled: canEdit,
                    readOnly: !canEdit,
                    onChanged: (_) => _clearFieldError('primary_color'),
                    decoration: InputDecoration(
                      labelText: l10n.clinicProfilePrimaryColorLabel,
                      errorText: fieldErrors['primary_color'],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              key: AppWidgetKeys.clinicProfileFooterTextField,
              controller: _footerTextController,
              enabled: canEdit,
              readOnly: !canEdit,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: l10n.clinicProfileFooterTextLabel,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            LayoutBuilder(
              builder: (context, constraints) {
                final primaryBox = _LogoUploadSlot(
                  title: l10n.clinicProfilePrimaryLogoLabel,
                  emptyHint: l10n.clinicProfileLogoEmptyHint,
                  buttonLabel: l10n.clinicProfileUploadPrimaryLogoButton,
                  previewKey: AppWidgetKeys.clinicProfilePrimaryLogoPreview,
                  buttonKey: AppWidgetKeys.clinicProfileUploadPrimaryLogoButton,
                  logoUrl: profile?.logoUrl,
                  isUploading: uiState.isUploadingLogo,
                  onUploadPressed: canEdit && profile != null
                      ? () => unawaited(
                          _pickAndUploadLogo(
                            CreateClinicLogoUploadUrlhttpInputBodyVariant
                                .primary,
                          ),
                        )
                      : null,
                );
                final monoBox = _LogoUploadSlot(
                  title: l10n.clinicProfileMonoLogoLabel,
                  emptyHint: l10n.clinicProfileLogoEmptyHint,
                  buttonLabel: l10n.clinicProfileUploadMonoLogoButton,
                  previewKey: AppWidgetKeys.clinicProfileMonoLogoPreview,
                  buttonKey: AppWidgetKeys.clinicProfileUploadMonoLogoButton,
                  logoUrl: profile?.logoMonoUrl,
                  isUploading: uiState.isUploadingLogo,
                  onUploadPressed: canEdit && profile != null
                      ? () => unawaited(
                          _pickAndUploadLogo(
                            CreateClinicLogoUploadUrlhttpInputBodyVariant
                                .monochrome,
                          ),
                        )
                      : null,
                );

                if (AppBreakpoints.isCompact(constraints.maxWidth)) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      primaryBox,
                      const SizedBox(height: AppSpacing.md),
                      monoBox,
                    ],
                  );
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(child: primaryBox),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: monoBox),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickExpiryDate() async {
    final now = DateTime.now();
    final currentParsed = DateTime.tryParse(
      _sanitaryLicenseExpiresController.text.trim(),
    );
    final picked = await showDatePicker(
      context: context,
      initialDate: currentParsed ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      locale: Localizations.localeOf(context),
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      _sanitaryLicenseExpiresController.text = DateFormat(
        'yyyy-MM-dd',
      ).format(picked);
    });
  }

  Future<void> _pickAndUploadLogo(
    CreateClinicLogoUploadUrlhttpInputBodyVariant variant,
  ) async {
    final l10n = AppLocalizations.of(context);
    final file = await ref.read(brandingFilePickerProvider).pickLogoImage();
    if (file == null || !mounted) {
      return;
    }
    final ok = await ref
        .read(clinicProfileControllerProvider.notifier)
        .uploadLogo(variant: variant, file: file);
    if (ok && mounted) {
      _showSuccessToast(l10n.clinicProfileLogoUpdatedMessage);
    }
  }

  void _showSuccessToast(String message) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) {
      return;
    }
    final colorScheme = Theme.of(context).colorScheme;
    final semantic = AppSemanticColors.maybeOf(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor:
              semantic?.success.container ?? colorScheme.primaryContainer,
          content: Row(
            children: <Widget>[
              Icon(
                Icons.check_circle_outline,
                color:
                    semantic?.success.onContainer ??
                    colorScheme.onPrimaryContainer,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  message,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color:
                        semantic?.success.onContainer ??
                        colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  Map<String, String> _validateFormFields({
    required AppLocalizations l10n,
    required ClientLocalizationMetadata? metadata,
    required ClinicTaxIdTypeSpec? taxIdSpec,
    required List<ExtraClinicFieldSpec> visibleExtra,
    required ClinicProfileDto? currentProfile,
  }) {
    final errors = <String, String>{};

    if (_legalNameController.text.trim().isEmpty) {
      errors['legal_name'] = l10n.formFieldRequired(
        l10n.clinicProfileLegalNameLabel,
      );
    }
    if (_tradeNameController.text.trim().isEmpty) {
      errors['trade_name'] = l10n.formFieldRequired(
        l10n.clinicProfileTradeNameLabel,
      );
    }

    final rawTaxId = _taxIdController.text.trim();
    final taxIdUnchanged =
        currentProfile != null &&
        _entityType == currentProfile.entityType &&
        rawTaxId == _initialTaxIdText;
    if (rawTaxId.isNotEmpty && !taxIdUnchanged && taxIdSpec != null) {
      final taxLabel = resolveLocalizationLabel(
        l10n,
        taxIdSpec.labelKey,
        taxIdSpec.fallbackLabel,
      );
      if (!_matchesSpecPattern(
        value: rawTaxId,
        pattern: taxIdSpec.pattern,
        mask: taxIdSpec.mask,
      )) {
        errors['tax_id'] = l10n.formInvalidFieldFormat(taxLabel);
      }
    }

    final postalCode = _postalCodeController.text.trim();
    final postalUnchanged =
        currentProfile != null && postalCode == _initialPostalCodeText;
    final postalMask = metadata?.addressSchema.postalCodeMask?.trim();
    if (postalCode.isNotEmpty &&
        !postalUnchanged &&
        postalMask != null &&
        postalMask.isNotEmpty) {
      final expectedSlots = countMaskPlaceholders(postalMask);
      final stripped = stripMaskLiterals(postalCode, postalMask);
      if (expectedSlots > 0 && stripped.length != expectedSlots) {
        final postalLabel = resolveLocalizationLabel(
          l10n,
          metadata!.addressSchema.postalCodeLabelKey,
          metadata.addressSchema.fallbackPostalCodeLabel,
        );
        errors['address.postal_code'] = l10n.locErrInvalidPostalCode(
          postalLabel,
        );
      }
    }

    final country = _countryController.text.trim();
    final countryUnchanged =
        currentProfile != null && country == _initialCountryText;
    if (country.isNotEmpty &&
        !countryUnchanged &&
        !RegExp(r'^[A-Za-z]{2}$').hasMatch(country)) {
      errors['address.country'] = l10n.formInvalidCountryIso2;
    }

    for (final spec in visibleExtra) {
      final fieldKey = 'country_metadata.${spec.key}';
      final label = resolveLocalizationLabel(
        l10n,
        spec.labelKey,
        spec.fallbackLabel,
      );
      final value = spec.type.toLowerCase() == 'enum'
          ? (_extraEnumValues[spec.key]?.trim() ?? '')
          : _extraControllerFor(spec.key).text.trim();
      final unchanged =
          currentProfile != null &&
          _entityType == currentProfile.entityType &&
          value == (_initialExtraValues[spec.key] ?? '');

      if (spec.requiredValue && value.isEmpty) {
        errors[fieldKey] = l10n.formFieldRequired(label);
      } else if (value.isNotEmpty &&
          !unchanged &&
          !_matchesSpecPattern(
            value: value,
            pattern: spec.pattern,
            mask: spec.mask,
          )) {
        errors[fieldKey] = l10n.formInvalidFieldFormat(label);
      }
    }

    final phone = _phoneController.text.trim();
    if (phone.isNotEmpty && !RegExp(r'^\+[1-9]\d{6,14}$').hasMatch(phone)) {
      errors['contacts.phone'] = l10n.formInvalidPhoneE164;
    }

    final whatsapp = _whatsappController.text.trim();
    if (whatsapp.isNotEmpty &&
        !RegExp(r'^\+[1-9]\d{6,14}$').hasMatch(whatsapp)) {
      errors['contacts.whatsapp'] = l10n.formInvalidPhoneE164;
    }

    final email = _emailController.text.trim();
    if (email.isNotEmpty &&
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      errors['contacts.email'] = l10n.formInvalidEmail;
    }

    final website = _websiteController.text.trim();
    if (website.isNotEmpty) {
      final parsed = Uri.tryParse(website);
      if (parsed == null ||
          (parsed.scheme != 'http' && parsed.scheme != 'https') ||
          parsed.host.isEmpty) {
        errors['contacts.website'] = l10n.formInvalidWebsite;
      }
    }

    final primaryColor = _primaryColorController.text.trim();
    if (primaryColor.isNotEmpty &&
        !RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(primaryColor)) {
      errors['primary_color'] = l10n.formInvalidPrimaryColor;
    }

    return errors;
  }

  Future<void> _saveProfile(ClinicTaxIdTypeSpec? taxIdSpec) async {
    final l10n = AppLocalizations.of(context);
    final currentProfile = ref
        .read(clinicProfileControllerProvider)
        .valueOrNull
        ?.profile;
    final metadata = ref.read(localizationProvider);
    final entityTypeApi = _entityType == ClinicProfileDtoEntityType.individual
        ? 'INDIVIDUAL'
        : 'ORGANIZATION';
    final visibleExtra = _resolveVisibleExtraFields(metadata, entityTypeApi);

    final validationErrors = _validateFormFields(
      l10n: l10n,
      metadata: metadata,
      taxIdSpec: taxIdSpec,
      visibleExtra: visibleExtra,
      currentProfile: currentProfile,
    );
    if (validationErrors.isNotEmpty) {
      setState(() {
        _clientFieldErrors
          ..clear()
          ..addAll(validationErrors);
      });
      return;
    }

    setState(() {
      _clientFieldErrors.clear();
      _clearedServerErrorFields.clear();
    });

    final visibleKeys = visibleExtra.map((spec) => spec.key).toSet();

    // RN-LOC-004: preserva chaves legadas não expostas pelo CountryPack atual quando entity_type não mudou.
    final countryMeta = <String, dynamic>{};
    if (currentProfile != null && _entityType == currentProfile.entityType) {
      for (final entry in currentProfile.countryMetadata.entries) {
        if (!visibleKeys.contains(entry.key) && entry.value != null) {
          countryMeta[entry.key] = entry.value;
        }
      }
    }
    for (final spec in visibleExtra) {
      if (spec.type.toLowerCase() == 'enum') {
        final v = _extraEnumValues[spec.key]?.trim();
        if (v != null && v.isNotEmpty) {
          countryMeta[spec.key] = v;
        }
      } else {
        final v = _extraControllerFor(spec.key).text.trim();
        if (v.isNotEmpty) {
          countryMeta[spec.key] = v;
        }
      }
    }

    final rawTaxId = _taxIdController.text.trim();
    final taxIdUnchanged =
        currentProfile != null &&
        _entityType == currentProfile.entityType &&
        rawTaxId == _initialTaxIdText;
    final String? effectiveTaxIdType = rawTaxId.isEmpty
        ? null
        : (taxIdUnchanged ? currentProfile.taxIdType : taxIdSpec?.code);

    final body = UpdateClinicProfileHttpInputBody(
      address: Address(
        city: _nullableTrim(_cityController.text),
        complement: _nullableTrim(_complementController.text),
        country: _nullableTrim(_countryController.text),
        district: _nullableTrim(_districtController.text),
        number: _nullableTrim(_numberController.text),
        postalCode: _nullableTrim(_postalCodeController.text),
        state: _nullableTrim(_stateController.text),
        street: _nullableTrim(_streetController.text),
      ),
      contacts: ClinicContacts(
        email: _nullableTrim(_emailController.text),
        phone: _nullableTrim(_phoneController.text),
        socialLinks: currentProfile?.contacts.socialLinks,
        website: _nullableTrim(_websiteController.text),
        whatsapp: _nullableTrim(_whatsappController.text),
      ),
      countryMetadata: countryMeta,
      entityType: _entityType == ClinicProfileDtoEntityType.individual
          ? UpdateClinicProfileHttpInputBodyEntityType.individual
          : UpdateClinicProfileHttpInputBodyEntityType.organization,
      footerText: _nullableTrim(_footerTextController.text),
      healthFacilityReg: _nullableTrim(_healthFacilityRegController.text),
      legalName: _legalNameController.text.trim(),
      primaryColor: _nullableTrim(_primaryColorController.text),
      sanitaryLicenseExpiresAt: _nullableTrim(
        _sanitaryLicenseExpiresController.text,
      ),
      sanitaryLicenseNum: _nullableTrim(_sanitaryLicenseNumController.text),
      taxId: rawTaxId.isEmpty ? null : rawTaxId,
      taxIdType: effectiveTaxIdType,
      technicalDirectorUserId: _selectedTechnicalDirectorId,
      tradeName: _tradeNameController.text.trim(),
    );

    final ok = await ref
        .read(clinicProfileControllerProvider.notifier)
        .saveProfile(body);
    if (ok && mounted) {
      _showSuccessToast(l10n.clinicProfileSavedMessage);
    }
  }
}

class _LogoUploadSlot extends StatelessWidget {
  const _LogoUploadSlot({
    required this.title,
    required this.emptyHint,
    required this.buttonLabel,
    required this.previewKey,
    required this.buttonKey,
    required this.logoUrl,
    required this.isUploading,
    required this.onUploadPressed,
  });

  final String title;
  final String emptyHint;
  final String buttonLabel;
  final Key previewKey;
  final Key buttonKey;
  final String? logoUrl;
  final bool isUploading;
  final VoidCallback? onUploadPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final hasLogo = logoUrl != null && logoUrl!.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: AppRadius.borderMd,
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(title, style: textTheme.labelLarge),
          const SizedBox(height: AppSpacing.sm),
          Container(
            key: previewKey,
            height: 112,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius: AppRadius.borderSm,
              border: Border.all(color: colorScheme.outlineVariant),
            ),
            child: hasLogo
                ? Image.network(
                    logoUrl!,
                    fit: BoxFit.contain,
                    errorBuilder: (context, _, _) => Icon(
                      Icons.broken_image_outlined,
                      size: 32,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Icon(
                          Icons.image_outlined,
                          size: 28,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          emptyHint,
                          textAlign: TextAlign.center,
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            key: buttonKey,
            onPressed: onUploadPressed,
            icon: isUploading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.upload_file_outlined),
            label: Text(buttonLabel),
          ),
        ],
      ),
    );
  }
}

class _FeedbackBanner extends StatelessWidget {
  const _FeedbackBanner({
    required this.uiState,
    required this.l10n,
    required this.metadata,
    required this.entityTypeApi,
    required this.clientValidationErrorCount,
    required this.onReload,
    super.key,
  });

  final ClinicProfileUiState uiState;
  final AppLocalizations l10n;
  final ClientLocalizationMetadata? metadata;
  final String entityTypeApi;
  final int clientValidationErrorCount;
  final VoidCallback onReload;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final semantic = AppSemanticColors.maybeOf(context);

    final (
      Color bg,
      Color fg,
      IconData icon,
      String message,
    ) = clientValidationErrorCount > 0
        ? (
            colorScheme.errorContainer,
            colorScheme.onErrorContainer,
            Icons.error_outline,
            clientValidationErrorCount == 1
                ? l10n.formValidationSummarySingleError
                : l10n.formValidationSummaryError(clientValidationErrorCount),
          )
        : switch (uiState.feedbackKind) {
            ClinicProfileFeedbackKind.saved => (
              semantic?.success.container ?? colorScheme.primaryContainer,
              semantic?.success.onContainer ?? colorScheme.onPrimaryContainer,
              Icons.check_circle_outline,
              l10n.clinicProfileSavedMessage,
            ),
            ClinicProfileFeedbackKind.logoUpdated => (
              semantic?.success.container ?? colorScheme.primaryContainer,
              semantic?.success.onContainer ?? colorScheme.onPrimaryContainer,
              Icons.check_circle_outline,
              l10n.clinicProfileLogoUpdatedMessage,
            ),
            ClinicProfileFeedbackKind.invalidLogoFile => (
              colorScheme.errorContainer,
              colorScheme.onErrorContainer,
              Icons.error_outline,
              l10n.clinicProfileInvalidLogoFileError,
            ),
            ClinicProfileFeedbackKind.planLimitExceeded => (
              colorScheme.errorContainer,
              colorScheme.onErrorContainer,
              Icons.storage_outlined,
              l10n.errorPlanLimitExceeded(
                uiState.limitCurrentUsage ?? 0,
                uiState.limitMaxAllowed ?? 0,
              ),
            ),
            ClinicProfileFeedbackKind.concurrentModification => (
              semantic?.warning.container ?? colorScheme.errorContainer,
              semantic?.warning.onContainer ?? colorScheme.onErrorContainer,
              Icons.sync_problem_outlined,
              l10n.errorConcurrentModification,
            ),
            ClinicProfileFeedbackKind.countryDocumentError => (
              colorScheme.errorContainer,
              colorScheme.onErrorContainer,
              Icons.error_outline,
              localizeCountryValidationError(
                l10n: l10n,
                metadata: metadata,
                entityTypeApi: entityTypeApi,
                field: uiState.errorField,
                reasonCode: uiState.errorReasonCode,
                params: uiState.errorParams,
                fallbackDetail: uiState.errorDetail,
              ),
            ),
            ClinicProfileFeedbackKind.validationError ||
            ClinicProfileFeedbackKind.genericError => (
              colorScheme.errorContainer,
              colorScheme.onErrorContainer,
              Icons.error_outline,
              uiState.errorDetail ?? l10n.errorGeneric,
            ),
            ClinicProfileFeedbackKind.none => (
              colorScheme.surface,
              colorScheme.onSurface,
              Icons.info_outline,
              '',
            ),
          };

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.borderMd,
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, color: fg),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  message,
                  style: textTheme.bodyMedium?.copyWith(color: fg),
                ),
              ),
            ],
          ),
          if (uiState.feedbackKind ==
              ClinicProfileFeedbackKind.concurrentModification) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: onReload,
                icon: const Icon(Icons.refresh),
                label: Text(l10n.clinicProfileReloadButton),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReadOnlyPermissionNotice extends StatelessWidget {
  const _ReadOnlyPermissionNotice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLow,
          borderRadius: AppRadius.borderMd,
          border: Border.all(color: colorScheme.outlineVariant),
        ),
        child: Row(
          children: <Widget>[
            Icon(
              Icons.lock_outline,
              size: 20,
              color: colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                message,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResponsiveFieldPair extends StatelessWidget {
  const _ResponsiveFieldPair({required this.first, required this.second});

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (AppBreakpoints.isCompact(constraints.maxWidth)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              first,
              const SizedBox(height: AppSpacing.md),
              second,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(child: first),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: second),
          ],
        );
      },
    );
  }
}

ClinicTaxIdTypeSpec? _resolveTaxIdSpec(
  ClientLocalizationMetadata? metadata,
  String entityTypeApi,
) {
  final types = metadata?.clinicTaxIdTypes ?? const <ClinicTaxIdTypeSpec>[];
  for (final spec in types) {
    if (spec.entityType.toUpperCase() == entityTypeApi) {
      return spec;
    }
  }
  return types.isNotEmpty ? types.first : null;
}

List<ExtraClinicFieldSpec> _resolveVisibleExtraFields(
  ClientLocalizationMetadata? metadata,
  String entityTypeApi,
) {
  final fields = metadata?.extraClinicFields ?? const <ExtraClinicFieldSpec>[];
  return fields
      .where(
        (spec) => spec.entityTypes.any((e) => e.toUpperCase() == entityTypeApi),
      )
      .toList();
}

List<({String value, String label})> _resolveExtraFieldOptions(
  AppLocalizations l10n,
  ExtraClinicFieldSpec spec,
) {
  final specs = spec.optionSpecs;
  if (specs != null && specs.isNotEmpty) {
    return specs
        .map(
          (o) => (
            value: o.value,
            label: resolveLocalizationLabel(l10n, o.labelKey, o.fallbackLabel),
          ),
        )
        .toList();
  }
  final opts = spec.options ?? const <String>[];
  return opts.map((o) => (value: o, label: o)).toList();
}

bool _matchesSpecPattern({
  required String value,
  String? pattern,
  String? mask,
}) {
  final trimmedPattern = pattern?.trim();
  if (trimmedPattern == null || trimmedPattern.isEmpty) {
    return true;
  }
  try {
    final regex = RegExp(trimmedPattern);
    if (regex.hasMatch(value)) {
      return true;
    }
    final stripped = stripMaskLiterals(value, mask);
    return regex.hasMatch(stripped);
  } on FormatException {
    return true;
  }
}

String? _nullableTrim(String raw) {
  final trimmed = raw.trim();
  return trimmed.isEmpty ? null : trimmed;
}

Color? _parseHexColor(String raw) {
  final trimmed = raw.trim();
  if (!RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(trimmed)) {
    return null;
  }
  final r = int.tryParse(trimmed.substring(1, 3), radix: 16);
  final g = int.tryParse(trimmed.substring(3, 5), radix: 16);
  final b = int.tryParse(trimmed.substring(5, 7), radix: 16);
  if (r == null || g == null || b == null) {
    return null;
  }
  return Color.fromARGB(255, r, g, b);
}
