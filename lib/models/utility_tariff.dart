import 'package:cloud_firestore/cloud_firestore.dart';
import 'utility_type.dart';

/// Модель тарифу на комунальну послугу (колекція `tariffs` у Cloud Firestore).
class UtilityTariff {
  final String id;
  final UtilityType type;
  final double pricePerUnit;
  final String currency;
  final DateTime effectiveFrom;
  final String source;

  const UtilityTariff({
    required this.id,
    required this.type,
    required this.pricePerUnit,
    this.currency = 'UAH',
    required this.effectiveFrom,
    this.source = 'НКРЕКП / Регіональний тариф',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'displayName': type.displayName,
        'unit': type.unit,
        'pricePerUnit': pricePerUnit,
        'currency': currency,
        'effectiveFrom': effectiveFrom.toIso8601String(),
        'source': source,
      };

  static UtilityTariff? fromJson(Map<String, dynamic> json) {
    final typeStr = json['type'] as String?;
    final typeIndex = UtilityType.values.indexWhere((t) => t.name == typeStr);
    if (typeIndex == -1) return null;

    final rawDate = json['effectiveFrom'];
    DateTime parsedDate;
    if (rawDate is Timestamp) {
      parsedDate = rawDate.toDate();
    } else if (rawDate is String) {
      parsedDate = DateTime.tryParse(rawDate) ?? DateTime(2026, 1, 1);
    } else {
      parsedDate = DateTime(2026, 1, 1);
    }

    return UtilityTariff(
      id: (json['id'] as String?) ?? UtilityType.values[typeIndex].name,
      type: UtilityType.values[typeIndex],
      pricePerUnit: (json['pricePerUnit'] as num?)?.toDouble() ??
          UtilityType.values[typeIndex].defaultTariff,
      currency: (json['currency'] as String?) ?? 'UAH',
      effectiveFrom: parsedDate,
      source: (json['source'] as String?) ?? 'НКРЕКП / Регіональний тариф',
    );
  }

  Map<String, dynamic> toFirestore() => {
        'type': type.name,
        'displayName': type.displayName,
        'unit': type.unit,
        'pricePerUnit': pricePerUnit,
        'currency': currency,
        'effectiveFrom': Timestamp.fromDate(effectiveFrom),
        'source': source,
        'updatedAt': Timestamp.now(),
      };

  static UtilityTariff? fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    if (data == null) return null;
    return fromJson({
      ...data,
      'id': doc.id,
    });
  }

  static List<UtilityTariff> get defaultTariffs => [
        UtilityTariff(
          id: 'water',
          type: UtilityType.water,
          pricePerUnit: 30.38,
          effectiveFrom: DateTime(2026, 1, 1),
          source: 'Львівводоканал (холодна вода + водовідведення)',
        ),
        UtilityTariff(
          id: 'electricity',
          type: UtilityType.electricity,
          pricePerUnit: 4.32,
          effectiveFrom: DateTime(2026, 1, 1),
          source: 'Постанова КМУ (фіксований тариф для населення)',
        ),
        UtilityTariff(
          id: 'gas',
          type: UtilityType.gas,
          pricePerUnit: 7.96,
          effectiveFrom: DateTime(2026, 1, 1),
          source: 'ГК «Нафтогаз України» (тарифний план «Фіксований»)',
        ),
      ];
}
