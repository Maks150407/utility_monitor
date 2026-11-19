import 'package:flutter_bloc/flutter_bloc.dart';
import 'dart:developer' as developer;
import '../../repositories/auth_repository.dart';
import '../../services/preferences_service.dart';

part 'auth_event.dart';
part 'auth_state.dart';

/// AuthBloc — керує станом авторизації (вхід, реєстрація, вихід, відновлення сесії).
///
/// Архітектура: UI → Event → BLoC → (Repository + PreferencesService) → State → UI
///
/// Використовує патерн Repository для абстракції від Firebase Auth,
/// та PreferencesService для збереження сесії між перезапусками застосунку.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository _authRepository;
  final PreferencesService _prefsService;

  AuthBloc({
    required AuthRepository authRepository,
    required PreferencesService prefsService,
  })  : _authRepository = authRepository,
        _prefsService = prefsService,
        super(AuthInitial()) {
    // Реєстрація обробників подій
    on<AuthCheckSession>(_onCheckSession);
    on<AuthLoginSubmitted>(_onLoginSubmitted);
    on<AuthRegisterSubmitted>(_onRegisterSubmitted);
    on<AuthLogoutRequested>(_onLogoutRequested);
    on<AuthErrorDismissed>(_onErrorDismissed);
  }

  /// Обробник: перевірка збереженої сесії при запуску
  Future<void> _onCheckSession(
    AuthCheckSession event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      await Future.delayed(const Duration(milliseconds: 400));
      // Перевіряємо, чи є збережені дані профілю
      final profile = _prefsService.loadProfile();
      final lastLogin = _prefsService.loadLastLogin();
      final isSessionValid = lastLogin != null &&
          DateTime.now().difference(lastLogin).inDays < 30;

      if (isSessionValid && profile.email != 'maks@example.com') {
        developer.log('Відновлено сесію для: ${profile.email}', name: 'AuthBloc');
        emit(AuthAuthenticated(userEmail: profile.email, userName: profile.fullName));
      } else {
        emit(AuthUnauthenticated());
      }
    } catch (e) {
      developer.log('Помилка перевірки сесії: $e', name: 'AuthBloc');
      emit(AuthUnauthenticated());
    }
  }

  /// Обробник: вхід користувача
  Future<void> _onLoginSubmitted(
    AuthLoginSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    developer.log('AuthBloc: спроба входу для ${event.email}', name: 'AuthBloc');

    try {
      await _authRepository.signIn(
        email: event.email,
        password: event.password,
      );

      final profile = _authRepository.currentProfile;

      // Зберігаємо профіль і час входу в SharedPreferences
      await _prefsService.saveProfile(profile);
      await _prefsService.saveLastLogin();

      developer.log('AuthBloc: успішний вхід для ${event.email}', name: 'AuthBloc');
      emit(AuthAuthenticated(
        userEmail: profile.email,
        userName: profile.fullName,
      ));
    } catch (e) {
      final errorMsg = e.toString().replaceFirst('Exception: ', '').trim();
      developer.log('AuthBloc: помилка входу — $errorMsg', name: 'AuthBloc');
      emit(AuthError(errorMsg.isNotEmpty ? errorMsg : 'Помилка авторизації'));
    }
  }

  /// Обробник: реєстрація нового користувача
  Future<void> _onRegisterSubmitted(
    AuthRegisterSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    developer.log('AuthBloc: реєстрація для ${event.email}', name: 'AuthBloc');

    try {
      await _authRepository.signUp(
        email: event.email,
        password: event.password,
        fullName: event.fullName,
        phone: event.phone,
      );

      final profile = _authRepository.currentProfile;

      // Зберігаємо новий профіль у SharedPreferences
      await _prefsService.saveProfile(profile);
      await _prefsService.saveLastLogin();

      developer.log('AuthBloc: реєстрація успішна для ${event.email}', name: 'AuthBloc');
      emit(AuthAuthenticated(
        userEmail: profile.email,
        userName: profile.fullName,
      ));
    } catch (e) {
      final errorMsg = e.toString().replaceFirst('Exception: ', '').trim();
      developer.log('AuthBloc: помилка реєстрації — $errorMsg', name: 'AuthBloc');
      emit(AuthError(errorMsg.isNotEmpty ? errorMsg : 'Помилка реєстрації'));
    }
  }

  /// Обробник: вихід з акаунту
  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    try {
      await _authRepository.signOut();
      await _prefsService.clearAll();
      developer.log('AuthBloc: вихід виконано', name: 'AuthBloc');
    } catch (e) {
      developer.log('AuthBloc: помилка виходу — $e', name: 'AuthBloc');
    }
    emit(AuthUnauthenticated());
  }

  /// Обробник: скидання стану помилки
  void _onErrorDismissed(
    AuthErrorDismissed event,
    Emitter<AuthState> emit,
  ) {
    emit(AuthUnauthenticated());
  }
}
