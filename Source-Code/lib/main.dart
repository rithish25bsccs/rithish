import 'package:flutter/material.dart';

import 'app.dart';
import 'state/app_settings_controller.dart';
import 'state/app_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Load local settings first so theme/date preferences apply on startup.
  try {
    await AppSettingsController.instance.load();
  } catch (_) {}
  // Initialize local store (SQLite-backed project persistence when available).
  try {
    await AppStore.instance.initialize();
  } catch (_) {
    // App can still start; screens will show load/error states as needed.
  }
  runApp(const SiteSupervisorApp());
}