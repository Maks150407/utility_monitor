import 'package:cloud_firestore/cloud_firestore.dart';
import 'utility_type.dart';

/// Модель показника лічильника для локального кешу (JSON) та Cloud Firestore.
class MeterReading {
  final String id;
  final String userId;
  final UtilityType type;
  final double value;
  final DateTime date;
  final String? comment;
  final String? attachmentUrl;
  final String? attachmentName;
  final DateTime? updatedAt;

  const MeterReading({
    required this.id,
    this.userId = 'demo_user',
    required this.type,
    required this.value,
    required this.date,
    this.comment,
    this.attachmentUrl,
    this.attachmentName,
    this.updatedAt,
  });

  MeterReading copyWith({
    String? id,
    String? userId,
    UtilityType? type,
    double? value,
    DateTime? date,
    String? comment,
    String? attachmentUrl,
    String? attachmentName,
    DateTime? updatedAt,
  }) {
    return MeterReading(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      value: value ?? this.value,
      date: date ?? this.date,
      comment: comment ?? this.comment,
      attachmentUrl: attachmentUrl ?? this.attachmentUrl,
      attachmentName: attachmentName ?? this.attachmentName,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  String get formattedValue {
    if (value == value.roundToDouble()) {
      final intVal = value.toInt();
      final str = intVal.toString();
      if (str.length > 3) {
        return '${str.substring(0, str.length - 3)} ${str.substring(str.length - 3)}';
      }
      return str;
    }
    return value.toStringAsFixed(1);
  }

  String get formattedDate {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();
    return '$day.$month.$year';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'type': type.name,
        'unit': type.unit,
        'value': value,
        'date': date.toIso8601String(),
        'comment': comment,
        'attachmentUrl': attachmentUrl,
        'attachmentName': attachmentName,
        'updatedAt': updatedAt?.toIso8601String(),
      };

  static MeterReading? fromJson(Map<String, dynamic> json) {
    final typeStr = json['type'] as String?;
    final typeIndex = UtilityType.values.indexWhere((t) => t.name == typeStr);
    if (typeIndex == -1) return null;

    final rawDate = json['date'];
    DateTime parsedDate;
    if (rawDate is Timestamp) {
      parsedDate = rawDate.toDate();
    } else if (rawDate is String) {
      parsedDate = DateTime.tryParse(rawDate) ?? DateTime.now();
    } else {
      parsedDate = DateTime.now();
    }

    DateTime? parsedUpdatedAt;
    final rawUpdated = json['updatedAt'];
    if (rawUpdated is Timestamp) {
      parsedUpdatedAt = rawUpdated.toDate();
    } else if (rawUpdated is String) {
      parsedUpdatedAt = DateTime.tryParse(rawUpdated);
    }

    return MeterReading(
      id: (json['id'] as String?) ?? '',
      userId: (json['userId'] as String?) ?? 'demo_user',
      type: UtilityType.values[typeIndex],
      value: (json['value'] as num?)?.toDouble() ?? 0.0,
      date: parsedDate,
      comment: json['comment'] as String?,
      attachmentUrl: json['attachmentUrl'] as String?,
      attachmentName: json['attachmentName'] as String?,
      updatedAt: parsedUpdatedAt,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'userId': userId,
        'type': type.name,
        'unit': type.unit,
        'value': value,
        'date': Timestamp.fromDate(date),
        'comment': comment,
        'attachmentUrl': attachmentUrl,
        'attachmentName': attachmentName,
        'updatedAt': Timestamp.fromDate(updatedAt ?? DateTime.now()),
      };

  static MeterReading? fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    if (data == null) return null;
    return fromJson({
      ...data,
      'id': doc.id,
    });
  }

  static List<MeterReading> getInitialMockData({String userId = 'demo_user'}) {
    return [
      MeterReading(
        id: '1',
        userId: userId,
        type: UtilityType.water,
        value: 245,
        date: DateTime(2026, 9, 18),
        comment: 'Планове зняття показників холодної води',
      ),
      MeterReading(
        id: '2',
        userId: userId,
        type: UtilityType.electricity,
        value: 5410,
        date: DateTime(2026, 9, 15),
        comment: 'Денний + нічний тариф',
      ),
      MeterReading(
        id: '3',
        userId: userId,
        type: UtilityType.gas,
        value: 812,
        date: DateTime(2026, 9, 10),
        comment: 'Щомісячна передача в Нафтогаз',
      ),
      MeterReading(
        id: '4',
        userId: userId,
        type: UtilityType.water,
        value: 233,
        date: DateTime(2026, 8, 18),
      ),
      MeterReading(
        id: '5',
        userId: userId,
        type: UtilityType.electricity,
        value: 5223,
        date: DateTime(2026, 8, 15),
      ),
      MeterReading(
        id: '6',
        userId: userId,
        type: UtilityType.gas,
        value: 754,
        date: DateTime(2026, 8, 10),
      ),
      MeterReading(
        id: '7',
        userId: userId,
        type: UtilityType.water,
        value: 221,
        date: DateTime(2026, 7, 18),
      ),
      MeterReading(
        id: '8',
        userId: userId,
        type: UtilityType.electricity,
        value: 5040,
        date: DateTime(2026, 7, 15),
      ),
      MeterReading(
        id: '9',
        userId: userId,
        type: UtilityType.gas,
        value: 702,
        date: DateTime(2026, 7, 10),
      ),
    ];
  }
}
