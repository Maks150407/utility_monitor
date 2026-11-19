import 'package:flutter_bloc/flutter_bloc.dart';
import 'dart:developer' as developer;
import '../../models/user_profile.dart';
import '../../repositories/auth_repository.dart';
import '../../services/preferences_service.dart';
import '../../services/analytics_service.dart';

part 'profile_state.dart';

/// ProfileCubit — спрощений BLoC (Cubit) для управління профілем користувача.
///
/// Cubit використовується замість повного Bloc, бо операції з профілем прості
/// і не потребують складної системи подій — достатньо прямих викликів методів.
///
/// Відповідає за:
/// - Завантаження профілю з кешу (PreferencesService) або репозиторію
/// - Збереження змін профілю в SharedPreferences (Вимога 4)
/// - Управління налаштуваннями (тема, сповіщення)
class ProfileCubit extends Cubit<ProfileState> {
  final AuthRepository _authRepository;
  final PreferencesService _prefsService;

  ProfileCubit({
    required AuthRepository authRepository,
    required PreferencesService prefsService,
  })  : _authRepository = authRepository,
        _prefsService = prefsService,
        super(const ProfileState(
          fullName: 'Максим Меленевич',
          email: 'maks@example.com',
          phone: '+380 67 123 45 67',
        ));

  /// Завантаження профілю
  Future<void> loadProfile() async {
    try {
      // Спочатку пробуємо репозиторій (Firebase/mock)
      final repoProfile = _authRepository.currentProfile;
      // Якщо профіль не дефолтний — використовуємо його
      if (repoProfile.email != 'maks@example.com') {
        emit(state.copyWith(
          fullName: repoProfile.fullName,
          email: repoProfile.email,
          phone: repoProfile.phone,
          photoUrl: repoProfile.photoUrl,
          isDarkTheme: _prefsService.loadTheme(),
          notificationsEnabled: _prefsService.loadNotificationsEnabled(),
        ));
        return;
      }
      // Інакше — з SharedPreferences
      final savedProfile = _prefsService.loadProfile();
      emit(state.copyWith(
        fullName: savedProfile.fullName,
        email: savedProfile.email,
        phone: savedProfile.phone,
        photoUrl: savedProfile.photoUrl,
        isDarkTheme: _prefsService.loadTheme(),
        notificationsEnabled: _prefsService.loadNotificationsEnabled(),
      ));
      developer.log('ProfileCubit: профіль завантажено для ${savedProfile.email}', name: 'ProfileCubit');
    } catch (e) {
      developer.log('ProfileCubit: помилка завантаження — $e', name: 'ProfileCubit');
    }
  }

  /// Оновлення та збереження даних профілю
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

      final newProfile = UserProfile(
        fullName: fullName.trim(),
        email: state.email,
        phone: phone.trim(),
        photoUrl: state.photoUrl,
      );

      // Зберігаємо в SharedPreferences
      await _prefsService.saveProfile(newProfile);

      emit(state.copyWith(
        fullName: fullName.trim(),
        phone: phone.trim(),
        isSaving: false,
        savedSuccessfully: true,
        errorMessage: null,
      ));

      developer.log('ProfileCubit: профіль оновлено', name: 'ProfileCubit');
    } catch (e) {
      emit(state.copyWith(
        isSaving: false,
        errorMessage: 'Помилка збереження профілю',
        savedSuccessfully: false,
      ));
    }
  }

  /// Оновлення аватара
  Future<void> updateAvatar(String photoUrl) async {
    try {
      await _authRepository.updateProfile(photoUrl: photoUrl);

      final newProfile = UserProfile(
        fullName: state.fullName,
        email: state.email,
        phone: state.phone,
        photoUrl: photoUrl,
      );
      await _prefsService.saveProfile(newProfile);

      emit(state.copyWith(photoUrl: photoUrl));
      await AnalyticsService.instance.logAvatarChanged(source: 'https_url');
      developer.log('ProfileCubit: аватар оновлено', name: 'ProfileCubit');
    } catch (e) {
      developer.log('ProfileCubit: помилка оновлення аватара — $e', name: 'ProfileCubit');
    }
  }

  /// Перемикання теми
  Future<void> toggleTheme() async {
    final newTheme = !state.isDarkTheme;
    await _prefsService.saveTheme(isDark: newTheme);
    emit(state.copyWith(isDarkTheme: newTheme));
    developer.log('ProfileCubit: тема змінена на ${newTheme ? "темну" : "світлу"}', name: 'ProfileCubit');
  }

  /// Перемикання сповіщень
  Future<void> toggleNotifications() async {
    final newValue = !state.notificationsEnabled;
    await _prefsService.saveNotificationsEnabled(enabled: newValue);
    emit(state.copyWith(notificationsEnabled: newValue));
    developer.log('ProfileCubit: сповіщення ${newValue ? "увімкнено" : "вимкнено"}', name: 'ProfileCubit');
  }

  /// Скидання стану після збереження
  void resetSavedFlag() {
    emit(state.copyWith(savedSuccessfully: false));
  }
}
