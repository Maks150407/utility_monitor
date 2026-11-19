import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:developer' as developer;
import '../models/meter_reading.dart';
import '../models/user_profile.dart';
import '../models/utility_type.dart';

/// Сервіс для збереження даних у SharedPreferences.
/// Відповідає за персистентне зберігання профілю користувача,
/// показників лічильників та налаштувань застосунку (Вимога 4 Лаб. 5).
class PreferencesService {
  PreferencesService._();
  static final PreferencesService instance = PreferencesService._();

  SharedPreferences? _prefs;

  // ---- Ключі SharedPreferences ----
  static const String _keyProfileName = 'profile_full_name';
  static const String _keyProfileEmail = 'profile_email';
  static const String _keyProfilePhone = 'profile_phone';
  static const String _keyProfilePhotoUrl = 'profile_photo_url';
  static const String _keyReadings = 'meter_readings_json';
  static const String _keyTheme = 'app_theme_dark';
  static const String _keyLastLogin = 'last_login_timestamp';
  static const String _keyNotificationsEnabled = 'notifications_enabled';

  /// Ініціалізація SharedPreferences
  Future<void> initialize() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      developer.log('SharedPreferences успішно ініціалізовано', name: 'PreferencesService');
    } catch (e) {
      developer.log('Помилка ініціалізації SharedPreferences: $e', name: 'PreferencesService');
    }
  }

  SharedPreferences get _p {
    if (_prefs == null) {
      throw StateError('PreferencesService не ініціалізовано. Викличте initialize() перед використанням.');
    }
    return _prefs!;
  }

  // ==================== ПРОФІЛЬ КОРИСТУВАЧА ====================

  /// Зберегти профіль користувача в SharedPreferences
  Future<void> saveProfile(UserProfile profile) async {
    try {
      await Future.wait([
        _p.setString(_keyProfileName, profile.fullName),
        _p.setString(_keyProfileEmail, profile.email),
        _p.setString(_keyProfilePhone, profile.phone),
        if (profile.photoUrl != null)
          _p.setString(_keyProfilePhotoUrl, profile.photoUrl!)
        else
          _p.remove(_keyProfilePhotoUrl),
      ]);
      developer.log('Профіль збережено: ${profile.email}', name: 'PreferencesService');
    } catch (e) {
      developer.log('Помилка збереження профілю: $e', name: 'PreferencesService');
    }
  }

  /// Завантажити профіль користувача з SharedPreferences
  UserProfile loadProfile() {
    try {
      final name = _p.getString(_keyProfileName);
      final email = _p.getString(_keyProfileEmail);
      final phone = _p.getString(_keyProfilePhone);
      final photoUrl = _p.getString(_keyProfilePhotoUrl);

      if (name != null && email != null) {
        developer.log('Профіль завантажено з кешу: $email', name: 'PreferencesService');
        return UserProfile(
          fullName: name,
          email: email,
          phone: phone ?? '+380 67 123 45 67',
          photoUrl: photoUrl,
        );
      }
    } catch (e) {
      developer.log('Помилка завантаження профілю: $e', name: 'PreferencesService');
    }
    return UserProfile.defaultUser;
  }

  // ==================== ПОКАЗНИКИ ЛІЧИЛЬНИКІВ ====================

  /// Зберегти список показників лічильників у SharedPreferences
  Future<void> saveReadings(List<MeterReading> readings) async {
    try {
      final jsonList = readings.map((r) => _readingToJson(r)).toList();
      final jsonString = jsonEncode(jsonList);
      await _p.setString(_keyReadings, jsonString);
      developer.log('Збережено ${readings.length} показників', name: 'PreferencesService');
    } catch (e) {
      developer.log('Помилка збереження показників: $e', name: 'PreferencesService');
    }
  }

  /// Завантажити список показників з SharedPreferences
  List<MeterReading> loadReadings() {
    try {
      final jsonString = _p.getString(_keyReadings);
      if (jsonString != null && jsonString.isNotEmpty) {
        final jsonList = jsonDecode(jsonString) as List<dynamic>;
        final readings = jsonList
            .map((item) => _readingFromJson(item as Map<String, dynamic>))
            .whereType<MeterReading>()
            .toList();
        developer.log('Завантажено ${readings.length} показників з кешу', name: 'PreferencesService');
        return readings;
      }
    } catch (e) {
      developer.log('Помилка завантаження показників: $e', name: 'PreferencesService');
    }
    // Якщо немає збережених даних — повертаємо початкові mock-дані
    return MeterReading.getInitialMockData();
  }

  // ==================== НАЛАШТУВАННЯ ЗАСТОСУНКУ ====================

  /// Зберегти налаштування теми
  Future<void> saveTheme({required bool isDark}) async {
    await _p.setBool(_keyTheme, isDark);
    developer.log('Тема збережена: ${isDark ? "темна" : "світла"}', name: 'PreferencesService');
  }

  /// Завантажити налаштування теми
  bool loadTheme() => _p.getBool(_keyTheme) ?? false;

  /// Зберегти статус сповіщень
  Future<void> saveNotificationsEnabled({required bool enabled}) async {
    await _p.setBool(_keyNotificationsEnabled, enabled);
  }

  /// Завантажити статус сповіщень
  bool loadNotificationsEnabled() => _p.getBool(_keyNotificationsEnabled) ?? true;

  /// Зберегти час останнього входу
  Future<void> saveLastLogin() async {
    await _p.setString(_keyLastLogin, DateTime.now().toIso8601String());
  }

  /// Завантажити час останнього входу
  DateTime? loadLastLogin() {
    final str = _p.getString(_keyLastLogin);
    if (str == null) return null;
    return DateTime.tryParse(str);
  }

  /// Очистити всі дані (вихід з акаунту)
  Future<void> clearAll() async {
    await _p.clear();
    developer.log('SharedPreferences очищено', name: 'PreferencesService');
  }

  // ==================== JSON SERIALIZATION ====================

  Map<String, dynamic> _readingToJson(MeterReading r) => {
        'id': r.id,
        'type': r.type.name,
        'value': r.value,
        'date': r.date.toIso8601String(),
        'comment': r.comment,
      };

  MeterReading? _readingFromJson(Map<String, dynamic> json) {
    try {
      final typeStr = json['type'] as String?;
      final typeIndex = UtilityType.values.indexWhere((t) => t.name == typeStr);
      if (typeIndex == -1) return null;

      return MeterReading(
        id: json['id'] as String,
        type: UtilityType.values[typeIndex],
        value: (json['value'] as num).toDouble(),
        date: DateTime.parse(json['date'] as String),
        comment: json['comment'] as String?,
      );
    } catch (e) {
      developer.log('Помилка десеріалізації показника: $e', name: 'PreferencesService');
      return null;
    }
  }
}
