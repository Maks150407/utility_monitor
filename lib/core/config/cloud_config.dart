import 'app_config.dart';

/// Конфігурація хмарних сервісів (Supabase Storage та REST API).
///
/// Для підключення реального Supabase Storage:
/// 1. Створіть безкоштовний проєкт на https://supabase.com
/// 2. У розділі Storage створіть публічний bucket `utility-media`
/// 3. У Project Settings -> API скопіюйте Project URL та anon/public key
/// 4. Вставте їх нижче (або задайте прямо у додатку на екрані «Профіль»)
class CloudConfig {
  CloudConfig._();

  /// URL вашого проєкту Supabase (наприклад: https://xyzcompany.supabase.co)
  static const String defaultSupabaseUrl =
      'https://gjsoxbibveafansuttdt.supabase.co';

  /// Publishable / Anon Key вашого проєкту Supabase
  static const String defaultSupabaseAnonKey =
      'sb_publishable_tpWu3NibNXfZ9ZLbnafRvA_wKHf9hNB';

  /// Назва публічного bucket у Supabase Storage (з конфігурації середовища)
  static String get defaultStorageBucket => AppConfig.supabaseBucket;

  /// Базовий URL офіційного REST API Національного банку України (курс валют)
  static String get nbuApiBaseUrl => AppConfig.apiBaseUrl;

  /// Поточний runtime-override (може зберігатися в SharedPreferences)
  static String _runtimeUrl = '';
  static String _runtimeKey = '';
  static String _runtimeBucket = '';

  static void setRuntimeSupabaseConfig({
    required String url,
    required String anonKey,
    String bucket = '',
  }) {
    _runtimeUrl = url.trim().replaceAll(RegExp(r'/+$'), '');
    _runtimeKey = anonKey.trim();
    _runtimeBucket =
        bucket.trim().isEmpty ? defaultStorageBucket : bucket.trim();
  }

  static String get supabaseUrl =>
      _runtimeUrl.isNotEmpty ? _runtimeUrl : defaultSupabaseUrl;

  static String get supabaseAnonKey =>
      _runtimeKey.isNotEmpty ? _runtimeKey : defaultSupabaseAnonKey;

  static String get storageBucket =>
      _runtimeBucket.isNotEmpty ? _runtimeBucket : defaultStorageBucket;

  static bool get isSupabaseConfigured =>
      supabaseUrl.startsWith('https://') &&
      supabaseAnonKey.isNotEmpty &&
      !supabaseUrl.contains('YOUR_PROJECT');
}
