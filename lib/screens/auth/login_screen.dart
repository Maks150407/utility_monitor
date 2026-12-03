import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/auth/auth_bloc.dart';
import '../../core/config/app_config.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/custom_text_field.dart';
import '../../core/widgets/primary_button.dart';
import '../../services/analytics_service.dart';
import 'register_screen.dart';
import 'forgot_password_screen.dart';

/// Екран входу в систему з інтеграцією AuthBloc (Лаб. 5 — Вимога 3.1).
///
/// Принцип роботи:
/// 1. Користувач заповнює форму та натискає кнопку "Увійти"
/// 2. UI надсилає подію AuthLoginSubmitted до AuthBloc
/// 3. BLoC обробляє логіку та повертає новий стан
/// 4. BlocListener реагує на стан і виконує одноразові дії (навігація, SnackBar)
/// 5. BlocBuilder перебудовує кнопку (показує індикатор завантаження)
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController(text: 'maks@example.com');
  final _passwordController = TextEditingController(text: 'Password123!');

  @override
  void initState() {
    super.initState();
    AnalyticsService.instance.logScreenView(screenName: 'LoginScreen');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (Uri.base.queryParameters['validate'] == 'true') {
        _emailController.clear();
        _passwordController.clear();
        _formKey.currentState?.validate();
      }
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Відправка події входу до AuthBloc
  void _handleLogin() {
    if (!_formKey.currentState!.validate()) return;

    // UI → AuthBloc: надсилаємо подію LoginSubmitted
    context.read<AuthBloc>().add(
          AuthLoginSubmitted(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          ),
        );
  }

  /// Відправка події входу через Google (реальний Firebase GoogleAuthProvider)
  void _handleGoogleSignIn() {
    context.read<AuthBloc>().add(AuthGoogleSignInRequested());
  }

  @override
  Widget build(BuildContext context) {
    // BlocListener — реагує на зміни стану для одноразових дій
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthAuthenticated) {
          // Успішний вхід — переходимо на головний екран
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white),
                  SizedBox(width: 8),
                  Text('Успішна авторизація! Ласкаво просимо.'),
                ],
              ),
              backgroundColor: AppColors.primary,
              duration: Duration(seconds: 2),
            ),
          );
          Navigator.of(context).pushReplacementNamed('/home');
        } else if (state is AuthError) {
          // Помилка — показуємо SnackBar
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppColors.error,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: SingleChildScrollView(
            padding:
                const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Логотип
                    Container(
                      width: 64,
                      height: 64,
                      decoration: const BoxDecoration(
                        color: Color(0xFFD8EFEA),
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.speed,
                          color: AppColors.primary,
                          size: 34,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      AppConfig.appName,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Увійдіть у свій акаунт',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppConfig.isDev
                            ? const Color(0xFFFEF3C7)
                            : const Color(0xFFD8EFEA),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppConfig.isDev
                              ? const Color(0xFFF59E0B)
                              : AppColors.primary.withAlpha(110),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            AppConfig.isDev
                                ? Icons.bug_report_outlined
                                : Icons.verified_outlined,
                            size: 15,
                            color: AppConfig.isDev
                                ? const Color(0xFFB45309)
                                : AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            AppConfig.isDev
                                ? '${AppConfig.shortTag} • Логування: ON (${AppConfig.fullVersionLabel})'
                                : '${AppConfig.shortTag} • ${AppConfig.fullVersionLabel}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppConfig.isDev
                                  ? const Color(0xFFB45309)
                                  : AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // BlocBuilder — показує банер помилки із BLoC-стану
                    BlocBuilder<AuthBloc, AuthState>(
                      builder: (context, state) {
                        if (state is AuthError) {
                          return Column(
                            children: [
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12.0),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEE2E2),
                                  borderRadius: BorderRadius.circular(12.0),
                                  border: Border.all(
                                      color: AppColors.error.withAlpha(120)),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.error_outline,
                                        color: AppColors.error, size: 20),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        state.message,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: AppColors.error,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.close,
                                          size: 18, color: AppColors.error),
                                      onPressed: () => context
                                          .read<AuthBloc>()
                                          .add(AuthErrorDismissed()),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),

                    // Поле Email з валідацією
                    CustomTextField(
                      label: 'Електронна пошта',
                      controller: _emailController,
                      prefixIcon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      validator: Validators.email,
                    ),
                    const SizedBox(height: 16),

                    // Поле Пароль з валідацією
                    CustomTextField(
                      label: 'Пароль',
                      controller: _passwordController,
                      prefixIcon: Icons.lock_outline,
                      isPassword: true,
                      validator: Validators.password,
                    ),
                    const SizedBox(height: 14),

                    // Посилання "Забули пароль?"
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (context) => const ForgotPasswordScreen(),
                          ),
                        ),
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'Забули пароль?',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Кнопка входу — BlocBuilder для показу індикатора завантаження
                    BlocBuilder<AuthBloc, AuthState>(
                      builder: (context, state) {
                        return PrimaryButton(
                          text: 'Увійти',
                          isLoading: state is AuthLoading,
                          onPressed: state is AuthLoading ? null : _handleLogin,
                        );
                      },
                    ),
                    const SizedBox(height: 16),

                    // Вхід через Google OAuth
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textPrimary,
                          side: const BorderSide(
                              color: AppColors.border, width: 1.2),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16.0),
                          ),
                          backgroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.g_mobiledata,
                            size: 28, color: Colors.red),
                        label: const Text(
                          'Увійти через Google',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                        onPressed: _handleGoogleSignIn,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Демо-вхід в 1 клік
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: BlocBuilder<AuthBloc, AuthState>(
                        builder: (context, state) {
                          return TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14.0),
                                side: BorderSide(
                                    color: AppColors.primary.withAlpha(90)),
                              ),
                            ),
                            icon: const Icon(Icons.flash_on, size: 20),
                            label: const Text(
                              'Швидкий демо-вхід',
                              style: TextStyle(
                                  fontSize: 14, fontWeight: FontWeight.w600),
                            ),
                            onPressed: state is AuthLoading
                                ? null
                                : () {
                                    _emailController.text = 'maks@example.com';
                                    _passwordController.text = 'Password123!';
                                    _handleLogin();
                                  },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Посилання на реєстрацію
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Немає акаунту? ',
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        InkWell(
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (context) => const RegisterScreen(),
                              ),
                            );
                          },
                          child: const Text(
                            'Зареєструватися',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
