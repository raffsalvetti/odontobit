// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appTitle => 'OdontoBit';

  @override
  String get loginTitle => 'Acesso ao OdontoBit';

  @override
  String get loginSubtitle => 'Entre com suas credenciais corporativas';

  @override
  String get emailLabel => 'E-mail';

  @override
  String get passwordLabel => 'Senha';

  @override
  String get loginSubmitButton => 'Entrar';

  @override
  String get loginLoading => 'Autenticando...';

  @override
  String get errorEmailNotVerified =>
      'Verifique seu endereço de e-mail antes de acessar o sistema.';

  @override
  String get errorSessionRevoked =>
      'Sua sessão foi encerrada. Faça login novamente.';

  @override
  String get errorAuthTokenInvalid =>
      'Sua autenticação expirou. Faça login novamente.';

  @override
  String get errorInvalidCredentials =>
      'Credenciais inválidas. Verifique e tente novamente.';

  @override
  String get errorGeneric =>
      'Não foi possível concluir a operação. Tente novamente.';

  @override
  String get changePasswordTitle => 'Troca obrigatória de senha';

  @override
  String get changePasswordDescription =>
      'Sua senha expirou conforme a política de segurança da clínica. Defina uma nova senha para continuar.';

  @override
  String get newPasswordLabel => 'Nova senha';

  @override
  String get confirmPasswordLabel => 'Confirmar nova senha';

  @override
  String get changePasswordSubmitButton => 'Atualizar senha';

  @override
  String get passwordMismatchError => 'As senhas informadas não coincidem.';

  @override
  String get passwordRequiredError => 'Informe uma nova senha válida.';

  @override
  String get legalAcceptanceTitle => 'Aceite de Termos e DPA';

  @override
  String get legalAcceptanceAdminDescription =>
      'Revise os documentos legais vigentes e registre o aceite da clínica para liberar o acesso.';

  @override
  String get legalAcceptanceNonAdminNotice =>
      'Há documentos legais pendentes de aceite. Solicite ao Administrador da Clínica que conclua a aceitação dos Termos de Uso e DPA.';

  @override
  String get legalAcceptanceCheckboxLabel =>
      'Li e concordo com os documentos legais vigentes em nome da clínica.';

  @override
  String get legalAcceptanceSubmitButton => 'Confirmar aceite';

  @override
  String get legalDocumentTermsTitle => 'Termos de Uso';

  @override
  String get legalDocumentDpaTitle => 'Acordo de Processamento de Dados (DPA)';

  @override
  String legalVersionLabel(String version) {
    return 'Versão $version';
  }

  @override
  String get suspendedTitle => 'Acesso temporariamente suspenso';

  @override
  String get suspendedDescription =>
      'A assinatura da clínica encontra-se suspensa. Entre em contato com a administração para regularização.';

  @override
  String get pendingPaymentTitle => 'Assinatura aguardando ativação';

  @override
  String get pendingPaymentDescription =>
      'A ativação da assinatura da clínica ainda está pendente de confirmação.';

  @override
  String get lockedTitle => 'Sessão bloqueada por inatividade';

  @override
  String get lockedDescription =>
      'Por segurança, sua sessão foi bloqueada após o período de inatividade. Reautentique-se para continuar.';

  @override
  String get lockedReauthenticateButton => 'Desbloquear sessão';

  @override
  String get logoutButton => 'Sair';

  @override
  String get retryButton => 'Tentar novamente';

  @override
  String get accessDeniedTitle => 'Acesso restrito';

  @override
  String get accessDeniedDescription =>
      'Seu perfil não possui permissão para acessar este recurso.';

  @override
  String get readOnlyBannerMessage =>
      'Modo somente leitura ativo: alterações estão bloqueadas, mas consultas e exportações legais permanecem disponíveis.';

  @override
  String get gracePeriodBannerMessage =>
      'Período de carência da assinatura ativo: regularize o pagamento para evitar restrições. A operação permanece liberada.';

  @override
  String get readOnlyActionTooltip =>
      'Ação indisponível no modo somente leitura.';

  @override
  String get navDashboard => 'Painel';

  @override
  String get navClinic => 'Clínica';

  @override
  String get navPatients => 'Pacientes';

  @override
  String get navAgenda => 'Agenda';

  @override
  String get navServices => 'Serviços';

  @override
  String get navClinical => 'Prontuário';

  @override
  String get navFinancial => 'Financeiro';

  @override
  String get navReports => 'Relatórios';

  @override
  String get navLegalExports => 'Exportações Legais';

  @override
  String get dashboardTitle => 'Painel inicial';

  @override
  String get dashboardClinicCardTitle => 'Gestão da clínica';

  @override
  String get dashboardPatientsCardTitle => 'Pacientes';

  @override
  String get dashboardAgendaCardTitle => 'Agenda';

  @override
  String get dashboardServicesCardTitle => 'Catálogo de serviços';

  @override
  String get dashboardClinicalCardTitle => 'Prontuário clínico';

  @override
  String get dashboardFinancialCardTitle => 'Financeiro';

  @override
  String get dashboardReportsCardTitle => 'Relatórios';

  @override
  String regionalContextLabel(
    String countryCode,
    String currencyCode,
    String packLabel,
  ) {
    return 'Região: $countryCode • Moeda: $currencyCode • Pacote: $packLabel';
  }

  @override
  String get genericPackLabel => 'GENERIC';

  @override
  String get legalExportsTitle => 'Central de Exportações Legais';

  @override
  String get legalExportsDescription =>
      'Exporte prontuários e documentos obrigatórios mesmo em modo somente leitura.';

  @override
  String get legalExportsTriggerButton => 'Exportar prontuário';

  @override
  String get actionCreateRecord => 'Novo registro';

  @override
  String get actionViewDetails => 'Visualizar detalhes';

  @override
  String placeholderModuleDescription(String moduleName) {
    return 'Módulo $moduleName habilitado para esta unidade.';
  }

  @override
  String errorPlanLimitExceeded(int currentUsage, int maxAllowed) {
    return 'Limite do plano atingido ($currentUsage/$maxAllowed).';
  }

  @override
  String get errorConcurrentModification =>
      'Este registro foi modificado por outro usuário. Recarregue antes de salvar novamente.';

  @override
  String errorRateLimitExceeded(int retryAfterSeconds) {
    return 'Muitas solicitações em sequência. Aguarde ${retryAfterSeconds}s e tente novamente.';
  }

  @override
  String get errorModuleDisabled =>
      'Este módulo não está habilitado para a clínica.';

  @override
  String get errorPermissionDenied =>
      'Você não tem permissão para realizar esta ação.';

  @override
  String get userMenuTooltip => 'Menu da conta';

  @override
  String get userMenuSystemInfo => 'Informações do Sistema';

  @override
  String get userMenuLocalizationSettings => 'Localização e Idioma';

  @override
  String get systemInfoTitle => 'Informações do Sistema';

  @override
  String get systemInfoCountryLabel => 'País / Região';

  @override
  String get systemInfoCurrencyLabel => 'Moeda';

  @override
  String get systemInfoTimezoneLabel => 'Fuso horário';

  @override
  String get systemInfoDataRegionLabel => 'Região de dados';

  @override
  String get systemInfoActivePackLabel => 'Pacote de localização ativo';

  @override
  String get closeButton => 'Fechar';

  @override
  String get localizationSettingsTitle => 'Localização e Idioma';

  @override
  String get localizationRegionalSectionTitle =>
      'Configuração regional da clínica';

  @override
  String get localizationCountryCodeLabel => 'Código do país (ISO 3166-1)';

  @override
  String get localizationLocaleLabel => 'Idioma regional padrão (BCP 47)';

  @override
  String get localizationCurrencyCodeLabel => 'Moeda (ISO 4217)';

  @override
  String get localizationTimezoneLabel => 'Fuso horário (IANA)';

  @override
  String get localizationDataRegionLabel => 'Região de residência de dados';

  @override
  String get localizationActivePackLabel => 'Pacote ativo';

  @override
  String get localizationAvailablePackagesLabel =>
      'Pacotes disponíveis (inclusos no plano)';

  @override
  String get localizationSaveButton => 'Salvar localização';

  @override
  String get localizationReadOnlyNotice =>
      'Visualização somente leitura. Apenas administradores podem alterar a configuração regional da clínica.';

  @override
  String get localizationImpactDialogTitle => 'Confirmar alteração regional';

  @override
  String get localizationImpactValidationWarning =>
      'Regras de validação, documentos e máscaras passarão a seguir o novo pacote regional.';

  @override
  String get localizationImpactCurrencyWarning =>
      'A nova moeda será aplicada apenas a novos lançamentos financeiros.';

  @override
  String get localizationImpactHistoryWarning =>
      'Todo o histórico clínico, fiscal e documentos anteriores serão preservados integralmente.';

  @override
  String get localizationImpactDataRegionWarning =>
      'A região de residência de dados da clínica permanecerá inalterada.';

  @override
  String get localizationImpactConfirmButton => 'Confirmar alteração';

  @override
  String get localizationImpactCancelButton => 'Cancelar';

  @override
  String get localizationReloadButton => 'Recarregar dados atualizados';

  @override
  String get localizationMetadataDocumentsLabel => 'Documentos aceitos';

  @override
  String get localizationMetadataLicenseLabel => 'Conselho profissional';

  @override
  String get localizationMetadataPaymentsLabel => 'Meios de pagamento';

  @override
  String get personalLocaleSectionTitle => 'Meu Idioma da Interface';

  @override
  String get personalLocaleSectionDescription =>
      'Personalize o idioma de exibição da sua interface sem alterar o pacote regional da clínica.';

  @override
  String get personalLocaleInheritOption => 'Herdar idioma da clínica';

  @override
  String get personalLocaleUpdatedMessage =>
      'Preferência pessoal de idioma atualizada.';

  @override
  String get localizationUpdatedMessage =>
      'Configuração regional atualizada com sucesso.';

  @override
  String get clinicProfileTitle => 'Dados da Clínica e Identidade Visual';

  @override
  String get clinicProfileSaveButton => 'Salvar alterações';

  @override
  String get clinicProfileUploadPrimaryLogoButton => 'Enviar logomarca';

  @override
  String get clinicProfileUploadMonoLogoButton =>
      'Enviar logomarca monocromática';

  @override
  String get clinicProfileInvalidLogoFileError =>
      'Selecione uma imagem PNG ou JPEG de até 2 MiB.';

  @override
  String get clinicProfileSavedMessage =>
      'Perfil institucional atualizado com sucesso.';

  @override
  String get clinicProfileLogoUpdatedMessage =>
      'Logomarca atualizada com sucesso.';

  @override
  String get locGenericDocTaxId => 'Identificador Fiscal';

  @override
  String get locGenericAddressPostalCode => 'Código Postal';

  @override
  String get locGenericAddressState => 'Estado / Província';

  @override
  String get clinicProfileInstitutionSectionTitle => 'Dados Institucionais';

  @override
  String get clinicProfileEntityTypeLabel => 'Natureza jurídica';

  @override
  String get clinicProfileEntityTypeIndividual => 'Profissional Autônomo';

  @override
  String get clinicProfileEntityTypeOrganization => 'Clínica / Organização';

  @override
  String get clinicProfileLegalNameLabel => 'Razão social / Nome legal';

  @override
  String get clinicProfileTradeNameLabel => 'Nome fantasia';

  @override
  String get clinicProfileHealthFacilityRegLabel =>
      'Registro de estabelecimento de saúde';

  @override
  String get clinicProfileSanitaryLicenseNumLabel =>
      'Número do alvará sanitário';

  @override
  String get clinicProfileSanitaryLicenseExpiresLabel =>
      'Validade do alvará sanitário';

  @override
  String get clinicProfileTechnicalDirectorLabel => 'Responsável Técnico';

  @override
  String get clinicProfileTechnicalDirectorNoneOption =>
      'Nenhum responsável técnico selecionado';

  @override
  String get clinicProfileClinicalDocsWarningMessage =>
      'Defina um Responsável Técnico habilitado para liberar a emissão de documentos clínicos.';

  @override
  String get clinicProfileRegionalSectionTitle => 'Registros Regionais';

  @override
  String get clinicProfileAddressSectionTitle => 'Endereço';

  @override
  String get clinicProfileAddressStreetLabel => 'Logradouro';

  @override
  String get clinicProfileAddressNumberLabel => 'Número';

  @override
  String get clinicProfileAddressComplementLabel => 'Complemento';

  @override
  String get clinicProfileAddressDistrictLabel => 'Bairro / Distrito';

  @override
  String get clinicProfileAddressCityLabel => 'Cidade';

  @override
  String get clinicProfileAddressCountryLabel => 'País (ISO 3166-1)';

  @override
  String get clinicProfileContactsSectionTitle => 'Contatos Institucionais';

  @override
  String get clinicProfileContactPhoneLabel => 'Telefone (E.164)';

  @override
  String get clinicProfileContactWhatsappLabel => 'WhatsApp (E.164)';

  @override
  String get clinicProfileContactEmailLabel => 'E-mail institucional';

  @override
  String get clinicProfileContactWebsiteLabel => 'Website';

  @override
  String get clinicProfileBrandingSectionTitle =>
      'Identidade Visual e Documentos';

  @override
  String get clinicProfilePrimaryColorLabel =>
      'Cor primária institucional (#RRGGBB)';

  @override
  String get clinicProfileFooterTextLabel => 'Texto institucional de rodapé';

  @override
  String get clinicProfilePrimaryLogoLabel => 'Logomarca principal (colorida)';

  @override
  String get clinicProfileMonoLogoLabel => 'Logomarca monocromática (P&B)';

  @override
  String get clinicProfileLogoEmptyHint =>
      'Nenhuma logomarca cadastrada (PNG ou JPEG até 2 MiB).';

  @override
  String get clinicProfileReadOnlyPermissionNotice =>
      'Visualização somente leitura. Seu perfil não possui permissão para editar os dados da clínica.';

  @override
  String get clinicProfileReloadButton => 'Recarregar perfil';

  @override
  String get clinicProfileClearDateTooltip => 'Limpar data';

  @override
  String get clinicProfileShortcutDescription =>
      'Configure dados legais, responsável técnico, endereço, contatos e logomarca.';

  @override
  String get clinicLocalizationShortcutDescription =>
      'Gerencie país, idioma padrão, moeda e fuso horário da clínica.';

  @override
  String get localizationGenericCountryHint =>
      'Para operar no modo Genérico, informe um código ISO-2 de país sem pacote dedicado (ex.: US, BO, AR).';

  @override
  String locErrInvalidCheckDigit(String field) {
    return '$field inválido: dígito verificador incorreto.';
  }

  @override
  String locErrInvalidLength(String field) {
    return '$field inválido: comprimento fora do esperado.';
  }

  @override
  String locErrInvalidLengthExpected(String field, String expectedLength) {
    return '$field inválido: deve conter $expectedLength caracteres.';
  }

  @override
  String locErrUnsupportedDocType(String field) {
    return '$field: tipo de documento incompatível com a natureza jurídica e o pacote regional ativo.';
  }

  @override
  String locErrInvalidPostalCode(String field) {
    return '$field inválido: verifique o formato esperado para o país selecionado.';
  }

  @override
  String locErrInvalidRegion(String field) {
    return '$field inválido para o país selecionado.';
  }

  @override
  String locErrRequiredMetadata(String field) {
    return '$field é obrigatório para o pacote regional ativo.';
  }

  @override
  String locErrUnknownMetadataKey(String field) {
    return '$field: campo regional não suportado pelo pacote de localização ativo.';
  }

  @override
  String locErrInvalidFormat(String field) {
    return '$field está em formato inválido.';
  }

  @override
  String locErrInvalidFormatExpectedLength(
    String field,
    String expectedLength,
  ) {
    return '$field inválido: informe $expectedLength dígitos.';
  }

  @override
  String locErrGenericField(String field) {
    return '$field inválido.';
  }

  @override
  String formFieldRequired(String field) {
    return '$field é obrigatório.';
  }

  @override
  String get formInvalidEmail => 'Informe um e-mail institucional válido.';

  @override
  String get formInvalidWebsite =>
      'Informe uma URL válida iniciando com http:// ou https://.';

  @override
  String get formInvalidPhoneE164 =>
      'Informe o número no formato internacional E.164 (ex.: +5511999998888).';

  @override
  String get formInvalidPrimaryColor =>
      'Informe a cor no formato hexadecimal #RRGGBB.';

  @override
  String get formInvalidCountryIso2 =>
      'Informe o código ISO-2 do país com 2 letras (ex.: US, BO, AR).';

  @override
  String formInvalidFieldFormat(String field) {
    return '$field está incompleto ou fora do formato esperado.';
  }

  @override
  String formValidationSummaryError(int count) {
    return 'Revise os $count campos destacados abaixo antes de salvar.';
  }

  @override
  String get formValidationSummarySingleError =>
      'Revise o campo destacado abaixo antes de salvar.';
}

