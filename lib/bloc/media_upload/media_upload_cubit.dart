import 'dart:typed_data';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/media_attachment.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/storage_repository.dart';
import '../../repositories/user_profile_repository.dart';

part 'media_upload_state.dart';

/// MediaUploadCubit — керує завантаженням файлів у хмарне сховище (Supabase Storage)
/// та збереженням метаданих у підколекції Firestore `users/{uid}/media`.
class MediaUploadCubit extends Cubit<MediaUploadState> {
  final BaseStorageRepository _storageRepository;
  final BaseUserProfileRepository _profileRepository;
  final AuthRepository _authRepository;

  MediaUploadCubit({
    required BaseStorageRepository storageRepository,
    required BaseUserProfileRepository profileRepository,
    required AuthRepository authRepository,
  })  : _storageRepository = storageRepository,
        _profileRepository = profileRepository,
        _authRepository = authRepository,
        super(const MediaUploadState());

  Future<void> loadHistory() async {
    emit(state.copyWith(isLoadingHistory: true, errorMessage: null));
    try {
      final uid = _authRepository.currentUser?.uid ??
          _authRepository.currentProfile.uid;
      final items = await _profileRepository.getMediaHistory(uid);
      emit(state.copyWith(
        isLoadingHistory: false,
        history: items,
      ));
    } catch (e) {
      emit(state.copyWith(
        isLoadingHistory: false,
        errorMessage: 'Не вдалося завантажити історію медіа: $e',
      ));
    }
  }

  Future<MediaAttachment?> uploadFile({
    required String category,
    required String fileName,
    required Uint8List bytes,
    required String contentType,
  }) async {
    emit(state.copyWith(
      isUploading: true,
      uploadingFileName: fileName,
      errorMessage: null,
    ));

    try {
      final uid = _authRepository.currentUser?.uid ??
          _authRepository.currentProfile.uid;

      final attachment = await _storageRepository.uploadBytes(
        userId: uid,
        category: category,
        fileName: fileName,
        bytes: bytes,
        contentType: contentType,
      );

      await _profileRepository.saveMediaMetadata(uid, attachment);

      final updatedHistory = [attachment, ...state.history];
      emit(state.copyWith(
        isUploading: false,
        lastUploaded: attachment,
        history: updatedHistory,
        errorMessage: null,
      ));
      return attachment;
    } catch (e) {
      emit(state.copyWith(
        isUploading: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      ));
      return null;
    }
  }
}
