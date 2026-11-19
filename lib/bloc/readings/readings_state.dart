part of 'readings_bloc.dart';

/// Базовий клас для всіх станів списку показників
abstract class ReadingsState {}

/// Початковий стан — дані ще не завантажені
class ReadingsInitial extends ReadingsState {}

/// Стан завантаження даних
class ReadingsLoading extends ReadingsState {}

/// Стан: дані успішно завантажені
class ReadingsSuccess extends ReadingsState {
  final List<MeterReading> allReadings;        // всі показники
  final List<MeterReading> filteredReadings;   // відфільтровані
  final String filterQuery;                    // поточний рядок пошуку
  final ReadingsSortBy sortBy;                 // поточне сортування

  ReadingsSuccess({
    required this.allReadings,
    required this.filteredReadings,
    required this.filterQuery,
    required this.sortBy,
  });

  /// Загальна кількість показників
  int get totalCount => allReadings.length;

  /// Копія стану зі зміненими полями
  ReadingsSuccess copyWith({
    List<MeterReading>? allReadings,
    List<MeterReading>? filteredReadings,
    String? filterQuery,
    ReadingsSortBy? sortBy,
  }) {
    return ReadingsSuccess(
      allReadings: allReadings ?? this.allReadings,
      filteredReadings: filteredReadings ?? this.filteredReadings,
      filterQuery: filterQuery ?? this.filterQuery,
      sortBy: sortBy ?? this.sortBy,
    );
  }
}

/// Стан: помилка завантаження даних
class ReadingsError extends ReadingsState {
  final String message;
  ReadingsError(this.message);
}
