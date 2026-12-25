import 'package:flutter/material.dart';

import '../../core/core.dart';
import '../screens/daily_activities/daily_activities_screen.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/materials/materials_screen.dart';
import '../screens/projects/projects_screen.dart';
import '../screens/reports/reports_screen.dart';
import '../screens/search/global_search_screen.dart';
import '../screens/notifications/notifications_screen.dart';
import '../../state/app_store.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/workforce/workforce_screen.dart';
import 'app_destinations.dart';

/// Responsive main shell for SiteSupervisor.
/// - Compact screens: bottom navigation.
/// - Medium/expanded screens: navigation rail (sidebar-style rail).
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  static const List<Widget> _screens = <Widget>[
    DashboardScreen(),
    ProjectsScreen(),
    DailyActivitiesScreen(),
    WorkforceScreen(),
    MaterialsScreen(),
    ReportsScreen(),
    SettingsScreen(),
  ];

  void _onDestinationSelected(int index) {
    setState(() => _selectedIndex = index);
  }

  void _openSearch() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GlobalSearchScreen()));
  }

  void _openNotifications() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationsScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final destination = AppDestination.values[_selectedIndex];
    final isCompact = ResponsiveLayout.isCompact(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(destination.title),
        actions: [
          IconButton(
            tooltip: 'Search',
            onPressed: _openSearch,
            icon: const Icon(Icons.search),
          ),
          AnimatedBuilder(
            animation: AppStore.instance,
            builder: (context, _) {
              final count = AppStore.instance.unreadNotificationCount;
              return IconButton(
                tooltip: 'Notifications',
                onPressed: _openNotifications,
                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Icon(Icons.notifications_outlined),
                    if (count > 0)
                      Positioned(
                        right: -2,
                        top: -2,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                          constraints: const BoxConstraints(minWidth: 16),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.error,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            count > 99 ? '99+' : '$count',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onError,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.md),
            child: Center(
              child: Text(
                'SiteSupervisor',
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Row(
          children: [
            if (!isCompact) _buildRail(context),
            Expanded(
              child: ResponsiveContent(
                padding: ResponsiveLayout.pagePadding(context),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeOut,
                  child: KeyedSubtree(
                    key: ValueKey<int>(_selectedIndex),
                    child: _screens[_selectedIndex],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: isCompact ? _buildBottomNavigation(context) : null,
    );
  }

  Widget _buildRail(BuildContext context) {
    final theme = Theme.of(context);
    final extended = ResponsiveLayout.isExpanded(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          right: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: NavigationRail(
        extended: extended,
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onDestinationSelected,
        minExtendedWidth: 220,
        labelType: extended ? NavigationRailLabelType.none : NavigationRailLabelType.all,
        leading: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Icon(
            Icons.construction_rounded,
            color: theme.colorScheme.primary,
            size: 28,
          ),
        ),
        destinations: [
          for (final d in AppDestination.values)
            NavigationRailDestination(
              icon: Icon(d.icon),
              selectedIcon: Icon(d.selectedIcon),
              label: Text(d.label),
            ),
        ],
      ),
    );
  }

  Widget _buildBottomNavigation(BuildContext context) {
    return NavigationBar(
      selectedIndex: _selectedIndex,
      onDestinationSelected: _onDestinationSelected,
      destinations: [
        for (final d in AppDestination.values)
          NavigationDestination(
            icon: Icon(d.icon),
            selectedIcon: Icon(d.selectedIcon),
            label: d.label,
          ),
      ],
    );
  }
}
