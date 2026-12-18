import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:odontobit/app/keys/widget_keys.dart';
import 'package:odontobit/core/auth/permission_codes.dart';
import 'package:odontobit/core/network/dio_client.dart';
import 'package:odontobit/core/session/session_bootstrap_provider.dart';
import 'package:odontobit/core/storage/session_id_storage.dart';
import 'package:odontobit/generated/api/export.dart';
import 'package:odontobit/generated/l10n/app_localizations.dart';

/// Tela bloqueante de aceite de Termos de Uso e DPA (`403 LEGAL_ACCEPTANCE_REQUIRED`, `CA-08`, `CA-09`).
///
/// Consulta `GET /api/v1/clinic/legal-acceptances` e `GET /public/v1/legal/documents/{type}/{version}`
/// somente quando o usuário possui `core:clinic:configure` ou `core:clinic:view`.
class LegalAcceptanceScreen extends ConsumerStatefulWidget {
  const LegalAcceptanceScreen({super.key});

  @override
  ConsumerState<LegalAcceptanceScreen> createState() =>
      _LegalAcceptanceScreenState();
}

class _LegalAcceptanceScreenState extends ConsumerState<LegalAcceptanceScreen> {
  bool _accepted = false;
  bool _isSubmitting = false;
  bool _isLoadingDocuments = false;
  String? _errorMessage;
  List<LegalDocumentSpec> _pendingDocs = <LegalDocumentSpec>[];
  List<PublicLegalDocumentHttpOutputBody> _loadedContents =
      <PublicLegalDocumentHttpOutputBody>[];

  @override
  void initState() {
    super.initState();
    unawaited(_loadDocumentsIfAuthorized());
  }

  bool _canAccessLegalDocuments(Set<String> permissions) {
    return hasRbacPermission(permissions, PermissionCodes.clinicConfigure) ||
        hasRbacPermission(permissions, PermissionCodes.clinicView);
  }

  Future<void> _loadDocumentsIfAuthorized() async {
    final session = ref.read(sessionBootstrapProvider).valueOrNull;
    final permissions = session?.permissions ?? const <String>{};
    if (!_canAccessLegalDocuments(permissions)) {
      return;
    }

    setState(() {
      _isLoadingDocuments = true;
      _errorMessage = null;
      _pendingDocs =
          session?.bootstrap?.pendingLegalAcceptances ?? <LegalDocumentSpec>[];
    });

    try {
      final sessionId = ref.read(sessionIdStorageProvider).readSessionId();
      final view = await ref
          .read(clinicClientProvider)
          .listClinicLegalAcceptances(
            xSessionId: sessionId,
            xUnitId: session?.activeUnitId,
          );

      final pending = view.pendingDocuments.isNotEmpty
          ? view.pendingDocuments
          : (session?.bootstrap?.pendingLegalAcceptances ??
                <LegalDocumentSpec>[]);

      final publicClient = ref.read(publicClientProvider);
      final contents = <PublicLegalDocumentHttpOutputBody>[];
      for (final doc in pending) {
        final docType = DocumentType.fromJson(doc.documentType);
        if (docType == DocumentType.$unknown) {
          continue;
        }
        final fetched = await publicClient.getPublicLegalDocument(
          documentType: docType,
          version: doc.documentVersion,
        );
        contents.add(fetched);
      }

      if (!mounted) {
        return;
      }
      setState(() {
        _pendingDocs = pending;
        _loadedContents = contents;
      });
    } on Exception {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = AppLocalizations.of(context).errorGeneric;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingDocuments = false;
        });
      }
    }
  }

  Future<void> _submitAcceptance() async {
    if (!_accepted || _isSubmitting) {
      return;
    }
    final session = ref.read(sessionBootstrapProvider).valueOrNull;
    final docsToAccept = _pendingDocs.isNotEmpty
        ? _pendingDocs
        : (session?.bootstrap?.pendingLegalAcceptances ??
              <LegalDocumentSpec>[]);

    final inputs = <AcceptLegalDocumentInput>[
      for (final doc in docsToAccept)
        AcceptLegalDocumentInput(
          documentSha256: doc.documentSha256,
          documentType: AcceptLegalDocumentInputDocumentType.fromJson(
            doc.documentType,
          ),
          documentVersion: doc.documentVersion,
        ),
    ];

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      await ref
          .read(sessionBootstrapProvider.notifier)
          .acceptPendingLegalDocuments(inputs);
    } on Exception {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = AppLocalizations.of(context).errorGeneric;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final permissions = ref.watch(permissionsProvider);
    final canConfigure = hasRbacPermission(
      permissions,
      PermissionCodes.clinicConfigure,
    );

    return Scaffold(
      key: AppWidgetKeys.legalAcceptanceScreen,
      appBar: AppBar(
        title: Text(l10n.legalAcceptanceTitle),
        actions: <Widget>[
          TextButton.icon(
            key: AppWidgetKeys.legalAcceptanceLogoutButton,
            onPressed: () {
              unawaited(ref.read(sessionBootstrapProvider.notifier).logout());
            },
            icon: const Icon(Icons.logout),
            label: Text(l10n.logoutButton),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: canConfigure
                ? Column(
                    key: AppWidgetKeys.legalAcceptanceForm,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        l10n.legalAcceptanceAdminDescription,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 16),
                      if (_isLoadingDocuments)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Center(child: CircularProgressIndicator()),
                        ),
                      if (_errorMessage != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            _errorMessage!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      if (_loadedContents.isNotEmpty)
                        Container(
                          key: AppWidgetKeys.legalDocumentContent,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: Theme.of(context).colorScheme.outline,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              for (final doc in _loadedContents) ...<Widget>[
                                Text(
                                  '${doc.title} (${l10n.legalVersionLabel(doc.documentVersion)})',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 8),
                                Text(doc.contentMarkdown),
                                const SizedBox(height: 16),
                              ],
                            ],
                          ),
                        ),
                      const SizedBox(height: 16),
                      CheckboxListTile(
                        key: AppWidgetKeys.legalAcceptanceCheckbox,
                        value: _accepted,
                        onChanged: (value) {
                          setState(() {
                            _accepted = value ?? false;
                          });
                        },
                        title: Text(l10n.legalAcceptanceCheckboxLabel),
                        controlAffinity: ListTileControlAffinity.leading,
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        key: AppWidgetKeys.legalAcceptanceSubmitButton,
                        onPressed: (_accepted && !_isSubmitting)
                            ? _submitAcceptance
                            : null,
                        child: Text(l10n.legalAcceptanceSubmitButton),
                      ),
                    ],
                  )
                : Card(
                    key: AppWidgetKeys.legalAcceptanceNonAdminNotice,
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Row(
                        children: <Widget>[
                          const Icon(Icons.info_outline, size: 28),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              l10n.legalAcceptanceNonAdminNotice,
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
