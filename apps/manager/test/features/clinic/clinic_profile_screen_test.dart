import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:odontobit/app/keys/widget_keys.dart';
import 'package:odontobit/app/router/route_paths.dart';
import 'package:odontobit/core/auth/permission_codes.dart';
import 'package:odontobit/core/network/dio_client.dart';
import 'package:odontobit/features/clinic/profile/branding_file_picker.dart';
import 'package:odontobit/generated/api/export.dart';
import 'package:odontobit/generated/l10n/app_localizations.dart';

import '../../support/test_fixtures.dart';

class _MockBrandingFilePicker extends Mock implements BrandingFilePicker {}

ClientLocalizationMetadata _buildFullBrLocalizationMetadata() {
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
        mask: '###.###.###-##',
      ),
      ClinicTaxIdTypeSpec(
        code: 'CNPJ',
        entityType: 'ORGANIZATION',
        fallbackLabel: 'CNPJ',
        labelKey: 'loc.br.doc.cnpj',
        mask: '##.###.###/####-##',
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
        requiredValue: false,
        type: 'string',
      ),
      ExtraClinicFieldSpec(
        entityTypes: <String>['ORGANIZATION'],
        fallbackLabel: 'CRO-CL / EPAO',
        key: 'cro_cl',
        labelKey: 'loc.br.clinic.cro_cl',
        maxLength: 32,
        requiredValue: false,
        type: 'string',
      ),
      ExtraClinicFieldSpec(
        entityTypes: <String>['INDIVIDUAL', 'ORGANIZATION'],
        fallbackLabel: 'Inscrição Municipal',
        key: 'municipal_reg',
        labelKey: 'loc.br.clinic.municipal_reg',
        maxLength: 32,
        requiredValue: false,
        type: 'string',
      ),
      ExtraClinicFieldSpec(
        entityTypes: <String>['ORGANIZATION'],
        fallbackLabel: 'Inscrição Estadual',
        key: 'state_reg',
        labelKey: 'loc.br.clinic.state_reg',
        maxLength: 32,
        requiredValue: false,
        type: 'string',
      ),
      ExtraClinicFieldSpec(
        entityTypes: <String>['INDIVIDUAL', 'ORGANIZATION'],
        fallbackLabel: 'Regime Tributário',
        key: 'tax_regime',
        labelKey: 'loc.br.clinic.tax_regime',
        optionSpecs: <SelectOptionSpec>[
          SelectOptionSpec(
            fallbackLabel: 'Simples Nacional',
            labelKey: 'loc.br.tax_regime.simples_nacional',
            value: 'SIMPLES_NACIONAL',
          ),
          SelectOptionSpec(
            fallbackLabel: 'Autônomo (PF)',
            labelKey: 'loc.br.tax_regime.autonomo_pf',
            value: 'AUTONOMO_PF',
          ),
        ],
        options: <String>['SIMPLES_NACIONAL', 'AUTONOMO_PF'],
        requiredValue: false,
        type: 'enum',
      ),
      ExtraClinicFieldSpec(
        entityTypes: <String>['INDIVIDUAL', 'ORGANIZATION'],
        fallbackLabel: 'Código IBGE do Município',
        key: 'ibge_city_code',
        labelKey: 'loc.br.clinic.ibge_city_code',
        mask: '#######',
        maxLength: 7,
        requiredValue: false,
        type: 'string',
      ),
    ],
    isGenericFallback: false,
    licenseSchema: LicenseSchemaMetadata(
      allowedRegions: <String>['SP', 'RJ'],
      authorityDefault: 'CRO',
      authorityLabelKey: 'loc.br.license.authority',
      fallbackAuthorityLabel: 'Conselho (CRO)',
      fallbackRegionLabel: 'UF',
      regionLabelKey: 'loc.br.license.region',
      regionRequired: true,
    ),
    locale: 'pt-BR',
    moduleCode: 'MOD-LOC-BR',
    paperSizes: <String>['A4', 'A5', 'LETTERHEAD'],
    paymentMethods: <PaymentMethodSpec>[],
    personDocumentTypes: <PersonDocumentTypeSpec>[],
    supportedLocales: <String>['pt-BR'],
    toothNotation: 'FDI',
  );
}

