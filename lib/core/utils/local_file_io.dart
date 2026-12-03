import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';

/// Збереження локальної копії файлу у директорію документів (Android / iOS / Desktop).
Future<String?> saveLocalBackupFile(String fileName, Uint8List bytes) async {
  final docsDir = await getApplicationDocumentsDirectory();
  final localFile = File('${docsDir.path}/$fileName');
  await localFile.writeAsBytes(bytes);
  return localFile.path;
}
