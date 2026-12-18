import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:odontobit/app/keys/widget_keys.dart';
import 'package:odontobit/app/router/route_guard.dart';
import 'package:odontobit/app/router/route_paths.dart';
import 'package:odontobit/core/auth/permission_codes.dart';
import 'package:odontobit/core/network/dio_client.dart';
import 'package:odontobit/core/session/session_state.dart';
import 'package:odontobit/features/clinic/profile/branding_file_picker.dart';
import 'package:odontobit/generated/api/export.dart';

import '../../support/test_fixtures.dart';

class _MockBrandingFilePicker extends Mock implements BrandingFilePicker {}

ClientLocalizationMetadata _brMetadata() {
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
      referenceCatalogSystems: <String>['TUSS'],
      taxExports: <String>[],
    ),
    clinicTaxIdTypes: <ClinicTaxIdTypeSpec>[
      ClinicTaxIdTypeSpec(
        code: 'CPF',
        entityType: 'INDIVIDUAL',
        fallbackLabel: 'CPF',
        labelKey: 'loc.br.doc.cpf',
      ),
      ClinicTaxIdTypeSpec(
        code: 'CNPJ',
        entityType: 'ORGANIZATION',
        fallbackLabel: 'CNPJ',
        labelKey: 'loc.br.doc.cnpj',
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
        maxLength: 7,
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
    paperSizes: <String>['A4', 'A5'],
    paymentMethods: <PaymentMethodSpec>[],
    personDocumentTypes: <PersonDocumentTypeSpec>[],
    supportedLocales: <String>['pt-BR'],
    toothNotation: 'FDI',
  );
}

ClientLocalizationMetadata _genericMetadata() {
  return const ClientLocalizationMetadata(
    addressSchema: AddressSchemaMetadata(
      districtVisible: false,
      fallbackPostalCodeLabel: 'Postal Code',
      fallbackStateLabel: 'State / Province',
      postalCodeLabelKey: 'loc.generic.address.postal_code',
      stateLabelKey: 'loc.generic.address.state',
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
        code: 'TAX_ID',
        entityType: 'ORGANIZATION',
        fallbackLabel: 'Tax ID',
        labelKey: 'loc.generic.doc.tax_id',
      ),
    ],
    compliance: CompliancePolicy(
      ageOfMajority: 18,
      privacyFramework: 'GENERIC',
      requiresLicenseOnClinicalDocs: true,
      retentionYears: 20,
    ),
    countryCode: 'GENERIC',
    currencyCode: 'USD',
    currencyMinorUnits: 2,
    defaultTimezone: 'UTC',
    extraClinicFields: <ExtraClinicFieldSpec>[],
    isGenericFallback: true,
    licenseSchema: LicenseSchemaMetadata(
      allowedRegions: <String>[],
      authorityDefault: '',
      authorityLabelKey: 'loc.generic.license.authority',
      fallbackAuthorityLabel: 'License Authority',
      fallbackRegionLabel: 'Region',
      regionLabelKey: 'loc.generic.license.region',
      regionRequired: false,
    ),
    locale: 'en',
    moduleCode: '',
    paperSizes: <String>['A4', 'LETTER'],
    paymentMethods: <PaymentMethodSpec>[],
    personDocumentTypes: <PersonDocumentTypeSpec>[],
    supportedLocales: <String>['en'],
    toothNotation: 'FDI',
  );
}

Uint8List _sampleValidPng() {
  return Uint8List.fromList(const <int>[
    0x89,
    0x50,
    0x4E,
    0x47,
    0x0D,
    0x0A,
    0x1A,
    0x0A,
    0x00,
    0x00,
    0x00,
    0x0D,
    0x49,
    0x48,
    0x44,
    0x52,
    0x00,
    0x00,
    0x00,
    0x01,
    0x00,
    0x00,
    0x00,
    0x01,
    0x08,
    0x02,
    0x00,
    0x00,
    0x00,
    0x90,
    0x77,
    0x53,
    0xDE,
    0x00,
    0x00,
    0x00,
    0x0C,
    0x49,
    0x44,
    0x41,
    0x54,
    0x08,
    0xD7,
    0x63,
    0xF8,
    0xCF,
    0xC0,
    0x00,
    0x00,
    0x03,
    0x01,
    0x01,
    0x00,
    0x18,
    0xDD,
    0x8D,
    0xB0,
    0x00,
    0x00,
    0x00,
    0x00,
    0x49,
    0x45,
    0x4E,
    0x44,
    0xAE,
    0x42,
    0x60,
    0x82,
  ]);
}

