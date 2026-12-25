import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'state/app_settings_controller.dart';
import 'ui/navigation/app_shell.dart';

/// Root widget for SiteSupervisor.
/// Uses the existing template structure (in-place) and the shared design system.
class SiteSupervisorApp extends StatelessWidget {
  const SiteSupervisorApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsController.instance;
    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) {
        return MaterialApp(
          title: 'SiteSupervisor',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: settings.themeMode,
          home: const AppShell(),
        );
      },
    );
  }
}