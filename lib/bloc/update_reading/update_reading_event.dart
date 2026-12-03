part of 'update_reading_bloc.dart';

/// Базова подія редагування існуючого показника лічильника
abstract class UpdateReadingEvent {}

/// Подія відправки змін існуючого показника
class UpdateReadingSubmitted extends UpdateReadingEvent {
  final MeterReading originalReading;
  final UtilityType type;
  final double value;
  final DateTime date;
  final String? comment;
  final Uint8List? newAttachmentBytes;
  final String? newAttachmentFileName;
  final String? newAttachmentContentType;

  UpdateReadingSubmitted({
    required this.originalReading,
    required this.type,
    required this.value,
    required this.date,
    this.comment,
    this.newAttachmentBytes,
    this.newAttachmentFileName,
    this.newAttachmentContentType,
  });
}

/// Скидання стану форми редагування
class UpdateReadingReset extends UpdateReadingEvent {}
