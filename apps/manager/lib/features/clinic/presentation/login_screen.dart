import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:odontobit/app/keys/widget_keys.dart';
import 'package:odontobit/core/session/session_bootstrap_provider.dart';
import 'package:odontobit/core/session/session_state.dart';
import 'package:odontobit/generated/l10n/app_localizations.dart';

/// Tela de login corporativo (Firebase Auth SDK / Emulator + bootstrap `POST /api/v1/auth/sessions`).
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isSubmitting = false;
  String? _localErrorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() {
      _isSubmitting = true;
      _localErrorMessage = null;
    });

    final l10n = AppLocalizations.of(context);
    try {
      await ref
          .read(sessionBootstrapProvider.notifier)
          .signInAndBootstrap(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );
    } on FirebaseAuthException catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _localErrorMessage =
            e.code == 'invalid-credential' ||
                e.code == 'wrong-password' ||
                e.code == 'user-not-found'
            ? l10n.errorInvalidCredentials
            : l10n.errorGeneric;
      });
    } on Exception {
      if (!mounted) {
        return;
      }
      setState(() {
        _localErrorMessage = l10n.errorGeneric;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  String? _resolveNoticeMessage(
    AppLocalizations l10n,
    SessionGateNotice? notice,
  ) {
    return switch (notice) {
      SessionGateNotice.emailNotVerified => l10n.errorEmailNotVerified,
      SessionGateNotice.sessionRevoked => l10n.errorSessionRevoked,
      SessionGateNotice.authTokenInvalid => l10n.errorAuthTokenInvalid,
      SessionGateNotice.moduleDisabled => l10n.errorModuleDisabled,
      SessionGateNotice.permissionDenied => l10n.errorPermissionDenied,
      null => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final sessionNotice = ref
        .watch(sessionBootstrapProvider)
        .valueOrNull
        ?.notice;
    final errorMessage =
        _localErrorMessage ?? _resolveNoticeMessage(l10n, sessionNotice);

    return SelectionArea(
      child: Scaffold(
        key: AppWidgetKeys.loginScreen,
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
                          l10n.loginTitle,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          l10n.loginSubtitle,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        if (errorMessage != null) ...<Widget>[
                          const SizedBox(height: 16),
                          Container(
                            key: AppWidgetKeys.loginErrorBanner,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Theme.of(
                                context,
                              ).colorScheme.errorContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              errorMessage,
                              style: TextStyle(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onErrorContainer,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        TextFormField(
                          key: AppWidgetKeys.loginEmailField,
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
                          key: AppWidgetKeys.loginPasswordField,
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
                          key: AppWidgetKeys.loginSubmitButton,
                          onPressed: _isSubmitting ? null : _submit,
                          child: Text(
                            _isSubmitting
                                ? l10n.loginLoading
                                : l10n.loginSubmitButton,
                          ),
                        ),
                      ],
                    ),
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