ClientLocalizationMetadata _buildFullGenericLocalizationMetadata() {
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
        entityType: 'INDIVIDUAL',
        fallbackLabel: 'Tax ID',
        labelKey: 'loc.generic.doc.tax_id',
      ),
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
    paperSizes: <String>['A4', 'LETTER', 'LETTERHEAD'],
    paymentMethods: <PaymentMethodSpec>[],
    personDocumentTypes: <PersonDocumentTypeSpec>[],
    supportedLocales: <String>['en'],
    toothNotation: 'FDI',
  );
}

ClinicProfileDto _buildClinicProfileDto({
  int version = 1,
  ClinicProfileDtoEntityType entityType =
      ClinicProfileDtoEntityType.organization,
  String legalName = 'Clínica Aurora Ltda',
  String tradeName = 'Clínica Aurora',
  String? taxIdType = 'CNPJ',
  String? taxIdNormalized = '11222333000181',
  String? taxIdFormatted = '11.222.333/0001-81',
  String? healthFacilityReg = 'CNES-1234567',
  String? logoUrl,
  String? logoMonoUrl,
  bool clinicalDocsReady = true,
  String? technicalDirectorUserId = 'dentist-1',
}) {
  return ClinicProfileDto(
    address: const Address(
      city: 'São Paulo',
      country: 'BR',
      district: 'Bela Vista',
      number: '1000',
      postalCode: '01310100',
      state: 'SP',
      street: 'Av. Paulista',
    ),
    clinicalDocsReady: clinicalDocsReady,
    contacts: const ClinicContacts(
      email: 'contato@aurora.test',
      phone: '+5511999998888',
      website: 'https://aurora.test',
      whatsapp: '+5511988887777',
    ),
    countryMetadata: const <String, dynamic>{},
    eligibleTechnicalDirectors: const <EligibleTechnicalDirector>[
      EligibleTechnicalDirector(
        fullName: 'Dra. Marina Silva',
        licenseFormatted: 'CRO-SP 12345',
        userId: 'dentist-1',
      ),
    ],
    entityType: entityType,
    footerText: 'Clínica Aurora — Atendimento Odontológico',
    healthFacilityReg: healthFacilityReg,
    legalName: legalName,
    logoMonoUrl: logoMonoUrl,
    logoUrl: logoUrl,
    primaryColor: '#0F766E',
    sanitaryLicenseExpiresAt: '2027-12-31',
    sanitaryLicenseNum: 'ALV-2026-01',
    taxIdFormatted: taxIdFormatted,
    taxIdNormalized: taxIdNormalized,
    taxIdType: taxIdType,
    technicalDirectorUserId: technicalDirectorUserId,
    tradeName: tradeName,
    unitId: 'unit-01',
    version: version,
  );
}

