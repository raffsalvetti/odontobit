import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:odontobit/app/keys/widget_keys.dart';
import 'package:odontobit/app/router/route_paths.dart';
import 'package:odontobit/app/theme/app_semantic_colors.dart';
import 'package:odontobit/app/theme/app_tokens.dart';
import 'package:odontobit/core/auth/permission_codes.dart';
import 'package:odontobit/core/modules/module_codes.dart';
import 'package:odontobit/core/session/inactivity_lock_controller.dart';
import 'package:odontobit/core/session/session_bootstrap_provider.dart';
import 'package:odontobit/core/session/session_state.dart';
import 'package:odontobit/features/clinic/localization/clinic_localization_controller.dart';
import 'package:odontobit/generated/l10n/app_localizations.dart';

enum _UserAvatarMenuAction { systemInfo, localization, logout }

class _ShellNavItem {
  const _ShellNavItem({
    required this.key,
    required this.route,
    required this.icon,
    required this.label,
    required this.moduleCode,
    this.requiredPermission,
    this.requiresClinicalAccess = false,
  });

  final Key key;
  final String route;
  final IconData icon;
  final String label;
  final String moduleCode;
  final String? requiredPermission;
  final bool requiresClinicalAccess;
}

class _QuickFocusSearchIntent extends Intent {
  const _QuickFocusSearchIntent();
}

class _DismissShellIntent extends Intent {
  const _DismissShellIntent();
}

/// Shell modular adaptativo (`NavigationRail` em desktop/tablet >= 600px, `Drawer` em < 600px / 360px),
/// envolvido em `SelectionArea`, com `Shortcuts`/`Actions` (`Ctrl+K`, `Esc`), `AppBar` com clínica/unidade,
/// cabeçalho regional agnóstico de país e banners persistentes de `READ_ONLY`/`GRACE_PERIOD`.
class AdaptiveAppShell extends ConsumerWidget {
  const AdaptiveAppShell({
    required this.currentLocation,
    required this.child,
    super.key,
  });

  static const double navigationRailBreakpoint = AppBreakpoints.compactMax;

  final String currentLocation;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final session = ref.watch(sessionBootstrapProvider).valueOrNull;
    final enabledModules = ref.watch(entitlementsProvider);
    final permissions = ref.watch(permissionsProvider);
    final tenantStatus = ref.watch(tenantStatusProvider);
    final lockController = ref.watch(inactivityLockControllerProvider);

    final allItems = <_ShellNavItem>[
      _ShellNavItem(
        key: AppWidgetKeys.navItemDashboard,
        route: RoutePaths.dashboard,
        icon: Icons.dashboard_outlined,
        label: l10n.navDashboard,
        moduleCode: ModuleCodes.core,
      ),
      _ShellNavItem(
        key: AppWidgetKeys.navItemClinic,
        route: RoutePaths.clinic,
        icon: Icons.local_hospital_outlined,
        label: l10n.navClinic,
        moduleCode: ModuleCodes.core,
      ),
      _ShellNavItem(
        key: AppWidgetKeys.navItemPatients,
        route: RoutePaths.patients,
        icon: Icons.people_outline,
        label: l10n.navPatients,
        moduleCode: ModuleCodes.patients,
      ),
      _ShellNavItem(
        key: AppWidgetKeys.navItemAgenda,
        route: RoutePaths.agenda,
        icon: Icons.calendar_today_outlined,
        label: l10n.navAgenda,
        moduleCode: ModuleCodes.agenda,
      ),
      _ShellNavItem(
        key: AppWidgetKeys.navItemServices,
        route: RoutePaths.services,
        icon: Icons.medical_services_outlined,
        label: l10n.navServices,
        moduleCode: ModuleCodes.services,
      ),
      _ShellNavItem(
        key: AppWidgetKeys.navItemClinical,
        route: RoutePaths.clinical,
        icon: Icons.assignment_outlined,
        label: l10n.navClinical,
        moduleCode: ModuleCodes.clinical,
        requiredPermission: PermissionCodes.clinicalEvolutionsView,
        requiresClinicalAccess: true,
      ),
      _ShellNavItem(
        key: AppWidgetKeys.navItemFinancial,
        route: RoutePaths.financial,
        icon: Icons.account_balance_wallet_outlined,
        label: l10n.navFinancial,
        moduleCode: ModuleCodes.financial,
      ),
      _ShellNavItem(
        key: AppWidgetKeys.navItemReports,
        route: RoutePaths.reports,
        icon: Icons.bar_chart_outlined,
        label: l10n.navReports,
        moduleCode: ModuleCodes.reports,
      ),
      _ShellNavItem(
        key: AppWidgetKeys.navItemLegalExports,
        route: RoutePaths.legalExports,
        icon: Icons.file_download_outlined,
        label: l10n.navLegalExports,
        moduleCode: ModuleCodes.core,
      ),
    ];

