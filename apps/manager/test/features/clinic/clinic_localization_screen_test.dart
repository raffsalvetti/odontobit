import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:odontobit/app/keys/widget_keys.dart';
import 'package:odontobit/app/router/route_paths.dart';
import 'package:odontobit/core/auth/permission_codes.dart';
import 'package:odontobit/core/network/api_exceptions.dart';
import 'package:odontobit/core/session/session_bootstrap_provider.dart';
import 'package:odontobit/generated/api/export.dart';
import 'package:odontobit/generated/l10n/app_localizations.dart';

import '../../support/test_fixtures.dart';

ClientLocalizationMetadata _buildBrLocalizationMetadata() {
  return const ClientLocalizationMetadata(
    addressSchema: AddressSchemaMetadata(
      districtVisible: true,
      fallbackPostalCodeLabel: 'CEP',
      fallbackStateLabel: 'UF',
      postalCodeLabelKey: 'loc.br.address.cep',
      postalCodeMask: '00000-000',
      stateLabelKey: 'loc.br.address.uf',
      supportsPostalLookup: false,
    ),
    capabilities: CapabilitiesMetadata(
      controlledPrescription: false,
      postalLookup: false,
      referenceCatalogSystems: <String>[],
      taxExports: <String>[],
    ),
    clinicTaxIdTypes: <ClinicTaxIdTypeSpec>[
      ClinicTaxIdTypeSpec(
        code: 'CPF',
        entityType: 'INDIVIDUAL',
        fallbackLabel: 'CPF',
        labelKey: 'loc.br.doc.cpf',
        mask: '000.000.000-00',
      ),
      ClinicTaxIdTypeSpec(
        code: 'CNPJ',
        entityType: 'ORGANIZATION',
        fallbackLabel: 'CNPJ',
        labelKey: 'loc.br.doc.cnpj',
        mask: '00.000.000/0000-00',
      ),
    ],
    compliance: CompliancePolicy(
      ageOfMajority: 18,
      privacyFramework: 'LGPD',
      requiresLicenseOnClinicalDocs: true,
      retentionYears: 20,
    ),
    countryCode: 'BR',
    currencyCode: 'BRL',
    currencyMinorUnits: 2,
    defaultTimezone: 'America/Sao_Paulo',
    extraClinicFields: <ExtraClinicFieldSpec>[],
    isGenericFallback: false,
    licenseSchema: LicenseSchemaMetadata(
      allowedRegions: <String>['SP', 'RJ'],
      authorityDefault: 'CRO',
      authorityLabelKey: 'loc.br.license.cro',
      fallbackAuthorityLabel: 'CRO',
      fallbackRegionLabel: 'UF',
      regionLabelKey: 'loc.br.license.uf',
      regionRequired: true,
    ),
    locale: 'pt-BR',
    moduleCode: 'MOD-LOC-BR',
    paperSizes: <String>['A4', 'A5', 'LETTERHEAD'],
    paymentMethods: <PaymentMethodSpec>[
      PaymentMethodSpec(
        code: 'PIX',
        fallbackLabel: 'PIX',
        labelKey: 'loc.br.payment.pix',
      ),
      PaymentMethodSpec(
        code: 'CASH',
        fallbackLabel: 'Dinheiro',
        labelKey: 'fin.payment.cash',
      ),
    ],
    personDocumentTypes: <PersonDocumentTypeSpec>[
      PersonDocumentTypeSpec(
        code: 'CPF',
        fallbackLabel: 'CPF',
        isDefault: true,
        labelKey: 'loc.br.doc.cpf',
        mask: '000.000.000-00',
      ),
    ],
    supportedLocales: <String>['pt-BR'],
    toothNotation: 'FDI',
  );
}