Uint8List _sampleValidPngBytes() {
  // PNG 1x1 válido mínimo (67 bytes)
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

bool _isButtonDisabledOrAbsent(WidgetTester tester, Key buttonKey) {
  final finder = find.byKey(buttonKey);
  if (finder.evaluate().isEmpty) {
    return true;
  }
  final widget = tester.widget(finder);
  if (widget is ButtonStyleButton) {
    return widget.onPressed == null;
  }
  final descendantButton = find.descendant(
    of: finder,
    matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
  );
  if (descendantButton.evaluate().isNotEmpty) {
    final btn = tester.widget<ButtonStyleButton>(descendantButton.first);
    return btn.onPressed == null;
  }
  return false;
}

bool _isFieldReadOnlyOrDisabled(WidgetTester tester, Key fieldKey) {
  final finder = find.byKey(fieldKey);
  expect(finder, findsOneWidget);
  final textFieldFinder = find.descendant(
    of: finder,
    matching: find.byType(TextField),
  );
  if (textFieldFinder.evaluate().isNotEmpty) {
    final tf = tester.widget<TextField>(textFieldFinder.first);
    return !(tf.enabled ?? true) || tf.readOnly;
  }
  final widget = tester.widget(finder);
  if (widget is TextField) {
    return !(widget.enabled ?? true) || widget.readOnly;
  }
  return false;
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
        sizeBytes: 1024,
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

  group(
    'CA-19 — Formulário adapta campos, rótulos e máscaras por ClientLocalizationMetadata',
    () {
      final cases =
          <
            ({
              String label,
              bool isGeneric,
              ClinicProfileDtoEntityType entityType,
              String expectedTaxLabel,
              List<String> visibleLabels,
              List<String> hiddenLabels,
            })
          >[
            (
              label: 'MOD-LOC-BR + ORGANIZATION',
              isGeneric: false,
              entityType: ClinicProfileDtoEntityType.organization,
              expectedTaxLabel: 'CNPJ',
              visibleLabels: const <String>['CEP', 'CNES', 'CRO-CL / EPAO'],
              hiddenLabels: const <String>['Tax ID genérico'],
            ),
            (
              label: 'MOD-LOC-BR + INDIVIDUAL',
              isGeneric: false,
              entityType: ClinicProfileDtoEntityType.individual,
              expectedTaxLabel: 'CPF',
              visibleLabels: const <String>['CEP', 'Regime Tributário'],
              hiddenLabels: const <String>['CNPJ'],
            ),
            (
              label: 'GENERIC + ORGANIZATION',
              isGeneric: true,
              entityType: ClinicProfileDtoEntityType.organization,
              expectedTaxLabel: 'Identificador Fiscal',
              visibleLabels: const <String>['Código Postal'],
              hiddenLabels: const <String>['CNPJ', 'CPF', 'CEP', 'CNES'],
            ),
          ];

      for (final tc in cases) {
        testWidgets('CA-19 (${tc.label})', (tester) async {
          final metadata = tc.isGeneric
              ? _buildFullGenericLocalizationMetadata()
              : _buildFullBrLocalizationMetadata();
          final bootstrap = buildSessionBootstrap(
            countryCode: tc.isGeneric ? 'BO' : 'BR',
            isGenericFallback: tc.isGeneric,
            localizationModuleCode: tc.isGeneric ? '' : 'MOD-LOC-BR',
            localizationOverride: metadata,
            permissions: const <String>[
              PermissionCodes.clinicView,
              PermissionCodes.clinicEdit,
              PermissionCodes.clinicConfigure,
            ],
          );

          final clinicClient = MockClinicClient();
          when(
            () => clinicClient.getClinicProfile(
              xSessionId: any(named: 'xSessionId'),
              xUnitId: any(named: 'xUnitId'),
            ),
          ).thenAnswer(
            (_) async => _buildClinicProfileDto(
              entityType: tc.entityType,
              healthFacilityReg: tc.isGeneric ? 'REG-12345' : 'CNES-1234567',
              taxIdType: tc.isGeneric
                  ? 'TAX_ID'
                  : (tc.entityType == ClinicProfileDtoEntityType.individual
                        ? 'CPF'
                        : 'CNPJ'),
            ),
          );

          await pumpTestOdontoBitApp(
            tester,
            initialAuthenticatedBootstrap: bootstrap,
            initialLocation: RoutePaths.clinicProfileSettings,
            clinicClient: clinicClient,
          );

          expect(find.byKey(AppWidgetKeys.clinicProfileScreen), findsOneWidget);
          expect(
            find.descendant(
              of: find.byKey(AppWidgetKeys.clinicProfileTaxIdField),
              matching: find.textContaining(tc.expectedTaxLabel),
            ),
            findsAtLeastNWidgets(1),
          );

          for (final visible in tc.visibleLabels) {
            expect(
              find.textContaining(visible),
              findsAtLeastNWidgets(1),
              reason: 'Rótulo esperado "$visible" ausente em ${tc.label}',
            );
          }
          for (final hidden in tc.hiddenLabels) {
            expect(
              find.textContaining(hidden),
              findsNothing,
              reason:
                  'Rótulo incompatível "$hidden" não deveria aparecer em ${tc.label}',
            );
          }
        });
      }
    },
  );

  testWidgets(
    'CA-20 — Upload em 2 fases via file_selector (XFile) valida tipo/tamanho, usa Dio limpo, envia If-Match e atualiza pré-visualização',
    (tester) async {
      final pngBytes = _sampleValidPngBytes();
      final bootstrap = buildSessionBootstrap(
        localizationOverride: _buildFullBrLocalizationMetadata(),
        permissions: const <String>[
          PermissionCodes.clinicView,
          PermissionCodes.clinicEdit,
        ],
      );

      final clinicClient = MockClinicClient();
      final filePicker = _MockBrandingFilePicker();

      const signedUploadUrl =
          'https://storage.local/dev/storage/upload?key=staging/t1/up-1&sig=valid';
      const signedDownloadUrl =
          'https://storage.local/dev/storage/download?key=tenants/t1/branding/primary.png&sig=ok';

      final uploadAdapter = FakeHttpClientAdapter((options, _) async {
        return ResponseBody.fromString('', 200);
      });
      final cleanUploadDio = createUploadDio()
        ..httpClientAdapter = uploadAdapter;

      when(
        () => clinicClient.getClinicProfile(
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
        ),
      ).thenAnswer((_) async => _buildClinicProfileDto());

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
          uploadId: '0195c8a1-0000-7000-8000-000000000001',
          uploadUrl: signedUploadUrl,
        ),
      );

      when(
        () => clinicClient.confirmClinicLogoUpload(
          body: any(named: 'body'),
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
          ifMatch: any(named: 'ifMatch'),
        ),
      ).thenAnswer(
        (_) async => ConfirmClinicLogoUploadDto(
          logoMonoUrl: null,
          logoUrl: signedDownloadUrl,
          sizeBytes: pngBytes.length,
          variant: ConfirmClinicLogoUploadDtoVariant.primary,
          version: 2,
        ),
      );

      // Primeiro retorno do seletor: PNG válido <= 2 MiB
      when(filePicker.pickLogoImage).thenAnswer(
        (_) async => XFile.fromData(
          pngBytes,
          mimeType: 'image/png',
          name: 'logo-clinica.png',
        ),
      );

      await pumpTestOdontoBitApp(
        tester,
        initialAuthenticatedBootstrap: bootstrap,
        initialLocation: RoutePaths.clinicProfileSettings,
        clinicClient: clinicClient,
        extraOverrides: <Override>[
          uploadDioProvider.overrideWithValue(cleanUploadDio),
          brandingFilePickerProvider.overrideWithValue(filePicker),
        ],
      );

      final l10n = AppLocalizations.of(
        tester.element(find.byKey(AppWidgetKeys.clinicProfileScreen)),
      );

      final uploadButton = find.byKey(
        AppWidgetKeys.clinicProfileUploadPrimaryLogoButton,
      );
      expect(uploadButton, findsOneWidget);
      await tester.ensureVisible(uploadButton);
      await tester.tap(uploadButton);
      await tester.pumpAndSettle();

      // Verifica Fase 1 (upload-url)
      final capturedUploadUrlReq =
          verify(
                () => clinicClient.createClinicLogoUploadUrl(
                  body: captureAny(named: 'body'),
                  xSessionId: any(named: 'xSessionId'),
                  xUnitId: any(named: 'xUnitId'),
                ),
              ).captured.single
              as CreateClinicLogoUploadUrlhttpInputBody;
      expect(
        capturedUploadUrlReq.variant,
        CreateClinicLogoUploadUrlhttpInputBodyVariant.primary,
      );
      expect(capturedUploadUrlReq.contentType, 'image/png');
      expect(capturedUploadUrlReq.sizeBytes, pngBytes.length);

      // Verifica PUT direto na Signed URL via Dio limpo (sem Authorization nem X-Session-Id)
      expect(uploadAdapter.recordedRequests, hasLength(1));
      final putReq = uploadAdapter.recordedRequests.single;
      expect(putReq.method.toUpperCase(), 'PUT');
      expect(putReq.uri.toString(), signedUploadUrl);
      final lowerHeaderKeys = putReq.headers.keys
          .map((k) => k.toLowerCase())
          .toSet();
      expect(lowerHeaderKeys, isNot(contains('authorization')));
      expect(lowerHeaderKeys, isNot(contains('x-session-id')));
      expect(putReq.headers['x-goog-content-length-range'], '0,2097152');
      expect(
        putReq.headers['Content-Type'] ?? putReq.contentType,
        contains('image/png'),
      );

      // Verifica Fase 2 (confirm com variant = PRIMARY e If-Match = "v1")
      final capturedConfirmReq =
          verify(
                () => clinicClient.confirmClinicLogoUpload(
                  body: captureAny(named: 'body'),
                  xSessionId: any(named: 'xSessionId'),
                  xUnitId: any(named: 'xUnitId'),
                  ifMatch: '"v1"',
                ),
              ).captured.single
              as ConfirmClinicLogoUploadHttpInputBody;
      expect(
        capturedConfirmReq.uploadId,
        '0195c8a1-0000-7000-8000-000000000001',
      );
      expect(
        capturedConfirmReq.variant,
        ConfirmClinicLogoUploadHttpInputBodyVariant.primary,
      );

      // Verifica atualização da pré-visualização com a nova Signed URL retornada
      final previewFinder = find.byKey(
        AppWidgetKeys.clinicProfilePrimaryLogoPreview,
      );
      expect(previewFinder, findsOneWidget);
      final imageFinder = find.descendant(
        of: previewFinder,
        matching: find.byType(Image),
      );
      expect(imageFinder, findsOneWidget);
      final imageWidget = tester.widget<Image>(imageFinder);
      expect(imageWidget.image, isA<NetworkImage>());
      expect((imageWidget.image as NetworkImage).url, signedDownloadUrl);

      // Parte 2: arquivo inválido (SVG e > 2 MiB) exibe aviso localizado sem chamar API
      clearInteractions(clinicClient);
      when(filePicker.pickLogoImage).thenAnswer(
        (_) async => XFile.fromData(
          Uint8List.fromList('<svg></svg>'.codeUnits),
          mimeType: 'image/svg+xml',
          name: 'logo.svg',
        ),
      );

      await tester.tap(uploadButton);
      await tester.pumpAndSettle();

      expect(find.text(l10n.clinicProfileInvalidLogoFileError), findsOneWidget);
      verifyNever(
        () => clinicClient.createClinicLogoUploadUrl(
          body: any(named: 'body'),
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
        ),
      );

      // Arquivo acima de 2 MiB
      when(filePicker.pickLogoImage).thenAnswer(
        (_) async => XFile.fromData(
          Uint8List(2 * 1024 * 1024 + 1),
          mimeType: 'image/png',
          name: 'enorme.png',
        ),
      );

      await tester.tap(uploadButton);
      await tester.pumpAndSettle();

      expect(find.text(l10n.clinicProfileInvalidLogoFileError), findsOneWidget);
      verifyNever(
        () => clinicClient.createClinicLogoUploadUrl(
          body: any(named: 'body'),
          xSessionId: any(named: 'xSessionId'),
          xUnitId: any(named: 'xUnitId'),
        ),
      );
    },
  );

  group(
    'CA-21 — Tela de perfil exibe feedback amigável para erros RFC 9457 (403 cota e 412 concorrência)',
    () {
      testWidgets('CA-21 (403 PLAN_LIMIT_EXCEEDED ao enviar logomarca)', (
        tester,
      ) async {
        final bootstrap = buildSessionBootstrap(
          localizationOverride: _buildFullBrLocalizationMetadata(),
          permissions: const <String>[
            PermissionCodes.clinicView,
            PermissionCodes.clinicEdit,
          ],
        );

        final clinicClient = MockClinicClient();
        final filePicker = _MockBrandingFilePicker();

        when(
          () => clinicClient.getClinicProfile(
            xSessionId: any(named: 'xSessionId'),
            xUnitId: any(named: 'xUnitId'),
          ),
        ).thenAnswer((_) async => _buildClinicProfileDto());

        when(filePicker.pickLogoImage).thenAnswer(
          (_) async => XFile.fromData(
            _sampleValidPngBytes(),
            mimeType: 'image/png',
            name: 'logo.png',
          ),
        );

        when(
          () => clinicClient.createClinicLogoUploadUrl(
            body: any(named: 'body'),
            xSessionId: any(named: 'xSessionId'),
            xUnitId: any(named: 'xUnitId'),
          ),
        ).thenThrow(
          buildProblemDioException(
            statusCode: 403,
            code: 'PLAN_LIMIT_EXCEEDED',
            path: '/api/v1/clinic/logo/upload-url',
            extraFields: const <String, Object?>{
              'limit_key': 'max_storage_bytes',
              'current_usage': 95000,
              'max_allowed': 100000,
            },
          ),
        );

        await pumpTestOdontoBitApp(
          tester,
          initialAuthenticatedBootstrap: bootstrap,
          initialLocation: RoutePaths.clinicProfileSettings,
          clinicClient: clinicClient,
          extraOverrides: <Override>[
            brandingFilePickerProvider.overrideWithValue(filePicker),
          ],
        );

        final l10n = AppLocalizations.of(
          tester.element(find.byKey(AppWidgetKeys.clinicProfileScreen)),
        );

        final uploadButton = find.byKey(
          AppWidgetKeys.clinicProfileUploadPrimaryLogoButton,
        );
        expect(uploadButton, findsOneWidget);
        await tester.ensureVisible(uploadButton);
        await tester.tap(uploadButton);
        await tester.pumpAndSettle();

        expect(find.byKey(AppWidgetKeys.clinicProfileScreen), findsOneWidget);
        expect(
          find.text(l10n.errorPlanLimitExceeded(95000, 100000)),
          findsOneWidget,
        );
      });

      testWidgets(
        'CA-21 (412 CONCURRENT_MODIFICATION ao salvar alterações do perfil)',
        (tester) async {
          final bootstrap = buildSessionBootstrap(
            localizationOverride: _buildFullBrLocalizationMetadata(),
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
          ).thenAnswer((_) async => _buildClinicProfileDto());

          when(
            () => clinicClient.updateClinicProfile(
              body: any(named: 'body'),
              xSessionId: any(named: 'xSessionId'),
              xUnitId: any(named: 'xUnitId'),
              ifMatch: any(named: 'ifMatch'),
            ),
          ).thenThrow(
            buildProblemDioException(
              statusCode: 412,
              code: 'CONCURRENT_MODIFICATION',
              path: '/api/v1/clinic/profile',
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

          final saveButton = find.byKey(AppWidgetKeys.clinicProfileSaveButton);
          expect(saveButton, findsOneWidget);
          await tester.ensureVisible(saveButton);
          await tester.tap(saveButton);
          await tester.pumpAndSettle();

          expect(find.byKey(AppWidgetKeys.clinicProfileScreen), findsOneWidget);
          expect(find.text(l10n.errorConcurrentModification), findsOneWidget);
        },
      );
    },
  );

  group(
    'CA-22 — Controles de edição e upload respeitam RBAC e modo READ_ONLY na interface Flutter',
    () {
      testWidgets('CA-22 (usuario_com_apenas_core_clinic_view)', (
        tester,
      ) async {
        final bootstrap = buildSessionBootstrap(
          localizationOverride: _buildFullBrLocalizationMetadata(),
          permissions: const <String>[PermissionCodes.clinicView],
        );

        final clinicClient = MockClinicClient();
        when(
          () => clinicClient.getClinicProfile(
            xSessionId: any(named: 'xSessionId'),
            xUnitId: any(named: 'xUnitId'),
          ),
        ).thenAnswer((_) async => _buildClinicProfileDto());

        await pumpTestOdontoBitApp(
          tester,
          initialAuthenticatedBootstrap: bootstrap,
          initialLocation: RoutePaths.clinicProfileSettings,
          clinicClient: clinicClient,
        );

        expect(find.byKey(AppWidgetKeys.clinicProfileScreen), findsOneWidget);
        expect(
          _isFieldReadOnlyOrDisabled(
            tester,
            AppWidgetKeys.clinicProfileLegalNameField,
          ),
          isTrue,
        );
        expect(
          _isFieldReadOnlyOrDisabled(
            tester,
            AppWidgetKeys.clinicProfileTradeNameField,
          ),
          isTrue,
        );
        expect(
          _isButtonDisabledOrAbsent(
            tester,
            AppWidgetKeys.clinicProfileSaveButton,
          ),
          isTrue,
        );
        expect(
          _isButtonDisabledOrAbsent(
            tester,
            AppWidgetKeys.clinicProfileUploadPrimaryLogoButton,
          ),
          isTrue,
        );
        expect(find.byKey(AppWidgetKeys.bannerReadOnly), findsNothing);
      });

      testWidgets('CA-22 (administrador_com_tenant_em_status_READ_ONLY)', (
        tester,
      ) async {
        final bootstrap = buildSessionBootstrap(
          tenantStatus: 'READ_ONLY',
          localizationOverride: _buildFullBrLocalizationMetadata(),
          permissions: const <String>[
            PermissionCodes.clinicView,
            PermissionCodes.clinicEdit,
            PermissionCodes.clinicConfigure,
          ],
        );

        final clinicClient = MockClinicClient();
        when(
          () => clinicClient.getClinicProfile(
            xSessionId: any(named: 'xSessionId'),
            xUnitId: any(named: 'xUnitId'),
          ),
        ).thenAnswer((_) async => _buildClinicProfileDto());

        await pumpTestOdontoBitApp(
          tester,
          initialAuthenticatedBootstrap: bootstrap,
          initialLocation: RoutePaths.clinicProfileSettings,
          clinicClient: clinicClient,
        );

        expect(find.byKey(AppWidgetKeys.clinicProfileScreen), findsOneWidget);
        expect(
          _isFieldReadOnlyOrDisabled(
            tester,
            AppWidgetKeys.clinicProfileLegalNameField,
          ),
          isTrue,
        );
        expect(
          _isFieldReadOnlyOrDisabled(
            tester,
            AppWidgetKeys.clinicProfileTradeNameField,
          ),
          isTrue,
        );
        expect(
          _isButtonDisabledOrAbsent(
            tester,
            AppWidgetKeys.clinicProfileSaveButton,
          ),
          isTrue,
        );
        expect(
          _isButtonDisabledOrAbsent(
            tester,
            AppWidgetKeys.clinicProfileUploadPrimaryLogoButton,
          ),
          isTrue,
        );
        expect(find.byKey(AppWidgetKeys.bannerReadOnly), findsOneWidget);
      });
    },
  );
}
