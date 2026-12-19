import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:odontobit/app/keys/widget_keys.dart';
import 'package:odontobit/app/router/route_paths.dart';
import 'package:odontobit/core/auth/permission_codes.dart';
import 'package:odontobit/core/widgets/app_toast.dart';
import 'package:odontobit/generated/api/export.dart';
import 'package:odontobit/generated/l10n/app_localizations.dart';

import '../../support/test_fixtures.dart';

ClientLocalizationMetadata _buildBrMetadata() {
  return const ClientLocalizationMetadata(
    addressSchema: AddressSchemaMetadata(
      districtVisible: true,
      fallbackPostalCodeLabel: 'CEP',
      fallbackStateLabel: 'Estado (UF)',
      postalCodeLabelKey: 'loc.br.address.cep',
      postalCodeMask: '#####-###',
      stateLabelKey: 'loc.br.address.state',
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
        mask: '###.###.###-##',
        pattern: r'^\d{11}$',
      ),
      ClinicTaxIdTypeSpec(
        code: 'CNPJ',
        entityType: 'ORGANIZATION',
        fallbackLabel: 'CNPJ',
        labelKey: 'loc.br.doc.cnpj',
        mask: '##.###.###/####-##',
        pattern: r'^\d{14}$',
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
    extraClinicFields: <ExtraClinicFieldSpec>[
      ExtraClinicFieldSpec(
        entityTypes: <String>['INDIVIDUAL', 'ORGANIZATION'],
        fallbackLabel: 'CNES',
        key: 'cnes',
        labelKey: 'loc.br.clinic.cnes',
        mask: '#######',
        maxLength: 7,
        pattern: r'^\d{7}$',
        requiredValue: false,
        type: 'string',
      ),
    ],
    isGenericFallback: false,
    licenseSchema: LicenseSchemaMetadata(
      allowedRegions: <String>['SP'],
      authorityDefault: 'CRO',
      authorityLabelKey: 'loc.br.license.authority',
      fallbackAuthorityLabel: 'Conselho (CRO)',
      fallbackRegionLabel: 'UF',
      regionLabelKey: 'loc.br.license.region',
      regionRequired: true,
    ),
    locale: 'pt-BR',
    moduleCode: 'MOD-LOC-BR',
    paperSizes: <String>['A4'],
    paymentMethods: <PaymentMethodSpec>[],
    personDocumentTypes: <PersonDocumentTypeSpec>[],
    supportedLocales: <String>['pt-BR'],
    toothNotation: 'FDI',
  );
}

ClinicProfileDto _buildBaseProfile() {
  return const ClinicProfileDto(
    address: Address(
      city: 'São Paulo',
      country: 'BR',
      district: 'Centro',
      number: '100',
      postalCode: '01310-100',
      state: 'SP',
      street: 'Av. Paulista',
    ),
    clinicalDocsReady: true,
    contacts: ClinicContacts(
      email: 'contato@aurora.test',
      phone: '+5511999998888',
      website: 'https://aurora.test',
      whatsapp: '+5511988887777',
    ),
    countryMetadata: <String, dynamic>{},
    eligibleTechnicalDirectors: <EligibleTechnicalDirector>[],
    entityType: ClinicProfileDtoEntityType.organization,
    footerText: 'Clínica Aurora',
    healthFacilityReg: null,
    legalName: 'Clínica Aurora Ltda',
    logoMonoUrl: null,
    logoUrl: null,
    primaryColor: '#0F766E',
    sanitaryLicenseExpiresAt: null,
    sanitaryLicenseNum: null,
    taxIdFormatted: '11.222.333/0001-81',
    taxIdNormalized: '11222333000181',
    taxIdType: 'CNPJ',
    technicalDirectorUserId: null,
    tradeName: 'Clínica Aurora',
    unitId: 'unit-01',
    version: 1,
  );
}

void main() {
  setUpAll(() {
    registerFallbackValue(
      const UpdateClinicProfileHttpInputBody(
        address: Address(),
        contacts: ClinicContacts(),
        countryMetadata: <String, dynamic>{},
        entityType: UpdateClinicProfileHttpInputBodyEntityType.organization,
        legalName: '',
        tradeName: '',
      ),
    );
  });

  testWidgets(
    'UX-01 — Selecionar chip GENERIC na tela de Localização limpa BR e impede salvar sem país ISO-2',
    (tester) async {
      final brMeta = _buildBrMetadata();
      final bootstrap = buildSessionBootstrap(
        localizationOverride: brMeta,
        permissions: const <String>[
          PermissionCodes.clinicView,
          PermissionCodes.clinicConfigure,
        ],
      );

      final clinicClient = MockClinicClient();
      when(
        () => clinicClient.getClinicLocalization(
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
        ),
      ).thenAnswer(
        (_) async => ClinicLocalizationDto(
          activePack: const ActiveLocalizationPackDto(
            countryCode: 'BR',
            isGenericFallback: false,
            moduleCode: 'MOD-LOC-BR',
          ),
          availablePackages: const <AvailableLocalizationPackageDto>[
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
          ],
          countryCode: 'BR',
          currencyCode: 'BRL',
          dataRegion: 'southamerica-east1',
          effectiveUiLocale: 'pt-BR',
          locale: 'pt-BR',
          localization: brMeta,
          timezone: 'America/Sao_Paulo',
          unitId: 'unit-01',
          userPreferredLocale: null,
          version: 1,
        ),
      );

      await pumpTestOdontoBitApp(
        tester,
        initialAuthenticatedBootstrap: bootstrap,
        initialLocation: RoutePaths.localizationSettings,
        clinicClient: clinicClient,
      );

      final l10n = AppLocalizations.of(
        tester.element(find.byKey(AppWidgetKeys.clinicLocalizationScreen)),
      );

      final genericChip = find.widgetWithText(
        ActionChip,
        'GENERIC (${l10n.genericPackLabel})',
      );
      expect(genericChip, findsOneWidget);
      await tester.tap(genericChip);
      await tester.pumpAndSettle();

      // O campo país não deve permanecer como BR
      final countryField = tester.widget<TextField>(
        find.byKey(AppWidgetKeys.clinicLocalizationCountryField),
      );
      expect(countryField.controller?.text, isEmpty);
      expect(find.text(l10n.localizationGenericCountryHint), findsOneWidget);

      // Clicar em salvar sem informar código ISO-2 bloqueia localmente com erro inline
      final saveButton = find.byKey(AppWidgetKeys.clinicLocalizationSaveButton);
      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(find.text(l10n.formInvalidCountryIso2), findsOneWidget);
      expect(
        find.byKey(AppWidgetKeys.clinicLocalizationImpactDialog),
        findsNothing,
      );
    },
  );

  testWidgets(
    'UX-02 — ClinicProfileScreen aplica máscara automática, valida todos os campos simultaneamente e traduz INVALID_COUNTRY_DOCUMENT',
    (tester) async {
      final brMeta = _buildBrMetadata();
      final bootstrap = buildSessionBootstrap(
        localizationOverride: brMeta,
        permissions: const <String>[
          PermissionCodes.clinicView,
          PermissionCodes.clinicEdit,
        ],
      );

      final clinicClient = MockClinicClient();
      when(
        () => clinicClient.getClinicProfile(
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
        ),
      ).thenAnswer((_) async => _buildBaseProfile());

      when(
        () => clinicClient.updateClinicProfile(
          body: any(named: 'body'),
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
          ifMatch: any(named: 'ifMatch'),
        ),
      ).thenThrow(
        buildProblemDioException(
          statusCode: 422,
          code: 'INVALID_COUNTRY_DOCUMENT',
          path: '/api/v1/clinic/profile',
          detail: 'Os dados de localização informados são inválidos.',
          extraFields: const <String, Object?>{
            'field': 'tax_id',
            'reason_code': 'INVALID_CHECK_DIGIT',
            'params': <String, String>{'doc_type': 'CNPJ'},
          },
        ),
      );

      await pumpTestOdontoBitApp(
        tester,
        initialAuthenticatedBootstrap: bootstrap,
        initialLocation: RoutePaths.clinicProfileSettings,
        clinicClient: clinicClient,
      );

      final l10n = AppLocalizations.of(
        tester.element(find.byKey(AppWidgetKeys.clinicProfileScreen)),
      );

      // 1. Testa máscara automática no campo CNPJ
      await tester.enterText(
        find.byKey(AppWidgetKeys.clinicProfileTaxIdField),
        '11111111111111',
      );
      await tester.pump();
      final taxField = tester.widget<TextField>(
        find.byKey(AppWidgetKeys.clinicProfileTaxIdField),
      );
      expect(taxField.controller?.text, '11.111.111/1111-11');

      // 2. Testa validação multi-campo simultânea (razão social vazia + cor inválida + CEP incompleto)
      await tester.enterText(
        find.byKey(AppWidgetKeys.clinicProfileLegalNameField),
        '',
      );
      await tester.enterText(
        find.byKey(AppWidgetKeys.clinicProfilePrimaryColorField),
        'azul',
      );
      await tester.enterText(
        find.byKey(AppWidgetKeys.clinicProfilePostalCodeField),
        '123',
      );
      await tester.pump();

      final saveButton = find.byKey(AppWidgetKeys.clinicProfileSaveButton);
      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(
        find.text(l10n.formFieldRequired(l10n.clinicProfileLegalNameLabel)),
        findsOneWidget,
      );
      expect(find.text(l10n.formInvalidPrimaryColor), findsOneWidget);
      expect(find.text(l10n.locErrInvalidPostalCode('CEP')), findsOneWidget);
      expect(find.text(l10n.formValidationSummaryError(3)), findsOneWidget);
      verifyNever(
        () => clinicClient.updateClinicProfile(
          body: any(named: 'body'),
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
          ifMatch: any(named: 'ifMatch'),
        ),
      );

      // 3. Corrige campos locais e envia CNPJ com dígito verificador inválido para testar tradução específica do backend
      await tester.enterText(
        find.byKey(AppWidgetKeys.clinicProfileLegalNameField),
        'Clínica Aurora Ltda',
      );
      await tester.enterText(
        find.byKey(AppWidgetKeys.clinicProfilePrimaryColorField),
        '#0F766E',
      );
      await tester.enterText(
        find.byKey(AppWidgetKeys.clinicProfilePostalCodeField),
        '01310100',
      );
      await tester.pump();

      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, -1200),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(saveButton);
      await tester.pumpAndSettle();
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      // Deve exibir a mensagem traduzida específica para CNPJ (no banner acima do botão e inline no campo)
      expect(
        find.text(l10n.locErrInvalidCheckDigit('CNPJ')),
        findsAtLeastNWidgets(1),
      );
      expect(
        find.text('Os dados de localização informados são inválidos.'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'UX-03 — Salvar perfil com sucesso exibe toast flutuante no canto superior direito (AppToastCard)',
    (tester) async {
      final brMeta = _buildBrMetadata();
      final bootstrap = buildSessionBootstrap(
        localizationOverride: brMeta,
        permissions: const <String>[
          PermissionCodes.clinicView,
          PermissionCodes.clinicEdit,
        ],
      );

      final clinicClient = MockClinicClient();
      final baseProfile = _buildBaseProfile();
      when(
        () => clinicClient.getClinicProfile(
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
        ),
      ).thenAnswer((_) async => baseProfile);

      when(
        () => clinicClient.updateClinicProfile(
          body: any(named: 'body'),
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
          ifMatch: any(named: 'ifMatch'),
        ),
      ).thenAnswer((_) async => baseProfile.copyWith(version: 2));

      await pumpTestOdontoBitApp(
        tester,
        initialAuthenticatedBootstrap: bootstrap,
        initialLocation: RoutePaths.clinicProfileSettings,
        clinicClient: clinicClient,
      );

      final l10n = AppLocalizations.of(
        tester.element(find.byKey(AppWidgetKeys.clinicProfileScreen)),
      );

      final saveButton = find.byKey(AppWidgetKeys.clinicProfileSaveButton);
      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      final toastFinder = find.byType(AppToastCard);
      expect(toastFinder, findsOneWidget);
      final toastCard = tester.widget<AppToastCard>(toastFinder);
      expect(toastCard.toast.severity, AppToastSeverity.success);
      expect(find.text(l10n.clinicProfileSavedMessage), findsOneWidget);
    },
  );

  testWidgets(
    'UX-04 — Telefone e WhatsApp aceitam formato livre sem obrigatoriedade de E.164',
    (tester) async {
      final brMeta = _buildBrMetadata();
      final bootstrap = buildSessionBootstrap(
        localizationOverride: brMeta,
        permissions: const <String>[
          PermissionCodes.clinicView,
          PermissionCodes.clinicEdit,
        ],
      );

      final clinicClient = MockClinicClient();
      final baseProfile = _buildBaseProfile();
      UpdateClinicProfileHttpInputBody? capturedBody;

      when(
        () => clinicClient.getClinicProfile(
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
        ),
      ).thenAnswer((_) async => baseProfile);

      when(
        () => clinicClient.updateClinicProfile(
          body: any(named: 'body'),
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
          ifMatch: any(named: 'ifMatch'),
        ),
      ).thenAnswer((invocation) async {
        capturedBody =
            invocation.namedArguments[#body]
                as UpdateClinicProfileHttpInputBody;
        return baseProfile.copyWith(
          version: 2,
          contacts: capturedBody!.contacts,
        );
      });

      await pumpTestOdontoBitApp(
        tester,
        initialAuthenticatedBootstrap: bootstrap,
        initialLocation: RoutePaths.clinicProfileSettings,
        clinicClient: clinicClient,
      );

      final l10n = AppLocalizations.of(
        tester.element(find.byKey(AppWidgetKeys.clinicProfileScreen)),
      );

      expect(l10n.clinicProfileContactPhoneLabel, isNot(contains('E.164')));
      expect(l10n.clinicProfileContactWhatsappLabel, isNot(contains('E.164')));

      final phoneField = find.widgetWithText(
        TextField,
        l10n.clinicProfileContactPhoneLabel,
      );
      final whatsappField = find.widgetWithText(
        TextField,
        l10n.clinicProfileContactWhatsappLabel,
      );

      await tester.ensureVisible(phoneField);
      await tester.enterText(phoneField, ' (11) 3333-4444 ramal 2 ');
      await tester.ensureVisible(whatsappField);
      await tester.enterText(whatsappField, ' (11) 99999-8888 ');
      await tester.pump();

      final saveButton = find.byKey(AppWidgetKeys.clinicProfileSaveButton);
      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(capturedBody, isNotNull);
      expect(capturedBody!.contacts.phone, '(11) 3333-4444 ramal 2');
      expect(capturedBody!.contacts.whatsapp, '(11) 99999-8888');
    },
  );
}
