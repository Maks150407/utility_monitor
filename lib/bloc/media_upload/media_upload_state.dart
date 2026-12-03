part of 'media_upload_cubit.dart';

/// Стан куба завантаження файлів у хмарне сховище (Supabase Storage)
class MediaUploadState {
  final bool isUploading;
  final bool isLoadingHistory;
  final String? uploadingFileName;
  final MediaAttachment? lastUploaded;
  final List<MediaAttachment> history;
  final String? errorMessage;

  const MediaUploadState({
    this.isUploading = false,
    this.isLoadingHistory = false,
    this.uploadingFileName,
    this.lastUploaded,
    this.history = const [],
    this.errorMessage,
  });

  MediaUploadState copyWith({
    bool? isUploading,
    bool? isLoadingHistory,
    String? uploadingFileName,
    MediaAttachment? lastUploaded,
    List<MediaAttachment>? history,
    String? errorMessage,
  }) {
    return MediaUploadState(
      isUploading: isUploading ?? this.isUploading,
      isLoadingHistory: isLoadingHistory ?? this.isLoadingHistory,
      uploadingFileName: uploadingFileName,
      lastUploaded: lastUploaded ?? this.lastUploaded,
      history: history ?? this.history,
      errorMessage: errorMessage,
    );
  }
}
