import 'dart:developer' as developer;
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/user_profile.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/user_profile_repository.dart';
import '../../services/analytics_service.dart';
import '../../services/preferences_service.dart';

part 'profile_state.dart';

/// ProfileCubit — керує профілем користувача з синхронізацією між
/// Firebase Auth, Cloud Firestore (`users/{uid}`) та SharedPreferences.
class ProfileCubit extends Cubit<ProfileState> {
  final AuthRepository _authRepository;
  final BaseUserProfileRepository _profileRepository;
  final PreferencesService _prefsService;

  ProfileCubit({
    required AuthRepository authRepository,
    required BaseUserProfileRepository profileRepository,
    required PreferencesService prefsService,
  })  : _authRepository = authRepository,
        _profileRepository = profileRepository,
        _prefsService = prefsService,
        super(const ProfileState(
          fullName: 'Максим Меленевич',
          email: 'maks@example.com',
          phone: '+380 67 123 45 67',
        ));

  Future<void> loadProfile() async {
    try {
      final fbUser = _authRepository.currentUser;
      final repoProfile = _authRepository.currentProfile;
      final effectiveUid = fbUser?.uid ?? repoProfile.uid;

      final remote = await _profileRepository.getUserProfile(effectiveUid);
      final effectiveProfile =
          (repoProfile.email != 'maks@example.com' && remote == null)
              ? repoProfile
              : (remote ?? repoProfile);

      emit(state.copyWith(
        uid: effectiveUid,
        fullName: effectiveProfile.fullName,
        email: effectiveProfile.email,
        phone: effectiveProfile.phone,
        photoUrl: effectiveProfile.photoUrl ?? repoProfile.photoUrl,
        isDarkTheme: _prefsService.loadTheme(),
        notificationsEnabled: _prefsService.loadNotificationsEnabled(),
        isCloudSynced: fbUser != null,
      ));
    } catch (e) {
      developer.log('ProfileCubit: помилка завантаження — $e',
          name: 'ProfileCubit');
    }
  }

  Future<void> updateProfile({
    required String fullName,
    required String phone,
  }) async {
    emit(state.copyWith(isSaving: true, savedSuccessfully: false));

    try {
      await _authRepository.updateProfile(
        fullName: fullName.trim(),
        phone: phone.trim(),
      );

      final updated = UserProfile(
        uid: _authRepository.currentUser?.uid ?? state.uid,
        fullName: fullName.trim(),
        email: state.email,
        phone: phone.trim(),
        photoUrl: state.photoUrl,
        isDarkTheme: state.isDarkTheme,
        notificationsEnabled: state.notificationsEnabled,
        updatedAt: DateTime.now(),
      );

      await _profileRepository.saveUserProfile(updated);

      emit(state.copyWith(
        uid: updated.uid,
        fullName: updated.fullName,
        phone: updated.phone,
        isSaving: false,
        savedSuccessfully: true,
        isCloudSynced: _authRepository.currentUser != null,
        errorMessage: null,
      ));
    } catch (e) {
      emit(state.copyWith(
        isSaving: false,
        errorMessage: 'Помилка збереження профілю: $e',
        savedSuccessfully: false,
      ));
    }
  }

  Future<void> updateAvatar(String photoUrl) async {
    try {
      await _authRepository.updateProfile(photoUrl: photoUrl);
      final uid = _authRepository.currentUser?.uid ?? state.uid;
      await _profileRepository.updateAvatarUrl(uid, photoUrl);

      emit(state.copyWith(
        photoUrl: photoUrl,
        savedSuccessfully: true,
      ));
      await AnalyticsService.instance.logAvatarChanged(source: 'cloud_storage');
    } catch (e) {
      emit(state.copyWith(
        errorMessage: 'Помилка оновлення аватара: $e',
      ));
    }
  }

  Future<void> toggleTheme() async {
    final newTheme = !state.isDarkTheme;
    await _prefsService.saveTheme(isDark: newTheme);
    final updated = UserProfile(
      uid: _authRepository.currentUser?.uid ?? state.uid,
      fullName: state.fullName,
      email: state.email,
      phone: state.phone,
      photoUrl: state.photoUrl,
      isDarkTheme: newTheme,
      notificationsEnabled: state.notificationsEnabled,
    );
    await _profileRepository.saveUserProfile(updated);
    emit(state.copyWith(isDarkTheme: newTheme));
  }

  Future<void> toggleNotifications() async {
    final newValue = !state.notificationsEnabled;
    await _prefsService.saveNotificationsEnabled(enabled: newValue);
    final updated = UserProfile(
      uid: _authRepository.currentUser?.uid ?? state.uid,
      fullName: state.fullName,
      email: state.email,
      phone: state.phone,
      photoUrl: state.photoUrl,
      isDarkTheme: state.isDarkTheme,
      notificationsEnabled: newValue,
    );
    await _profileRepository.saveUserProfile(updated);
    emit(state.copyWith(notificationsEnabled: newValue));
  }

  Future<void> saveSupabaseConfig({
    required String url,
    required String anonKey,
    required String bucket,
  }) async {
    await _prefsService.saveSupabaseConfig(
      url: url,
      anonKey: anonKey,
      bucket: bucket,
    );
    emit(state.copyWith(savedSuccessfully: true));
  }

  void resetSavedFlag() {
    emit(state.copyWith(savedSuccessfully: false));
  }
}