/// The translations for Portuguese, as used in Brazil (`pt_BR`).
class AppLocalizationsPtBr extends AppLocalizationsPt {
  AppLocalizationsPtBr() : super('pt_BR');

  @override
  String get appTitle => 'OdontoBit';

  @override
  String get loginTitle => 'Acesso ao OdontoBit';

  @override
  String get loginSubtitle => 'Entre com suas credenciais corporativas';

  @override
  String get emailLabel => 'E-mail';

  @override
  String get passwordLabel => 'Senha';

  @override
  String get loginSubmitButton => 'Entrar';

  @override
  String get loginLoading => 'Autenticando...';

  @override
  String get errorEmailNotVerified =>
      'Verifique seu endereço de e-mail antes de acessar o sistema.';

  @override
  String get errorSessionRevoked =>
      'Sua sessão foi encerrada. Faça login novamente.';

  @override
  String get errorAuthTokenInvalid =>
      'Sua autenticação expirou. Faça login novamente.';

  @override
  String get errorInvalidCredentials =>
      'Credenciais inválidas. Verifique e tente novamente.';

  @override
  String get errorGeneric =>
      'Não foi possível concluir a operação. Tente novamente.';

  @override
  String get changePasswordTitle => 'Troca obrigatória de senha';

  @override
  String get changePasswordDescription =>
      'Sua senha expirou conforme a política de segurança da clínica. Defina uma nova senha para continuar.';

