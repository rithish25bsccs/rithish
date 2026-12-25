import '../../domain/entities/site_photo.dart';

class SitePhotoModel {
  const SitePhotoModel({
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
  final String filePath;
  final String caption;
  final String capturedAt;
  final String? imageBase64;
  final String? createdAt;

  factory SitePhotoModel.fromEntity(SitePhoto e) => SitePhotoModel(
        id: e.id,
        projectId: e.projectId,
        filePath: e.filePath,
        caption: e.caption,
        capturedAt: e.capturedAt.toIso8601String(),
        imageBase64: e.imageBase64,
        createdAt: e.createdAt?.toIso8601String(),
      );

  factory SitePhotoModel.fromMap(Map<String, Object?> map) {
    return SitePhotoModel(
      id: map['id'] as String,
      projectId: map['project_id'] as String,
      filePath: (map['file_path'] as String?) ?? '',
      caption: (map['caption'] as String?) ?? '',
      capturedAt: (map['captured_at'] as String?) ?? DateTime.now().toIso8601String(),
      imageBase64: map['image_base64'] as String?,
      createdAt: map['created_at'] as String?,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'project_id': projectId,
        'file_path': filePath,
        'caption': caption,
        'captured_at': capturedAt,
        'image_base64': imageBase64,
        'created_at': createdAt,
      };

  SitePhoto toEntity() => SitePhoto(
        id: id,
        projectId: projectId,
        filePath: filePath,
        caption: caption,
        capturedAt: DateTime.parse(capturedAt),
        imageBase64: imageBase64,
        createdAt: createdAt == null ? null : DateTime.tryParse(createdAt!),
      );
}