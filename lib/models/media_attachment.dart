import 'package:cloud_firestore/cloud_firestore.dart';

/// Метадані завантаженого файлу/зображення, що поєднують хмарне сховище
/// (Supabase Storage) та підколекцію `users/{uid}/media` у Cloud Firestore.
class MediaAttachment {
  final String id;
  final String userId;
  final String fileName;
  final String url;
  final String storagePath;
  final String contentType;
  final int sizeBytes;
  final String category; // 'avatar' або 'reading_attachment'
  final bool isCloudStored;
  final DateTime uploadedAt;

  const MediaAttachment({
    required this.id,
    required this.userId,
    required this.fileName,
    required this.url,
    required this.storagePath,
    required this.contentType,
    required this.sizeBytes,
    required this.category,
    this.isCloudStored = true,
    required this.uploadedAt,
  });

  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes Б';
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} КБ';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(2)} МБ';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'fileName': fileName,
        'url': url,
        'storagePath': storagePath,
        'contentType': contentType,
        'sizeBytes': sizeBytes,
        'category': category,
        'isCloudStored': isCloudStored,
        'uploadedAt': uploadedAt.toIso8601String(),
      };

  factory MediaAttachment.fromJson(Map<String, dynamic> json) {
    final rawDate = json['uploadedAt'];
    DateTime parsedDate;
    if (rawDate is Timestamp) {
      parsedDate = rawDate.toDate();
    } else if (rawDate is String) {
      parsedDate = DateTime.tryParse(rawDate) ?? DateTime.now();
    } else {
      parsedDate = DateTime.now();
    }

    return MediaAttachment(
      id: (json['id'] as String?) ?? '',
      userId: (json['userId'] as String?) ?? 'demo_user',
      fileName: (json['fileName'] as String?) ?? 'file',
      url: (json['url'] as String?) ?? '',
      storagePath: (json['storagePath'] as String?) ?? '',
      contentType: (json['contentType'] as String?) ?? 'application/octet-stream',
      sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
      category: (json['category'] as String?) ?? 'reading_attachment',
      isCloudStored: (json['isCloudStored'] as bool?) ?? true,
      uploadedAt: parsedDate,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'userId': userId,
        'fileName': fileName,
        'url': url,
        'storagePath': storagePath,
        'contentType': contentType,
        'sizeBytes': sizeBytes,
        'category': category,
        'isCloudStored': isCloudStored,
        'uploadedAt': Timestamp.fromDate(uploadedAt),
      };

  static MediaAttachment? fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    if (data == null) return null;
    return MediaAttachment.fromJson({
      ...data,
      'id': doc.id,
    });
  }
}