  @override
  String get newPasswordLabel => 'Nova senha';

  @override
  String get confirmPasswordLabel => 'Confirmar nova senha';

  @override
  String get changePasswordSubmitButton => 'Atualizar senha';

  @override
  String get passwordMismatchError => 'As senhas informadas não coincidem.';

  @override
  String get passwordRequiredError => 'Informe uma nova senha válida.';

  @override
  String get legalAcceptanceTitle => 'Aceite de Termos e DPA';

  @override
  String get legalAcceptanceAdminDescription =>
      'Revise os documentos legais vigentes e registre o aceite da clínica para liberar o acesso.';

  @override
  String get legalAcceptanceNonAdminNotice =>
      'Há documentos legais pendentes de aceite. Solicite ao Administrador da Clínica que conclua a aceitação dos Termos de Uso e DPA.';

  @override
  String get legalAcceptanceCheckboxLabel =>
      'Li e concordo com os documentos legais vigentes em nome da clínica.';

  @override
  String get legalAcceptanceSubmitButton => 'Confirmar aceite';

  @override
  String get legalDocumentTermsTitle => 'Termos de Uso';

  @override
  String get legalDocumentDpaTitle => 'Acordo de Processamento de Dados (DPA)';

  @override
  String legalVersionLabel(String version) {
    return 'Versão $version';
  }

