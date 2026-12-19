import 'package:flutter/widgets.dart';

/// Chaves semânticas estáveis de widgets para testes automatizados (`ADR-0007`).
abstract final class AppWidgetKeys {
  // Login
  static const Key loginScreen = Key('login-screen');
  static const Key loginEmailField = Key('login-email-field');
  static const Key loginPasswordField = Key('login-password-field');
  static const Key loginSubmitButton = Key('login-submit-button');
  static const Key loginErrorBanner = Key('login-error-banner');

  // Change Password
  static const Key changePasswordScreen = Key('change-password-screen');
  static const Key changePasswordNewField = Key('change-password-new-field');
  static const Key changePasswordConfirmField = Key(
    'change-password-confirm-field',
  );
  static const Key changePasswordSubmitButton = Key(
    'change-password-submit-button',
  );
  static const Key changePasswordLogoutButton = Key(
    'change-password-logout-button',
  );

  // Legal Acceptance
  static const Key legalAcceptanceScreen = Key('legal-acceptance-screen');
  static const Key legalAcceptanceForm = Key('legal-acceptance-form');
  static const Key legalAcceptanceCheckbox = Key('legal-acceptance-checkbox');
  static const Key legalAcceptanceSubmitButton = Key(
    'legal-acceptance-submit-button',
  );
  static const Key legalAcceptanceNonAdminNotice = Key(
    'legal-acceptance-non-admin-notice',
  );
  static const Key legalAcceptanceLogoutButton = Key(
    'legal-acceptance-logout-button',
  );
  static const Key legalDocumentContent = Key('legal-document-content');

  // Suspended / Pending Payment
  static const Key suspendedScreen = Key('suspended-screen');
  static const Key suspendedLogoutButton = Key('suspended-logout-button');

  // Locked
  static const Key lockedScreen = Key('locked-screen');
  static const Key lockedEmailField = Key('locked-email-field');
  static const Key lockedPasswordField = Key('locked-password-field');
  static const Key lockedReauthButton = Key('locked-reauth-button');
  static const Key lockedLogoutButton = Key('locked-logout-button');

  // Adaptive Shell & Banners
  static const Key appShell = Key('odontobit-app-shell');
  static const Key shellAppBarClinicTitle = Key('shell-appbar-clinic-title');
  static const Key shellRegionalContextHeader = Key(
    'shell-regional-context-header',
  );
  static const Key shellUserAvatarButton = Key('shell-user-avatar-button');
  static const Key shellMenuSystemInfoItem = Key('shell-menu-system-info-item');
  static const Key shellMenuLocalizationItem = Key(
    'shell-menu-localization-item',
  );
  static const Key shellSystemInfoDialog = Key('shell-system-info-dialog');
  static const Key shellLogoutButton = Key('shell-logout-button');
  static const Key bannerReadOnly = Key('banner-read-only');
  static const Key bannerGracePeriod = Key('banner-grace-period');

  // Notificações flutuantes pós-ação (AppToastHost)
  static const Key toastHost = Key('app-toast-host');
  static Key toastCard(String id) => Key('app-toast-card-$id');
  static Key toastDismissButton(String id) => Key('app-toast-dismiss-$id');
  static Key toastActionButton(String id) => Key('app-toast-action-$id');

  // Navigation items
  static const Key navItemDashboard = Key('nav-item-dashboard');
  static const Key navItemClinic = Key('nav-item-clinic');
  static const Key navItemPatients = Key('nav-item-patients');
  static const Key navItemAgenda = Key('nav-item-agenda');
  static const Key navItemServices = Key('nav-item-services');
  static const Key navItemClinical = Key('nav-item-clinical');
  static const Key navItemFinancial = Key('nav-item-financial');
  static const Key navItemReports = Key('nav-item-reports');
  static const Key navItemLegalExports = Key('nav-item-legal-exports');

  // Dashboard & Module Cards
  static const Key dashboardScreen = Key('dashboard-screen');
  static const Key dashboardCardClinic = Key('dashboard-card-clinic');
  static const Key dashboardCardPatients = Key('dashboard-card-patients');
  static const Key dashboardCardAgenda = Key('dashboard-card-agenda');
  static const Key dashboardCardServices = Key('dashboard-card-services');
  static const Key dashboardCardClinical = Key('dashboard-card-clinical');
  static const Key dashboardCardFinancial = Key('dashboard-card-financial');
  static const Key dashboardCardReports = Key('dashboard-card-reports');

  // Dashboard actions protected by ReadOnlyActionGuard / PermissionGate
  static const Key dashboardReadActionButton = Key(
    'dashboard-read-action-button',
  );
  static const Key dashboardMutateActionButton = Key(
    'dashboard-mutate-action-button',
  );
  static const Key dashboardLegalExportActionButton = Key(
    'dashboard-legal-export-action-button',
  );
  static const Key dashboardClinicalActionButton = Key(
    'dashboard-clinical-action-button',
  );

