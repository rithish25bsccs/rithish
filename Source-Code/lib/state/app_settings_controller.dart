import 'dart:convert';

import 'package:flutter/material.dart';

import 'settings_storage_stub.dart'
    if (dart.library.io) 'settings_storage_io.dart';

enum AppDateFormatPreference {
  ymd('YYYY-MM-DD', 'yyyy-MM-dd'),
  dmy('DD/MM/YYYY', 'dd/MM/yyyy'),
  mdy('MM/DD/YYYY', 'MM/dd/yyyy'),
  dMonY('DD Mon YYYY', 'dd MMM yyyy');

  const AppDateFormatPreference(this.label, this.pattern);
  final String label;
  final String pattern;

  static AppDateFormatPreference fromName(String? value) {
    for (final v in AppDateFormatPreference.values) {
      if (v.name == value) return v;
    }
    return AppDateFormatPreference.ymd;
  }
}

class AppSettingsController extends ChangeNotifier {
  AppSettingsController._();
  static final AppSettingsController instance = AppSettingsController._();

  static const _fileName = 'app_settings.json';
  static const _currentVersion = 1;

  ThemeMode _themeMode = ThemeMode.system;
  AppDateFormatPreference _dateFormat = AppDateFormatPreference.ymd;
  bool _compactNavigation = false;
  bool _showProjectCodes = true;
  bool _confirmBeforeRestore = true;
  bool _loaded = false;

  ThemeMode get themeMode => _themeMode;
  AppDateFormatPreference get dateFormat => _dateFormat;
  bool get compactNavigation => _compactNavigation;
  bool get showProjectCodes => _showProjectCodes;
  bool get confirmBeforeRestore => _confirmBeforeRestore;
  bool get loaded => _loaded;

  Future<void> load() async {
    try {
      final raw = await readSettingsJson(_fileName);
      if (raw != null && raw.isNotEmpty) {
        final map = jsonDecode(raw);
        if (map is Map) {
          _themeMode = _themeModeFromName(map['themeMode'] as String?);
          _dateFormat = AppDateFormatPreference.fromName(map['dateFormat'] as String?);
          _compactNavigation = map['compactNavigation'] == true;
          _showProjectCodes = map['showProjectCodes'] is bool ? map['showProjectCodes'] as bool : true;
          _confirmBeforeRestore = map['confirmBeforeRestore'] is bool ? map['confirmBeforeRestore'] as bool : true;
        }
      }
    } catch (_) {
      // Keep defaults if settings are missing/corrupt.
    } finally {
      _loaded = true;
      notifyListeners();
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    await _save();
  }

  Future<void> setDateFormat(AppDateFormatPreference value) async {
    if (_dateFormat == value) return;
    _dateFormat = value;
    notifyListeners();
    await _save();
  }

  Future<void> setCompactNavigation(bool value) async {
    if (_compactNavigation == value) return;
    _compactNavigation = value;
    notifyListeners();
    await _save();
  }

  Future<void> setShowProjectCodes(bool value) async {
    if (_showProjectCodes == value) return;
    _showProjectCodes = value;
    notifyListeners();
    await _save();
  }

  Future<void> setConfirmBeforeRestore(bool value) async {
    if (_confirmBeforeRestore == value) return;
    _confirmBeforeRestore = value;
    notifyListeners();
    await _save();
  }

  String formatDate(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final yyyy = d.year.toString().padLeft(4, '0');
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    final mon = months[d.month - 1];
    switch (_dateFormat) {
      case AppDateFormatPreference.ymd:
        return '$yyyy-$mm-$dd';
      case AppDateFormatPreference.dmy:
        return '$dd/$mm/$yyyy';
      case AppDateFormatPreference.mdy:
        return '$mm/$dd/$yyyy';
      case AppDateFormatPreference.dMonY:
        return '$dd $mon $yyyy';
    }
  }

  String formatDateTime(DateTime dt) {
    final local = dt.toLocal();
    final date = formatDate(local);
    final hh = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '$date $hh:$min';
  }

  Future<void> _save() async {
    final map = <String, Object?>{
      'version': _currentVersion,
      'themeMode': _themeMode.name,
      'dateFormat': _dateFormat.name,
      'compactNavigation': _compactNavigation,
      'showProjectCodes': _showProjectCodes,
      'confirmBeforeRestore': _confirmBeforeRestore,
      'updatedAt': DateTime.now().toIso8601String(),
    };
    await writeSettingsJson(_fileName, const JsonEncoder.withIndent('  ').convert(map));
  }

  static ThemeMode _themeModeFromName(String? name) {
    switch (name) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
      default:
        return ThemeMode.system;
    }
  }
}