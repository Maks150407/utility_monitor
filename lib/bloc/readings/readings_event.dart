part of 'readings_bloc.dart';

/// Базовий клас для всіх подій управління показниками лічильників
abstract class ReadingsEvent {}

/// Подія: завантажити показники (з SharedPreferences або mock-даних)
class ReadingsLoaded extends ReadingsEvent {}

/// Подія: додати новий показник
class ReadingAdded extends ReadingsEvent {
  final MeterReading reading;
  ReadingAdded(this.reading);
}

/// Подія: оновити існуючий показник
class ReadingUpdated extends ReadingsEvent {
  final MeterReading reading;
  ReadingUpdated(this.reading);
}

/// Подія: видалити показник за ID
class ReadingDeleted extends ReadingsEvent {
  final String id;
  ReadingDeleted(this.id);
}

/// Подія: зміна фільтру пошуку
class ReadingsFilterChanged extends ReadingsEvent {
  final String query;
  ReadingsFilterChanged(this.query);
}

/// Подія: зміна сортування (тип, дата)
class ReadingsSortChanged extends ReadingsEvent {
  final ReadingsSortBy sortBy;
  ReadingsSortChanged(this.sortBy);
}

/// Критерії сортування показників
enum ReadingsSortBy {
  dateDesc,   // Новіші спочатку (за замовчуванням)
  dateAsc,    // Старіші спочатку
  typeWater,  // Тільки вода
  typeElec,   // Тільки електрика
  typeGas,    // Тільки газ
}