  @override
  String get suspendedTitle => 'Acesso temporariamente suspenso';

  @override
  String get suspendedDescription =>
      'A assinatura da clínica encontra-se suspensa. Entre em contato com a administração para regularização.';

  @override
  String get pendingPaymentTitle => 'Assinatura aguardando ativação';

  @override
  String get pendingPaymentDescription =>
      'A ativação da assinatura da clínica ainda está pendente de confirmação.';

  @override
  String get lockedTitle => 'Sessão bloqueada por inatividade';

  @override
  String get lockedDescription =>
      'Por segurança, sua sessão foi bloqueada após o período de inatividade. Reautentique-se para continuar.';

  @override
  String get lockedReauthenticateButton => 'Desbloquear sessão';

  @override
  String get logoutButton => 'Sair';

  @override
  String get retryButton => 'Tentar novamente';

  @override
  String get accessDeniedTitle => 'Acesso restrito';

  @override
  String get accessDeniedDescription =>
      'Seu perfil não possui permissão para acessar este recurso.';

  @override
  String get readOnlyBannerMessage =>
      'Modo somente leitura ativo: alterações estão bloqueadas, mas consultas e exportações legais permanecem disponíveis.';

  @override
  String get gracePeriodBannerMessage =>
      'Período de carência da assinatura ativo: regularize o pagamento para evitar restrições. A operação permanece liberada.';