  // Module placeholder screens
  static const Key clinicScreen = Key('clinic-placeholder-screen');
  static const Key patientsScreen = Key('patients-placeholder-screen');
  static const Key agendaScreen = Key('agenda-placeholder-screen');
  static const Key servicesScreen = Key('services-placeholder-screen');
  static const Key clinicalScreen = Key('clinical-placeholder-screen');
  static const Key financialScreen = Key('financial-placeholder-screen');
  static const Key reportsScreen = Key('reports-placeholder-screen');
  static const Key legalExportsScreen = Key('legal-exports-screen');
  static const Key legalExportsTriggerButton = Key(
    'legal-exports-trigger-button',
  );

  // Configurações -> Localização e Idioma (US-01-06b)
  static const Key clinicLocalizationScreen = Key('clinic-localization-screen');
  static const Key clinicLocalizationRegionalSection = Key(
    'clinic-localization-regional-section',
  );
  static const Key clinicLocalizationCountryField = Key(
    'clinic-localization-country-field',
  );
  static const Key clinicLocalizationLocaleField = Key(
    'clinic-localization-locale-field',
  );
  static const Key clinicLocalizationCurrencyField = Key(
    'clinic-localization-currency-field',
  );
  static const Key clinicLocalizationTimezoneField = Key(
    'clinic-localization-timezone-field',
  );
  static const Key clinicLocalizationSaveButton = Key(
    'clinic-localization-save-button',
  );
  static const Key clinicLocalizationImpactDialog = Key(
    'clinic-localization-impact-dialog',
  );
  static const Key clinicLocalizationImpactConfirmButton = Key(
    'clinic-localization-impact-confirm-button',
  );
  static const Key clinicLocalizationImpactCancelButton = Key(
    'clinic-localization-impact-cancel-button',
  );
  static const Key clinicLocalizationActivePackBadge = Key(
    'clinic-localization-active-pack-badge',
  );
  static const Key clinicLocalizationMetadataSummary = Key(
    'clinic-localization-metadata-summary',
  );
  static const Key clinicLocalizationConflictBanner = Key(
    'clinic-localization-conflict-banner',
  );
  static const Key clinicLocalizationReloadButton = Key(
    'clinic-localization-reload-button',
  );
  static const Key personalLocaleSection = Key('personal-locale-section');
  static const Key personalLocaleSelector = Key('personal-locale-selector');

  static Key personalLocaleOption(String? localeTag) =>
      Key('personal-locale-option-${localeTag ?? 'inherit'}');

  // Configurações -> Dados da Clínica e Identidade Visual (US-02-01a)
  static const Key clinicProfileScreen = Key('clinic-profile-screen');
  static const Key clinicProfileEntityTypeSelector = Key(
    'clinic-profile-entity-type-selector',
  );
  static const Key clinicProfileLegalNameField = Key(
    'clinic-profile-legal-name-field',
  );
  static const Key clinicProfileTradeNameField = Key(
    'clinic-profile-trade-name-field',
  );
  static const Key clinicProfileTaxIdField = Key('clinic-profile-tax-id-field');
  static const Key clinicProfilePostalCodeField = Key(
    'clinic-profile-postal-code-field',
  );
  static const Key clinicProfileSanitaryLicenseExpiresField = Key(
    'clinic-profile-sanitary-license-expires-field',
  );
  static const Key clinicProfilePrimaryColorField = Key(
    'clinic-profile-primary-color-field',
  );
  static const Key clinicProfileFooterTextField = Key(
    'clinic-profile-footer-text-field',
  );
  static const Key clinicProfileTechnicalDirectorDropdown = Key(
    'clinic-profile-technical-director-dropdown',
  );
  static const Key clinicProfileClinicalDocsWarning = Key(
    'clinic-profile-clinical-docs-warning',
  );
  static const Key clinicProfileSaveButton = Key('clinic-profile-save-button');
  static const Key clinicProfileUploadPrimaryLogoButton = Key(
    'clinic-profile-upload-primary-logo-button',
  );
  static const Key clinicProfileUploadMonoLogoButton = Key(
    'clinic-profile-upload-mono-logo-button',
  );
  static const Key clinicProfilePrimaryLogoPreview = Key(
    'clinic-profile-primary-logo-preview',
  );
  static const Key clinicProfileMonoLogoPreview = Key(
    'clinic-profile-mono-logo-preview',
  );
  static const Key clinicProfileFeedbackBanner = Key(
    'clinic-profile-feedback-banner',
  );

  static Key clinicProfileExtraField(String key) =>
      Key('clinic-profile-extra-field-$key');
}
