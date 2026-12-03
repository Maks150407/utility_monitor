part of 'create_reading_bloc.dart';

/// Базова подія створення нового показника лічильника
abstract class CreateReadingEvent {}

/// Подія відправки форми створення показника
class CreateReadingSubmitted extends CreateReadingEvent {
  final UtilityType type;
  final double value;
  final DateTime date;
  final String? comment;
  final List<MeterReading> existingReadings;
  final Uint8List? attachmentBytes;
  final String? attachmentFileName;
  final String? attachmentContentType;

  CreateReadingSubmitted({
    required this.type,
    required this.value,
    required this.date,
    this.comment,
    this.existingReadings = const [],
    this.attachmentBytes,
    this.attachmentFileName,
    this.attachmentContentType,
  });
}

/// Скидання стану форми створення
class CreateReadingReset extends CreateReadingEvent {}
