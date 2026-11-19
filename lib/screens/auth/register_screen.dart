import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/auth/auth_bloc.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/custom_text_field.dart';
import '../../core/widgets/primary_button.dart';
import '../../services/analytics_service.dart';

/// Екран реєстрації нового користувача з інтеграцією AuthBloc (Лаб. 5 — Вимога 3.1).
///
/// UI → Event (AuthRegisterSubmitted) → AuthBloc → State → UI
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController(text: 'Максим Меленевич');
  final _emailController = TextEditingController(text: 'maks@example.com');
  final _passwordController = TextEditingController(text: 'Password123!');
  final _confirmPasswordController =
      TextEditingController(text: 'Password123!');

  @override
  void initState() {
    super.initState();
    AnalyticsService.instance.logScreenView(screenName: 'RegisterScreen');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _handleRegister() {
    if (!_formKey.currentState!.validate()) return;

    // UI → AuthBloc: надсилаємо подію реєстрації
    context.read<AuthBloc>().add(
          AuthRegisterSubmitted(
            email: _emailController.text.trim(),
            password: _passwordController.text,
            fullName: _nameController.text.trim(),
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthAuthenticated) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white),
                  SizedBox(width: 8),
                  Text('Акаунт успішно створено! Вхід виконано.'),
                ],
              ),
              backgroundColor: AppColors.primary,
              duration: Duration(seconds: 2),
            ),
          );
          Navigator.of(context).pushNamedAndRemoveUntil('/home', (_) => false);
        } else if (state is AuthError) {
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    Center(
                      child: Container(
                        width: 60,
                        height: 60,
                        decoration: const BoxDecoration(
                          color: Color(0xFFD8EFEA),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.person_add,
                          color: AppColors.primary,
                          size: 32,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Center(
                      child: Text(
                        'Створити акаунт',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Center(
                      child: Text(
                        'Зареєструйтеся для початку роботи',
                        style: TextStyle(
                            fontSize: 14, color: AppColors.textSecondary),
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Банер помилки із BLoC-стану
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
                                            color: AppColors.error),
                                      ),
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

                    // ПІБ
                    CustomTextField(
                      label: 'Повне ім\'я та прізвище',
                      controller: _nameController,
                      prefixIcon: Icons.person_outline,
                      validator: (val) =>
                          Validators.required(val, fieldName: 'Ім\'я та прізвище'),
                    ),
                    const SizedBox(height: 16),

                    // Email
                    CustomTextField(
                      label: 'Електронна пошта',
                      controller: _emailController,
                      prefixIcon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      validator: Validators.email,
                    ),
                    const SizedBox(height: 16),

                    // Пароль
                    CustomTextField(
                      label: 'Пароль (мін. 6 символів)',
                      controller: _passwordController,
                      prefixIcon: Icons.lock_outline,
                      isPassword: true,
                      validator: Validators.password,
                    ),
                    const SizedBox(height: 16),

                    // Підтвердження пароля
                    CustomTextField(
                      label: 'Підтвердіть пароль',
                      controller: _confirmPasswordController,
                      prefixIcon: Icons.lock_reset,
                      isPassword: true,
                      validator: (val) => Validators.confirmPassword(
                        val,
                        _passwordController.text,
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Кнопка реєстрації
                    BlocBuilder<AuthBloc, AuthState>(
                      builder: (context, state) {
                        return PrimaryButton(
                          text: 'Зареєструватися',
                          isLoading: state is AuthLoading,
                          onPressed:
                              state is AuthLoading ? null : _handleRegister,
                        );
                      },
                    ),
                    const SizedBox(height: 20),

                    // Посилання на вхід
                    Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Вже є акаунт? ',
                            style: TextStyle(
                                fontSize: 14, color: AppColors.textSecondary),
                          ),
                          InkWell(
                            onTap: () => Navigator.of(context).pop(),
                            child: const Text(
                              'Увійти',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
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
