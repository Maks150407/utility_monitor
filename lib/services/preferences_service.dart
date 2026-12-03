import 'dart:convert';
import 'dart:developer' as developer;
import 'package:shared_preferences/shared_preferences.dart';
import '../core/config/cloud_config.dart';
import '../models/currency_rate.dart';
import '../models/media_attachment.dart';
import '../models/meter_reading.dart';
import '../models/user_profile.dart';
import '../models/utility_tariff.dart';

/// Сервіс для локального кешування та збереження налаштувань у SharedPreferences.
/// Працює як швидкий локальний кеш і надійний офлайн-fallback для Cloud Firestore.
class PreferencesService {
  PreferencesService._();
  static final PreferencesService instance = PreferencesService._();

  SharedPreferences? _prefs;

  // ---- Ключі SharedPreferences ----
  static const String _keyProfileUid = 'profile_uid';
  static const String _keyProfileName = 'profile_full_name';
  static const String _keyProfileEmail = 'profile_email';
  static const String _keyProfilePhone = 'profile_phone';
  static const String _keyProfilePhotoUrl = 'profile_photo_url';
  static const String _keyReadings = 'meter_readings_json';
  static const String _keyTariffs = 'utility_tariffs_json';
  static const String _keyMediaHistory = 'media_attachments_json';
  static const String _keyCurrencyRates = 'nbu_currency_rates_json';
  static const String _keyTheme = 'app_theme_dark';
  static const String _keyLastLogin = 'last_login_timestamp';
  static const String _keyNotificationsEnabled = 'notifications_enabled';
  static const String _keySupabaseUrl = 'supabase_url';
  static const String _keySupabaseKey = 'supabase_anon_key';
  static const String _keySupabaseBucket = 'supabase_bucket';

