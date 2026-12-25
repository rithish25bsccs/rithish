class BackupException implements Exception {
  BackupException(this.message);
  final String message;

  @override
  String toString() => message;
}

class BackupFileInfo {
  const BackupFileInfo({
    required this.name,
    required this.path,
    this.modified,
  });

  final String name;
  final String path;
  final DateTime? modified;
}
