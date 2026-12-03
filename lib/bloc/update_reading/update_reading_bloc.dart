import 'dart:typed_data';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/meter_reading.dart';
import '../../models/utility_type.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/readings_repository.dart';
import '../../repositories/storage_repository.dart';
import '../../repositories/user_profile_repository.dart';

part 'update_reading_event.dart';
part 'update_reading_state.dart';

/// Менеджер стану редагування існуючого показника лічильника (Завдання 7 Лаб. №6).
class UpdateReadingBloc extends Bloc<UpdateReadingEvent, UpdateReadingState> {
  final BaseReadingsRepository _readingsRepository;
  final BaseStorageRepository _storageRepository;
  final BaseUserProfileRepository _profileRepository;
  final AuthRepository _authRepository;

  UpdateReadingBloc({
    required BaseReadingsRepository readingsRepository,
    required BaseStorageRepository storageRepository,
    required BaseUserProfileRepository profileRepository,
    required AuthRepository authRepository,
  })  : _readingsRepository = readingsRepository,
        _storageRepository = storageRepository,
        _profileRepository = profileRepository,
        _authRepository = authRepository,
        super(UpdateReadingInitial()) {
    on<UpdateReadingSubmitted>(_onSubmitted);
    on<UpdateReadingReset>((_, emit) => emit(UpdateReadingInitial()));
  }

  Future<void> _onSubmitted(
    UpdateReadingSubmitted event,
    Emitter<UpdateReadingState> emit,
  ) async {
    emit(ReadingUpdatingState());

    try {
      final uid = _authRepository.currentUser?.uid ??
          _authRepository.currentProfile.uid;

      String? attachmentUrl = event.originalReading.attachmentUrl;
      String? attachmentName = event.originalReading.attachmentName;

      if (event.newAttachmentBytes != null &&
          event.newAttachmentFileName != null &&
          event.newAttachmentFileName!.isNotEmpty) {
        final uploaded = await _storageRepository.uploadBytes(
          userId: uid,
          category: 'readings',
          fileName: event.newAttachmentFileName!,
          bytes: event.newAttachmentBytes!,
          contentType: event.newAttachmentContentType ?? 'image/jpeg',
        );
        attachmentUrl = uploaded.url;
        attachmentName = uploaded.fileName;
        await _profileRepository.saveMediaMetadata(uid, uploaded);
      }

      final updated = event.originalReading.copyWith(
        userId: uid,
        type: event.type,
        value: event.value,
        date: event.date,
        comment: event.comment,
        attachmentUrl: attachmentUrl,
        attachmentName: attachmentName,
        updatedAt: DateTime.now(),
      );

      await _readingsRepository.updateReading(updated);

      emit(ReadingUpdateSuccessState(
        updatedReading: updated,
        storedInCloud: _readingsRepository.isCloudSyncActive,
      ));
    } catch (e) {
      emit(ReadingUpdateErrorState(
        e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }
}