    final canViewClinicalData = session?.canViewClinicalData ?? false;
    final visibleItems = allItems.where((item) {
      if (!enabledModules.contains(item.moduleCode)) {
        return false;
      }
      if (item.requiresClinicalAccess &&
          !hasClinicalSecrecyAccess(
            canViewClinicalData: canViewClinicalData,
            permissions: permissions,
          )) {
        return false;
      }
      if (item.requiredPermission != null &&
          !hasRbacPermission(permissions, item.requiredPermission!)) {
        return false;
      }
      return true;
    }).toList();

    final selectedIndex = visibleItems.indexWhere(
      (item) => item.route == currentLocation,
    );
    final effectiveIndex = selectedIndex >= 0 ? selectedIndex : 0;

    final clinicName = session?.bootstrap?.unit.clinicName ?? l10n.appTitle;
    final unitName = session?.bootstrap?.unit.name ?? '';
    final appBarTitle = unitName.isNotEmpty
        ? '$clinicName — $unitName'
        : clinicName;

    final userDisplayName =
        session?.bootstrap?.user.displayName ??
        session?.bootstrap?.user.fullName ??
        '';
    final userInitials = _extractUserInitials(userDisplayName);

    final width = MediaQuery.sizeOf(context).width;
    final useNavigationRail = width >= navigationRailBreakpoint;