  @override
  String get readOnlyActionTooltip =>
      'Ação indisponível no modo somente leitura.';

  @override
  String get navDashboard => 'Painel';

  @override
  String get navClinic => 'Clínica';

  @override
  String get navPatients => 'Pacientes';

  @override
  String get navAgenda => 'Agenda';

  @override
  String get navServices => 'Serviços';

  @override
  String get navClinical => 'Prontuário';

  @override
  String get navFinancial => 'Financeiro';

  @override
  String get navReports => 'Relatórios';

  @override
  String get navLegalExports => 'Exportações Legais';

  @override
  String get dashboardTitle => 'Painel inicial';

  @override
  String get dashboardClinicCardTitle => 'Gestão da clínica';

  @override
  String get dashboardPatientsCardTitle => 'Pacientes';

  @override
  String get dashboardAgendaCardTitle => 'Agenda';

  @override
  String get dashboardServicesCardTitle => 'Catálogo de serviços';

  @override
  String get dashboardClinicalCardTitle => 'Prontuário clínico';

  @override
  String get dashboardFinancialCardTitle => 'Financeiro';

  @override
  String get dashboardReportsCardTitle => 'Relatórios';

  @override
  String regionalContextLabel(
    String countryCode,
    String currencyCode,
    String packLabel,
  ) {
    return 'Região: $countryCode • Moeda: $currencyCode • Pacote: $packLabel';
  }

