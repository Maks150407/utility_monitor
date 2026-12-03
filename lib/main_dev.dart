import 'main.dart';

/// Точка входу для Development-середовища (`flutter run -d chrome -t lib/main_dev.dart`).
Future<void> main() async {
  await bootstrapApp(entryEnvironment: 'development');
}
