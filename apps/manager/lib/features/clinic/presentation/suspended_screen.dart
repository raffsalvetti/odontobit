import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:odontobit/app/keys/widget_keys.dart';
import 'package:odontobit/core/session/session_bootstrap_provider.dart';
import 'package:odontobit/core/session/session_state.dart';
import 'package:odontobit/generated/l10n/app_localizations.dart';

/// Tela bloqueante para tenants em `SUSPENDED` ou `PENDING_PAYMENT` (`CA-10`).
class SuspendedScreen extends ConsumerWidget {
  const SuspendedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tenantStatus = ref.watch(tenantStatusProvider);
    final isPendingPayment = tenantStatus == TenantStatus.pendingPayment;

    return Scaffold(
      key: AppWidgetKeys.suspendedScreen,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      isPendingPayment
                          ? l10n.pendingPaymentTitle
                          : l10n.suspendedTitle,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isPendingPayment
                          ? l10n.pendingPaymentDescription
                          : l10n.suspendedDescription,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      key: AppWidgetKeys.suspendedLogoutButton,
                      onPressed: () {
                        unawaited(
                          ref.read(sessionBootstrapProvider.notifier).logout(),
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
    );
  }
}