  @override
  String get genericPackLabel => 'GENERIC';

  @override
  String get legalExportsTitle => 'Central de Exportações Legais';

  @override
  String get legalExportsDescription =>
      'Exporte prontuários e documentos obrigatórios mesmo em modo somente leitura.';

  @override
  String get legalExportsTriggerButton => 'Exportar prontuário';

  @override
  String get actionCreateRecord => 'Novo registro';

  @override
  String get actionViewDetails => 'Visualizar detalhes';

  @override
  String placeholderModuleDescription(String moduleName) {
    return 'Módulo $moduleName habilitado para esta unidade.';
  }

  @override
  String errorPlanLimitExceeded(int currentUsage, int maxAllowed) {
    return 'Limite do plano atingido ($currentUsage/$maxAllowed).';
  }

  @override
  String get errorConcurrentModification =>
      'Este registro foi modificado por outro usuário. Recarregue antes de salvar novamente.';

  @override
  String errorRateLimitExceeded(int retryAfterSeconds) {
    return 'Muitas solicitações em sequência. Aguarde ${retryAfterSeconds}s e tente novamente.';
  }

  @override
  String get errorModuleDisabled =>
      'Este módulo não está habilitado para a clínica.';

  @override
  String get errorPermissionDenied =>
      'Você não tem permissão para realizar esta ação.';

  @override
  String get userMenuTooltip => 'Menu da conta';

  @override
  String get userMenuSystemInfo => 'Informações do Sistema';

  @override
  String get userMenuLocalizationSettings => 'Localização e Idioma';

  @override
  String get systemInfoTitle => 'Informações do Sistema';

  @override
  String get systemInfoCountryLabel => 'País / Região';

  @override
  String get systemInfoCurrencyLabel => 'Moeda';

  @override
  String get systemInfoTimezoneLabel => 'Fuso horário';

  @override
  String get systemInfoDataRegionLabel => 'Região de dados';

  @override
  String get systemInfoActivePackLabel => 'Pacote de localização ativo';

  @override
  String get closeButton => 'Fechar';

  @override
  String get localizationSettingsTitle => 'Localização e Idioma';

  @override
  String get localizationRegionalSectionTitle =>
      'Configuração regional da clínica';

  @override
  String get localizationCountryCodeLabel => 'Código do país (ISO 3166-1)';

  @override
  String get localizationLocaleLabel => 'Idioma regional padrão (BCP 47)';

  @override
  String get localizationCurrencyCodeLabel => 'Moeda (ISO 4217)';

  @override
  String get localizationTimezoneLabel => 'Fuso horário (IANA)';

  @override
  String get localizationDataRegionLabel => 'Região de residência de dados';

  @override
  String get localizationActivePackLabel => 'Pacote ativo';

  @override
  String get localizationAvailablePackagesLabel =>
      'Pacotes disponíveis (inclusos no plano)';

  @override
  String get localizationSaveButton => 'Salvar localização';

  @override
  String get localizationReadOnlyNotice =>
      'Visualização somente leitura. Apenas administradores podem alterar a configuração regional da clínica.';

  @override
  String get localizationImpactDialogTitle => 'Confirmar alteração regional';

  @override
  String get localizationImpactValidationWarning =>
      'Regras de validação, documentos e máscaras passarão a seguir o novo pacote regional.';

