import 'dart:convert';
import 'dart:developer' as developer;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../core/config/app_config.dart';
import '../core/config/cloud_config.dart';
import '../core/utils/local_file_helper.dart';
import '../models/media_attachment.dart';
import '../services/crash_reporting_service.dart';

/// Абстрактний репозиторій хмарного файлового сховища (Завдання 8).
abstract class BaseStorageRepository {
  bool get isCloudConfigured;

  Future<MediaAttachment> uploadBytes({
    required String userId,
    required String category,
    required String fileName,
    required Uint8List bytes,
    required String contentType,
  });

  Future<void> deleteFile(String storagePath);
}

/// Реалізація завантаження та видалення файлів через REST API Supabase Storage
/// із використанням бібліотеки `dio` та інтерсептора авторизації.
class SupabaseStorageRepository implements BaseStorageRepository {
  late final Dio _dio;

  SupabaseStorageRepository() {
    _dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 20),
      ),
    );

    // Інтерсептор автоматично підставляє заголовки авторизації Supabase
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (CloudConfig.isSupabaseConfigured) {
            options.headers['apikey'] = CloudConfig.supabaseAnonKey;
            options.headers['Authorization'] =
                'Bearer ${CloudConfig.supabaseAnonKey}';
          }
          if (AppConfig.enableLogging) {
            developer.log(
              'Supabase Storage -> ${options.method} ${options.uri}',
              name: 'SupabaseStorageRepository',
            );
          }
          return handler.next(options);
        },
        onError: (DioException e, handler) {
          if (AppConfig.enableLogging) {
            developer.log(
              'Supabase Storage error (${e.response?.statusCode}): ${e.message}',
              name: 'SupabaseStorageRepository',
            );
          }
          return handler.next(e);
        },
      ),
    );
  }

  @override
  bool get isCloudConfigured => CloudConfig.isSupabaseConfigured;

  @override
  Future<MediaAttachment> uploadBytes({
    required String userId,
    required String category,
    required String fileName,
    required Uint8List bytes,
    required String contentType,
  }) async {
    final sanitizedName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final storagePath = '$category/$userId/${timestamp}_$sanitizedName';
    final id = timestamp.toString();

    // Збереження локальної резервної копії на десктопі/мобільному через path_provider
    if (!kIsWeb) {
      try {
        await saveLocalBackupFile('${timestamp}_$sanitizedName', bytes);
      } catch (_) {}
    }

    if (isCloudConfigured) {
      final bucket = CloudConfig.storageBucket;
      final uploadUrl =
          '${CloudConfig.supabaseUrl}/storage/v1/object/$bucket/$storagePath';

      try {
        final response = await _dio.post<dynamic>(
          uploadUrl,
          data: Stream.fromIterable([bytes]),
          options: Options(
            headers: {
              'Content-Type': contentType,
              'Content-Length': bytes.length,
              'x-upsert': 'true',
            },
          ),
        );

        if (response.statusCode != null &&
            response.statusCode! >= 200 &&
            response.statusCode! < 300) {
          final publicUrl =
              '${CloudConfig.supabaseUrl}/storage/v1/object/public/$bucket/$storagePath';

          developer.log(
            'Файл успішно завантажено у Supabase Storage: $publicUrl',
            name: 'SupabaseStorageRepository',
          );

          return MediaAttachment(
            id: id,
            userId: userId,
            fileName: fileName,
            url: publicUrl,
            storagePath: storagePath,
            contentType: contentType,
            sizeBytes: bytes.length,
            category: category,
            isCloudStored: true,
            uploadedAt: DateTime.now(),
          );
        }
        throw Exception('Код відповіді сервера: ${response.statusCode}');
      } on DioException catch (e, stack) {
        final serverMsg = e.response?.data?.toString() ?? e.message ?? 'Помилка мережі';
        CrashReportingService.instance.recordError(
          e,
          stack,
          reason: 'Помилка завантаження у Supabase Storage',
        );
        throw Exception('Supabase Storage помилка: $serverMsg');
      }
    }

    // Демонстраційний локальний fallback (якщо ключі Supabase ще не вказані)
    final dataUri = contentType.startsWith('image/')
        ? 'data:$contentType;base64,${base64Encode(bytes)}'
        : 'local://attachments/$storagePath';

    return MediaAttachment(
      id: id,
      userId: userId,
      fileName: fileName,
      url: dataUri,
      storagePath: storagePath,
      contentType: contentType,
      sizeBytes: bytes.length,
      category: category,
      isCloudStored: false,
      uploadedAt: DateTime.now(),
    );
  }

  @override
  Future<void> deleteFile(String storagePath) async {
    if (!isCloudConfigured || storagePath.isEmpty) return;

    final bucket = CloudConfig.storageBucket;
    final url = '${CloudConfig.supabaseUrl}/storage/v1/object/$bucket/$storagePath';
    try {
      await _dio.delete<dynamic>(url);
    } on DioException catch (e, stack) {
      CrashReportingService.instance.recordError(
        e,
        stack,
        reason: 'Помилка видалення файлу у Supabase Storage',
      );
    }
  }
}
