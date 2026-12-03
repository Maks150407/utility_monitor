part of 'readings_bloc.dart';

/// Базовий клас для всіх подій управління показниками лічильників
abstract class ReadingsEvent {}

/// Подія: завантажити показники, тарифи та курси валют (Firestore + REST API)
class ReadingsLoaded extends ReadingsEvent {}

/// Подія: синхронізувати щойно доданий показник у стані списку
class ReadingAdded extends ReadingsEvent {
  final MeterReading reading;
  final bool persist;
  ReadingAdded(this.reading, {this.persist = true});
}

/// Подія: синхронізувати оновлений показник у стані списку
class ReadingUpdated extends ReadingsEvent {
  final MeterReading reading;
  final bool persist;
  ReadingUpdated(this.reading, {this.persist = true});
}

/// Подія: видалити показник за ID з Firestore та локального кешу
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

/// Подія: оновити курси валют НБУ
class ReadingsRatesRefreshed extends ReadingsEvent {}

/// Критерії сортування показників
enum ReadingsSortBy {
  dateDesc,   // Новіші спочатку (за замовчуванням)
  dateAsc,    // Старіші спочатку
  typeWater,  // Тільки вода
  typeElec,   // Тільки електрика
  typeGas,    // Тільки газ
}
