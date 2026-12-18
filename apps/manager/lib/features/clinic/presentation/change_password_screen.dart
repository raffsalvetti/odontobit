import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:odontobit/app/keys/widget_keys.dart';
import 'package:odontobit/core/session/session_bootstrap_provider.dart';
import 'package:odontobit/generated/l10n/app_localizations.dart';

/// Tela bloqueante de troca obrigatória de senha vencida (`403 PASSWORD_EXPIRED`, `CA-06`, `CA-07`).
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final l10n = AppLocalizations.of(context);
    try {
      await ref
          .read(sessionBootstrapProvider.notifier)
          .completePasswordChange(newPassword: _newPasswordController.text);
    } on Exception {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = l10n.errorGeneric;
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

    return Scaffold(
      key: AppWidgetKeys.changePasswordScreen,
      appBar: AppBar(
        title: Text(l10n.changePasswordTitle),
        actions: <Widget>[
          TextButton.icon(
            key: AppWidgetKeys.changePasswordLogoutButton,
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
            constraints: const BoxConstraints(maxWidth: 460),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        l10n.changePasswordDescription,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      if (_errorMessage != null) ...<Widget>[
                        const SizedBox(height: 16),
                        Text(
                          _errorMessage!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      TextFormField(
                        key: AppWidgetKeys.changePasswordNewField,
                        controller: _newPasswordController,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: l10n.newPasswordLabel,
                          border: const OutlineInputBorder(),
                        ),
                        validator: (value) => (value == null || value.isEmpty)
                            ? l10n.passwordRequiredError
                            : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        key: AppWidgetKeys.changePasswordConfirmField,
                        controller: _confirmPasswordController,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: l10n.confirmPasswordLabel,
                          border: const OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return l10n.passwordRequiredError;
                          }
                          if (value != _newPasswordController.text) {
                            return l10n.passwordMismatchError;
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 24),
                      FilledButton(
                        key: AppWidgetKeys.changePasswordSubmitButton,
                        onPressed: _isSubmitting ? null : _submit,
                        child: Text(l10n.changePasswordSubmitButton),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