List<AvailableLocalizationPackageDto> _defaultAvailablePackages() {
  return const <AvailableLocalizationPackageDto>[
    AvailableLocalizationPackageDto(
      countryCode: 'BR',
      defaultCurrency: 'BRL',
      defaultLocale: 'pt-BR',
      defaultTimezone: 'America/Sao_Paulo',
      includedInPlan: true,
      isGenericFallback: false,
      moduleCode: 'MOD-LOC-BR',
      supportedLocales: <String>['pt-BR'],
    ),
    AvailableLocalizationPackageDto(
      countryCode: 'GENERIC',
      defaultCurrency: 'USD',
      defaultLocale: 'en',
      defaultTimezone: 'UTC',
      includedInPlan: true,
      isGenericFallback: true,
      moduleCode: '',
      supportedLocales: <String>['en'],
    ),
  ];
}

ClinicLocalizationDto _buildClinicLocalizationDto({
  int version = 1,
  String countryCode = 'BR',
  String locale = 'pt-BR',
  String currencyCode = 'BRL',
  String timezone = 'America/Sao_Paulo',
  String dataRegion = 'southamerica-east1',
  String? userPreferredLocale,
  bool isGenericFallback = false,
  ClientLocalizationMetadata? localization,
}) {
  final effectiveUiLocale = userPreferredLocale ?? locale;
  final effectiveMetadata =
      localization ??
      (isGenericFallback
          ? buildLocalizationMetadata(
              countryCode: 'GENERIC',
              moduleCode: '',
              isGenericFallback: true,
              locale: 'en',
              currencyCode: 'USD',
              defaultTimezone: 'UTC',
            )
          : _buildBrLocalizationMetadata());

  return ClinicLocalizationDto(
    activePack: ActiveLocalizationPackDto(
      countryCode: isGenericFallback ? 'GENERIC' : countryCode,
      isGenericFallback: isGenericFallback,
      moduleCode: isGenericFallback ? '' : 'MOD-LOC-$countryCode',
    ),
    availablePackages: _defaultAvailablePackages(),
    countryCode: countryCode,
    currencyCode: currencyCode,
    dataRegion: dataRegion,
    effectiveUiLocale: effectiveUiLocale,
    locale: locale,
    localization: effectiveMetadata,
    timezone: timezone,
    unitId: 'unit-01',
    userPreferredLocale: userPreferredLocale,
    version: version,
  );
}

bool _isFieldReadOnlyOrDisabled(WidgetTester tester, Key fieldKey) {
  final finder = find.byKey(fieldKey);
  expect(finder, findsOneWidget);
  final textFieldFinder = find.descendant(
    of: finder,
    matching: find.byType(TextField),
  );
  if (textFieldFinder.evaluate().isNotEmpty) {
    final textField = tester.widget<TextField>(textFieldFinder.first);
    return !(textField.enabled ?? true) || textField.readOnly;
  }
  final widget = tester.widget(finder);
  if (widget is TextField) {
    return !(widget.enabled ?? true) || widget.readOnly;
  }
  return false;
}

bool _isPersonalLocaleSelectorEnabled(WidgetTester tester) {
  final selectorFinder = find.byKey(AppWidgetKeys.personalLocaleSelector);
  expect(selectorFinder, findsOneWidget);
  final dropdownFinder = find.descendant(
    of: selectorFinder,
    matching: find.byWidgetPredicate((w) => w is DropdownButton),
  );
  if (dropdownFinder.evaluate().isNotEmpty) {
    final dropdown = tester.widget<DropdownButton<dynamic>>(
      dropdownFinder.first,
    );
    return dropdown.onChanged != null;
  }
  final widget = tester.widget(selectorFinder);
  if (widget is DropdownButton) {
    return widget.onChanged != null;
  }
  return false;
}

