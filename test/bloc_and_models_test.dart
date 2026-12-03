import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:utility_monitor/bloc/create_reading/create_reading_bloc.dart';
import 'package:utility_monitor/bloc/readings/readings_bloc.dart';
import 'package:utility_monitor/bloc/update_reading/update_reading_bloc.dart';
import 'package:utility_monitor/core/config/app_config.dart';
import 'package:utility_monitor/models/currency_rate.dart';
import 'package:utility_monitor/models/media_attachment.dart';
import 'package:utility_monitor/models/meter_reading.dart';
import 'package:utility_monitor/models/user_profile.dart';
import 'package:utility_monitor/models/utility_tariff.dart';
import 'package:utility_monitor/models/utility_type.dart';
import 'package:utility_monitor/repositories/auth_repository.dart';
import 'package:utility_monitor/repositories/external_rates_repository.dart';
import 'package:utility_monitor/repositories/readings_repository.dart';
import 'package:utility_monitor/repositories/storage_repository.dart';
import 'package:utility_monitor/repositories/tariffs_repository.dart';
import 'package:utility_monitor/repositories/user_profile_repository.dart';
import 'package:utility_monitor/services/preferences_service.dart';

class _FakeReadingsRepo implements BaseReadingsRepository {
  final List<MeterReading> items = [
    MeterReading(
      id: 'r1',
      userId: 'u1',
      type: UtilityType.water,
      value: 200,
      date: DateTime(2026, 9, 1),
    ),
    MeterReading(
      id: 'r0',
      userId: 'u1',
      type: UtilityType.water,
      value: 190,
      date: DateTime(2026, 8, 1),
    ),
  ];

  @override
  bool get isCloudSyncActive => true;

  @override
  Future<MeterReading> addReading(MeterReading reading) async {
    final saved = reading.copyWith(id: 'new_${items.length + 1}');
    items.insert(0, saved);
    return saved;
  }

  @override
  Future<void> deleteReading(String id) async {
    items.removeWhere((e) => e.id == id);
  }

  @override
  Future<List<MeterReading>> getReadings(String userId, {int limit = 100}) async {
    return List.from(items);
  }

  @override
  Future<void> seedInitialReadingsIfEmpty(String userId) async {}

  @override
  Future<void> updateReading(MeterReading reading) async {
    final idx = items.indexWhere((e) => e.id == reading.id);
    if (idx != -1) items[idx] = reading;
  }

  @override
  Stream<List<MeterReading>> watchReadings(String userId) =>
      Stream.value(items);
}

class _FakeTariffsRepo implements BaseTariffsRepository {
  @override
  Future<List<UtilityTariff>> getTariffs() async => UtilityTariff.defaultTariffs;

  @override
  Stream<List<UtilityTariff>> watchTariffs() =>
      Stream.value(UtilityTariff.defaultTariffs);
}

class _FakeRatesRepo implements BaseExternalRatesRepository {
  @override
  Future<List<CurrencyRate>> getLatestRates({
    List<String> currencies = const ['USD', 'EUR'],
  }) async =>
      const [
        CurrencyRate(
          r030: 840,
          cc: 'USD',
          txt: 'Долар США',
          rate: 45.0,
          exchangeDate: '26.11.2026',
        ),
        CurrencyRate(
          r030: 978,
          cc: 'EUR',
          txt: 'Євро',
          rate: 49.0,
          exchangeDate: '26.11.2026',
        ),
      ];
}

class _FakeStorageRepo implements BaseStorageRepository {
  @override
  bool get isCloudConfigured => false;

  @override
  Future<void> deleteFile(String storagePath) async {}

  @override
  Future<MediaAttachment> uploadBytes({
    required String userId,
    required String category,
    required String fileName,
    required Uint8List bytes,
    required String contentType,
  }) async {
    return MediaAttachment(
      id: 'm1',
      userId: userId,
      fileName: fileName,
      url: 'https://example.supabase.co/storage/v1/object/public/utility-media/$fileName',
      storagePath: '$category/$userId/$fileName',
      contentType: contentType,
      sizeBytes: bytes.length,
      category: category,
      isCloudStored: true,
      uploadedAt: DateTime.now(),
    );
  }
}

class _FakeProfileRepo implements BaseUserProfileRepository {
  final List<MediaAttachment> media = [];

  @override
  Future<List<MediaAttachment>> getMediaHistory(String uid) async => media;

  @override
  Future<UserProfile?> getUserProfile(String uid) async =>
      UserProfile.defaultUser.copyWith(uid: uid);

  @override
  Future<void> saveMediaMetadata(String uid, MediaAttachment item) async {
    media.add(item);
  }

  @override
  Future<void> saveUserProfile(UserProfile profile) async {}

  @override
  Future<void> updateAvatarUrl(String uid, String photoUrl) async {}

