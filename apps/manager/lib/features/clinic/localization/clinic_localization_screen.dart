import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:odontobit/app/keys/widget_keys.dart';
import 'package:odontobit/app/theme/app_semantic_colors.dart';
import 'package:odontobit/app/theme/app_tokens.dart';
import 'package:odontobit/core/auth/permission_codes.dart';
import 'package:odontobit/core/localization/supported_ui_locales.dart';
import 'package:odontobit/core/session/session_bootstrap_provider.dart';
import 'package:odontobit/core/session/session_state.dart';
import 'package:odontobit/core/widgets/app_toast.dart';
import 'package:odontobit/features/clinic/localization/clinic_localization_controller.dart';
import 'package:odontobit/generated/api/export.dart';
import 'package:odontobit/generated/l10n/app_localizations.dart';

/// Tela Configurações -> Localização e Idioma (`US-01-06b`).
class ClinicLocalizationScreen extends ConsumerStatefulWidget {
  const ClinicLocalizationScreen({super.key});

  @override
  ConsumerState<ClinicLocalizationScreen> createState() =>
      _ClinicLocalizationScreenState();
}

class _ClinicLocalizationScreenState
    extends ConsumerState<ClinicLocalizationScreen> {
  final TextEditingController _countryController = TextEditingController();
  final TextEditingController _localeController = TextEditingController();
  final TextEditingController _currencyController = TextEditingController();
  final TextEditingController _timezoneController = TextEditingController();
  final FocusNode _countryFocusNode = FocusNode();

  String? _syncedSignature;
  bool _showGenericCountryHint = false;
  String? _countryFieldError;

  @override
  void dispose() {
    _countryFocusNode.dispose();
    _countryController.dispose();
    _localeController.dispose();
    _currencyController.dispose();
    _timezoneController.dispose();
    super.dispose();
  }

  void _syncControllersIfChanged(ClinicLocalizationDto? data) {
    if (data == null) {
      return;
    }
    final sig =
        '${data.unitId}|${data.version}|${data.countryCode}|${data.locale}|${data.currencyCode}|${data.timezone}';
    if (_syncedSignature == sig) {
      return;
    }
    _syncedSignature = sig;
    _countryController.text = data.countryCode;
    _localeController.text = data.locale;
    _currencyController.text = data.currencyCode;
    _timezoneController.text = data.timezone;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final permissions = ref.watch(permissionsProvider);
    final tenantStatus = ref.watch(tenantStatusProvider);
    final session = ref.watch(sessionBootstrapProvider).valueOrNull;
    final uiAsync = ref.watch(clinicLocalizationControllerProvider);
    final uiState = uiAsync.valueOrNull ?? const ClinicLocalizationUiState();

    final hasClinicView = hasRbacPermission(
      permissions,
      PermissionCodes.clinicView,
    );
    final hasClinicConfigure = hasRbacPermission(
      permissions,
      PermissionCodes.clinicConfigure,
    );
    final isReadOnlyTenant = tenantStatus == TenantStatus.readOnly;
    final canEditRegional =
        hasClinicConfigure && !isReadOnlyTenant && !uiState.isSavingRegional;
    final canEditPersonalLocale =
        !isReadOnlyTenant && !uiState.isSavingPersonalLocale;

    _syncControllersIfChanged(uiState.data);

    return Scaffold(
      key: AppWidgetKeys.clinicLocalizationScreen,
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
                    l10n.localizationSettingsTitle,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (hasClinicView) ...<Widget>[
                    _buildRegionalSection(
                      context: context,
                      l10n: l10n,
                      uiAsync: uiAsync,
                      uiState: uiState,
                      canEditRegional: canEditRegional,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  _buildPersonalLocaleSection(
                    context: context,
                    l10n: l10n,
                    session: session,
                    uiState: uiState,
                    canEditPersonalLocale: canEditPersonalLocale,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRegionalSection({
    required BuildContext context,
    required AppLocalizations l10n,
    required AsyncValue<ClinicLocalizationUiState> uiAsync,
    required ClinicLocalizationUiState uiState,
    required bool canEditRegional,
  }) {
    final data = uiState.data;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final semantic = AppSemanticColors.maybeOf(context);

    final packLabel =
        data == null ||
            data.activePack.isGenericFallback ||
            data.activePack.moduleCode.isEmpty
        ? l10n.genericPackLabel
        : data.activePack.moduleCode;

    return Card(
      key: AppWidgetKeys.clinicLocalizationRegionalSection,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  l10n.localizationRegionalSectionTitle,
                  style: textTheme.titleMedium,
                ),
                if (data != null)
                  Container(
                    key: AppWidgetKeys.clinicLocalizationActivePackBadge,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: AppRadius.borderPill,
                    ),
                    child: Text(
                      '${l10n.localizationActivePackLabel}: $packLabel',
                      style: textTheme.labelMedium?.copyWith(
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (!canEditRegional)
              Padding(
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
                          l10n.localizationReadOnlyNotice,
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (uiState.hasConcurrentConflict)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Container(
                  key: AppWidgetKeys.clinicLocalizationConflictBanner,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color:
                        semantic?.warning.container ??
                        colorScheme.errorContainer,
                    borderRadius: AppRadius.borderMd,
                    border: Border.all(
                      color:
                          semantic?.warning.effectiveBorder ??
                          colorScheme.error,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(
                            Icons.sync_problem_outlined,
                            color:
                                semantic?.warning.onContainer ??
                                colorScheme.onErrorContainer,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              l10n.errorConcurrentModification,
                              style: textTheme.bodyMedium?.copyWith(
                                color:
                                    semantic?.warning.onContainer ??
                                    colorScheme.onErrorContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          key: AppWidgetKeys.clinicLocalizationReloadButton,
                          onPressed: () {
                            unawaited(
                              ref
                                  .read(
                                    clinicLocalizationControllerProvider
                                        .notifier,
                                  )
                                  .reload(),
                            );
                          },
                          icon: const Icon(Icons.refresh),
                          label: Text(l10n.localizationReloadButton),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (uiState.errorMessage != null && !uiState.hasConcurrentConflict)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: colorScheme.errorContainer,
                    borderRadius: AppRadius.borderMd,
                  ),
                  child: Text(
                    uiState.errorMessage!,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onErrorContainer,
                    ),
                  ),
                ),
              ),
            if (uiAsync.isLoading && data == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (data != null) ...<Widget>[
              if (data.availablePackages.isNotEmpty) ...<Widget>[
                Text(
                  l10n.localizationAvailablePackagesLabel,
                  style: textTheme.labelLarge,
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: <Widget>[
                    for (final pkg in data.availablePackages)
                      ActionChip(
                        label: Text(
                          pkg.isGenericFallback || pkg.moduleCode.isEmpty
                              ? '${pkg.countryCode} (${l10n.genericPackLabel})'
                              : '${pkg.countryCode} (${pkg.moduleCode})',
                        ),
                        onPressed: canEditRegional
                            ? () {
                                setState(() {
                                  _countryFieldError = null;
                                  if (!pkg.isGenericFallback) {
                                    _countryController.text = pkg.countryCode;
                                    _showGenericCountryHint = false;
                                  } else {
                                    final currentCountry = _countryController
                                        .text
                                        .trim()
                                        .toUpperCase();
                                    final matchesDedicated = data
                                        .availablePackages
                                        .any(
                                          (p) =>
                                              !p.isGenericFallback &&
                                              p.countryCode.toUpperCase() ==
                                                  currentCountry,
                                        );
                                    if (matchesDedicated) {
                                      _countryController.clear();
                                    }
                                    _showGenericCountryHint = true;
                                  }
                                  _localeController.text = pkg.defaultLocale;
                                  _currencyController.text =
                                      pkg.defaultCurrency;
                                  _timezoneController.text =
                                      pkg.defaultTimezone;
                                });
                                if (pkg.isGenericFallback &&
                                    _countryController.text.trim().isEmpty) {
                                  _countryFocusNode.requestFocus();
                                }
                              }
                            : null,
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              LayoutBuilder(
                builder: (context, constraints) {
                  final isCompact = AppBreakpoints.isCompact(
                    constraints.maxWidth,
                  );
                  final fields = <Widget>[
                    TextField(
                      key: AppWidgetKeys.clinicLocalizationCountryField,
                      controller: _countryController,
                      focusNode: _countryFocusNode,
                      enabled: canEditRegional,
                      readOnly: !canEditRegional,
                      onChanged: (_) {
                        if (_countryFieldError != null) {
                          setState(() {
                            _countryFieldError = null;
                          });
                        }
                      },
                      decoration: InputDecoration(
                        labelText: l10n.localizationCountryCodeLabel,
                        helperText: _showGenericCountryHint
                            ? l10n.localizationGenericCountryHint
                            : null,
                        helperMaxLines: 2,
                        errorText: _countryFieldError,
                      ),
                    ),
                    TextField(
                      key: AppWidgetKeys.clinicLocalizationLocaleField,
                      controller: _localeController,
                      enabled: canEditRegional,
                      readOnly: !canEditRegional,
                      decoration: InputDecoration(
                        labelText: l10n.localizationLocaleLabel,
                      ),
                    ),
                    TextField(
                      key: AppWidgetKeys.clinicLocalizationCurrencyField,
                      controller: _currencyController,
                      enabled: canEditRegional,
                      readOnly: !canEditRegional,
                      decoration: InputDecoration(
                        labelText: l10n.localizationCurrencyCodeLabel,
                      ),
                    ),
                    TextField(
                      key: AppWidgetKeys.clinicLocalizationTimezoneField,
                      controller: _timezoneController,
                      enabled: canEditRegional,
                      readOnly: !canEditRegional,
                      decoration: InputDecoration(
                        labelText: l10n.localizationTimezoneLabel,
                      ),
                    ),
                  ];

                  if (isCompact) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        for (var i = 0; i < fields.length; i++) ...<Widget>[
                          if (i > 0) const SizedBox(height: AppSpacing.md),
                          fields[i],
                        ],
                      ],
                    );
                  }

                  return Column(
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(child: fields[0]),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(child: fields[1]),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: <Widget>[
                          Expanded(child: fields[2]),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(child: fields[3]),
                        ],
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: <Widget>[
                  Text(
                    '${l10n.localizationDataRegionLabel}: ',
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    data.dataRegion,
                    style: textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              _MetadataSummaryBox(
                key: AppWidgetKeys.clinicLocalizationMetadataSummary,
                metadata: data.localization,
                l10n: l10n,
              ),
              const SizedBox(height: AppSpacing.lg),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  key: AppWidgetKeys.clinicLocalizationSaveButton,
                  onPressed: canEditRegional
                      ? () => unawaited(_confirmAndSaveRegional(l10n))
                      : null,
                  icon: uiState.isSavingRegional
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(l10n.localizationSaveButton),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPersonalLocaleSection({
    required BuildContext context,
    required AppLocalizations l10n,
    required SessionState? session,
    required ClinicLocalizationUiState uiState,
    required bool canEditPersonalLocale,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    final currentPreferredLocale =
        session?.bootstrap?.userPreferredLocale ??
        uiState.data?.userPreferredLocale;

    final options = _collectPersonalLocaleOptions(
      availablePackages: uiState.data?.availablePackages ?? const [],
      metadata: uiState.data?.localization ?? session?.localization,
      currentPreferredLocale: currentPreferredLocale,
    );

    return Card(
      key: AppWidgetKeys.personalLocaleSection,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(l10n.personalLocaleSectionTitle, style: textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.personalLocaleSectionDescription,
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            InputDecorator(
              decoration: InputDecoration(
                labelText: l10n.personalLocaleSectionTitle,
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<Object?>(
                  key: AppWidgetKeys.personalLocaleSelector,
                  isExpanded: true,
                  value: currentPreferredLocale,
                  selectedItemBuilder: (context) => <Widget>[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(l10n.personalLocaleInheritOption),
                    ),
                    for (final tag in options)
                      Align(alignment: Alignment.centerLeft, child: Text(tag)),
                  ],
                  items: <DropdownMenuItem<Object?>>[
                    DropdownMenuItem<Object?>(
                      key: AppWidgetKeys.personalLocaleOption(null),
                      child: Text(l10n.personalLocaleInheritOption),
                    ),
                    for (final tag in options)
                      DropdownMenuItem<Object?>(
                        key: AppWidgetKeys.personalLocaleOption(tag),
                        value: tag,
                        child: Text(tag),
                      ),
                  ],
                  onChanged: canEditPersonalLocale
                      ? (selected) {
                          unawaited(
                            _updatePersonalLocale(selected as String?, l10n),
                          );
                        }
                      : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<String> _collectPersonalLocaleOptions({
    required List<AvailableLocalizationPackageDto> availablePackages,
    required ClientLocalizationMetadata? metadata,
    required String? currentPreferredLocale,
  }) {
    final ordered = <String>{
      ...?metadata?.supportedLocales,
      for (final pkg in availablePackages) ...pkg.supportedLocales,
      ...availableUiLocaleTags,
      if (currentPreferredLocale != null &&
          currentPreferredLocale.trim().isNotEmpty)
        currentPreferredLocale.trim(),
    };
    return ordered.where((tag) => tag.trim().isNotEmpty).toList();
  }

  Future<void> _confirmAndSaveRegional(AppLocalizations l10n) async {
    final normalizedCountry = _countryController.text.trim().toUpperCase();
    if (!RegExp(r'^[A-Z]{2}$').hasMatch(normalizedCountry)) {
      setState(() {
        _countryFieldError = l10n.formInvalidCountryIso2;
      });
      _countryFocusNode.requestFocus();
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          key: AppWidgetKeys.clinicLocalizationImpactDialog,
          title: Text(l10n.localizationImpactDialogTitle),
          content: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppLayout.dialogMaxWidth,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _ImpactWarningItem(
                  text: l10n.localizationImpactValidationWarning,
                ),
                const SizedBox(height: AppSpacing.sm),
                _ImpactWarningItem(
                  text: l10n.localizationImpactCurrencyWarning,
                ),
                const SizedBox(height: AppSpacing.sm),
                _ImpactWarningItem(text: l10n.localizationImpactHistoryWarning),
                const SizedBox(height: AppSpacing.sm),
                _ImpactWarningItem(
                  text: l10n.localizationImpactDataRegionWarning,
                ),
              ],
            ),
          ),
          actions: <Widget>[
            OutlinedButton(
              key: AppWidgetKeys.clinicLocalizationImpactCancelButton,
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.localizationImpactCancelButton),
            ),
            FilledButton(
              key: AppWidgetKeys.clinicLocalizationImpactConfirmButton,
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.localizationImpactConfirmButton),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    final ok = await ref
        .read(clinicLocalizationControllerProvider.notifier)
        .saveRegionalLocalization(
          countryCode: _countryController.text,
          locale: _localeController.text,
          currencyCode: _currencyController.text,
          timezone: _timezoneController.text,
        );

    if (!mounted || !ok) {
      return;
    }
    ref
        .read(appToastProvider.notifier)
        .showSuccess(l10n.localizationUpdatedMessage);
  }

  Future<void> _updatePersonalLocale(
    String? preferredLocale,
    AppLocalizations l10n,
  ) async {
    final ok = await ref
        .read(clinicLocalizationControllerProvider.notifier)
        .updatePersonalLocale(preferredLocale);
    if (!mounted || !ok) {
      return;
    }
    ref
        .read(appToastProvider.notifier)
        .showSuccess(l10n.personalLocaleUpdatedMessage);
  }
}

class _ImpactWarningItem extends StatelessWidget {
  const _ImpactWarningItem({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final semantic = AppSemanticColors.maybeOf(context);
    final iconColor =
        semantic?.warning.base ?? Theme.of(context).colorScheme.primary;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(Icons.info_outline, size: 18, color: iconColor),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text(text)),
      ],
    );
  }
}

class _MetadataSummaryBox extends StatelessWidget {
  const _MetadataSummaryBox({
    required this.metadata,
    required this.l10n,
    super.key,
  });

  final ClientLocalizationMetadata metadata;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final docLabels = <String>{
      for (final doc in metadata.personDocumentTypes)
        _resolveLabel(doc.labelKey, doc.fallbackLabel),
      for (final tax in metadata.clinicTaxIdTypes)
        _resolveLabel(tax.labelKey, tax.fallbackLabel),
    };
    final paymentLabels = <String>[
      for (final pm in metadata.paymentMethods)
        _resolveLabel(pm.labelKey, pm.fallbackLabel),
    ];
    final licenseLabel = metadata.licenseSchema.authorityDefault.isNotEmpty
        ? metadata.licenseSchema.authorityDefault
        : _resolveLabel(
            metadata.licenseSchema.authorityLabelKey,
            metadata.licenseSchema.fallbackAuthorityLabel,
          );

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
          _SummaryLine(
            label: l10n.localizationMetadataDocumentsLabel,
            value: docLabels.isEmpty ? '-' : docLabels.join(', '),
            textTheme: textTheme,
            colorScheme: colorScheme,
          ),
          const SizedBox(height: AppSpacing.xs),
          _SummaryLine(
            label: l10n.localizationMetadataLicenseLabel,
            value: licenseLabel,
            textTheme: textTheme,
            colorScheme: colorScheme,
          ),
          const SizedBox(height: AppSpacing.xs),
          _SummaryLine(
            label: l10n.localizationMetadataPaymentsLabel,
            value: paymentLabels.isEmpty ? '-' : paymentLabels.join(', '),
            textTheme: textTheme,
            colorScheme: colorScheme,
          ),
        ],
      ),
    );
  }

  /// Resolve rótulo por `label_key` (quando mapeado no pacote `.arb`) com fallback
  /// determinístico para `fallback_label` enviado pelo `CountryPack`.
  String _resolveLabel(String labelKey, String fallbackLabel) {
    final trimmedFallback = fallbackLabel.trim();
    if (trimmedFallback.isNotEmpty) {
      return trimmedFallback;
    }
    return labelKey;
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({
    required this.label,
    required this.value,
    required this.textTheme,
    required this.colorScheme,
  });

  final String label;
  final String value;
  final TextTheme textTheme;
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          '$label: ',
          style: textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
