part of 'update_reading_bloc.dart';

/// Базовий стан редагування показника
abstract class UpdateReadingState {}

/// Початковий стан форми редагування
class UpdateReadingInitial extends UpdateReadingState {}

/// Стан процесу оновлення (збереження змін у Firestore)
class ReadingUpdatingState extends UpdateReadingState {}

/// Стан помилки оновлення показника
class ReadingUpdateErrorState extends UpdateReadingState {
  final String message;
  ReadingUpdateErrorState(this.message);
}

/// Стан успішного оновлення показника
class ReadingUpdateSuccessState extends UpdateReadingState {
  final MeterReading updatedReading;
  final bool storedInCloud;

  ReadingUpdateSuccessState({
    required this.updatedReading,
    required this.storedInCloud,
  });
}
