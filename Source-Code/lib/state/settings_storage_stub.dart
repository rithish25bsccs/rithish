String? _memorySettings;

Future<String?> readSettingsJson(String fileName) async => _memorySettings;

Future<void> writeSettingsJson(String fileName, String content) async {
  _memorySettings = content;
}
