/// Типізована конфігурація середовища виконання (Лабораторна робота №7).
///
/// Підтримує запуск `dev` та `prod` без ручного редагування коду:
/// 1. Через `--dart-define-from-file=.env.dev` або `--dart-define-from-file=.env.prod`
/// 2. Через прапорці `--dart-define=APP_ENV=development`
/// 3. Через окремі точки входу: `lib/main_dev.dart` та `lib/main_prod.dart`
class AppConfig {
  AppConfig._();

  // Параметри часу компіляції (--dart-define / --dart-define-from-file)
  static const String _envDefine = String.fromEnvironment('APP_ENV');
  static const String _appNameDefine = String.fromEnvironment('APP_NAME');
  static const String _apiUrlDefine = String.fromEnvironment('API_BASE_URL');
  static const String _bucketDefine = String.fromEnvironment('SUPABASE_BUCKET');
  static const String _suffixDefine =
      String.fromEnvironment('APP_VERSION_SUFFIX');

  static const bool _hasLoggingDefine = bool.hasEnvironment('ENABLE_LOGGING');
  static const bool _loggingDefine = bool.fromEnvironment('ENABLE_LOGGING');
  static const bool _hasBannerDefine = bool.hasEnvironment('SHOW_ENV_BANNER');
  static const bool _bannerDefine = bool.fromEnvironment('SHOW_ENV_BANNER');

  static String _entryEnvironment = '';

  /// Встановлює середовище за замовчуванням із точки входу (якщо не задано APP_ENV).
  static void configure({required String entryEnvironment}) {
    _entryEnvironment = entryEnvironment.trim().toLowerCase();
  }

  static String get environment {
    if (_envDefine.isNotEmpty) {
      return _envDefine.trim().toLowerCase();
    }
    if (_entryEnvironment.isNotEmpty) {
      return _entryEnvironment;
    }
    return 'production';
  }

  static bool get isDev =>
      environment == 'dev' || environment == 'development';

  static bool get isProd => !isDev;

  static String get shortTag => isDev ? 'DEV' : 'PROD';

  static String get appName {
    if (_appNameDefine.isNotEmpty) return _appNameDefine;
    return isDev ? 'Монітор витрат [DEV]' : 'Монітор комунальних витрат';
  }

  static String get apiBaseUrl {
    if (_apiUrlDefine.isNotEmpty) return _apiUrlDefine;
    return 'https://bank.gov.ua';
  }

  static String get supabaseBucket {
    if (_bucketDefine.isNotEmpty) return _bucketDefine;
    return 'utility-media';
  }

  static bool get enableLogging {
    if (_hasLoggingDefine) return _loggingDefine;
    return isDev;
  }

  static bool get showEnvBanner {
    if (_hasBannerDefine) return _bannerDefine;
    return isDev;
  }

  static String get versionSuffix {
    if (_suffixDefine.isNotEmpty || _envDefine.isNotEmpty) {
      return _suffixDefine;
    }
    return isDev ? '-dev' : '';
  }

  static String get fullVersionLabel => '1.0.0+1$versionSuffix';
}