    return _InactivityMonitor(
      key: AppWidgetKeys.appShell,
      controller: lockController,
      child: Shortcuts(
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.keyK, control: true):
              _QuickFocusSearchIntent(),
          SingleActivator(LogicalKeyboardKey.escape): _DismissShellIntent(),
        },
        child: Actions(
          actions: <Type, Action<Intent>>{
            _QuickFocusSearchIntent: CallbackAction<_QuickFocusSearchIntent>(
              onInvoke: (_) {
                context.go(RoutePaths.dashboard);
                return null;
              },
            ),
            _DismissShellIntent: CallbackAction<_DismissShellIntent>(
              onInvoke: (_) {
                FocusManager.instance.primaryFocus?.unfocus();
                return null;
              },
            ),
          },
          child: SelectionArea(
            child: Scaffold(
              appBar: AppBar(
                title: KeyedSubtree(
                  key: AppWidgetKeys.shellAppBarClinicTitle,
                  child: Text(appBarTitle, overflow: TextOverflow.ellipsis),
                ),
                actions: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: PopupMenuButton<_UserAvatarMenuAction>(
                      key: AppWidgetKeys.shellUserAvatarButton,
                      tooltip: l10n.userMenuTooltip,
                      position: PopupMenuPosition.under,
                      onSelected: (action) {
                        switch (action) {
                          case _UserAvatarMenuAction.systemInfo:
                            unawaited(_showSystemInfoDialog(context));
                          case _UserAvatarMenuAction.localization:
                            context.go(RoutePaths.localizationSettings);
                          case _UserAvatarMenuAction.logout:
                            unawaited(
                              ref
                                  .read(sessionBootstrapProvider.notifier)
                                  .logout(),
                            );
                        }
                      },
                      itemBuilder: (menuContext) =>
                          <PopupMenuEntry<_UserAvatarMenuAction>>[
                            PopupMenuItem<_UserAvatarMenuAction>(
                              key: AppWidgetKeys.shellMenuSystemInfoItem,
                              value: _UserAvatarMenuAction.systemInfo,
                              child: Row(
                                children: <Widget>[
                                  const Icon(Icons.info_outline, size: 20),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Text(
                                      l10n.userMenuSystemInfo,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuItem<_UserAvatarMenuAction>(
                              key: AppWidgetKeys.shellMenuLocalizationItem,
                              value: _UserAvatarMenuAction.localization,
                              child: Row(
                                children: <Widget>[
                                  const Icon(Icons.language_outlined, size: 20),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Text(
                                      l10n.userMenuLocalizationSettings,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const PopupMenuDivider(),
                            PopupMenuItem<_UserAvatarMenuAction>(
                              key: AppWidgetKeys.shellLogoutButton,
                              value: _UserAvatarMenuAction.logout,
                              child: Row(
                                children: <Widget>[
                                  const Icon(Icons.logout, size: 20),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Text(
                                      l10n.logoutButton,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                      child: CircleAvatar(
                        backgroundColor: Theme.of(
                          context,
                        ).colorScheme.primaryContainer,
                        foregroundColor: Theme.of(
                          context,
                        ).colorScheme.onPrimaryContainer,
                        child: Text(
                          userInitials,
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              drawer: useNavigationRail
                  ? null
                  : Drawer(
                      child: SafeArea(
                        child: ListView(
                          padding: EdgeInsets.zero,
                          children: <Widget>[
                            for (var i = 0; i < visibleItems.length; i++)
                              ListTile(
                                key: visibleItems[i].key,
                                leading: Icon(visibleItems[i].icon),
                                title: Text(visibleItems[i].label),
                                selected: i == effectiveIndex,
                                onTap: () {
                                  Navigator.of(context).pop();
                                  context.go(visibleItems[i].route);
                                },
                              ),
                          ],
                        ),
                      ),
                    ),
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (tenantStatus == TenantStatus.readOnly)
                    _StatusBanner(
                      key: AppWidgetKeys.bannerReadOnly,
                      backgroundColor: Theme.of(
                        context,
                      ).colorScheme.errorContainer,
                      foregroundColor: Theme.of(
                        context,
                      ).colorScheme.onErrorContainer,
                      icon: Icons.lock_outline,
                      message: l10n.readOnlyBannerMessage,
                    ),
                  if (tenantStatus == TenantStatus.gracePeriod)
                    _StatusBanner(
                      key: AppWidgetKeys.bannerGracePeriod,
                      backgroundColor: AppSemanticColors.of(
                        context,
                      ).warning.container,
                      foregroundColor: AppSemanticColors.of(
                        context,
                      ).warning.onContainer,
                      icon: Icons.warning_amber_outlined,
                      message: l10n.gracePeriodBannerMessage,
                    ),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        if (useNavigationRail && visibleItems.length >= 2)
                          LayoutBuilder(
                            builder: (context, constraints) =>
                                SingleChildScrollView(
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      minHeight: constraints.maxHeight,
                                    ),
                                    child: IntrinsicHeight(
                                      child: NavigationRail(
                                        selectedIndex: effectiveIndex,
                                        labelType: NavigationRailLabelType.all,
                                        onDestinationSelected: (index) {
                                          context.go(visibleItems[index].route);
                                        },
                                        destinations:
                                            <NavigationRailDestination>[
                                              for (final item in visibleItems)
                                                NavigationRailDestination(
                                                  icon: KeyedSubtree(
                                                    key: item.key,
                                                    child: Icon(item.icon),
                                                  ),
                                                  label: Text(item.label),
                                                ),
                                            ],
                                      ),
                                    ),
                                  ),
                                ),
                          ),
                        Expanded(child: child),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String _extractUserInitials(String displayName) {
  final parts = displayName
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) {
    return 'U';
  }
  if (parts.length == 1) {
    return parts.first.substring(0, 1).toUpperCase();
  }
  return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
      .toUpperCase();
}

Future<void> _showSystemInfoDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return Consumer(
        builder: (consumerContext, dialogRef, _) {
          final l10n = AppLocalizations.of(consumerContext);
          final session = dialogRef.watch(sessionBootstrapProvider).valueOrNull;
          final localization = dialogRef.watch(localizationProvider);
          final bootstrap = session?.bootstrap;
          final hasClinicView = hasRbacPermission(
            session?.permissions ?? const <String>{},
            PermissionCodes.clinicView,
          );
          final dataRegion =
              hasClinicView &&
                  dialogRef.exists(clinicLocalizationControllerProvider)
              ? dialogRef
                    .watch(clinicLocalizationControllerProvider)
                    .valueOrNull
                    ?.data
                    ?.dataRegion
              : null;

          final countryCode = bootstrap?.countryCode ?? '-';
          final currencyCode = bootstrap?.currencyCode ?? '-';
          final timezone = bootstrap?.timezone ?? '-';
          final packLabel =
              localization == null ||
                  localization.isGenericFallback ||
                  localization.moduleCode.isEmpty
              ? l10n.genericPackLabel
              : localization.moduleCode;

          return AlertDialog(
            key: AppWidgetKeys.shellSystemInfoDialog,
            title: Text(l10n.systemInfoTitle),
            content: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppLayout.dialogMaxWidth,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _SystemInfoRow(
                    label: l10n.systemInfoCountryLabel,
                    value: countryCode,
                  ),
                  _SystemInfoRow(
                    label: l10n.systemInfoCurrencyLabel,
                    value: currencyCode,
                  ),
                  _SystemInfoRow(
                    label: l10n.systemInfoTimezoneLabel,
                    value: timezone,
                  ),
                  if (dataRegion != null && dataRegion.isNotEmpty)
                    _SystemInfoRow(
                      label: l10n.systemInfoDataRegionLabel,
                      value: dataRegion,
                    ),
                  _SystemInfoRow(
                    label: l10n.systemInfoActivePackLabel,
                    value: packLabel,
                  ),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(l10n.closeButton),
              ),
            ],
          );
        },
      );
    },
  );
}

class _SystemInfoRow extends StatelessWidget {
  const _SystemInfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
    required this.backgroundColor,
    required this.foregroundColor,
    required this.icon,
    required this.message,
    super.key,
  });

  final Color backgroundColor;
  final Color foregroundColor;
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: backgroundColor,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: <Widget>[
            Icon(icon, color: foregroundColor, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(message, style: TextStyle(color: foregroundColor)),
            ),
          ],
        ),
      ),
    );
  }
}

class _InactivityMonitor extends StatefulWidget {
  const _InactivityMonitor({
    required this.controller,
    required this.child,
    super.key,
  });

  final InactivityLockController controller;
  final Widget child;

  @override
  State<_InactivityMonitor> createState() => _InactivityMonitorState();
}

class _InactivityMonitorState extends State<_InactivityMonitor>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.controller.start();
  }

  @override
  void didUpdateWidget(covariant _InactivityMonitor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      oldWidget.controller.dispose();
      widget.controller.start();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(widget.controller.onVisibilityChanged(isVisible: true));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => widget.controller.registerInteraction(),
      onPointerMove: (_) => widget.controller.registerInteraction(),
      child: Focus(
        onKeyEvent: (_, _) {
          widget.controller.registerInteraction();
          return KeyEventResult.ignored;
        },
        child: widget.child,
      ),
    );
  }
}
