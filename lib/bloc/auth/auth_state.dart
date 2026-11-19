part of 'auth_bloc.dart';

/// Базовий клас для всіх станів авторизації
abstract class AuthState {}

/// Початковий стан — застосунок щойно запустився, сесія не перевірена
class AuthInitial extends AuthState {}

/// Стан завантаження — триває асинхронна операція (вхід, реєстрація)
class AuthLoading extends AuthState {}

/// Стан: користувач успішно авторизований
class AuthAuthenticated extends AuthState {
  final String userEmail;
  final String userName;

  AuthAuthenticated({required this.userEmail, required this.userName});
}

/// Стан: користувач не авторизований (вийшов або ніколи не входив)
class AuthUnauthenticated extends AuthState {}

/// Стан: виникла помилка під час авторизації
class AuthError extends AuthState {
  final String message;

  AuthError(this.message);
}
