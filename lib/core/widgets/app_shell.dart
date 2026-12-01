import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/reminders/warranty_reminders.dart';
import '../../features/settings/view_models/settings_cubit.dart';
import '../../l10n/app_localizations.dart';
import 'brand_logo.dart';

class AppShell extends StatelessWidget {
  const AppShell({required this.child, super.key});

  final Widget child;

  int _selectedIndex(String location) {
    if (location.startsWith('/search')) return 1;
    if (location.startsWith('/settings')) return 2;
    return 0;
  }

  void _onDestinationSelected(BuildContext context, int index) {
    switch (index) {
      case 1:
        context.go('/search');
      case 2:
        context.go('/settings');
      default:
        context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final location = GoRouterState.of(context).uri.path;
    // Back on the search/settings tabs returns home before leaving the app.
    return PopScope(
      canPop: location == '/',
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go('/');
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const BrandLogo(compact: true),
          actions: [
            ValueListenableBuilder<List<WarrantyAlert>>(
              valueListenable: context.read<WarrantyAlerts>().alerts,
              builder: (context, alerts, _) => IconButton(
                onPressed: () => _showNotifications(context),
                tooltip: l10n.notifications,
                icon: Badge(
                  isLabelVisible: alerts.isNotEmpty,
                  label: Text('${alerts.length}'),
                  child: Icon(
                    alerts.isEmpty
                        ? Icons.notifications_none_rounded
                        : Icons.notifications_active_rounded,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: child,
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedIndex(location),
          onDestinationSelected: (index) =>
              _onDestinationSelected(context, index),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home_rounded),
              label: l10n.home,
            ),
            NavigationDestination(
              icon: const Icon(Icons.search_rounded),
              selectedIcon: const Icon(Icons.search_rounded),
              label: l10n.search,
            ),
            NavigationDestination(
              icon: const Icon(Icons.tune_rounded),
              selectedIcon: const Icon(Icons.tune_rounded),
              label: l10n.settings,
            ),
          ],
        ),
      ),
    );
  }

  void _showNotifications(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final alerts = context.read<WarrantyAlerts>().alerts.value;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.notifications,
                        style: theme.textTheme.headlineSmall,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(sheetContext),
                      tooltip: l10n.cancel,
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (alerts.isEmpty) ...[
                  Center(
                    child: Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.notifications_none_rounded,
                        size: 32,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.noNotifications,
                    style: theme.textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.notificationsBody(
                      context.read<SettingsCubit>().state.settings.reminderDays,
                    ),
                    style: theme.textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                ] else
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final alert in alerts)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              alert.expired
                                  ? Icons.event_busy_rounded
                                  : Icons.schedule_rounded,
                              color: alert.expired
                                  ? theme.colorScheme.error
                                  : theme.colorScheme.primary,
                            ),
                            title: Text(
                              alert.invoice.merchant?.trim().isNotEmpty == true
                                  ? alert.invoice.merchant!.trim()
                                  : '—',
                            ),
                            subtitle: Text(
                              l10n.warrantyAlertStatus(alert.daysLeft),
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () {
                              Navigator.pop(sheetContext);
                              context.push('/details/${alert.invoice.id}');
                            },
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