  @override
  String get localizationImpactCurrencyWarning =>
      'A nova moeda será aplicada apenas a novos lançamentos financeiros.';

  @override
  String get localizationImpactHistoryWarning =>
      'Todo o histórico clínico, fiscal e documentos anteriores serão preservados integralmente.';

  @override
  String get localizationImpactDataRegionWarning =>
      'A região de residência de dados da clínica permanecerá inalterada.';

  @override
  String get localizationImpactConfirmButton => 'Confirmar alteração';

  @override
  String get localizationImpactCancelButton => 'Cancelar';

  @override
  String get localizationReloadButton => 'Recarregar dados atualizados';

  @override
  String get localizationMetadataDocumentsLabel => 'Documentos aceitos';

  @override
  String get localizationMetadataLicenseLabel => 'Conselho profissional';

  @override
  String get localizationMetadataPaymentsLabel => 'Meios de pagamento';

  @override
  String get personalLocaleSectionTitle => 'Meu Idioma da Interface';

  @override
  String get personalLocaleSectionDescription =>
      'Personalize o idioma de exibição da sua interface sem alterar o pacote regional da clínica.';

  @override
  String get personalLocaleInheritOption => 'Herdar idioma da clínica';

  @override
  String get personalLocaleUpdatedMessage =>
      'Preferência pessoal de idioma atualizada.';

  @override
  String get localizationUpdatedMessage =>
      'Configuração regional atualizada com sucesso.';

  @override
  String get clinicProfileTitle => 'Dados da Clínica e Identidade Visual';

  @override
  String get clinicProfileSaveButton => 'Salvar alterações';

  @override
  String get clinicProfileUploadPrimaryLogoButton => 'Enviar logomarca';

  @override
  String get clinicProfileUploadMonoLogoButton =>
      'Enviar logomarca monocromática';

  @override
  String get clinicProfileInvalidLogoFileError =>
      'Selecione uma imagem PNG ou JPEG de até 2 MiB.';

  @override
  String get clinicProfileSavedMessage =>
      'Perfil institucional atualizado com sucesso.';

  @override
  String get clinicProfileLogoUpdatedMessage =>
      'Logomarca atualizada com sucesso.';

  @override
  String get locGenericDocTaxId => 'Identificador Fiscal';

  @override
  String get locGenericAddressPostalCode => 'Código Postal';

  @override
  String get locGenericAddressState => 'Estado / Província';

  @override
  String get clinicProfileInstitutionSectionTitle => 'Dados Institucionais';

  @override
  String get clinicProfileEntityTypeLabel => 'Natureza jurídica';

  @override
  String get clinicProfileEntityTypeIndividual => 'Profissional Autônomo';

  @override
  String get clinicProfileEntityTypeOrganization => 'Clínica / Organização';

  @override
  String get clinicProfileLegalNameLabel => 'Razão social / Nome legal';

  @override
  String get clinicProfileTradeNameLabel => 'Nome fantasia';

  @override
  String get clinicProfileHealthFacilityRegLabel =>
      'Registro de estabelecimento de saúde';

  @override
  String get clinicProfileSanitaryLicenseNumLabel =>
      'Número do alvará sanitário';

  @override
  String get clinicProfileSanitaryLicenseExpiresLabel =>
      'Validade do alvará sanitário';

  @override
  String get clinicProfileTechnicalDirectorLabel => 'Responsável Técnico';

  @override
  String get clinicProfileTechnicalDirectorNoneOption =>
      'Nenhum responsável técnico selecionado';

  @override
  String get clinicProfileClinicalDocsWarningMessage =>
      'Defina um Responsável Técnico habilitado para liberar a emissão de documentos clínicos.';

  @override
  String get clinicProfileRegionalSectionTitle => 'Registros Regionais';

  @override
  String get clinicProfileAddressSectionTitle => 'Endereço';

  @override
  String get clinicProfileAddressStreetLabel => 'Logradouro';

  @override
  String get clinicProfileAddressNumberLabel => 'Número';

  @override
  String get clinicProfileAddressComplementLabel => 'Complemento';

  @override
  String get clinicProfileAddressDistrictLabel => 'Bairro / Distrito';

  @override
  String get clinicProfileAddressCityLabel => 'Cidade';

  @override
  String get clinicProfileAddressCountryLabel => 'País (ISO 3166-1)';

