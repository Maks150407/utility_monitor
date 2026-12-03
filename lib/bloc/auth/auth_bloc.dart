import 'dart:developer' as developer;
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/user_profile.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/user_profile_repository.dart';
import '../../services/preferences_service.dart';

part 'auth_event.dart';
part 'auth_state.dart';

/// AuthBloc — керує станом авторизації (вхід, Google OAuth, реєстрація, вихід, сесія).
///
/// Архітектура: UI → Event → BLoC → (AuthRepository + UserProfileRepository + PreferencesService) → State → UI
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository _authRepository;
  final BaseUserProfileRepository _profileRepository;
  final PreferencesService _prefsService;

  AuthBloc({
    required AuthRepository authRepository,
    required BaseUserProfileRepository profileRepository,
    required PreferencesService prefsService,
  })  : _authRepository = authRepository,
        _profileRepository = profileRepository,
        _prefsService = prefsService,
        super(AuthInitial()) {
    on<AuthCheckSession>(_onCheckSession);
    on<AuthLoginSubmitted>(_onLoginSubmitted);
    on<AuthGoogleSignInRequested>(_onGoogleSignInRequested);
    on<AuthRegisterSubmitted>(_onRegisterSubmitted);
    on<AuthLogoutRequested>(_onLogoutRequested);
    on<AuthErrorDismissed>(_onErrorDismissed);
  }

  Future<UserProfile> _syncProfileWithFirestore(UserProfile baseProfile) async {
    final existing = await _profileRepository.getUserProfile(baseProfile.uid);
    final merged = (existing != null && existing.email == baseProfile.email)
        ? existing.copyWith(
            uid: baseProfile.uid,
            fullName: existing.fullName.isNotEmpty
                ? existing.fullName
                : baseProfile.fullName,
            photoUrl: baseProfile.photoUrl ?? existing.photoUrl,
          )
        : baseProfile;
    await _profileRepository.saveUserProfile(merged);
    await _prefsService.saveLastLogin();
    return merged;
  }

  Future<void> _onCheckSession(
    AuthCheckSession event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      await Future.delayed(const Duration(milliseconds: 250));
      final fbUser = _authRepository.currentUser;
      if (fbUser != null) {
        final profile = await _syncProfileWithFirestore(
          _authRepository.currentProfile.copyWith(uid: fbUser.uid),
        );
        emit(AuthAuthenticated(
          userEmail: profile.email,
          userName: profile.fullName,
        ));
        return;
      }

      final profile = _prefsService.loadProfile();
      final lastLogin = _prefsService.loadLastLogin();
      final isSessionValid = lastLogin != null &&
          DateTime.now().difference(lastLogin).inDays < 30;

      if (isSessionValid && profile.email != 'maks@example.com') {
        emit(AuthAuthenticated(
          userEmail: profile.email,
          userName: profile.fullName,
        ));
      } else {
        emit(AuthUnauthenticated());
      }
    } catch (e) {
      developer.log('Помилка перевірки сесії: $e', name: 'AuthBloc');
      emit(AuthUnauthenticated());
    }
  }

  Future<void> _onLoginSubmitted(
    AuthLoginSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      await _authRepository.signIn(
        email: event.email,
        password: event.password,
      );

      final profile =
          await _syncProfileWithFirestore(_authRepository.currentProfile);
      emit(AuthAuthenticated(
        userEmail: profile.email,
        userName: profile.fullName,
      ));
    } catch (e) {
      final errorMsg = e.toString().replaceFirst('Exception: ', '').trim();
      emit(AuthError(errorMsg.isNotEmpty ? errorMsg : 'Помилка авторизації'));
    }
  }

  Future<void> _onGoogleSignInRequested(
    AuthGoogleSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      await _authRepository.signInWithGoogle();
      final profile =
          await _syncProfileWithFirestore(_authRepository.currentProfile);
      emit(AuthAuthenticated(
        userEmail: profile.email,
        userName: profile.fullName,
      ));
    } catch (e) {
      final errorMsg = e.toString().replaceFirst('Exception: ', '').trim();
      emit(AuthError(
        errorMsg.isNotEmpty ? errorMsg : 'Помилка авторизації через Google',
      ));
    }
  }

  Future<void> _onRegisterSubmitted(
    AuthRegisterSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      await _authRepository.signUp(
        email: event.email,
        password: event.password,
        fullName: event.fullName,
        phone: event.phone,
      );

      final profile =
          await _syncProfileWithFirestore(_authRepository.currentProfile);
      emit(AuthAuthenticated(
        userEmail: profile.email,
        userName: profile.fullName,
      ));
    } catch (e) {
      final errorMsg = e.toString().replaceFirst('Exception: ', '').trim();
      emit(AuthError(errorMsg.isNotEmpty ? errorMsg : 'Помилка реєстрації'));
    }
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    try {
      await _authRepository.signOut();
      await _prefsService.clearAll();
    } catch (e) {
      developer.log('AuthBloc: помилка виходу — $e', name: 'AuthBloc');
    }
    emit(AuthUnauthenticated());
  }

  void _onErrorDismissed(
    AuthErrorDismissed event,
    Emitter<AuthState> emit,
  ) {
    emit(AuthUnauthenticated());
  }
}
