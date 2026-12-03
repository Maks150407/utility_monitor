import 'dart:developer' as developer;
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/currency_rate.dart';
import '../../models/meter_reading.dart';
import '../../models/utility_tariff.dart';
import '../../models/utility_type.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/external_rates_repository.dart';
import '../../repositories/readings_repository.dart';
import '../../repositories/tariffs_repository.dart';
import '../../services/analytics_service.dart';

part 'readings_event.dart';
part 'readings_state.dart';

/// ReadingsBloc — керує списком показників лічильників, тарифами та курсами валют.
///
/// Працює через репозиторії:
/// - [BaseReadingsRepository] (Cloud Firestore `meter_readings` + локальний кеш)
/// - [BaseTariffsRepository] (Cloud Firestore `tariffs`)
/// - [BaseExternalRatesRepository] (Зовнішній REST API НБУ через Dio)
class ReadingsBloc extends Bloc<ReadingsEvent, ReadingsState> {
  final BaseReadingsRepository _readingsRepository;
  final BaseTariffsRepository _tariffsRepository;
  final BaseExternalRatesRepository _ratesRepository;
  final AuthRepository _authRepository;

  ReadingsBloc({
    required BaseReadingsRepository readingsRepository,
    required BaseTariffsRepository tariffsRepository,
    required BaseExternalRatesRepository ratesRepository,
    required AuthRepository authRepository,
  })  : _readingsRepository = readingsRepository,
        _tariffsRepository = tariffsRepository,
        _ratesRepository = ratesRepository,
        _authRepository = authRepository,
        super(ReadingsInitial()) {
    on<ReadingsLoaded>(_onLoaded);
    on<ReadingAdded>(_onAdded);
    on<ReadingUpdated>(_onUpdated);
    on<ReadingDeleted>(_onDeleted);
    on<ReadingsFilterChanged>(_onFilterChanged);
    on<ReadingsSortChanged>(_onSortChanged);
    on<ReadingsRatesRefreshed>(_onRatesRefreshed);
  }

  Future<void> _onLoaded(
    ReadingsLoaded event,
    Emitter<ReadingsState> emit,
  ) async {
    emit(ReadingsLoading());
    try {
      final uid = _authRepository.currentUser?.uid ??
          _authRepository.currentProfile.uid;

      final results = await Future.wait([
        _readingsRepository.getReadings(uid),
        _tariffsRepository.getTariffs(),
        _ratesRepository.getLatestRates(),
      ]);

      final readings = results[0] as List<MeterReading>;
      final tariffs = results[1] as List<UtilityTariff>;
      final rates = results[2] as List<CurrencyRate>;
      final sorted = _sortReadings(readings, ReadingsSortBy.dateDesc);

      developer.log(
        'ReadingsBloc: завантажено ${readings.length} показників (cloud=${_readingsRepository.isCloudSyncActive})',
        name: 'ReadingsBloc',
      );

      emit(ReadingsSuccess(
        allReadings: sorted,
        filteredReadings: sorted,
        tariffs: tariffs,
        currencyRates: rates,
        isCloudSyncActive: _readingsRepository.isCloudSyncActive,
        filterQuery: '',
        sortBy: ReadingsSortBy.dateDesc,
      ));
    } catch (e) {
      developer.log('ReadingsBloc: помилка завантаження — $e',
          name: 'ReadingsBloc');
      emit(ReadingsError('Помилка завантаження показників: $e'));
    }
  }

  Future<void> _onAdded(
    ReadingAdded event,
    Emitter<ReadingsState> emit,
  ) async {
    final current = state;
    if (current is! ReadingsSuccess) return;

    MeterReading saved = event.reading;
    if (event.persist) {
      saved = await _readingsRepository.addReading(event.reading);
      await AnalyticsService.instance.logReadingAdded(
        utilityType: saved.type.name,
        value: saved.value,
      );
    }

    final updated = [saved, ...current.allReadings.where((r) => r.id != saved.id)];
    final sorted = _sortReadings(updated, current.sortBy);
    final filtered =
        _filterReadings(sorted, current.filterQuery, current.sortBy);

    emit(current.copyWith(
      allReadings: sorted,
      filteredReadings: filtered,
      isCloudSyncActive: _readingsRepository.isCloudSyncActive,
    ));
  }

  Future<void> _onUpdated(
    ReadingUpdated event,
    Emitter<ReadingsState> emit,
  ) async {
    final current = state;
    if (current is! ReadingsSuccess) return;

    if (event.persist) {
      await _readingsRepository.updateReading(event.reading);
    }

    final updated = current.allReadings
        .map((r) => r.id == event.reading.id ? event.reading : r)
        .toList();
    final sorted = _sortReadings(updated, current.sortBy);
    final filtered =
        _filterReadings(sorted, current.filterQuery, current.sortBy);

    emit(current.copyWith(
      allReadings: sorted,
      filteredReadings: filtered,
      isCloudSyncActive: _readingsRepository.isCloudSyncActive,
    ));
  }

  Future<void> _onDeleted(
    ReadingDeleted event,
    Emitter<ReadingsState> emit,
  ) async {
    final current = state;
    if (current is! ReadingsSuccess) return;

    try {
      await _readingsRepository.deleteReading(event.id);
      await AnalyticsService.instance.logReadingDeleted(id: event.id);

      final updated =
          current.allReadings.where((r) => r.id != event.id).toList();
      final filtered =
          _filterReadings(updated, current.filterQuery, current.sortBy);

      emit(current.copyWith(
        allReadings: updated,
        filteredReadings: filtered,
      ));
    } catch (e) {
      emit(ReadingsError('Не вдалося видалити показник: $e'));
    }
  }

  void _onFilterChanged(
    ReadingsFilterChanged event,
    Emitter<ReadingsState> emit,
  ) {
    final current = state;
    if (current is! ReadingsSuccess) return;

    final filtered =
        _filterReadings(current.allReadings, event.query, current.sortBy);
    emit(current.copyWith(
      filteredReadings: filtered,
      filterQuery: event.query,
    ));
  }

  void _onSortChanged(
    ReadingsSortChanged event,
    Emitter<ReadingsState> emit,
  ) {
    final current = state;
    if (current is! ReadingsSuccess) return;

    final sorted = _sortReadings(current.allReadings, event.sortBy);
    final filtered =
        _filterReadings(sorted, current.filterQuery, event.sortBy);
    emit(current.copyWith(
      allReadings: sorted,
      filteredReadings: filtered,
      sortBy: event.sortBy,
    ));
  }

  Future<void> _onRatesRefreshed(
    ReadingsRatesRefreshed event,
    Emitter<ReadingsState> emit,
  ) async {
    final current = state;
    if (current is! ReadingsSuccess) return;

    final rates = await _ratesRepository.getLatestRates();
    emit(current.copyWith(currencyRates: rates));
  }

  List<MeterReading> _sortReadings(
    List<MeterReading> readings,
    ReadingsSortBy sortBy,
  ) {
    final list = List<MeterReading>.from(readings);
    if (sortBy == ReadingsSortBy.dateAsc) {
      list.sort((a, b) => a.date.compareTo(b.date));
    } else {
      list.sort((a, b) => b.date.compareTo(a.date));
    }
    return list;
  }

  List<MeterReading> _filterReadings(
    List<MeterReading> readings,
    String query,
    ReadingsSortBy sortBy,
  ) {
    var list = List<MeterReading>.from(readings);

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
