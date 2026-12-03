part of 'auth_bloc.dart';

/// Базовий клас для всіх подій авторизації
abstract class AuthEvent {}

/// Подія: початок застосунку — перевірка збереженої сесії
class AuthCheckSession extends AuthEvent {}

/// Подія: користувач надіслав форму входу
class AuthLoginSubmitted extends AuthEvent {
  final String email;
  final String password;

  AuthLoginSubmitted({required this.email, required this.password});
}

/// Подія: вхід через Google OAuth
class AuthGoogleSignInRequested extends AuthEvent {}

/// Подія: реєстрація нового користувача
class AuthRegisterSubmitted extends AuthEvent {
  final String email;
  final String password;
  final String fullName;
  final String? phone;

  AuthRegisterSubmitted({
    required this.email,
    required this.password,
    required this.fullName,
    this.phone,
  });
}

/// Подія: вихід з акаунту
class AuthLogoutRequested extends AuthEvent {}

/// Подія: скидання стану помилки (щоб прибрати повідомлення про помилку)
class AuthErrorDismissed extends AuthEvent {}