void main() {
  setUpAll(() {
    registerFallbackValue(
      const UpdateClinicProfileHttpInputBody(
        address: Address(),
        contacts: ClinicContacts(),
        entityType: UpdateClinicProfileHttpInputBodyEntityType.organization,
        legalName: 'Fallback',
        tradeName: 'Fallback',
      ),
    );
    registerFallbackValue(
      const CreateClinicLogoUploadUrlhttpInputBody(
        contentType: 'image/png',
        sizeBytes: 67,
        variant: CreateClinicLogoUploadUrlhttpInputBodyVariant.primary,
      ),
    );
    registerFallbackValue(
      const ConfirmClinicLogoUploadHttpInputBody(
        uploadId: '00000000-0000-0000-0000-000000000000',
        variant: ConfirmClinicLogoUploadHttpInputBodyVariant.primary,
      ),
    );
  });

  group('Regressão QA RN-LOC-004, socialLinks, upload state e route guard', () {
    testWidgets(
      'P1 (BO -> BR): editar apenas footer_text preserva taxIdType=TAX_ID, taxId legado e socialLinks',
      (tester) async {
        final bootstrap = buildSessionBootstrap(
          localizationOverride: _brMetadata(),
          permissions: const <String>[
            PermissionCodes.clinicView,
            PermissionCodes.clinicEdit,
          ],
        );

        const legacyProfile = ClinicProfileDto(
          address: Address(postalCode: '0000', state: 'LP'),
          clinicalDocsReady: false,
          contacts: ClinicContacts(
            email: 'contato@bolivia.test',
            socialLinks: <String, String>{'instagram': '@odontobit_bo'},
          ),
          countryMetadata: <String, dynamic>{},
          eligibleTechnicalDirectors: <EligibleTechnicalDirector>[],
          entityType: ClinicProfileDtoEntityType.organization,
          footerText: 'Rodapé Antigo',
          healthFacilityReg: null,
          legalName: 'Clinica Andina Ltda',
          logoMonoUrl: null,
          logoUrl: null,
          primaryColor: '#0F766E',
          sanitaryLicenseExpiresAt: null,
          sanitaryLicenseNum: null,
          taxIdFormatted: 'NIT-1020304050',
          taxIdNormalized: 'NIT1020304050',
          taxIdType: 'TAX_ID',
          technicalDirectorUserId: null,
          tradeName: 'Clinica Andina',
          unitId: 'unit-01',
          version: 3,
        );

        final clinicClient = MockClinicClient();
        when(
          () => clinicClient.getClinicProfile(
            xSessionId: any(named: 'xSessionId'),
            xUnitId: any(named: 'xUnitId'),
          ),
        ).thenAnswer((_) async => legacyProfile);

        when(
          () => clinicClient.updateClinicProfile(
            body: any(named: 'body'),
            xSessionId: any(named: 'xSessionId'),
            xUnitId: any(named: 'xUnitId'),
            ifMatch: any(named: 'ifMatch'),
          ),
        ).thenAnswer(
          (_) async => legacyProfile.copyWith(
            version: 4,
            footerText: 'Rodapé Atualizado',
          ),
        );

        await pumpTestOdontoBitApp(
          tester,
          initialAuthenticatedBootstrap: bootstrap,
          initialLocation: RoutePaths.clinicProfileSettings,
          clinicClient: clinicClient,
        );

        final footerField = find.byKey(
          AppWidgetKeys.clinicProfileFooterTextField,
        );
        await tester.ensureVisible(footerField);
        await tester.enterText(footerField, 'Rodapé Atualizado');

        final saveBtn = find.byKey(AppWidgetKeys.clinicProfileSaveButton);
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        final captured =
            verify(
                  () => clinicClient.updateClinicProfile(
                    body: captureAny(named: 'body'),
                    xSessionId: any(named: 'xSessionId'),
                    xUnitId: any(named: 'xUnitId'),
                    ifMatch: '"v3"',
                  ),
                ).captured.single
                as UpdateClinicProfileHttpInputBody;

        expect(captured.taxIdType, 'TAX_ID');
        expect(captured.taxId, 'NIT-1020304050');
        expect(captured.footerText, 'Rodapé Atualizado');
        expect(captured.contacts.socialLinks, <String, String>{
          'instagram': '@odontobit_bo',
        });
      },
    );

    testWidgets(
      'P1 (BR -> BO): editar apenas footer_text preserva taxIdType=CNPJ e countryMetadata legado (cnes)',
      (tester) async {
        final bootstrap = buildSessionBootstrap(
          countryCode: 'BO',
          isGenericFallback: true,
          localizationModuleCode: '',
          localizationOverride: _genericMetadata(),
          permissions: const <String>[
            PermissionCodes.clinicView,
            PermissionCodes.clinicEdit,
          ],
        );

        const legacyBrProfile = ClinicProfileDto(
          address: Address(postalCode: '01310-100', state: 'SP'),
          clinicalDocsReady: false,
          contacts: ClinicContacts(email: 'contato@br.test'),
          countryMetadata: <String, dynamic>{'cnes': '1234567'},
          eligibleTechnicalDirectors: <EligibleTechnicalDirector>[],
          entityType: ClinicProfileDtoEntityType.organization,
          footerText: 'Rodapé BR',
          healthFacilityReg: null,
          legalName: 'Clinica Paulista Ltda',
          logoMonoUrl: null,
          logoUrl: null,
          primaryColor: '#1E40AF',
          sanitaryLicenseExpiresAt: null,
          sanitaryLicenseNum: null,
          taxIdFormatted: '11.222.333/0001-81',
          taxIdNormalized: '11222333000181',
          taxIdType: 'CNPJ',
          technicalDirectorUserId: null,
          tradeName: 'Clinica Paulista',
          unitId: 'unit-01',
          version: 3,
        );

        final clinicClient = MockClinicClient();
        when(
          () => clinicClient.getClinicProfile(
            xSessionId: any(named: 'xSessionId'),
            xUnitId: any(named: 'xUnitId'),
          ),
        ).thenAnswer((_) async => legacyBrProfile);

        when(
          () => clinicClient.updateClinicProfile(
            body: any(named: 'body'),
            xSessionId: any(named: 'xSessionId'),
            xUnitId: any(named: 'xUnitId'),
            ifMatch: any(named: 'ifMatch'),
          ),
        ).thenAnswer(
          (_) async => legacyBrProfile.copyWith(
            version: 4,
            footerText: 'Rodapé Bolívia',
          ),
        );

        await pumpTestOdontoBitApp(
          tester,
          initialAuthenticatedBootstrap: bootstrap,
          initialLocation: RoutePaths.clinicProfileSettings,
          clinicClient: clinicClient,
        );

        final footerField = find.byKey(
          AppWidgetKeys.clinicProfileFooterTextField,
        );
        await tester.ensureVisible(footerField);
        await tester.enterText(footerField, 'Rodapé Bolívia');

        final saveBtn = find.byKey(AppWidgetKeys.clinicProfileSaveButton);
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        final captured =
            verify(
                  () => clinicClient.updateClinicProfile(
                    body: captureAny(named: 'body'),
                    xSessionId: any(named: 'xSessionId'),
                    xUnitId: any(named: 'xUnitId'),
                    ifMatch: '"v3"',
                  ),
                ).captured.single
                as UpdateClinicProfileHttpInputBody;

        expect(captured.taxIdType, 'CNPJ');
        expect(captured.taxId, '11.222.333/0001-81');
        expect(captured.countryMetadata, <String, dynamic>{'cnes': '1234567'});
        expect(captured.footerText, 'Rodapé Bolívia');
      },
    );

    testWidgets(
      'P2: uploadLogo após edição local não descarta edições não salvas no formulário',
      (tester) async {
        final pngBytes = _sampleValidPng();
        final bootstrap = buildSessionBootstrap(
          localizationOverride: _brMetadata(),
          permissions: const <String>[
            PermissionCodes.clinicView,
            PermissionCodes.clinicEdit,
          ],
        );

        const initialProfile = ClinicProfileDto(
          address: Address(postalCode: '01310100', state: 'SP'),
          clinicalDocsReady: false,
          contacts: ClinicContacts(),
          countryMetadata: <String, dynamic>{},
          eligibleTechnicalDirectors: <EligibleTechnicalDirector>[],
          entityType: ClinicProfileDtoEntityType.organization,
          footerText: 'Rodapé Inicial',
          healthFacilityReg: null,
          legalName: 'Clínica Teste Ltda',
          logoMonoUrl: null,
          logoUrl: null,
          primaryColor: '#0F766E',
          sanitaryLicenseExpiresAt: null,
          sanitaryLicenseNum: null,
          taxIdFormatted: '11.222.333/0001-81',
          taxIdNormalized: '11222333000181',
          taxIdType: 'CNPJ',
          technicalDirectorUserId: null,
          tradeName: 'Clínica Teste',
          unitId: 'unit-01',
          version: 1,
        );

        final clinicClient = MockClinicClient();
        final filePicker = _MockBrandingFilePicker();
        final uploadDio = createUploadDio()
          ..httpClientAdapter = FakeHttpClientAdapter(
            (_, _) async => ResponseBody.fromString('', 200),
          );

        when(
          () => clinicClient.getClinicProfile(
            xSessionId: any(named: 'xSessionId'),
            xUnitId: any(named: 'xUnitId'),
          ),
        ).thenAnswer((_) async => initialProfile);

        when(filePicker.pickLogoImage).thenAnswer(
          (_) async =>
              XFile.fromData(pngBytes, mimeType: 'image/png', name: 'logo.png'),
        );

        when(
          () => clinicClient.createClinicLogoUploadUrl(
            body: any(named: 'body'),
            xSessionId: any(named: 'xSessionId'),
            xUnitId: any(named: 'xUnitId'),
          ),
        ).thenAnswer(
          (_) async => ClinicLogoUploadUrldto(
            expiresAt: DateTime.utc(2026, 12, 18, 12, 10),
            method: 'PUT',
            requiredHeaders: const <String, String>{
              'Content-Type': 'image/png',
              'x-goog-content-length-range': '0,2097152',
            },
            uploadId: '0195c8a1-0000-7000-8000-000000000002',
            uploadUrl: 'https://storage.local/dev/storage/upload?sig=ok',
          ),
        );

        when(
          () => clinicClient.confirmClinicLogoUpload(
            body: any(named: 'body'),
            xSessionId: any(named: 'xSessionId'),
            xUnitId: any(named: 'xUnitId'),
            ifMatch: '"v1"',
          ),
        ).thenAnswer(
          (_) async => ConfirmClinicLogoUploadDto(
            logoMonoUrl: null,
            logoUrl: 'https://storage.local/dev/storage/download?sig=ok',
            sizeBytes: pngBytes.length,
            variant: ConfirmClinicLogoUploadDtoVariant.primary,
            version: 2,
          ),
        );

        await pumpTestOdontoBitApp(
          tester,
          initialAuthenticatedBootstrap: bootstrap,
          initialLocation: RoutePaths.clinicProfileSettings,
          clinicClient: clinicClient,
          extraOverrides: <Override>[
            uploadDioProvider.overrideWithValue(uploadDio),
            brandingFilePickerProvider.overrideWithValue(filePicker),
          ],
        );

        final footerField = find.byKey(
          AppWidgetKeys.clinicProfileFooterTextField,
        );
        await tester.ensureVisible(footerField);
        await tester.enterText(footerField, 'Edição Local Não Salva');

        final uploadButton = find.byKey(
          AppWidgetKeys.clinicProfileUploadPrimaryLogoButton,
        );
        await tester.ensureVisible(uploadButton);
        await tester.tap(uploadButton);
        await tester.pumpAndSettle();

        expect(find.text('Edição Local Não Salva'), findsOneWidget);
      },
    );

    test(
      'P2: guard declarativo redireciona /settings/clinic-profile sem core:clinic:view',
      () {
        final destination = resolveEffectiveDestination(
          const RouteGuardInput(
            isAuthenticated: true,
            isLocked: false,
            tenantStatus: TenantStatus.active,
            passwordExpired: false,
            legalAcceptancePending: false,
            targetLocation: RoutePaths.clinicProfileSettings,
          ),
        );
        expect(destination, RoutePaths.dashboard);
      },
    );
  });
}
