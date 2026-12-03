import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import '../models/utility_tariff.dart';
import '../services/crash_reporting_service.dart';
import '../services/preferences_service.dart';

/// Абстрактний репозиторій тарифів комунальних послуг.
abstract class BaseTariffsRepository {
  Future<List<UtilityTariff>> getTariffs();
  Stream<List<UtilityTariff>> watchTariffs();
}

/// Репозиторій для роботи з колекцією `tariffs` у Cloud Firestore
/// із локальним кешуванням у SharedPreferences.
class FirestoreTariffsRepository implements BaseTariffsRepository {
  final FirebaseFirestore? _explicitFirestore;
  final FirebaseAuth? _explicitAuth;
  final PreferencesService _prefsService;

  static const String _collectionName = 'tariffs';

  FirestoreTariffsRepository({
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

  CollectionReference<Map<String, dynamic>>? get _collection =>
      _firestore?.collection(_collectionName);

  @override
  Future<List<UtilityTariff>> getTariffs() async {
    final col = _collection;
    if (col == null) return _prefsService.loadTariffs();

    try {
      final snapshot = await col.get();
      if (snapshot.docs.isEmpty && _auth?.currentUser != null) {
        await _seedDefaultTariffs();
        final seeded = await col.get();
        final parsedSeeded = seeded.docs
            .map(UtilityTariff.fromFirestore)
            .whereType<UtilityTariff>()
            .toList();
        if (parsedSeeded.isNotEmpty) {
          await _prefsService.saveTariffs(parsedSeeded);
          return parsedSeeded;
        }
      }

      final tariffs = snapshot.docs
          .map(UtilityTariff.fromFirestore)
          .whereType<UtilityTariff>()
          .toList();
      if (tariffs.isNotEmpty) {
        await _prefsService.saveTariffs(tariffs);
        return tariffs;
      }
    } catch (e, stack) {
      CrashReportingService.instance.recordError(
        e,
        stack,
        reason: 'Читання колекції tariffs із Firestore (використано локальний кеш)',
      );
    }
    return _prefsService.loadTariffs();
  }

  @override
  Stream<List<UtilityTariff>> watchTariffs() {
    final col = _collection;
    if (col == null) return Stream.value(_prefsService.loadTariffs());

    return col.snapshots().map((snapshot) {
      final list = snapshot.docs
          .map(UtilityTariff.fromFirestore)
          .whereType<UtilityTariff>()
          .toList();
      if (list.isEmpty) {
        return _prefsService.loadTariffs();
      }
      _prefsService.saveTariffs(list);
      return list;
    });
  }

  Future<void> _seedDefaultTariffs() async {
    final fs = _firestore;
    final col = _collection;
    if (fs == null || col == null) return;
    try {
      final batch = fs.batch();
      for (final tariff in UtilityTariff.defaultTariffs) {
        final docRef = col.doc(tariff.id);
        batch.set(docRef, tariff.toFirestore());
      }
      await batch.commit();
      developer.log(
        'Firestore: ініціалізовано колекцію tariffs (3 документи)',
        name: 'FirestoreTariffsRepository',
      );
    } catch (e) {
      developer.log('Помилка ініціалізації тарифів: $e',
          name: 'FirestoreTariffsRepository');
    }
  }
}
