import 'package:flutter/material.dart';

/// Main navigation destinations for SiteSupervisor.
enum AppDestination {
  dashboard(
    label: 'Dashboard',
    title: 'Dashboard',
    icon: Icons.dashboard_outlined,
    selectedIcon: Icons.dashboard_rounded,
  ),
  projects(
    label: 'Projects',
    title: 'Projects',
    icon: Icons.apartment_outlined,
    selectedIcon: Icons.apartment_rounded,
  ),
  dailyActivities(
    label: 'Activities',
    title: 'Daily Activities',
    icon: Icons.assignment_outlined,
    selectedIcon: Icons.assignment_rounded,
  ),
  workforce(
    label: 'Workforce',
    title: 'Workforce',
    icon: Icons.groups_outlined,
    selectedIcon: Icons.groups_rounded,
  ),
  materials(
    label: 'Materials',
    title: 'Materials',
    icon: Icons.inventory_2_outlined,
    selectedIcon: Icons.inventory_2_rounded,
  ),
  reports(
    label: 'Reports',
    title: 'Reports',
    icon: Icons.description_outlined,
    selectedIcon: Icons.description_rounded,
  ),
  settings(
    label: 'Settings',
    title: 'Settings',
    icon: Icons.settings_outlined,
    selectedIcon: Icons.settings_rounded,
  );

  const AppDestination({
    required this.label,
    required this.title,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final String title;
  final IconData icon;
  final IconData selectedIcon;
}
