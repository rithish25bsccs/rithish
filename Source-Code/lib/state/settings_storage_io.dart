import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Future<File> _settingsFile(String fileName) async {
  final dir = await getApplicationDocumentsDirectory();
  return File(p.join(dir.path, fileName));
}

Future<String?> readSettingsJson(String fileName) async {
  final file = await _settingsFile(fileName);
  if (!await file.exists()) return null;
  return file.readAsString();
}

Future<void> writeSettingsJson(String fileName, String content) async {
  final file = await _settingsFile(fileName);
  await file.writeAsString(content);
}