void main() {
  setUpAll(() {
    registerFallbackValue(
      const UpdateClinicLocalizationHttpInputBody(
        confirmImpact: true,
        countryCode: 'BO',
        currencyCode: 'BOB',
        locale: 'es-BO',
        timezone: 'America/La_Paz',
      ),
    );
    registerFallbackValue(
      const UpdateAuthMeHttpInputBody(preferredLocale: 'en-US'),
    );
  });

  testWidgets(
    'CA-16 — Alternância BR para BO (GENERIC) na UI exibe modal de impacto e atualiza localizationProvider sem novo login',
    (tester) async {
      final initialBootstrap = buildSessionBootstrap();
      final updatedBootstrap = buildSessionBootstrap(
        countryCode: 'BO',
        locale: 'es-BO',
        effectiveUiLocale: 'es-BO',
        currencyCode: 'BOB',
        timezone: 'America/La_Paz',
        isGenericFallback: true,
        localizationModuleCode: '',
      );

      final initialDto = _buildClinicLocalizationDto();
      final updatedDto = _buildClinicLocalizationDto(
        version: 2,
        countryCode: 'BO',
        locale: 'es-BO',
        currencyCode: 'BOB',
        timezone: 'America/La_Paz',
        isGenericFallback: true,
      );

      final authClient = MockAuthClient();
      final clinicClient = MockClinicClient();
      when(
        () => clinicClient.getClinicLocalization(
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
        ),
      ).thenAnswer((_) async => initialDto);
      when(
        () => clinicClient.updateClinicLocalization(
          body: any(named: 'body'),
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
          ifMatch: any(named: 'ifMatch'),
        ),
      ).thenAnswer((_) async {
        when(
          () => authClient.getAuthMe(
            xSessionId: any(named: 'xSessionId'),
            xUnitId: any(named: 'xUnitId'),
          ),
        ).thenAnswer((_) async => updatedBootstrap);
        return updatedDto;
      });

      final harness = await pumpTestOdontoBitApp(
        tester,
        initialAuthenticatedBootstrap: initialBootstrap,
        initialLocation: RoutePaths.localizationSettings,
        authClient: authClient,
        clinicClient: clinicClient,
      );

      expect(
        find.byKey(AppWidgetKeys.clinicLocalizationScreen),
        findsOneWidget,
      );
      final l10n = AppLocalizations.of(
        tester.element(find.byKey(AppWidgetKeys.clinicLocalizationScreen)),
      );

      await tester.enterText(
        find.byKey(AppWidgetKeys.clinicLocalizationCountryField),
        'BO',
      );
      await tester.enterText(
        find.byKey(AppWidgetKeys.clinicLocalizationLocaleField),
        'es-BO',
      );
      await tester.enterText(
        find.byKey(AppWidgetKeys.clinicLocalizationCurrencyField),
        'BOB',
      );
      await tester.enterText(
        find.byKey(AppWidgetKeys.clinicLocalizationTimezoneField),
        'America/La_Paz',
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(AppWidgetKeys.clinicLocalizationSaveButton),
      );
      await tester.tap(find.byKey(AppWidgetKeys.clinicLocalizationSaveButton));
      await tester.pumpAndSettle();

      // Modal de impacto explícito com os 4 avisos obrigatórios via .arb
      expect(
        find.byKey(AppWidgetKeys.clinicLocalizationImpactDialog),
        findsOneWidget,
      );
      expect(
        find.text(l10n.localizationImpactValidationWarning),
        findsOneWidget,
      );
      expect(find.text(l10n.localizationImpactCurrencyWarning), findsOneWidget);
      expect(find.text(l10n.localizationImpactHistoryWarning), findsOneWidget);
      expect(
        find.text(l10n.localizationImpactDataRegionWarning),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(AppWidgetKeys.clinicLocalizationImpactConfirmButton),
      );
      await tester.pumpAndSettle();

      final captured =
          verify(
                () => clinicClient.updateClinicLocalization(
                  body: captureAny(named: 'body'),
                  xSessionId: any(named: 'xSessionId'),
                  xUnitId: any(named: 'xUnitId'),
                  ifMatch: '"v1"',
                ),
              ).captured.single
              as UpdateClinicLocalizationHttpInputBody;
      expect(captured.countryCode, 'BO');
      expect(captured.locale, 'es-BO');
      expect(captured.currencyCode, 'BOB');
      expect(captured.timezone, 'America/La_Paz');
      expect(captured.confirmImpact, isTrue);

      // Reatividade sem novo login
      expect(find.byKey(AppWidgetKeys.loginScreen), findsNothing);
      expect(
        harness.container
            .read(sessionBootstrapProvider)
            .valueOrNull
            ?.isAuthenticated,
        isTrue,
      );
      expect(
        harness.container.read(localizationProvider)?.isGenericFallback,
        isTrue,
      );
      expect(
        harness.container
            .read(sessionBootstrapProvider)
            .valueOrNull
            ?.bootstrap
            ?.currencyCode,
        'BOB',
      );
      expect(
        find.descendant(
          of: find.byKey(AppWidgetKeys.clinicLocalizationActivePackBadge),
          matching: find.textContaining(l10n.genericPackLabel),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'CA-17 — Cancelar o modal de confirmação preserva o estado atual sem enviar requisição PUT',
    (tester) async {
      final initialBootstrap = buildSessionBootstrap();
      final initialDto = _buildClinicLocalizationDto();

      final clinicClient = MockClinicClient();
      when(
        () => clinicClient.getClinicLocalization(
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
        ),
      ).thenAnswer((_) async => initialDto);

      final harness = await pumpTestOdontoBitApp(
        tester,
        initialAuthenticatedBootstrap: initialBootstrap,
        initialLocation: RoutePaths.localizationSettings,
        clinicClient: clinicClient,
      );

      await tester.enterText(
        find.byKey(AppWidgetKeys.clinicLocalizationCountryField),
        'BO',
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(AppWidgetKeys.clinicLocalizationSaveButton),
      );
      await tester.tap(find.byKey(AppWidgetKeys.clinicLocalizationSaveButton));
      await tester.pumpAndSettle();

      expect(
        find.byKey(AppWidgetKeys.clinicLocalizationImpactDialog),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(AppWidgetKeys.clinicLocalizationImpactCancelButton),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(AppWidgetKeys.clinicLocalizationImpactDialog),
        findsNothing,
      );
      verifyNever(
        () => clinicClient.updateClinicLocalization(
          body: any(named: 'body'),
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
          ifMatch: any(named: 'ifMatch'),
        ),
      );
      expect(
        harness.container.read(localizationProvider)?.moduleCode,
        'MOD-LOC-BR',
      );
      expect(
        harness.container
            .read(sessionBootstrapProvider)
            .valueOrNull
            ?.bootstrap
            ?.countryCode,
        'BR',
      );
    },
  );

  testWidgets(
    'CA-18 — Reversão BO (GENERIC) para BR na UI reativa imediatamente metadados tipados de MOD-LOC-BR',
    (tester) async {
      final initialBootstrap = buildSessionBootstrap(
        countryCode: 'BO',
        locale: 'es-BO',
        effectiveUiLocale: 'es-BO',
        currencyCode: 'BOB',
        timezone: 'America/La_Paz',
        isGenericFallback: true,
        localizationModuleCode: '',
      );
      final brMetadata = _buildBrLocalizationMetadata();
      final updatedBootstrap = buildSessionBootstrap().copyWith(
        localization: brMetadata,
      );

      final initialDto = _buildClinicLocalizationDto(
        version: 2,
        countryCode: 'BO',
        locale: 'es-BO',
        currencyCode: 'BOB',
        timezone: 'America/La_Paz',
        isGenericFallback: true,
      );
      final updatedDto = _buildClinicLocalizationDto(
        version: 3,
        localization: brMetadata,
      );

      final authClient = MockAuthClient();
      final clinicClient = MockClinicClient();
      when(
        () => clinicClient.getClinicLocalization(
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
        ),
      ).thenAnswer((_) async => initialDto);
      when(
        () => clinicClient.updateClinicLocalization(
          body: any(named: 'body'),
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
          ifMatch: '"v2"',
        ),
      ).thenAnswer((_) async {
        when(
          () => authClient.getAuthMe(
            xSessionId: any(named: 'xSessionId'),
            xUnitId: any(named: 'xUnitId'),
          ),
        ).thenAnswer((_) async => updatedBootstrap);
        return updatedDto;
      });

      final harness = await pumpTestOdontoBitApp(
        tester,
        initialAuthenticatedBootstrap: initialBootstrap,
        initialLocation: RoutePaths.localizationSettings,
        authClient: authClient,
        clinicClient: clinicClient,
      );

      await tester.enterText(
        find.byKey(AppWidgetKeys.clinicLocalizationCountryField),
        'BR',
      );
      await tester.enterText(
        find.byKey(AppWidgetKeys.clinicLocalizationLocaleField),
        'pt-BR',
      );
      await tester.enterText(
        find.byKey(AppWidgetKeys.clinicLocalizationCurrencyField),
        'BRL',
      );
      await tester.enterText(
        find.byKey(AppWidgetKeys.clinicLocalizationTimezoneField),
        'America/Sao_Paulo',
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(AppWidgetKeys.clinicLocalizationSaveButton),
      );
      await tester.tap(find.byKey(AppWidgetKeys.clinicLocalizationSaveButton));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(AppWidgetKeys.clinicLocalizationImpactConfirmButton),
      );
      await tester.pumpAndSettle();

      expect(
        harness.container.read(localizationProvider)?.moduleCode,
        'MOD-LOC-BR',
      );
      expect(
        harness.container.read(localizationProvider)?.isGenericFallback,
        isFalse,
      );
      expect(
        harness.container
            .read(sessionBootstrapProvider)
            .valueOrNull
            ?.bootstrap
            ?.currencyCode,
        'BRL',
      );
      expect(
        find.descendant(
          of: find.byKey(AppWidgetKeys.clinicLocalizationActivePackBadge),
          matching: find.textContaining('MOD-LOC-BR'),
        ),
        findsOneWidget,
      );
      // Rótulos derivados de label_key / fallback_label do ClientLocalizationMetadata retornado pela API
      final metadataSummary = find.byKey(
        AppWidgetKeys.clinicLocalizationMetadataSummary,
      );
      expect(metadataSummary, findsOneWidget);
      expect(
        find.descendant(
          of: metadataSummary,
          matching: find.textContaining('CPF'),
        ),
        findsWidgets,
      );
      expect(
        find.descendant(
          of: metadataSummary,
          matching: find.textContaining('PIX'),
        ),
        findsWidgets,
      );
    },
  );

  testWidgets(
    'CA-19 — Seletor pessoal de idioma altera users.preferred_locale sem abrir modal de impacto regional e preserva degradação de localeResolutionCallback',
    (tester) async {
      final initialBootstrap = buildSessionBootstrap();
      final updatedBootstrap = initialBootstrap.copyWith(
        userPreferredLocale: 'en-US',
        effectiveUiLocale: 'en-US',
      );
      final initialDto = _buildClinicLocalizationDto();

      final authClient = MockAuthClient();
      final clinicClient = MockClinicClient();
      when(
        () => clinicClient.getClinicLocalization(
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
        ),
      ).thenAnswer((_) async => initialDto);
      when(
        () => authClient.updateAuthMe(
          body: any(named: 'body'),
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
        ),
      ).thenAnswer((_) async {
        when(
          () => authClient.getAuthMe(
            xSessionId: any(named: 'xSessionId'),
            xUnitId: any(named: 'xUnitId'),
          ),
        ).thenAnswer((_) async => updatedBootstrap);
        return updatedBootstrap;
      });

      final harness = await pumpTestOdontoBitApp(
        tester,
        initialAuthenticatedBootstrap: initialBootstrap,
        initialLocation: RoutePaths.localizationSettings,
        authClient: authClient,
        clinicClient: clinicClient,
      );

      final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(materialApp.localeResolutionCallback, isNotNull);

      await tester.ensureVisible(
        find.byKey(AppWidgetKeys.personalLocaleSelector),
      );
      await tester.tap(find.byKey(AppWidgetKeys.personalLocaleSelector));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(AppWidgetKeys.personalLocaleOption('en-US')).last,
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        find.byKey(AppWidgetKeys.clinicLocalizationImpactDialog),
        findsNothing,
      );
      verifyNever(
        () => clinicClient.updateClinicLocalization(
          body: any(named: 'body'),
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
          ifMatch: any(named: 'ifMatch'),
        ),
      );

      final captured =
          verify(
                () => authClient.updateAuthMe(
                  body: captureAny(named: 'body'),
                  xSessionId: any(named: 'xSessionId'),
                  xUnitId: any(named: 'xUnitId'),
                ),
              ).captured.single
              as UpdateAuthMeHttpInputBody;
      expect(captured.preferredLocale, 'en-US');

      expect(
        harness.container.read(localizationProvider)?.moduleCode,
        'MOD-LOC-BR',
      );
      expect(
        harness.container
            .read(sessionBootstrapProvider)
            .valueOrNull
            ?.bootstrap
            ?.userPreferredLocale,
        'en-US',
      );

      // MaterialApp degrada en-US para pt_BR no MVP sem erro
      final activeLocale = Localizations.localeOf(
        tester.element(find.byKey(AppWidgetKeys.clinicLocalizationScreen)),
      );
      expect(activeLocale.languageCode, 'pt');
      expect(activeLocale.countryCode, 'BR');
    },
  );

  group(
    'CA-20 — Controles de edição regional (e seletor pessoal em READ_ONLY) adaptam-se a RBAC e READ_ONLY sem quebrar perfis sem core:clinic:view',
    () {
      testWidgets(
        'CA-20 — recepcionista_com_view_sem_core_clinic_configure vê bloco regional somente leitura e seletor pessoal habilitado',
        (tester) async {
          final bootstrap = buildSessionBootstrap(
            roleCode: 'RECEPTIONIST',
            roleName: 'Recepcionista',
            canViewClinicalData: false,
            isDentist: false,
            permissions: const <String>[
              PermissionCodes.clinicView,
              PermissionCodes.patientsView,
            ],
          );

          final clinicClient = MockClinicClient();
          when(
            () => clinicClient.getClinicLocalization(
              xSessionId: any(named: 'xSessionId'),
              xUnitId: any(named: 'xUnitId'),
            ),
          ).thenAnswer((_) async => _buildClinicLocalizationDto());

          await pumpTestOdontoBitApp(
            tester,
            initialAuthenticatedBootstrap: bootstrap,
            initialLocation: RoutePaths.localizationSettings,
            clinicClient: clinicClient,
          );

          expect(
            find.byKey(AppWidgetKeys.clinicLocalizationRegionalSection),
            findsOneWidget,
          );
          expect(
            _isFieldReadOnlyOrDisabled(
              tester,
              AppWidgetKeys.clinicLocalizationCountryField,
            ),
            isTrue,
          );
          final saveFinder = find.byKey(
            AppWidgetKeys.clinicLocalizationSaveButton,
          );
          if (saveFinder.evaluate().isNotEmpty) {
            final button = tester.widget<ButtonStyleButton>(saveFinder);
            expect(button.onPressed, isNull);
          }
          expect(_isPersonalLocaleSelectorEnabled(tester), isTrue);
        },
      );

      testWidgets(
        'CA-20 — auxiliar_sem_core_clinic_view oculta bloco regional sem chamar GET /api/v1/clinic/localization e mantém seletor pessoal habilitado',
        (tester) async {
          // Fixture RBAC explícita SEM core:clinic:view (role padrão ASSISTANT inclui core:clinic:view).
          final bootstrap = buildSessionBootstrap(
            roleCode: 'AUXILIAR_SEM_CLINIC_VIEW',
            roleName: 'Auxiliar Restrito',
            permissions: const <String>[PermissionCodes.patientsView],
          );

          final clinicClient = MockClinicClient();

          await pumpTestOdontoBitApp(
            tester,
            initialAuthenticatedBootstrap: bootstrap,
            initialLocation: RoutePaths.localizationSettings,
            clinicClient: clinicClient,
          );

          expect(
            find.byKey(AppWidgetKeys.clinicLocalizationRegionalSection),
            findsNothing,
          );
          verifyNever(
            () => clinicClient.getClinicLocalization(
              xSessionId: any(named: 'xSessionId'),
              xUnitId: any(named: 'xUnitId'),
            ),
          );
          expect(_isPersonalLocaleSelectorEnabled(tester), isTrue);
        },
      );

      testWidgets(
        'CA-20 — admin_com_tenant_em_status_READ_ONLY exibe bloco regional somente leitura e desabilita seletor pessoal',
        (tester) async {
          final bootstrap = buildSessionBootstrap(tenantStatus: 'READ_ONLY');

          final clinicClient = MockClinicClient();
          when(
            () => clinicClient.getClinicLocalization(
              xSessionId: any(named: 'xSessionId'),
              xUnitId: any(named: 'xUnitId'),
            ),
          ).thenAnswer((_) async => _buildClinicLocalizationDto());

          await pumpTestOdontoBitApp(
            tester,
            initialAuthenticatedBootstrap: bootstrap,
            initialLocation: RoutePaths.localizationSettings,
            clinicClient: clinicClient,
          );

          expect(
            find.byKey(AppWidgetKeys.clinicLocalizationRegionalSection),
            findsOneWidget,
          );
          expect(
            _isFieldReadOnlyOrDisabled(
              tester,
              AppWidgetKeys.clinicLocalizationCountryField,
            ),
            isTrue,
          );
          final saveFinder = find.byKey(
            AppWidgetKeys.clinicLocalizationSaveButton,
          );
          if (saveFinder.evaluate().isNotEmpty) {
            final button = tester.widget<ButtonStyleButton>(saveFinder);
            expect(button.onPressed, isNull);
          }
          expect(_isPersonalLocaleSelectorEnabled(tester), isFalse);
        },
      );
    },
  );

  testWidgets(
    'CA-21 — Conflito 412 CONCURRENT_MODIFICATION na UI exibe alerta de edição concorrente com ação de recarga',
    (tester) async {
      final initialBootstrap = buildSessionBootstrap();
      final v1Dto = _buildClinicLocalizationDto();
      final v2Dto = _buildClinicLocalizationDto(version: 2);

      final clinicClient = MockClinicClient();
      var getCount = 0;
      when(
        () => clinicClient.getClinicLocalization(
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
        ),
      ).thenAnswer((_) async {
        getCount += 1;
        return getCount == 1 ? v1Dto : v2Dto;
      });
      when(
        () => clinicClient.updateClinicLocalization(
          body: any(named: 'body'),
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
          ifMatch: '"v1"',
        ),
      ).thenThrow(
        buildProblemDioException(
          statusCode: 412,
          code: ApiErrorCodes.concurrentModification,
          path: '/api/v1/clinic/localization',
          detail: 'Versão divergente.',
        ),
      );

      await pumpTestOdontoBitApp(
        tester,
        initialAuthenticatedBootstrap: initialBootstrap,
        initialLocation: RoutePaths.localizationSettings,
        clinicClient: clinicClient,
      );

      final l10n = AppLocalizations.of(
        tester.element(find.byKey(AppWidgetKeys.clinicLocalizationScreen)),
      );

      await tester.enterText(
        find.byKey(AppWidgetKeys.clinicLocalizationCountryField),
        'BO',
      );
      await tester.enterText(
        find.byKey(AppWidgetKeys.clinicLocalizationLocaleField),
        'es-BO',
      );
      await tester.enterText(
        find.byKey(AppWidgetKeys.clinicLocalizationCurrencyField),
        'BOB',
      );
      await tester.enterText(
        find.byKey(AppWidgetKeys.clinicLocalizationTimezoneField),
        'America/La_Paz',
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(AppWidgetKeys.clinicLocalizationSaveButton),
      );
      await tester.tap(find.byKey(AppWidgetKeys.clinicLocalizationSaveButton));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(AppWidgetKeys.clinicLocalizationImpactConfirmButton),
      );
      await tester.pumpAndSettle();

      // Alerta externalizado via .arb + ação explícita de recarga
      expect(
        find.byKey(AppWidgetKeys.clinicLocalizationConflictBanner),
        findsOneWidget,
      );
      expect(find.text(l10n.errorConcurrentModification), findsOneWidget);
      expect(
        find.byKey(AppWidgetKeys.clinicLocalizationReloadButton),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(AppWidgetKeys.clinicLocalizationReloadButton),
      );
      await tester.pumpAndSettle();

      expect(getCount, greaterThanOrEqualTo(2));
      expect(
        find.byKey(AppWidgetKeys.clinicLocalizationConflictBanner),
        findsNothing,
      );
    },
  );
}
