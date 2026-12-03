import 'main.dart';

/// Точка входу для Production-середовища (`flutter run -d chrome -t lib/main_prod.dart`).
Future<void> main() async {
  await bootstrapApp(entryEnvironment: 'production');
}
