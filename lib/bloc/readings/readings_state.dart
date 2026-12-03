part of 'readings_bloc.dart';

/// Базовий клас для всіх станів списку показників
abstract class ReadingsState {}

/// Початковий стан — дані ще не завантажені
class ReadingsInitial extends ReadingsState {}

/// Стан завантаження даних
class ReadingsLoading extends ReadingsState {}

/// Стан: дані успішно завантажені
class ReadingsSuccess extends ReadingsState {
  final List<MeterReading> allReadings;
  final List<MeterReading> filteredReadings;
  final List<UtilityTariff> tariffs;
  final List<CurrencyRate> currencyRates;
  final bool isCloudSyncActive;
  final String filterQuery;
  final ReadingsSortBy sortBy;

  ReadingsSuccess({
    required this.allReadings,
    required this.filteredReadings,
    this.tariffs = const [],
    this.currencyRates = const [],
    this.isCloudSyncActive = false,
    required this.filterQuery,
    required this.sortBy,
  });

  int get totalCount => allReadings.length;

  /// Отримати тариф для типу послуги з колекції `tariffs`
  double tariffFor(UtilityType type) {
    for (final t in tariffs) {
      if (t.type == type) return t.pricePerUnit;
    }
    return type.defaultTariff;
  }

  /// Обчислити споживання за останній розрахунковий період (різниця двох останніх показників)
  double consumptionFor(UtilityType type) {
    final byType = allReadings.where((r) => r.type == type).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    if (byType.length >= 2) {
      final diff = byType[0].value - byType[1].value;
      return diff >= 0 ? diff : 0.0;
    }
    return 0.0;
  }

  /// Вартість послуги за останній період (споживання * тариф)
  double costFor(UtilityType type) => consumptionFor(type) * tariffFor(type);

  /// Загальна сума комунальних витрат за місяць
  double get totalMonthlyCost =>
      costFor(UtilityType.water) +
      costFor(UtilityType.electricity) +
      costFor(UtilityType.gas);

  CurrencyRate? rateFor(String code) {
    for (final r in currencyRates) {
      if (r.cc.toUpperCase() == code.toUpperCase()) return r;
    }
    return null;
  }

  ReadingsSuccess copyWith({
    List<MeterReading>? allReadings,
    List<MeterReading>? filteredReadings,
    List<UtilityTariff>? tariffs,
    List<CurrencyRate>? currencyRates,
    bool? isCloudSyncActive,
    String? filterQuery,
    ReadingsSortBy? sortBy,
  }) {
    return ReadingsSuccess(
      allReadings: allReadings ?? this.allReadings,
      filteredReadings: filteredReadings ?? this.filteredReadings,
      tariffs: tariffs ?? this.tariffs,
      currencyRates: currencyRates ?? this.currencyRates,
      isCloudSyncActive: isCloudSyncActive ?? this.isCloudSyncActive,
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