  /// Ініціалізація SharedPreferences та завантаження runtime-конфігурації хмари
  Future<void> initialize() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      final savedUrl = _prefs?.getString(_keySupabaseUrl) ?? '';
      final savedKey = _prefs?.getString(_keySupabaseKey) ?? '';
      final savedBucket =
          _prefs?.getString(_keySupabaseBucket) ?? CloudConfig.defaultStorageBucket;
      if (savedUrl.isNotEmpty && savedKey.isNotEmpty) {
        CloudConfig.setRuntimeSupabaseConfig(
          url: savedUrl,
          anonKey: savedKey,
          bucket: savedBucket,
        );
      }
      developer.log('SharedPreferences успішно ініціалізовано',
          name: 'PreferencesService');
    } catch (e) {
      developer.log('Помилка ініціалізації SharedPreferences: $e',
          name: 'PreferencesService');
    }
  }

  SharedPreferences get _p {
    if (_prefs == null) {
      throw StateError(
          'PreferencesService не ініціалізовано. Викличте initialize() перед використанням.');
    }
    return _prefs!;
  }

  // ==================== ПРОФІЛЬ КОРИСТУВАЧА ====================

  Future<void> saveProfile(UserProfile profile) async {
    try {
      await Future.wait([
        _p.setString(_keyProfileUid, profile.uid),
        _p.setString(_keyProfileName, profile.fullName),
        _p.setString(_keyProfileEmail, profile.email),
        _p.setString(_keyProfilePhone, profile.phone),
        if (profile.photoUrl != null)
          _p.setString(_keyProfilePhotoUrl, profile.photoUrl!)
        else
          _p.remove(_keyProfilePhotoUrl),
      ]);
      developer.log('Профіль збережено: ${profile.email}',
          name: 'PreferencesService');
    } catch (e) {
      developer.log('Помилка збереження профілю: $e',
          name: 'PreferencesService');
    }
  }

  UserProfile loadProfile() {
    try {
      final uid = _p.getString(_keyProfileUid) ?? 'demo_user';
      final name = _p.getString(_keyProfileName);
      final email = _p.getString(_keyProfileEmail);
      final phone = _p.getString(_keyProfilePhone);
      final photoUrl = _p.getString(_keyProfilePhotoUrl);

      if (name != null && email != null) {
        return UserProfile(
          uid: uid,
          fullName: name,
          email: email,
          phone: phone ?? '+380 67 123 45 67',
          photoUrl: photoUrl,
          isDarkTheme: loadTheme(),
          notificationsEnabled: loadNotificationsEnabled(),
        );
      }
    } catch (e) {
      developer.log('Помилка завантаження профілю: $e',
          name: 'PreferencesService');
    }
    return UserProfile.defaultUser;
  }

  // ==================== ПОКАЗНИКИ ЛІЧИЛЬНИКІВ ====================

  Future<void> saveReadings(List<MeterReading> readings) async {
    try {
      final jsonList = readings.map((r) => r.toJson()).toList();
      await _p.setString(_keyReadings, jsonEncode(jsonList));
      developer.log('Збережено ${readings.length} показників у кеш',
          name: 'PreferencesService');
    } catch (e) {
      developer.log('Помилка збереження показників: $e',
          name: 'PreferencesService');
    }
  }

  List<MeterReading> loadReadings() {
    try {
      final jsonString = _p.getString(_keyReadings);
      if (jsonString != null && jsonString.isNotEmpty) {
        final jsonList = jsonDecode(jsonString) as List<dynamic>;
        final readings = jsonList
            .map((item) => MeterReading.fromJson(item as Map<String, dynamic>))
            .whereType<MeterReading>()
            .toList();
        return readings;
      }
    } catch (e) {
      developer.log('Помилка завантаження показників: $e',
          name: 'PreferencesService');
    }
    return MeterReading.getInitialMockData();
  }

  // ==================== ТАРИФИ ТА МЕДІА ====================

  Future<void> saveTariffs(List<UtilityTariff> tariffs) async {
    try {
      final jsonList = tariffs.map((t) => t.toJson()).toList();
      await _p.setString(_keyTariffs, jsonEncode(jsonList));
    } catch (e) {
      developer.log('Помилка збереження тарифів: $e',
          name: 'PreferencesService');
    }
  }

  List<UtilityTariff> loadTariffs() {
    try {
      final jsonString = _p.getString(_keyTariffs);
      if (jsonString != null && jsonString.isNotEmpty) {
        final jsonList = jsonDecode(jsonString) as List<dynamic>;
        final tariffs = jsonList
            .map((item) => UtilityTariff.fromJson(item as Map<String, dynamic>))
            .whereType<UtilityTariff>()
            .toList();
        if (tariffs.isNotEmpty) return tariffs;
      }
    } catch (e) {
      developer.log('Помилка завантаження тарифів: $e',
          name: 'PreferencesService');
    }
    return UtilityTariff.defaultTariffs;
  }

  Future<void> saveMediaHistory(List<MediaAttachment> items) async {
    try {
      final jsonList = items.map((m) => m.toJson()).toList();
      await _p.setString(_keyMediaHistory, jsonEncode(jsonList));
    } catch (e) {
      developer.log('Помилка збереження історії медіа: $e',
          name: 'PreferencesService');
    }
  }

  List<MediaAttachment> loadMediaHistory() {
    try {
      final jsonString = _p.getString(_keyMediaHistory);
      if (jsonString != null && jsonString.isNotEmpty) {
        final jsonList = jsonDecode(jsonString) as List<dynamic>;
        return jsonList
            .map((item) =>
                MediaAttachment.fromJson(item as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      developer.log('Помилка завантаження історії медіа: $e',
          name: 'PreferencesService');
    }
    return [];
  }

  Future<void> saveCurrencyRates(List<CurrencyRate> rates) async {
    try {
      final jsonList = rates.map((r) => r.toJson()).toList();
      await _p.setString(_keyCurrencyRates, jsonEncode(jsonList));
    } catch (_) {}
  }

  List<CurrencyRate> loadCurrencyRates() {
    try {
      final jsonString = _p.getString(_keyCurrencyRates);
      if (jsonString != null && jsonString.isNotEmpty) {
        final jsonList = jsonDecode(jsonString) as List<dynamic>;
        return jsonList
            .map((item) =>
                CurrencyRate.fromNbuJson(item as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  // ==================== НАЛАШТУВАННЯ ХМАРИ ТА ЗАСТОСУНКУ ====================

  Future<void> saveSupabaseConfig({
    required String url,
    required String anonKey,
    String? bucket,
  }) async {
    final effectiveBucket =
        (bucket ?? CloudConfig.defaultStorageBucket).trim();
    await Future.wait([
      _p.setString(_keySupabaseUrl, url.trim()),
      _p.setString(_keySupabaseKey, anonKey.trim()),
      _p.setString(_keySupabaseBucket, effectiveBucket),
    ]);
    CloudConfig.setRuntimeSupabaseConfig(
      url: url,
      anonKey: anonKey,
      bucket: effectiveBucket,
    );
  }

  Future<void> saveTheme({required bool isDark}) async {
    await _p.setBool(_keyTheme, isDark);
  }

  bool loadTheme() => _prefs?.getBool(_keyTheme) ?? false;

  Future<void> saveNotificationsEnabled({required bool enabled}) async {
    await _p.setBool(_keyNotificationsEnabled, enabled);
  }

  bool loadNotificationsEnabled() =>
      _prefs?.getBool(_keyNotificationsEnabled) ?? true;

  Future<void> saveLastLogin() async {
    await _p.setString(_keyLastLogin, DateTime.now().toIso8601String());
  }

  DateTime? loadLastLogin() {
    final str = _p.getString(_keyLastLogin);
    if (str == null) return null;
    return DateTime.tryParse(str);
  }

  Future<void> clearAll() async {
    // Зберігаємо конфігурацію Supabase, щоб не втрачати налаштування сховища при виході
    final url = _p.getString(_keySupabaseUrl);
    final key = _p.getString(_keySupabaseKey);
    final bucket = _p.getString(_keySupabaseBucket);
    await _p.clear();
    if (url != null && key != null) {
      await saveSupabaseConfig(
        url: url,
        anonKey: key,
        bucket: bucket ?? CloudConfig.defaultStorageBucket,
      );
    }
    developer.log('SharedPreferences очищено', name: 'PreferencesService');
  }
}
