import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import '../models/media_attachment.dart';
import '../models/user_profile.dart';
import '../services/crash_reporting_service.dart';
import '../services/preferences_service.dart';

/// Абстрактний репозиторій профілів користувачів (`users/{uid}`)
/// та вкладеної підколекції медіа (`users/{uid}/media`).
abstract class BaseUserProfileRepository {
  Future<UserProfile?> getUserProfile(String uid);
  Future<void> saveUserProfile(UserProfile profile);
  Future<void> updateAvatarUrl(String uid, String photoUrl);
  Future<void> saveMediaMetadata(String uid, MediaAttachment media);
  Future<List<MediaAttachment>> getMediaHistory(String uid);
  Stream<List<MediaAttachment>> watchMediaHistory(String uid);
}

/// Реалізація репозиторію профілів на базі Cloud Firestore.
class FirestoreUserProfileRepository implements BaseUserProfileRepository {
  final FirebaseFirestore? _explicitFirestore;
  final FirebaseAuth? _explicitAuth;
  final PreferencesService _prefsService;

  static const String _collectionName = 'users';
  static const String _mediaSubcollection = 'media';

  FirestoreUserProfileRepository({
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

  bool get _isCloudUser =>
      _firestore != null && _auth?.currentUser != null;

  DocumentReference<Map<String, dynamic>>? _userDoc(String uid) =>
      _firestore?.collection(_collectionName).doc(uid);

  CollectionReference<Map<String, dynamic>>? _mediaCollection(String uid) =>
      _userDoc(uid)?.collection(_mediaSubcollection);

  @override
  Future<UserProfile?> getUserProfile(String uid) async {
    final docRef = _userDoc(uid);
    if (_isCloudUser && docRef != null) {
      try {
        final doc = await docRef.get();
        final profile = UserProfile.fromFirestore(doc);
        if (profile != null) {
          await _prefsService.saveProfile(profile);
          return profile;
        }
      } catch (e, stack) {
        CrashReportingService.instance.recordError(
          e,
          stack,
          reason: 'Помилка завантаження users/$uid із Firestore',
        );
      }
    }
    return _prefsService.loadProfile();
  }

  @override
  Future<void> saveUserProfile(UserProfile profile) async {
    await _prefsService.saveProfile(profile);

    final uid = _auth?.currentUser?.uid ?? profile.uid;
    final docRef = _userDoc(uid);
    if (_isCloudUser && docRef != null && uid != 'demo_user') {
      try {
        await docRef.set(
          profile.copyWith(uid: uid, updatedAt: DateTime.now()).toFirestore(),
          SetOptions(merge: true),
        );
        developer.log('Firestore: збережено users/$uid',
            name: 'FirestoreUserProfileRepository');
      } catch (e, stack) {
        CrashReportingService.instance.recordError(
          e,
          stack,
          reason: 'Помилка збереження профілю у Firestore users/$uid',
        );
      }
    }
  }

  @override
  Future<void> updateAvatarUrl(String uid, String photoUrl) async {
    final current = _prefsService.loadProfile();
    await _prefsService.saveProfile(current.copyWith(photoUrl: photoUrl));

    final effectiveUid = _auth?.currentUser?.uid ?? uid;
    final docRef = _userDoc(effectiveUid);
    if (_isCloudUser && docRef != null && effectiveUid != 'demo_user') {
      try {
        await docRef.set({
          'photoUrl': photoUrl,
          'updatedAt': Timestamp.now(),
        }, SetOptions(merge: true));
      } catch (e, stack) {
        CrashReportingService.instance.recordError(
          e,
          stack,
          reason: 'Помилка оновлення photoUrl у Firestore',
        );
      }
    }
  }

  @override
  Future<void> saveMediaMetadata(String uid, MediaAttachment media) async {
    final cached = _prefsService.loadMediaHistory();
    await _prefsService.saveMediaHistory([media, ...cached]);

    final effectiveUid = _auth?.currentUser?.uid ?? uid;
    final col = _mediaCollection(effectiveUid);
    if (_isCloudUser && col != null && effectiveUid != 'demo_user') {
      try {
        await col.doc(media.id).set(media.toFirestore());
        developer.log(
          'Firestore: додано users/$effectiveUid/media/${media.id}',
          name: 'FirestoreUserProfileRepository',
        );
      } catch (e, stack) {
        CrashReportingService.instance.recordError(
          e,
          stack,
          reason: 'Помилка збереження метаданих медіа у Firestore subcollection',
        );
      }
    }
  }

  @override
  Future<List<MediaAttachment>> getMediaHistory(String uid) async {
    final effectiveUid = _auth?.currentUser?.uid ?? uid;
    final col = _mediaCollection(effectiveUid);
    if (_isCloudUser && col != null && effectiveUid != 'demo_user') {
      try {
        final snapshot = await col
            .orderBy('uploadedAt', descending: true)
            .limit(30)
            .get();
        final list = snapshot.docs
            .map(MediaAttachment.fromFirestore)
            .whereType<MediaAttachment>()
            .toList();
        await _prefsService.saveMediaHistory(list);
        return list;
      } catch (e) {
        developer.log('Fallback на локальний кеш медіа: $e',
            name: 'FirestoreUserProfileRepository');
      }
    }
    return _prefsService.loadMediaHistory();
  }

  @override
  Stream<List<MediaAttachment>> watchMediaHistory(String uid) {
    final effectiveUid = _auth?.currentUser?.uid ?? uid;
    final col = _mediaCollection(effectiveUid);
    if (!_isCloudUser || col == null || effectiveUid == 'demo_user') {
      return Stream.value(_prefsService.loadMediaHistory());
    }
    return col
        .orderBy('uploadedAt', descending: true)
        .limit(30)
        .snapshots()
        .map((snap) => snap.docs
            .map(MediaAttachment.fromFirestore)
            .whereType<MediaAttachment>()
            .toList());
  }
}
