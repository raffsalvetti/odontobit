import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('pt'),
    Locale('pt', 'BR'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'OdontoBit'**
  String get appTitle;

  /// No description provided for @loginTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Acesso ao OdontoBit'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Entre com suas credenciais corporativas'**
  String get loginSubtitle;

  /// No description provided for @emailLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'E-mail'**
  String get emailLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Senha'**
  String get passwordLabel;

  /// No description provided for @loginSubmitButton.
  ///
  /// In pt_BR, this message translates to:
  /// **'Entrar'**
  String get loginSubmitButton;

  /// No description provided for @loginLoading.
  ///
  /// In pt_BR, this message translates to:
  /// **'Autenticando...'**
  String get loginLoading;

  /// No description provided for @errorEmailNotVerified.
  ///
  /// In pt_BR, this message translates to:
  /// **'Verifique seu endereço de e-mail antes de acessar o sistema.'**
  String get errorEmailNotVerified;

  /// No description provided for @errorSessionRevoked.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sua sessão foi encerrada. Faça login novamente.'**
  String get errorSessionRevoked;

  /// No description provided for @errorAuthTokenInvalid.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sua autenticação expirou. Faça login novamente.'**
  String get errorAuthTokenInvalid;

  /// No description provided for @errorInvalidCredentials.
  ///
  /// In pt_BR, this message translates to:
  /// **'Credenciais inválidas. Verifique e tente novamente.'**
  String get errorInvalidCredentials;

  /// No description provided for @errorGeneric.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível concluir a operação. Tente novamente.'**
  String get errorGeneric;

  /// No description provided for @changePasswordTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Troca obrigatória de senha'**
  String get changePasswordTitle;

  /// No description provided for @changePasswordDescription.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sua senha expirou conforme a política de segurança da clínica. Defina uma nova senha para continuar.'**
  String get changePasswordDescription;

  /// No description provided for @newPasswordLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nova senha'**
  String get newPasswordLabel;

  /// No description provided for @confirmPasswordLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Confirmar nova senha'**
  String get confirmPasswordLabel;

  /// No description provided for @changePasswordSubmitButton.
  ///
  /// In pt_BR, this message translates to:
  /// **'Atualizar senha'**
  String get changePasswordSubmitButton;

  /// No description provided for @passwordMismatchError.
  ///
  /// In pt_BR, this message translates to:
  /// **'As senhas informadas não coincidem.'**
  String get passwordMismatchError;

  /// No description provided for @passwordRequiredError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Informe uma nova senha válida.'**
  String get passwordRequiredError;

  /// No description provided for @legalAcceptanceTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Aceite de Termos e DPA'**
  String get legalAcceptanceTitle;

  /// No description provided for @legalAcceptanceAdminDescription.
  ///
  /// In pt_BR, this message translates to:
  /// **'Revise os documentos legais vigentes e registre o aceite da clínica para liberar o acesso.'**
  String get legalAcceptanceAdminDescription;

  /// No description provided for @legalAcceptanceNonAdminNotice.
  ///
  /// In pt_BR, this message translates to:
  /// **'Há documentos legais pendentes de aceite. Solicite ao Administrador da Clínica que conclua a aceitação dos Termos de Uso e DPA.'**
  String get legalAcceptanceNonAdminNotice;

  /// No description provided for @legalAcceptanceCheckboxLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Li e concordo com os documentos legais vigentes em nome da clínica.'**
  String get legalAcceptanceCheckboxLabel;

  /// No description provided for @legalAcceptanceSubmitButton.
  ///
  /// In pt_BR, this message translates to:
  /// **'Confirmar aceite'**
  String get legalAcceptanceSubmitButton;

  /// No description provided for @legalDocumentTermsTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Termos de Uso'**
  String get legalDocumentTermsTitle;

  /// No description provided for @legalDocumentDpaTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Acordo de Processamento de Dados (DPA)'**
  String get legalDocumentDpaTitle;

  /// No description provided for @legalVersionLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Versão {version}'**
  String legalVersionLabel(String version);

  /// No description provided for @suspendedTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Acesso temporariamente suspenso'**
  String get suspendedTitle;

  /// No description provided for @suspendedDescription.
  ///
  /// In pt_BR, this message translates to:
  /// **'A assinatura da clínica encontra-se suspensa. Entre em contato com a administração para regularização.'**
  String get suspendedDescription;

  /// No description provided for @pendingPaymentTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Assinatura aguardando ativação'**
  String get pendingPaymentTitle;

  /// No description provided for @pendingPaymentDescription.
  ///
  /// In pt_BR, this message translates to:
  /// **'A ativação da assinatura da clínica ainda está pendente de confirmação.'**
  String get pendingPaymentDescription;

  /// No description provided for @lockedTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sessão bloqueada por inatividade'**
  String get lockedTitle;

  /// No description provided for @lockedDescription.
  ///
  /// In pt_BR, this message translates to:
  /// **'Por segurança, sua sessão foi bloqueada após o período de inatividade. Reautentique-se para continuar.'**
  String get lockedDescription;

  /// No description provided for @lockedReauthenticateButton.
  ///
  /// In pt_BR, this message translates to:
  /// **'Desbloquear sessão'**
  String get lockedReauthenticateButton;

  /// No description provided for @logoutButton.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sair'**
  String get logoutButton;

  /// No description provided for @retryButton.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tentar novamente'**
  String get retryButton;

  /// No description provided for @accessDeniedTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Acesso restrito'**
  String get accessDeniedTitle;

  /// No description provided for @accessDeniedDescription.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seu perfil não possui permissão para acessar este recurso.'**
  String get accessDeniedDescription;

  /// No description provided for @readOnlyBannerMessage.
  ///
  /// In pt_BR, this message translates to:
  /// **'Modo somente leitura ativo: alterações estão bloqueadas, mas consultas e exportações legais permanecem disponíveis.'**
  String get readOnlyBannerMessage;

  /// No description provided for @gracePeriodBannerMessage.
  ///
  /// In pt_BR, this message translates to:
  /// **'Período de carência da assinatura ativo: regularize o pagamento para evitar restrições. A operação permanece liberada.'**
  String get gracePeriodBannerMessage;

  /// No description provided for @readOnlyActionTooltip.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ação indisponível no modo somente leitura.'**
  String get readOnlyActionTooltip;

  /// No description provided for @navDashboard.
  ///
  /// In pt_BR, this message translates to:
  /// **'Painel'**
  String get navDashboard;

  /// No description provided for @navClinic.
  ///
  /// In pt_BR, this message translates to:
  /// **'Clínica'**
  String get navClinic;

  /// No description provided for @navPatients.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pacientes'**
  String get navPatients;

  /// No description provided for @navAgenda.
  ///
  /// In pt_BR, this message translates to:
  /// **'Agenda'**
  String get navAgenda;

  /// No description provided for @navServices.
  ///
  /// In pt_BR, this message translates to:
  /// **'Serviços'**
  String get navServices;

  /// No description provided for @navClinical.
  ///
  /// In pt_BR, this message translates to:
  /// **'Prontuário'**
  String get navClinical;

  /// No description provided for @navFinancial.
  ///
  /// In pt_BR, this message translates to:
  /// **'Financeiro'**
  String get navFinancial;

  /// No description provided for @navReports.
  ///
  /// In pt_BR, this message translates to:
  /// **'Relatórios'**
  String get navReports;

  /// No description provided for @navLegalExports.
  ///
  /// In pt_BR, this message translates to:
  /// **'Exportações Legais'**
  String get navLegalExports;

  /// No description provided for @dashboardTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Painel inicial'**
  String get dashboardTitle;

  /// No description provided for @dashboardClinicCardTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Gestão da clínica'**
  String get dashboardClinicCardTitle;

  /// No description provided for @dashboardPatientsCardTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pacientes'**
  String get dashboardPatientsCardTitle;

  /// No description provided for @dashboardAgendaCardTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Agenda'**
  String get dashboardAgendaCardTitle;

  /// No description provided for @dashboardServicesCardTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Catálogo de serviços'**
  String get dashboardServicesCardTitle;

  /// No description provided for @dashboardClinicalCardTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Prontuário clínico'**
  String get dashboardClinicalCardTitle;

  /// No description provided for @dashboardFinancialCardTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Financeiro'**
  String get dashboardFinancialCardTitle;

  /// No description provided for @dashboardReportsCardTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Relatórios'**
  String get dashboardReportsCardTitle;

  /// No description provided for @regionalContextLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Região: {countryCode} • Moeda: {currencyCode} • Pacote: {packLabel}'**
  String regionalContextLabel(
    String countryCode,
    String currencyCode,
    String packLabel,
  );

  /// No description provided for @genericPackLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'GENERIC'**
  String get genericPackLabel;

  /// No description provided for @legalExportsTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Central de Exportações Legais'**
  String get legalExportsTitle;

  /// No description provided for @legalExportsDescription.
  ///
  /// In pt_BR, this message translates to:
  /// **'Exporte prontuários e documentos obrigatórios mesmo em modo somente leitura.'**
  String get legalExportsDescription;

  /// No description provided for @legalExportsTriggerButton.
  ///
  /// In pt_BR, this message translates to:
  /// **'Exportar prontuário'**
  String get legalExportsTriggerButton;

  /// No description provided for @actionCreateRecord.
  ///
  /// In pt_BR, this message translates to:
  /// **'Novo registro'**
  String get actionCreateRecord;

  /// No description provided for @actionViewDetails.
  ///
  /// In pt_BR, this message translates to:
  /// **'Visualizar detalhes'**
  String get actionViewDetails;

  /// No description provided for @placeholderModuleDescription.
  ///
  /// In pt_BR, this message translates to:
  /// **'Módulo {moduleName} habilitado para esta unidade.'**
  String placeholderModuleDescription(String moduleName);

  /// No description provided for @errorPlanLimitExceeded.
  ///
  /// In pt_BR, this message translates to:
  /// **'Limite do plano atingido ({currentUsage}/{maxAllowed}).'**
  String errorPlanLimitExceeded(int currentUsage, int maxAllowed);

  /// No description provided for @errorConcurrentModification.
  ///
  /// In pt_BR, this message translates to:
  /// **'Este registro foi modificado por outro usuário. Recarregue antes de salvar novamente.'**
  String get errorConcurrentModification;

  /// No description provided for @errorRateLimitExceeded.
  ///
  /// In pt_BR, this message translates to:
  /// **'Muitas solicitações em sequência. Aguarde {retryAfterSeconds}s e tente novamente.'**
  String errorRateLimitExceeded(int retryAfterSeconds);

  /// No description provided for @errorModuleDisabled.
  ///
  /// In pt_BR, this message translates to:
  /// **'Este módulo não está habilitado para a clínica.'**
  String get errorModuleDisabled;

  /// No description provided for @errorPermissionDenied.
  ///
  /// In pt_BR, this message translates to:
  /// **'Você não tem permissão para realizar esta ação.'**
  String get errorPermissionDenied;

  /// No description provided for @userMenuTooltip.
  ///
  /// In pt_BR, this message translates to:
  /// **'Menu da conta'**
  String get userMenuTooltip;

  /// No description provided for @userMenuSystemInfo.
  ///
  /// In pt_BR, this message translates to:
  /// **'Informações do Sistema'**
  String get userMenuSystemInfo;

  /// No description provided for @userMenuLocalizationSettings.
  ///
  /// In pt_BR, this message translates to:
  /// **'Localização e Idioma'**
  String get userMenuLocalizationSettings;

  /// No description provided for @systemInfoTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Informações do Sistema'**
  String get systemInfoTitle;

  /// No description provided for @systemInfoCountryLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'País / Região'**
  String get systemInfoCountryLabel;

  /// No description provided for @systemInfoCurrencyLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Moeda'**
  String get systemInfoCurrencyLabel;

  /// No description provided for @systemInfoTimezoneLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fuso horário'**
  String get systemInfoTimezoneLabel;

  /// No description provided for @systemInfoDataRegionLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Região de dados'**
  String get systemInfoDataRegionLabel;

  /// No description provided for @systemInfoActivePackLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pacote de localização ativo'**
  String get systemInfoActivePackLabel;

  /// No description provided for @closeButton.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fechar'**
  String get closeButton;

  /// No description provided for @localizationSettingsTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Localização e Idioma'**
  String get localizationSettingsTitle;

  /// No description provided for @localizationRegionalSectionTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Configuração regional da clínica'**
  String get localizationRegionalSectionTitle;

  /// No description provided for @localizationCountryCodeLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Código do país (ISO 3166-1)'**
  String get localizationCountryCodeLabel;

  /// No description provided for @localizationLocaleLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Idioma regional padrão (BCP 47)'**
  String get localizationLocaleLabel;

  /// No description provided for @localizationCurrencyCodeLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Moeda (ISO 4217)'**
  String get localizationCurrencyCodeLabel;

  /// No description provided for @localizationTimezoneLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fuso horário (IANA)'**
  String get localizationTimezoneLabel;

  /// No description provided for @localizationDataRegionLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Região de residência de dados'**
  String get localizationDataRegionLabel;

  /// No description provided for @localizationActivePackLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pacote ativo'**
  String get localizationActivePackLabel;

  /// No description provided for @localizationAvailablePackagesLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pacotes disponíveis (inclusos no plano)'**
  String get localizationAvailablePackagesLabel;

  /// No description provided for @localizationSaveButton.
  ///
  /// In pt_BR, this message translates to:
  /// **'Salvar localização'**
  String get localizationSaveButton;

  /// No description provided for @localizationReadOnlyNotice.
  ///
  /// In pt_BR, this message translates to:
  /// **'Visualização somente leitura. Apenas administradores podem alterar a configuração regional da clínica.'**
  String get localizationReadOnlyNotice;

  /// No description provided for @localizationImpactDialogTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Confirmar alteração regional'**
  String get localizationImpactDialogTitle;

  /// No description provided for @localizationImpactValidationWarning.
  ///
  /// In pt_BR, this message translates to:
  /// **'Regras de validação, documentos e máscaras passarão a seguir o novo pacote regional.'**
  String get localizationImpactValidationWarning;

  /// No description provided for @localizationImpactCurrencyWarning.
  ///
  /// In pt_BR, this message translates to:
  /// **'A nova moeda será aplicada apenas a novos lançamentos financeiros.'**
  String get localizationImpactCurrencyWarning;

  /// No description provided for @localizationImpactHistoryWarning.
  ///
  /// In pt_BR, this message translates to:
  /// **'Todo o histórico clínico, fiscal e documentos anteriores serão preservados integralmente.'**
  String get localizationImpactHistoryWarning;

  /// No description provided for @localizationImpactDataRegionWarning.
  ///
  /// In pt_BR, this message translates to:
  /// **'A região de residência de dados da clínica permanecerá inalterada.'**
  String get localizationImpactDataRegionWarning;

  /// No description provided for @localizationImpactConfirmButton.
  ///
  /// In pt_BR, this message translates to:
  /// **'Confirmar alteração'**
  String get localizationImpactConfirmButton;

  /// No description provided for @localizationImpactCancelButton.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cancelar'**
  String get localizationImpactCancelButton;

  /// No description provided for @localizationReloadButton.
  ///
  /// In pt_BR, this message translates to:
  /// **'Recarregar dados atualizados'**
  String get localizationReloadButton;

  /// No description provided for @localizationMetadataDocumentsLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Documentos aceitos'**
  String get localizationMetadataDocumentsLabel;

  /// No description provided for @localizationMetadataLicenseLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Conselho profissional'**
  String get localizationMetadataLicenseLabel;

  /// No description provided for @localizationMetadataPaymentsLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Meios de pagamento'**
  String get localizationMetadataPaymentsLabel;

  /// No description provided for @personalLocaleSectionTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Meu Idioma da Interface'**
  String get personalLocaleSectionTitle;

  /// No description provided for @personalLocaleSectionDescription.
  ///
  /// In pt_BR, this message translates to:
  /// **'Personalize o idioma de exibição da sua interface sem alterar o pacote regional da clínica.'**
  String get personalLocaleSectionDescription;

  /// No description provided for @personalLocaleInheritOption.
  ///
  /// In pt_BR, this message translates to:
  /// **'Herdar idioma da clínica'**
  String get personalLocaleInheritOption;

  /// No description provided for @personalLocaleUpdatedMessage.
  ///
  /// In pt_BR, this message translates to:
  /// **'Preferência pessoal de idioma atualizada.'**
  String get personalLocaleUpdatedMessage;

  /// No description provided for @localizationUpdatedMessage.
  ///
  /// In pt_BR, this message translates to:
  /// **'Configuração regional atualizada com sucesso.'**
  String get localizationUpdatedMessage;

  /// No description provided for @clinicProfileTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dados da Clínica e Identidade Visual'**
  String get clinicProfileTitle;

  /// No description provided for @clinicProfileSaveButton.
  ///
  /// In pt_BR, this message translates to:
  /// **'Salvar alterações'**
  String get clinicProfileSaveButton;

  /// No description provided for @clinicProfileUploadPrimaryLogoButton.
  ///
  /// In pt_BR, this message translates to:
  /// **'Enviar logomarca'**
  String get clinicProfileUploadPrimaryLogoButton;

  /// No description provided for @clinicProfileUploadMonoLogoButton.
  ///
  /// In pt_BR, this message translates to:
  /// **'Enviar logomarca monocromática'**
  String get clinicProfileUploadMonoLogoButton;

  /// No description provided for @clinicProfileInvalidLogoFileError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Selecione uma imagem PNG ou JPEG de até 2 MiB.'**
  String get clinicProfileInvalidLogoFileError;

  /// No description provided for @clinicProfileSavedMessage.
  ///
  /// In pt_BR, this message translates to:
  /// **'Perfil institucional atualizado com sucesso.'**
  String get clinicProfileSavedMessage;

  /// No description provided for @clinicProfileLogoUpdatedMessage.
  ///
  /// In pt_BR, this message translates to:
  /// **'Logomarca atualizada com sucesso.'**
  String get clinicProfileLogoUpdatedMessage;

  /// No description provided for @locGenericDocTaxId.
  ///
  /// In pt_BR, this message translates to:
  /// **'Identificador Fiscal'**
  String get locGenericDocTaxId;

  /// No description provided for @locGenericAddressPostalCode.
  ///
  /// In pt_BR, this message translates to:
  /// **'Código Postal'**
  String get locGenericAddressPostalCode;

  /// No description provided for @locGenericAddressState.
  ///
  /// In pt_BR, this message translates to:
  /// **'Estado / Província'**
  String get locGenericAddressState;

  /// No description provided for @clinicProfileInstitutionSectionTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dados Institucionais'**
  String get clinicProfileInstitutionSectionTitle;

  /// No description provided for @clinicProfileEntityTypeLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Natureza jurídica'**
  String get clinicProfileEntityTypeLabel;

  /// No description provided for @clinicProfileEntityTypeIndividual.
  ///
  /// In pt_BR, this message translates to:
  /// **'Profissional Autônomo'**
  String get clinicProfileEntityTypeIndividual;

  /// No description provided for @clinicProfileEntityTypeOrganization.
  ///
  /// In pt_BR, this message translates to:
  /// **'Clínica / Organização'**
  String get clinicProfileEntityTypeOrganization;

  /// No description provided for @clinicProfileLegalNameLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Razão social / Nome legal'**
  String get clinicProfileLegalNameLabel;

  /// No description provided for @clinicProfileTradeNameLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nome fantasia'**
  String get clinicProfileTradeNameLabel;

  /// No description provided for @clinicProfileHealthFacilityRegLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Registro de estabelecimento de saúde'**
  String get clinicProfileHealthFacilityRegLabel;

  /// No description provided for @clinicProfileSanitaryLicenseNumLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Número do alvará sanitário'**
  String get clinicProfileSanitaryLicenseNumLabel;

  /// No description provided for @clinicProfileSanitaryLicenseExpiresLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Validade do alvará sanitário'**
  String get clinicProfileSanitaryLicenseExpiresLabel;

  /// No description provided for @clinicProfileTechnicalDirectorLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Responsável Técnico'**
  String get clinicProfileTechnicalDirectorLabel;

  /// No description provided for @clinicProfileTechnicalDirectorNoneOption.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nenhum responsável técnico selecionado'**
  String get clinicProfileTechnicalDirectorNoneOption;

  /// No description provided for @clinicProfileClinicalDocsWarningMessage.
  ///
  /// In pt_BR, this message translates to:
  /// **'Defina um Responsável Técnico habilitado para liberar a emissão de documentos clínicos.'**
  String get clinicProfileClinicalDocsWarningMessage;

  /// No description provided for @clinicProfileRegionalSectionTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Registros Regionais'**
  String get clinicProfileRegionalSectionTitle;

  /// No description provided for @clinicProfileAddressSectionTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Endereço'**
  String get clinicProfileAddressSectionTitle;

  /// No description provided for @clinicProfileAddressStreetLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Logradouro'**
  String get clinicProfileAddressStreetLabel;

  /// No description provided for @clinicProfileAddressNumberLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Número'**
  String get clinicProfileAddressNumberLabel;

  /// No description provided for @clinicProfileAddressComplementLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Complemento'**
  String get clinicProfileAddressComplementLabel;

  /// No description provided for @clinicProfileAddressDistrictLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Bairro / Distrito'**
  String get clinicProfileAddressDistrictLabel;

  /// No description provided for @clinicProfileAddressCityLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cidade'**
  String get clinicProfileAddressCityLabel;

  /// No description provided for @clinicProfileAddressCountryLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'País (ISO 3166-1)'**
  String get clinicProfileAddressCountryLabel;

  /// No description provided for @clinicProfileContactsSectionTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Contatos Institucionais'**
  String get clinicProfileContactsSectionTitle;

  /// No description provided for @clinicProfileContactPhoneLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Telefone (E.164)'**
  String get clinicProfileContactPhoneLabel;

  /// No description provided for @clinicProfileContactWhatsappLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'WhatsApp (E.164)'**
  String get clinicProfileContactWhatsappLabel;

  /// No description provided for @clinicProfileContactEmailLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'E-mail institucional'**
  String get clinicProfileContactEmailLabel;

  /// No description provided for @clinicProfileContactWebsiteLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Website'**
  String get clinicProfileContactWebsiteLabel;

  /// No description provided for @clinicProfileBrandingSectionTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Identidade Visual e Documentos'**
  String get clinicProfileBrandingSectionTitle;

  /// No description provided for @clinicProfilePrimaryColorLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cor primária institucional (#RRGGBB)'**
  String get clinicProfilePrimaryColorLabel;

  /// No description provided for @clinicProfileFooterTextLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Texto institucional de rodapé'**
  String get clinicProfileFooterTextLabel;

  /// No description provided for @clinicProfilePrimaryLogoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Logomarca principal (colorida)'**
  String get clinicProfilePrimaryLogoLabel;

  /// No description provided for @clinicProfileMonoLogoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Logomarca monocromática (P&B)'**
  String get clinicProfileMonoLogoLabel;

  /// No description provided for @clinicProfileLogoEmptyHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nenhuma logomarca cadastrada (PNG ou JPEG até 2 MiB).'**
  String get clinicProfileLogoEmptyHint;

  /// No description provided for @clinicProfileReadOnlyPermissionNotice.
  ///
  /// In pt_BR, this message translates to:
  /// **'Visualização somente leitura. Seu perfil não possui permissão para editar os dados da clínica.'**
  String get clinicProfileReadOnlyPermissionNotice;

  /// No description provided for @clinicProfileReloadButton.
  ///
  /// In pt_BR, this message translates to:
  /// **'Recarregar perfil'**
  String get clinicProfileReloadButton;

  /// No description provided for @clinicProfileClearDateTooltip.
  ///
  /// In pt_BR, this message translates to:
  /// **'Limpar data'**
  String get clinicProfileClearDateTooltip;

  /// No description provided for @clinicProfileShortcutDescription.
  ///
  /// In pt_BR, this message translates to:
  /// **'Configure dados legais, responsável técnico, endereço, contatos e logomarca.'**
  String get clinicProfileShortcutDescription;

  /// No description provided for @clinicLocalizationShortcutDescription.
  ///
  /// In pt_BR, this message translates to:
  /// **'Gerencie país, idioma padrão, moeda e fuso horário da clínica.'**
  String get clinicLocalizationShortcutDescription;

  /// No description provided for @localizationGenericCountryHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'Para operar no modo Genérico, informe um código ISO-2 de país sem pacote dedicado (ex.: US, BO, AR).'**
  String get localizationGenericCountryHint;

  /// No description provided for @locErrInvalidCheckDigit.
  ///
  /// In pt_BR, this message translates to:
  /// **'{field} inválido: dígito verificador incorreto.'**
  String locErrInvalidCheckDigit(String field);

  /// No description provided for @locErrInvalidLength.
  ///
  /// In pt_BR, this message translates to:
  /// **'{field} inválido: comprimento fora do esperado.'**
  String locErrInvalidLength(String field);

  /// No description provided for @locErrInvalidLengthExpected.
  ///
  /// In pt_BR, this message translates to:
  /// **'{field} inválido: deve conter {expectedLength} caracteres.'**
  String locErrInvalidLengthExpected(String field, String expectedLength);

  /// No description provided for @locErrUnsupportedDocType.
  ///
  /// In pt_BR, this message translates to:
  /// **'{field}: tipo de documento incompatível com a natureza jurídica e o pacote regional ativo.'**
  String locErrUnsupportedDocType(String field);

  /// No description provided for @locErrInvalidPostalCode.
  ///
  /// In pt_BR, this message translates to:
  /// **'{field} inválido: verifique o formato esperado para o país selecionado.'**
  String locErrInvalidPostalCode(String field);

  /// No description provided for @locErrInvalidRegion.
  ///
  /// In pt_BR, this message translates to:
  /// **'{field} inválido para o país selecionado.'**
  String locErrInvalidRegion(String field);

  /// No description provided for @locErrRequiredMetadata.
  ///
  /// In pt_BR, this message translates to:
  /// **'{field} é obrigatório para o pacote regional ativo.'**
  String locErrRequiredMetadata(String field);

  /// No description provided for @locErrUnknownMetadataKey.
  ///
  /// In pt_BR, this message translates to:
  /// **'{field}: campo regional não suportado pelo pacote de localização ativo.'**
  String locErrUnknownMetadataKey(String field);

  /// No description provided for @locErrInvalidFormat.
  ///
  /// In pt_BR, this message translates to:
  /// **'{field} está em formato inválido.'**
  String locErrInvalidFormat(String field);

  /// No description provided for @locErrInvalidFormatExpectedLength.
  ///
  /// In pt_BR, this message translates to:
  /// **'{field} inválido: informe {expectedLength} dígitos.'**
  String locErrInvalidFormatExpectedLength(String field, String expectedLength);

  /// No description provided for @locErrGenericField.
  ///
  /// In pt_BR, this message translates to:
  /// **'{field} inválido.'**
  String locErrGenericField(String field);

  /// No description provided for @formFieldRequired.
  ///
  /// In pt_BR, this message translates to:
  /// **'{field} é obrigatório.'**
  String formFieldRequired(String field);

  /// No description provided for @formInvalidEmail.
  ///
  /// In pt_BR, this message translates to:
  /// **'Informe um e-mail institucional válido.'**
  String get formInvalidEmail;

  /// No description provided for @formInvalidWebsite.
  ///
  /// In pt_BR, this message translates to:
  /// **'Informe uma URL válida iniciando com http:// ou https://.'**
  String get formInvalidWebsite;

  /// No description provided for @formInvalidPhoneE164.
  ///
  /// In pt_BR, this message translates to:
  /// **'Informe o número no formato internacional E.164 (ex.: +5511999998888).'**
  String get formInvalidPhoneE164;

  /// No description provided for @formInvalidPrimaryColor.
  ///
  /// In pt_BR, this message translates to:
  /// **'Informe a cor no formato hexadecimal #RRGGBB.'**
  String get formInvalidPrimaryColor;

  /// No description provided for @formInvalidCountryIso2.
  ///
  /// In pt_BR, this message translates to:
  /// **'Informe o código ISO-2 do país com 2 letras (ex.: US, BO, AR).'**
  String get formInvalidCountryIso2;

  /// No description provided for @formInvalidFieldFormat.
  ///
  /// In pt_BR, this message translates to:
  /// **'{field} está incompleto ou fora do formato esperado.'**
  String formInvalidFieldFormat(String field);

  /// No description provided for @formValidationSummaryError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Revise os {count} campos destacados abaixo antes de salvar.'**
  String formValidationSummaryError(int count);

  /// No description provided for @formValidationSummarySingleError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Revise o campo destacado abaixo antes de salvar.'**
  String get formValidationSummarySingleError;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'pt':
      {
        switch (locale.countryCode) {
          case 'BR':
            return AppLocalizationsPtBr();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