  @override
  String get clinicProfileContactsSectionTitle => 'Contatos Institucionais';

  @override
  String get clinicProfileContactPhoneLabel => 'Telefone (E.164)';

  @override
  String get clinicProfileContactWhatsappLabel => 'WhatsApp (E.164)';

  @override
  String get clinicProfileContactEmailLabel => 'E-mail institucional';

  @override
  String get clinicProfileContactWebsiteLabel => 'Website';

  @override
  String get clinicProfileBrandingSectionTitle =>
      'Identidade Visual e Documentos';

  @override
  String get clinicProfilePrimaryColorLabel =>
      'Cor primária institucional (#RRGGBB)';

  @override
  String get clinicProfileFooterTextLabel => 'Texto institucional de rodapé';

  @override
  String get clinicProfilePrimaryLogoLabel => 'Logomarca principal (colorida)';

  @override
  String get clinicProfileMonoLogoLabel => 'Logomarca monocromática (P&B)';

  @override
  String get clinicProfileLogoEmptyHint =>
      'Nenhuma logomarca cadastrada (PNG ou JPEG até 2 MiB).';

  @override
  String get clinicProfileReadOnlyPermissionNotice =>
      'Visualização somente leitura. Seu perfil não possui permissão para editar os dados da clínica.';

  @override
  String get clinicProfileReloadButton => 'Recarregar perfil';

  @override
  String get clinicProfileClearDateTooltip => 'Limpar data';

  @override
  String get clinicProfileShortcutDescription =>
      'Configure dados legais, responsável técnico, endereço, contatos e logomarca.';

  @override
  String get clinicLocalizationShortcutDescription =>
      'Gerencie país, idioma padrão, moeda e fuso horário da clínica.';

  @override
  String get localizationGenericCountryHint =>
      'Para operar no modo Genérico, informe um código ISO-2 de país sem pacote dedicado (ex.: US, BO, AR).';

  @override
  String locErrInvalidCheckDigit(String field) {
    return '$field inválido: dígito verificador incorreto.';
  }

  @override
  String locErrInvalidLength(String field) {
    return '$field inválido: comprimento fora do esperado.';
  }

  @override
  String locErrInvalidLengthExpected(String field, String expectedLength) {
    return '$field inválido: deve conter $expectedLength caracteres.';
  }

  @override
  String locErrUnsupportedDocType(String field) {
    return '$field: tipo de documento incompatível com a natureza jurídica e o pacote regional ativo.';
  }

  @override
  String locErrInvalidPostalCode(String field) {
    return '$field inválido: verifique o formato esperado para o país selecionado.';
  }

  @override
  String locErrInvalidRegion(String field) {
    return '$field inválido para o país selecionado.';
  }

  @override
  String locErrRequiredMetadata(String field) {
    return '$field é obrigatório para o pacote regional ativo.';
  }

  @override
  String locErrUnknownMetadataKey(String field) {
    return '$field: campo regional não suportado pelo pacote de localização ativo.';
  }

  @override
  String locErrInvalidFormat(String field) {
    return '$field está em formato inválido.';
  }

  @override
  String locErrInvalidFormatExpectedLength(
    String field,
    String expectedLength,
  ) {
    return '$field inválido: informe $expectedLength dígitos.';
  }

  @override
  String locErrGenericField(String field) {
    return '$field inválido.';
  }

  @override
  String formFieldRequired(String field) {
    return '$field é obrigatório.';
  }

  @override
  String get formInvalidEmail => 'Informe um e-mail institucional válido.';

  @override
  String get formInvalidWebsite =>
      'Informe uma URL válida iniciando com http:// ou https://.';

  @override
  String get formInvalidPhoneE164 =>
      'Informe o número no formato internacional E.164 (ex.: +5511999998888).';

  @override
  String get formInvalidPrimaryColor =>
      'Informe a cor no formato hexadecimal #RRGGBB.';

  @override
  String get formInvalidCountryIso2 =>
      'Informe o código ISO-2 do país com 2 letras (ex.: US, BO, AR).';

  @override
  String formInvalidFieldFormat(String field) {
    return '$field está incompleto ou fora do formato esperado.';
  }

  @override
  String formValidationSummaryError(int count) {
    return 'Revise os $count campos destacados abaixo antes de salvar.';
  }

  @override
  String get formValidationSummarySingleError =>
      'Revise o campo destacado abaixo antes de salvar.';
}
