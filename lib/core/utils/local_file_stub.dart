import 'dart:typed_data';

/// Заглушка для Web-платформи (dart:io недоступний у браузері).
Future<String?> saveLocalBackupFile(String fileName, Uint8List bytes) async {
  return null;
}
