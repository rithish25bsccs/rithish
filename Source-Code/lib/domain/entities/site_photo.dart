class SitePhoto {
  const SitePhoto({
    required this.id,
    required this.projectId,
    required this.filePath,
    required this.caption,
    required this.capturedAt,
    this.imageBase64,
    this.createdAt,
  });

  final String id;
  final String projectId;
  final String filePath; // local file path on native; may be empty on web
  final String caption; // description
  final DateTime capturedAt; // report/associated date
  final String? imageBase64; // web fallback / portable local storage
  final DateTime? createdAt;
}