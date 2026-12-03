import 'dart:async';
import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import '../models/meter_reading.dart';
import '../services/crash_reporting_service.dart';
import '../services/preferences_service.dart';

/// Абстрактний інтерфейс репозиторію показників лічильників (Repository Pattern).
abstract class BaseReadingsRepository {
  bool get isCloudSyncActive;
  Stream<List<MeterReading>> watchReadings(String userId);
  Future<List<MeterReading>> getReadings(String userId, {int limit = 100});
  Future<MeterReading> addReading(MeterReading reading);
  Future<void> updateReading(MeterReading reading);
  Future<void> deleteReading(String id);
  Future<void> seedInitialReadingsIfEmpty(String userId);
}

/// Реалізація репозиторію показників на базі Cloud Firestore
/// з прозорим локальним кешем у SharedPreferences для офлайн-надійності.
class FirestoreReadingsRepository implements BaseReadingsRepository {
  final FirebaseFirestore? _explicitFirestore;
  final FirebaseAuth? _explicitAuth;
  final PreferencesService _prefsService;

  static const String _collectionName = 'meter_readings';

  FirestoreReadingsRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    PreferencesService? prefsService,
  })  : _explicitFirestore = firestore,
        _explicitAuth = auth,
        _prefsService = prefsService ?? PreferencesService.instance;

  FirebaseFirestore? get _firestore {
    if (_explicitFirestore != null) return _explicitFirestore;
    return Firebase.apps.isNotEmpty ? FirebaseFirestore.instance : null;
  }

  FirebaseAuth? get _auth {
    if (_explicitAuth != null) return _explicitAuth;
    return Firebase.apps.isNotEmpty ? FirebaseAuth.instance : null;
  }

  @override
  bool get isCloudSyncActive =>
      _firestore != null && _auth?.currentUser != null;

  CollectionReference<Map<String, dynamic>>? get _collection =>
      _firestore?.collection(_collectionName);

  String _resolveUserId(String requestedUserId) {
    return _auth?.currentUser?.uid ?? requestedUserId;
  }

  @override
  Stream<List<MeterReading>> watchReadings(String userId) {
    final effectiveUid = _resolveUserId(userId);
    final col = _collection;
    if (!isCloudSyncActive || col == null) {
      return Stream.value(_prefsService.loadReadings());
    }

    return col
        .where('userId', isEqualTo: effectiveUid)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map(MeterReading.fromFirestore)
          .whereType<MeterReading>()
          .toList()
        ..sort((a, b) => b.date.compareTo(a.date));
      _prefsService.saveReadings(list);
      return list;
    });
  }

  @override
  Future<List<MeterReading>> getReadings(
    String userId, {
    int limit = 100,
  }) async {
    final effectiveUid = _resolveUserId(userId);
    final col = _collection;

    if (isCloudSyncActive && col != null) {
      try {
        await seedInitialReadingsIfEmpty(effectiveUid);
        final snapshot = await col
            .where('userId', isEqualTo: effectiveUid)
            .limit(limit)
            .get();

        final list = snapshot.docs
            .map(MeterReading.fromFirestore)
            .whereType<MeterReading>()
            .toList()
          ..sort((a, b) => b.date.compareTo(a.date));

        await _prefsService.saveReadings(list);
        developer.log(
          'Firestore: завантажено ${list.length} показників для $effectiveUid',
          name: 'FirestoreReadingsRepository',
        );
        return list;
      } catch (e, stack) {
        CrashReportingService.instance.recordError(
          e,
          stack,
          reason: 'Помилка читання meter_readings з Firestore (fallback у кеш)',
        );
      }
    }

    return _prefsService.loadReadings();
  }

  @override
  Future<void> seedInitialReadingsIfEmpty(String userId) async {
    final fs = _firestore;
    final col = _collection;
    if (!isCloudSyncActive || fs == null || col == null) return;

    final existing =
        await col.where('userId', isEqualTo: userId).limit(1).get();
    if (existing.docs.isNotEmpty) return;

    final batch = fs.batch();
    final defaults = MeterReading.getInitialMockData(userId: userId);
    for (final item in defaults) {
      final docRef = col.doc();
      batch.set(docRef, item.copyWith(id: docRef.id).toFirestore());
    }
    await batch.commit();
    developer.log(
      'Firestore: створено ${defaults.length} початкових показників для $userId',
      name: 'FirestoreReadingsRepository',
    );
  }

  @override
  Future<MeterReading> addReading(MeterReading reading) async {
    final effectiveUid = _resolveUserId(reading.userId);
    MeterReading savedReading = reading.copyWith(
      userId: effectiveUid,
      updatedAt: DateTime.now(),
    );

    final col = _collection;
    if (isCloudSyncActive && col != null) {
      try {
        final docRef = col.doc();
        savedReading = savedReading.copyWith(id: docRef.id);
        await docRef.set(savedReading.toFirestore());
        developer.log(
          'Firestore: додано документ meter_readings/${docRef.id}',
          name: 'FirestoreReadingsRepository',
        );
      } catch (e, stack) {
        CrashReportingService.instance.recordError(
          e,
          stack,
          reason: 'Помилка запису у Firestore meter_readings',
        );
        rethrow;
      }
    }

    final cached = _prefsService.loadReadings();
    final updated = [savedReading, ...cached.where((r) => r.id != savedReading.id)]
      ..sort((a, b) => b.date.compareTo(a.date));
    await _prefsService.saveReadings(updated);
    return savedReading;
  }

  @override
  Future<void> updateReading(MeterReading reading) async {
    final effectiveUid = _resolveUserId(reading.userId);
    final updatedReading = reading.copyWith(
      userId: effectiveUid,
      updatedAt: DateTime.now(),
    );

    final col = _collection;
    if (isCloudSyncActive && col != null) {
      try {
        await col
            .doc(updatedReading.id)
            .set(updatedReading.toFirestore(), SetOptions(merge: true));
        developer.log(
          'Firestore: оновлено документ meter_readings/${updatedReading.id}',
          name: 'FirestoreReadingsRepository',
        );
      } catch (e, stack) {
        CrashReportingService.instance.recordError(
          e,
          stack,
          reason: 'Помилка оновлення у Firestore meter_readings',
        );
        rethrow;
      }
    }

    final cached = _prefsService.loadReadings();
    final updated = cached
        .map((r) => r.id == updatedReading.id ? updatedReading : r)
        .toList();
    await _prefsService.saveReadings(updated);
  }

  @override
  Future<void> deleteReading(String id) async {
    final col = _collection;
    if (isCloudSyncActive && col != null) {
      try {
        await col.doc(id).delete();
        developer.log(
          'Firestore: видалено документ meter_readings/$id',
          name: 'FirestoreReadingsRepository',
        );
      } catch (e, stack) {
        CrashReportingService.instance.recordError(
          e,
          stack,
          reason: 'Помилка видалення у Firestore meter_readings',
        );
        rethrow;
      }
    }

    final cached = _prefsService.loadReadings();
    final updated = cached.where((r) => r.id != id).toList();
    await _prefsService.saveReadings(updated);
  }
}
