import 'dart:typed_data';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/meter_reading.dart';
import '../../models/utility_type.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/readings_repository.dart';
import '../../repositories/storage_repository.dart';
import '../../repositories/user_profile_repository.dart';
import '../../services/analytics_service.dart';

part 'create_reading_event.dart';
part 'create_reading_state.dart';

/// Менеджер стану створення нового показника лічильника (Завдання 7 Лаб. №6).
///
/// Виконує:
/// 1. Бізнес-валідацію (FR7 з ЛР №2: нове значення не менше за попереднє на ранішу дату)
/// 2. Опціональне завантаження фото/квитанції у хмарне сховище Supabase Storage
/// 3. Запис метаданих медіа у підколекцію Firestore `users/{uid}/media`
/// 4. Збереження документа у колекцію `meter_readings` Cloud Firestore
class CreateReadingBloc extends Bloc<CreateReadingEvent, CreateReadingState> {
  final BaseReadingsRepository _readingsRepository;
  final BaseStorageRepository _storageRepository;
  final BaseUserProfileRepository _profileRepository;
  final AuthRepository _authRepository;

  CreateReadingBloc({
    required BaseReadingsRepository readingsRepository,
    required BaseStorageRepository storageRepository,
    required BaseUserProfileRepository profileRepository,
    required AuthRepository authRepository,
  })  : _readingsRepository = readingsRepository,
        _storageRepository = storageRepository,
        _profileRepository = profileRepository,
        _authRepository = authRepository,
        super(CreateReadingInitial()) {
    on<CreateReadingSubmitted>(_onSubmitted);
    on<CreateReadingReset>((_, emit) => emit(CreateReadingInitial()));
  }

  Future<void> _onSubmitted(
    CreateReadingSubmitted event,
    Emitter<CreateReadingState> emit,
  ) async {
    emit(ReadingCreatingState());

    try {
      // Перевірка FR7 (ЛР №2): нове показання для новішої/поточної дати >= попереднього
      final sameTypeReadings = event.existingReadings
          .where((r) => r.type == event.type && !r.date.isAfter(event.date))
          .toList()
        ..sort((a, b) => b.date.compareTo(a.date));

      if (sameTypeReadings.isNotEmpty) {
        final previous = sameTypeReadings.first;
        if (event.value < previous.value) {
          emit(ReadingCreateErrorState(
            'Показник (${event.value}) не може бути меншим за попередній '
            'для «${event.type.displayName}» (${previous.formattedValue} ${event.type.unit} від ${previous.formattedDate}).',
          ));
          return;
        }
      }

      final uid = _authRepository.currentUser?.uid ??
          _authRepository.currentProfile.uid;

      String? attachmentUrl;
      String? attachmentName;
      if (event.attachmentBytes != null &&
          event.attachmentFileName != null &&
          event.attachmentFileName!.isNotEmpty) {
        final uploaded = await _storageRepository.uploadBytes(
          userId: uid,
          category: 'readings',
          fileName: event.attachmentFileName!,
          bytes: event.attachmentBytes!,
          contentType: event.attachmentContentType ?? 'image/jpeg',
        );
        attachmentUrl = uploaded.url;
        attachmentName = uploaded.fileName;
        await _profileRepository.saveMediaMetadata(uid, uploaded);
      }

      final draft = MeterReading(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        userId: uid,
        type: event.type,
        value: event.value,
        date: event.date,
        comment: event.comment,
        attachmentUrl: attachmentUrl,
        attachmentName: attachmentName,
        updatedAt: DateTime.now(),
      );

      final saved = await _readingsRepository.addReading(draft);

      await AnalyticsService.instance.logReadingAdded(
        utilityType: saved.type.name,
        value: saved.value,
      );

      emit(ReadingCreateSuccessState(
        createdReading: saved,
        storedInCloud: _readingsRepository.isCloudSyncActive,
      ));
    } catch (e) {
      emit(ReadingCreateErrorState(
        e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }
}