  @override
  Stream<List<MediaAttachment>> watchMediaHistory(String uid) =>
      Stream.value(media);
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PreferencesService.instance.initialize();
  });

  test('MeterReading & CurrencyRate JSON serialization', () {
    final reading = MeterReading(
      id: 'abc',
      userId: 'uid_1',
      type: UtilityType.gas,
      value: 812.5,
      date: DateTime(2026, 11, 25),
      comment: 'Тест',
      attachmentUrl: 'https://example.com/a.jpg',
    );
    final restored = MeterReading.fromJson(reading.toJson());
    expect(restored, isNotNull);
    expect(restored!.id, 'abc');
    expect(restored.userId, 'uid_1');
    expect(restored.type, UtilityType.gas);
    expect(restored.value, 812.5);
    expect(restored.attachmentUrl, 'https://example.com/a.jpg');

    final rate = CurrencyRate.fromNbuJson({
      'r030': 978,
      'cc': 'EUR',
      'txt': 'Євро',
      'rate': 49.5346,
      'exchangedate': '26.11.2026',
    });
    expect(rate.cc, 'EUR');
    expect(rate.rate, 49.5346);
  });

  test('ReadingsBloc calculates consumption and cost dynamically', () async {
    final bloc = ReadingsBloc(
      readingsRepository: _FakeReadingsRepo(),
      tariffsRepository: _FakeTariffsRepo(),
      ratesRepository: _FakeRatesRepo(),
      authRepository: AuthRepository.instance,
    );

    bloc.add(ReadingsLoaded());
    await expectLater(
      bloc.stream,
      emitsInOrder([
        isA<ReadingsLoading>(),
        isA<ReadingsSuccess>(),
      ]),
    );

    final state = bloc.state as ReadingsSuccess;
    expect(state.consumptionFor(UtilityType.water), 10.0); // 200 - 190
    expect(state.costFor(UtilityType.water), closeTo(303.8, 0.01));
    expect(state.rateFor('USD')?.rate, 45.0);
    await bloc.close();
  });

  test('CreateReadingBloc validates value >= previous and saves attachment', () async {
    final readingsRepo = _FakeReadingsRepo();
    final profileRepo = _FakeProfileRepo();
    final bloc = CreateReadingBloc(
      readingsRepository: readingsRepo,
      storageRepository: _FakeStorageRepo(),
      profileRepository: profileRepo,
      authRepository: AuthRepository.instance,
    );

    // Спроба ввести менше значення (150 < 200) має видати помилку
    bloc.add(CreateReadingSubmitted(
      type: UtilityType.water,
      value: 150,
      date: DateTime(2026, 9, 20),
      existingReadings: readingsRepo.items,
    ));
    await expectLater(
      bloc.stream,
      emitsInOrder([
        isA<ReadingCreatingState>(),
        isA<ReadingCreateErrorState>(),
      ]),
    );

    // Коректне значення + прикріплене фото -> успіх
    bloc.add(CreateReadingSubmitted(
      type: UtilityType.water,
      value: 215,
      date: DateTime(2026, 9, 20),
      existingReadings: readingsRepo.items,
      attachmentBytes: Uint8List.fromList([1, 2, 3]),
      attachmentFileName: 'meter.jpg',
      attachmentContentType: 'image/jpeg',
    ));
    await expectLater(
      bloc.stream,
      emitsInOrder([
        isA<ReadingCreatingState>(),
        isA<ReadingCreateSuccessState>(),
      ]),
    );

    expect(profileRepo.media.length, 1);
    expect(readingsRepo.items.length, 3);
    await bloc.close();
  });

  test('UpdateReadingBloc updates reading in repository', () async {
    final readingsRepo = _FakeReadingsRepo();
    final bloc = UpdateReadingBloc(
      readingsRepository: readingsRepo,
      storageRepository: _FakeStorageRepo(),
      profileRepository: _FakeProfileRepo(),
      authRepository: AuthRepository.instance,
    );

    bloc.add(UpdateReadingSubmitted(
      originalReading: readingsRepo.items.first,
      type: UtilityType.water,
      value: 205,
      date: DateTime(2026, 9, 2),
      comment: 'Виправлено',
    ));

    await expectLater(
      bloc.stream,
      emitsInOrder([
        isA<ReadingUpdatingState>(),
        isA<ReadingUpdateSuccessState>(),
      ]),
    );
    expect(readingsRepo.items.first.value, 205);
    expect(readingsRepo.items.first.comment, 'Виправлено');
    await bloc.close();
  });

  test('AppConfig switches dev and prod environments cleanly', () {
    AppConfig.configure(entryEnvironment: 'development');
    expect(AppConfig.isDev, isTrue);
    expect(AppConfig.isProd, isFalse);
    expect(AppConfig.enableLogging, isTrue);
    expect(AppConfig.showEnvBanner, isTrue);
    expect(AppConfig.appName, 'Монітор витрат [DEV]');
    expect(AppConfig.versionSuffix, '-dev');

    AppConfig.configure(entryEnvironment: 'production');
    expect(AppConfig.isDev, isFalse);
    expect(AppConfig.isProd, isTrue);
    expect(AppConfig.enableLogging, isFalse);
    expect(AppConfig.showEnvBanner, isFalse);
    expect(AppConfig.appName, 'Монітор комунальних витрат');
    expect(AppConfig.versionSuffix, '');
  });
}
