part of 'create_reading_bloc.dart';

/// Базовий стан створення показника
abstract class CreateReadingState {}

/// Початковий стан форми
class CreateReadingInitial extends CreateReadingState {}

/// Стан процесу створення (завантаження файлу + запис у Firestore)
class ReadingCreatingState extends CreateReadingState {}

/// Стан помилки створення показника
class ReadingCreateErrorState extends CreateReadingState {
  final String message;
  ReadingCreateErrorState(this.message);
}

/// Стан успішного створення показника
class ReadingCreateSuccessState extends CreateReadingState {
  final MeterReading createdReading;
  final bool storedInCloud;

  ReadingCreateSuccessState({
    required this.createdReading,
    required this.storedInCloud,
  });
}
