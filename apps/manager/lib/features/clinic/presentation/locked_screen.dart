import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:odontobit/app/keys/widget_keys.dart';
import 'package:odontobit/core/session/session_bootstrap_provider.dart';
import 'package:odontobit/generated/l10n/app_localizations.dart';

/// Tela de bloqueio automático por inatividade (`RF-CLI-007`, `CA-14`, `CA-24`).
class LockedScreen extends ConsumerStatefulWidget {
  const LockedScreen({super.key});

  @override
  ConsumerState<LockedScreen> createState() => _LockedScreenState();
}

class _LockedScreenState extends ConsumerState<LockedScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  final _passwordController = TextEditingController();
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final currentEmail =
        ref.read(sessionBootstrapProvider).valueOrNull?.bootstrap?.user.email ??
        '';
    _emailController = TextEditingController(text: currentEmail);
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitReauth() async {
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
          .unlockWithReauthentication(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );
    } on FirebaseAuthException catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage =
            e.code == 'invalid-credential' || e.code == 'wrong-password'
            ? l10n.errorInvalidCredentials
            : l10n.errorGeneric;
      });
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
      key: AppWidgetKeys.lockedScreen,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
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
                        l10n.lockedTitle,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l10n.lockedDescription,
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
                        key: AppWidgetKeys.lockedEmailField,
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          labelText: l10n.emailLabel,
                          border: const OutlineInputBorder(),
                        ),
                        validator: (value) =>
                            (value == null || value.trim().isEmpty)
                            ? l10n.errorInvalidCredentials
                            : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        key: AppWidgetKeys.lockedPasswordField,
                        controller: _passwordController,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: l10n.passwordLabel,
                          border: const OutlineInputBorder(),
                        ),
                        validator: (value) => (value == null || value.isEmpty)
                            ? l10n.passwordRequiredError
                            : null,
                      ),
                      const SizedBox(height: 24),
                      FilledButton(
                        key: AppWidgetKeys.lockedReauthButton,
                        onPressed: _isSubmitting ? null : _submitReauth,
                        child: Text(l10n.lockedReauthenticateButton),
                      ),
                      const SizedBox(height: 12),
                      TextButton.icon(
                        key: AppWidgetKeys.lockedLogoutButton,
                        onPressed: () {
                          unawaited(
                            ref
                                .read(sessionBootstrapProvider.notifier)
                                .logout(),
                          );
                        },
                        icon: const Icon(Icons.logout),
                        label: Text(l10n.logoutButton),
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
