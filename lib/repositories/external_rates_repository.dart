import 'dart:developer' as developer;
import 'package:dio/dio.dart';
import '../core/config/app_config.dart';
import '../core/config/cloud_config.dart';
import '../models/currency_rate.dart';
import '../services/crash_reporting_service.dart';
import '../services/preferences_service.dart';

/// Абстрактний репозиторій для отримання курсів валют через зовнішній REST API (Завдання 9).
abstract class BaseExternalRatesRepository {
  Future<List<CurrencyRate>> getLatestRates({
    List<String> currencies = const ['USD', 'EUR'],
  });
}

/// Реалізація взаємодії з офіційним REST API Національного банку України (НБУ)
/// за допомогою клієнта `dio` з BaseOptions, InterceptorsWrapper та кешуванням.
class DioExternalRatesRepository implements BaseExternalRatesRepository {
  late final Dio _dio;
  final PreferencesService _prefsService;

  DioExternalRatesRepository({
    Dio? dio,
    PreferencesService? prefsService,
  }) : _prefsService = prefsService ?? PreferencesService.instance {
    _dio = dio ??
        Dio(
          BaseOptions(
            baseUrl: CloudConfig.nbuApiBaseUrl,
            connectTimeout: const Duration(seconds: 6),
            receiveTimeout: const Duration(seconds: 6),
            headers: {'Accept': 'application/json'},
          ),
        );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (AppConfig.enableLogging) {
            developer.log(
              'REST API Request -> ${options.method} ${options.uri}',
              name: 'DioExternalRatesRepository',
            );
          }
          return handler.next(options);
        },
        onResponse: (response, handler) {
          if (AppConfig.enableLogging) {
            developer.log(
              'REST API Response <- ${response.statusCode} (${response.requestOptions.path})',
              name: 'DioExternalRatesRepository',
            );
          }
          return handler.next(response);
        },
        onError: (DioException e, handler) {
          if (AppConfig.enableLogging) {
            developer.log(
              'REST API Error: ${e.type} ${e.message}',
              name: 'DioExternalRatesRepository',
            );
          }
          return handler.next(e);
        },
      ),
    );
  }

  @override
  Future<List<CurrencyRate>> getLatestRates({
    List<String> currencies = const ['USD', 'EUR'],
  }) async {
    try {
      final results = <CurrencyRate>[];
      for (final code in currencies) {
        final response = await _dio.get<List<dynamic>>(
          '/NBUStatService/v1/statdirectory/exchange',
          queryParameters: {'valcode': code, 'json': ''},
        );

        final data = response.data;
        if (response.statusCode == 200 && data != null && data.isNotEmpty) {
          final item = data.first as Map<String, dynamic>;
          results.add(CurrencyRate.fromNbuJson(item));
        }
      }

      if (results.isNotEmpty) {
        await _prefsService.saveCurrencyRates(results);
        return results;
      }
    } on DioException catch (e, stack) {
      CrashReportingService.instance.recordError(
        e,
        stack,
        reason: 'Помилка запиту до NBU REST API (${e.type.name})',
      );
    } catch (e, stack) {
      CrashReportingService.instance.recordError(
        e,
        stack,
        reason: 'Невідома помилка парсингу курсів валют НБУ',
      );
    }

    final cached = _prefsService.loadCurrencyRates();
    if (cached.isNotEmpty) return cached;

    // Резервні орієнтовні курси на випадок повної відсутності мережі
    return const [
      CurrencyRate(
        r030: 840,
        cc: 'USD',
        txt: 'Долар США',
        rate: 41.50,
        exchangeDate: 'кеш',
      ),
      CurrencyRate(
        r030: 978,
        cc: 'EUR',
        txt: 'Євро',
        rate: 45.10,
        exchangeDate: 'кеш',
      ),
    ];
  }
}
