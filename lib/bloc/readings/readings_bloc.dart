import 'package:flutter_bloc/flutter_bloc.dart';
import 'dart:developer' as developer;
import '../../models/meter_reading.dart';
import '../../models/utility_type.dart';
import '../../services/preferences_service.dart';
import '../../services/analytics_service.dart';

part 'readings_event.dart';
part 'readings_state.dart';

/// ReadingsBloc — керує списком показників лічильників.
///
/// Відповідає за:
/// - Завантаження показників із SharedPreferences (Вимога 4)
/// - Додавання, оновлення, видалення показників (Вимога 3.4)
/// - Фільтрацію та сортування показників (Вимога 2)
/// - Персистентне збереження змін у SharedPreferences
class ReadingsBloc extends Bloc<ReadingsEvent, ReadingsState> {
  final PreferencesService _prefsService;

  ReadingsBloc({required PreferencesService prefsService})
      : _prefsService = prefsService,
        super(ReadingsInitial()) {
    on<ReadingsLoaded>(_onLoaded);
    on<ReadingAdded>(_onAdded);
    on<ReadingUpdated>(_onUpdated);
    on<ReadingDeleted>(_onDeleted);
    on<ReadingsFilterChanged>(_onFilterChanged);
    on<ReadingsSortChanged>(_onSortChanged);
  }

  /// Обробник: завантаження показників
  Future<void> _onLoaded(
    ReadingsLoaded event,
    Emitter<ReadingsState> emit,
  ) async {
    emit(ReadingsLoading());
    try {
      final readings = _prefsService.loadReadings();
      final sorted = _sortReadings(readings, ReadingsSortBy.dateDesc);
      developer.log('ReadingsBloc: завантажено ${readings.length} показників', name: 'ReadingsBloc');
      emit(ReadingsSuccess(
        allReadings: sorted,
        filteredReadings: sorted,
        filterQuery: '',
        sortBy: ReadingsSortBy.dateDesc,
      ));
    } catch (e) {
      developer.log('ReadingsBloc: помилка завантаження — $e', name: 'ReadingsBloc');
      emit(ReadingsError('Помилка завантаження показників: $e'));
    }
  }

  /// Обробник: додавання нового показника
  Future<void> _onAdded(
    ReadingAdded event,
    Emitter<ReadingsState> emit,
  ) async {
    final current = state;
    if (current is! ReadingsSuccess) return;

    final updated = [event.reading, ...current.allReadings];
    final sorted = _sortReadings(updated, current.sortBy);
    final filtered = _filterReadings(sorted, current.filterQuery, current.sortBy);

    emit(current.copyWith(
      allReadings: sorted,
      filteredReadings: filtered,
    ));

    // Зберігаємо в SharedPreferences
    await _prefsService.saveReadings(sorted);

    // Аналітика
    await AnalyticsService.instance.logReadingAdded(
      utilityType: event.reading.type.name,
      value: event.reading.value,
    );

    developer.log('ReadingsBloc: додано показник ${event.reading.type.displayName}=${event.reading.value}', name: 'ReadingsBloc');
  }

  /// Обробник: оновлення існуючого показника
  Future<void> _onUpdated(
    ReadingUpdated event,
    Emitter<ReadingsState> emit,
  ) async {
    final current = state;
    if (current is! ReadingsSuccess) return;

    final updated = current.allReadings.map((r) {
      return r.id == event.reading.id ? event.reading : r;
    }).toList();
    final sorted = _sortReadings(updated, current.sortBy);
    final filtered = _filterReadings(sorted, current.filterQuery, current.sortBy);

    emit(current.copyWith(
      allReadings: sorted,
      filteredReadings: filtered,
    ));

    await _prefsService.saveReadings(sorted);
    developer.log('ReadingsBloc: оновлено показник id=${event.reading.id}', name: 'ReadingsBloc');
  }

  /// Обробник: видалення показника
  Future<void> _onDeleted(
    ReadingDeleted event,
    Emitter<ReadingsState> emit,
  ) async {
    final current = state;
    if (current is! ReadingsSuccess) return;

    final updated = current.allReadings.where((r) => r.id != event.id).toList();
    final filtered = _filterReadings(updated, current.filterQuery, current.sortBy);

    emit(current.copyWith(
      allReadings: updated,
      filteredReadings: filtered,
    ));

    await _prefsService.saveReadings(updated);
    developer.log('ReadingsBloc: видалено показник id=${event.id}', name: 'ReadingsBloc');
  }

  /// Обробник: зміна фільтру пошуку
  void _onFilterChanged(
    ReadingsFilterChanged event,
    Emitter<ReadingsState> emit,
  ) {
    final current = state;
    if (current is! ReadingsSuccess) return;

    final filtered = _filterReadings(current.allReadings, event.query, current.sortBy);
    emit(current.copyWith(
      filteredReadings: filtered,
      filterQuery: event.query,
    ));
  }

  /// Обробник: зміна сортування
  void _onSortChanged(
    ReadingsSortChanged event,
    Emitter<ReadingsState> emit,
  ) {
    final current = state;
    if (current is! ReadingsSuccess) return;

    final filtered = _filterReadings(current.allReadings, current.filterQuery, event.sortBy);
    emit(current.copyWith(
      filteredReadings: filtered,
      sortBy: event.sortBy,
    ));
  }

  // ==================== ДОПОМІЖНІ МЕТОДИ ====================

  /// Сортування показників за критерієм
  List<MeterReading> _sortReadings(List<MeterReading> readings, ReadingsSortBy sortBy) {
    final list = List<MeterReading>.from(readings);
    switch (sortBy) {
      case ReadingsSortBy.dateDesc:
        list.sort((a, b) => b.date.compareTo(a.date));
      case ReadingsSortBy.dateAsc:
        list.sort((a, b) => a.date.compareTo(b.date));
      default:
        list.sort((a, b) => b.date.compareTo(a.date));
    }
    return list;
  }

  /// Фільтрація показників за рядком пошуку та типом
  List<MeterReading> _filterReadings(
    List<MeterReading> readings,
    String query,
    ReadingsSortBy sortBy,
  ) {
    var list = List<MeterReading>.from(readings);

    // Фільтр за типом (якщо вибрано конкретний тип)
    switch (sortBy) {
      case ReadingsSortBy.typeWater:
        list = list.where((r) => r.type == UtilityType.water).toList();
      case ReadingsSortBy.typeElec:
        list = list.where((r) => r.type == UtilityType.electricity).toList();
      case ReadingsSortBy.typeGas:
        list = list.where((r) => r.type == UtilityType.gas).toList();
      default:
        break;
    }

    // Фільтр за текстовим запитом
    if (query.isNotEmpty) {
      final q = query.toLowerCase();
      list = list.where((r) {
        return r.type.displayName.toLowerCase().contains(q) ||
            r.formattedDate.contains(q) ||
            r.formattedValue.contains(q) ||
            (r.comment?.toLowerCase().contains(q) ?? false);
      }).toList();
    }

    return list;
  }
}
